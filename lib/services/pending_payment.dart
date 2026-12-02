import 'dart:convert';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/invoice_model.dart';
import '../screens/bookings/booking_chat_screen.dart';
import '../screens/history/consultation_history_screen.dart';
import '../screens/orders/my_orders_screen.dart';
import '../utils/app_colors.dart';
import 'api_service.dart';
import 'booking_api.dart';
import 'cart_service.dart';

/// What a Razorpay payment was for.
enum PaymentKind { consultation, product, booking }

/// Result of asking the server whether a payment went through.
class PaymentCheck {
  final bool paid;
  final String status; // paid | not_paid | not_found | forbidden | unknown
  final InvoiceModel? invoice; // consultation
  final String? ref; // product order number / booking number
  const PaymentCheck(this.paid, this.status, {this.invoice, this.ref});
}

/// Safety net for EVERY Razorpay payment in the app: Navagraha / Chandrodaya consultations,
/// product orders (cart) and service bookings.
///
/// Problem it solves: during UPI the user goes to PhonePe / GPay; Android often closes our app
/// meanwhile. When the user comes back, Razorpay shows "Uh! oh! Something went wrong" and the app
/// never gets the success callback, so the money is taken but nothing is confirmed in the app.
///
/// Fix (the server also confirms through the Razorpay webhook and a cron job, without the app):
///  * just before the checkout opens, the order is kept on the phone (one slot per kind);
///  * on a checkout error, a full-screen loader asks the server several times (it asks Razorpay)
///    before saying "failed";
///  * when the app starts again, or before a NEW payment of the same kind, a still-pending order
///    is checked first, so a user who already paid is never asked to pay again.
class PendingPayment {
  static const _maxAge = Duration(days: 3);

  /// Seconds to wait before each server check after a checkout error (4 checks, ~12 s in total).
  static const _checkDelays = [0, 3, 4, 5];

  static String _key(PaymentKind k) => switch (k) {
        PaymentKind.consultation => 'pending_consultation_payment',
        PaymentKind.product => 'pending_product_payment',
        PaymentKind.booking => 'pending_booking_payment',
      };

  // ---------------------------------------------------------------- store

  /// Consultation: [payload] is [ApiService.consultationPayload] for the order about to be paid.
  static Future<void> save(Map<String, dynamic> payload) => _write(PaymentKind.consultation, payload);

  /// [items]: product id → quantity in this order, taken out of the cart if the payment is found
  /// later. Empty once the cart has already been cleared.
  static Future<void> saveProduct({
    required String orderNumber,
    required String razorpayOrderId,
    required Map<String, int> items,
  }) =>
      _write(PaymentKind.product, {'order_number': orderNumber, 'razorpay_order_id': razorpayOrderId, 'items': items});

  static Future<void> saveBooking({required String bookingNo, required String razorpayOrderId}) =>
      _write(PaymentKind.booking, {'booking_no': bookingNo, 'razorpay_order_id': razorpayOrderId});

  static Future<void> _write(PaymentKind kind, Map<String, dynamic> data) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(kind), jsonEncode({...data, 'saved_at': DateTime.now().millisecondsSinceEpoch}));
    } catch (e) {
      debugPrint('PendingPayment.save: $e');
    }
  }

  static Future<Map<String, dynamic>?> load([PaymentKind kind = PaymentKind.consultation]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_key(kind));
      if (raw == null) return null;
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } catch (_) {
      return null;
    }
  }

  /// Removes the pending order [orderId] (of any kind), or every pending order when null.
  static Future<void> clear([String? orderId]) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      for (final kind in PaymentKind.values) {
        if (orderId != null) {
          final p = await load(kind);
          if (p == null || p['razorpay_order_id'] != orderId) continue;
        }
        await prefs.remove(_key(kind));
      }
    } catch (_) {}
  }

  // ---------------------------------------------------------------- server checks

  static Future<PaymentCheck> _check(PaymentKind kind, Map<String, dynamic> p) async {
    switch (kind) {
      case PaymentKind.consultation:
        final r = await ApiService.reconcilePayment(Map<String, dynamic>.from(p)..remove('saved_at'));
        return PaymentCheck(r.paid, r.status, invoice: r.invoice);
      case PaymentKind.product:
        final r = await ApiService.reconcileProductOrder(
          orderNumber: p['order_number']?.toString(),
          razorpayOrderId: p['razorpay_order_id']?.toString(),
        );
        return PaymentCheck(r.paid, r.status, ref: p['order_number']?.toString());
      case PaymentKind.booking:
        final r = await BookingApi.reconcile((p['razorpay_order_id'] ?? '').toString());
        if (!r.ok) {
          return PaymentCheck(false, r.statusCode == 404 || r.statusCode == 422 ? 'not_found' : 'unknown');
        }
        final paid = r.data!['paid'] == true;
        return PaymentCheck(paid, (r.data!['status'] ?? (paid ? 'paid' : 'unknown')).toString(),
            ref: p['booking_no']?.toString());
    }
  }

  /// After a checkout error: shows a full-screen loader and asks the server up to 4 times whether
  /// order [orderId] was paid (a UPI payment can take some seconds to be confirmed).
  static Future<PaymentCheck> confirmWithLoader(BuildContext context, String orderId,
      {PaymentKind kind = PaymentKind.consultation}) async {
    final p = await load(kind);
    if (p == null || p['razorpay_order_id'] != orderId || !context.mounted) {
      return const PaymentCheck(false, 'not_found');
    }
    return withLoader(context, () async {
      var last = const PaymentCheck(false, 'unknown');
      for (final wait in _checkDelays) {
        if (wait > 0) await Future<void>.delayed(Duration(seconds: wait));
        last = await _check(kind, p);
        if (last.paid) {
          await clear(orderId);
          return last;
        }
        if (last.status == 'forbidden' || last.status == 'not_found') break;
      }
      return last;
    });
  }

  /// Before creating a NEW order of [kind]: if the previous one was paid after all, finish it and
  /// return true (the caller must not start another payment). Prevents paying twice.
  static Future<bool> settleBeforeNewPayment(BuildContext context, {PaymentKind kind = PaymentKind.consultation}) async {
    final p = await load(kind);
    if (p == null || !context.mounted) return false;
    final orderId = (p['razorpay_order_id'] ?? '').toString();
    final r = await withLoader(context, () => _check(kind, p));
    if (r.paid) {
      await clear(orderId);
      await _takeFromCart(kind, p);
      if (context.mounted) await _showRecovered(context, kind, r.ref);
      return true;
    }
    if (r.status == 'not_paid' || r.status == 'not_found') await clear(orderId);
    return false;
  }

  /// A product order found paid later: its items must not stay in the cart (bought twice by mistake).
  static Future<void> _takeFromCart(PaymentKind kind, Map<String, dynamic> p) async {
    final items = p['items'];
    if (kind != PaymentKind.product || items is! Map) return;
    await CartService.instance.removePurchased({
      for (final e in items.entries) e.key.toString(): (e.value as num).toInt(),
    });
  }

  static bool _checking = false;

  /// On app start (Home): finishes any payment that went through while the app was closed.
  static Future<void> resumeOnLaunch(BuildContext context) async {
    if (_checking) return;
    _checking = true;
    try {
      for (final kind in PaymentKind.values) {
        final p = await load(kind);
        if (p == null) continue;
        final orderId = (p['razorpay_order_id'] ?? '').toString();
        final savedAt = DateTime.fromMillisecondsSinceEpoch((p['saved_at'] as num?)?.toInt() ?? 0);
        final age = DateTime.now().difference(savedAt);

        final r = await _check(kind, p);
        if (r.paid) {
          await clear(orderId);
          await _takeFromCart(kind, p);
          if (context.mounted) await _showRecovered(context, kind, r.ref);
          continue;
        }
        // Not paid: the user closed the checkout. Keep it a little while in case UPI is still settling.
        if ((r.status == 'not_paid' && age > const Duration(minutes: 30)) || r.status == 'not_found' || age > _maxAge) {
          await clear(orderId);
        }
      }
    } catch (e) {
      debugPrint('PendingPayment.resumeOnLaunch: $e');
    } finally {
      _checking = false;
    }
  }

  // ---------------------------------------------------------------- UI

  static String _t(BuildContext context, Map<String, String> m) => m[context.locale.languageCode] ?? m['en']!;

  /// Runs [task] behind a non-dismissible "checking your payment" screen (also used while verifying).
  static Future<T> withLoader<T>(BuildContext context, Future<T> Function() task) async {
    final nav = Navigator.of(context, rootNavigator: true);
    var shown = false;
    if (context.mounted) {
      shown = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        useRootNavigator: true,
        builder: (_) => PopScope(canPop: false, child: _CheckingPayment(text: _t(context, _checkingText))),
      );
    }
    try {
      return await task();
    } finally {
      if (shown && nav.mounted && nav.canPop()) nav.pop();
    }
  }

  static const _checkingText = {
    'kn': 'ನಿಮ್ಮ ಪಾವತಿಯನ್ನು ಪರಿಶೀಲಿಸಲಾಗುತ್ತಿದೆ…\nದಯವಿಟ್ಟು ಆ್ಯಪ್ ಮುಚ್ಚಬೇಡಿ ಅಥವಾ ಮತ್ತೆ ಪಾವತಿಸಬೇಡಿ.',
    'en': 'Checking your payment…\nPlease do not close the app or pay again.',
    'hi': 'आपका भुगतान जाँचा जा रहा है…\nकृपया ऐप बंद न करें और दोबारा भुगतान न करें।',
  };

  /// Razorpay reported success but the server could not confirm it (or a free answer was not saved).
  static Future<void> showNotConfirmed(BuildContext context, {required bool free}) {
    const paidText = {
      'kn': 'ಪಾವತಿಯನ್ನು ಇನ್ನೂ ದೃಢೀಕರಿಸಲಾಗಿಲ್ಲ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪಾವತಿಸಬೇಡಿ. ಇಂಟರ್ನೆಟ್ ಪರಿಶೀಲಿಸಿ ಆ್ಯಪ್ ಮತ್ತೆ ತೆರೆಯಿರಿ; ದೃಢವಾದ ನಂತರ ಫಲಿತಾಂಶ ಇತಿಹಾಸದಲ್ಲಿ ಕಾಣಿಸುತ್ತದೆ.',
      'en': 'Your payment is not confirmed yet. Please do not pay again. Check your internet and open the app again; your answer appears in History once it is confirmed.',
      'hi': 'भुगतान की पुष्टि अभी नहीं हुई है। कृपया दोबारा भुगतान न करें। इंटरनेट जाँचें और ऐप फिर खोलें; पुष्टि होने पर फलादेश इतिहास में दिखेगा।',
    };
    const freeText = {
      'kn': 'ಫಲಿತಾಂಶವನ್ನು ಉಳಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ. ದಯವಿಟ್ಟು ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
      'en': 'The answer could not be saved. Please try again.',
      'hi': 'फलादेश सहेजा नहीं जा सका। कृपया फिर कोशिश करें।',
    };
    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.info_outline_rounded, color: AppColors.accent, size: 44),
        content: Text(_t(context, free ? freeText : paidText), textAlign: TextAlign.center),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('OK'))],
      ),
    );
  }

  static Future<void> _showRecovered(BuildContext context, PaymentKind kind, String? ref) {
    const title = {
      'kn': 'ನಿಮ್ಮ ಪಾವತಿ ಯಶಸ್ವಿಯಾಗಿದೆ',
      'en': 'Your payment was successful',
      'hi': 'आपका भुगतान सफल रहा',
    };
    final body = switch (kind) {
      PaymentKind.consultation => const {
          'kn': 'ಹಿಂದಿನ ಪಾವತಿಯ ನಂತರ ಫಲಿತಾಂಶ ತೋರಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ. ನಿಮ್ಮ ಫಲಿತಾಂಶ ಮತ್ತು ರಸೀದಿಯನ್ನು ಉಳಿಸಲಾಗಿದೆ — ಮತ್ತೆ ಪಾವತಿಸುವ ಅಗತ್ಯವಿಲ್ಲ.',
          'en': 'The app could not show your result after your last payment. Your answer and invoice are saved — no need to pay again.',
          'hi': 'पिछले भुगतान के बाद फलादेश नहीं दिख पाया था। आपका फलादेश और रसीद सहेज दी गई है — दोबारा भुगतान की ज़रूरत नहीं।',
        },
      PaymentKind.product => const {
          'kn': 'ನಿಮ್ಮ ಆರ್ಡರ್ ದೃಢೀಕರಿಸಲಾಗಿದೆ. ಮತ್ತೆ ಪಾವತಿಸುವ ಅಗತ್ಯವಿಲ್ಲ.',
          'en': 'Your order is confirmed. No need to pay again.',
          'hi': 'आपका ऑर्डर कन्फ़र्म हो गया है। दोबारा भुगतान की ज़रूरत नहीं।',
        },
      PaymentKind.booking => const {
          'kn': 'ನಿಮ್ಮ ಬುಕಿಂಗ್ ದೃಢೀಕರಿಸಲಾಗಿದೆ. ಮತ್ತೆ ಪಾವತಿಸುವ ಅಗತ್ಯವಿಲ್ಲ.',
          'en': 'Your booking is confirmed. No need to pay again.',
          'hi': 'आपकी बुकिंग कन्फ़र्म हो गई है। दोबारा भुगतान की ज़रूरत नहीं।',
        },
    };
    final view = switch (kind) {
      PaymentKind.consultation => const {'kn': 'ಫಲಿತಾಂಶ ನೋಡಿ', 'en': 'View result', 'hi': 'फलादेश देखें'},
      PaymentKind.product => const {'kn': 'ಆರ್ಡರ್ ನೋಡಿ', 'en': 'View order', 'hi': 'ऑर्डर देखें'},
      PaymentKind.booking => const {'kn': 'ಬುಕಿಂಗ್ ತೆರೆಯಿರಿ', 'en': 'Open booking', 'hi': 'बुकिंग खोलें'},
    };
    const later = {'kn': 'ನಂತರ', 'en': 'Later', 'hi': 'बाद में'};

    Widget target() => switch (kind) {
          PaymentKind.consultation => const ConsultationHistoryScreen(),
          PaymentKind.product => const MyOrdersScreen(),
          PaymentKind.booking => ref != null && ref.isNotEmpty
              ? BookingChatScreen(bookingNo: ref)
              : const ConsultationHistoryScreen(),
        };

    return showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: const Icon(Icons.check_circle_rounded, color: Colors.green, size: 44),
        title: Text(_t(context, title), textAlign: TextAlign.center),
        content: Text(
          ref != null && ref.isNotEmpty ? '${_t(context, body)}\n\n$ref' : _t(context, body),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(_t(context, later))),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              Navigator.push(context, MaterialPageRoute(builder: (_) => target()));
            },
            child: Text(_t(context, view)),
          ),
        ],
      ),
    );
  }
}

class _CheckingPayment extends StatelessWidget {
  final String text;
  const _CheckingPayment({required this.text});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(width: 42, height: 42, child: CircularProgressIndicator(strokeWidth: 3.5)),
          const SizedBox(height: 18),
          Text(text, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
        ]),
      ),
    );
  }
}
