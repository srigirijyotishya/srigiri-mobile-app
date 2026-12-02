import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/api_service.dart';
import 'app_colors.dart';

/// Mobile number for Razorpay checkout.
///
/// Google sign-in gives no phone number, so Razorpay used to open its own "Contact details"
/// page (which looked like an unexpected login). We ask once inside the app, save the number on the
/// user's account (users.phone) and pre-fill it (read-only) in every checkout, so app updates,
/// reinstalls and new phones do not ask again.
class PaymentContact {
  /// Number saved by older app versions: one per device, not per account.
  static const _kLegacy = 'payment_contact_phone';

  /// Device copy for one account, used when the server cannot be reached.
  static String _kPhone(String uid) => 'payment_contact_phone_$uid';

  /// The account's number from the server, or asks the user. Returns null if the user cancels and
  /// '' for admin / astrologer, who pay nothing.
  static Future<String?> ensurePhone(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final user = FirebaseAuth.instance.currentUser;
    final key = _kPhone(user?.uid ?? 'guest');

    final server = await ApiService.myPhone();
    if (server.free) return '';
    final fromServer = _digits(server.phone ?? '');
    if (_valid(fromServer)) {
      await prefs.setString(key, fromServer);
      await prefs.remove(_kLegacy);
      return fromServer;
    }

    // Not on the server yet (or no connection): a number already known on this phone
    for (final known in [prefs.getString(key), user?.phoneNumber, prefs.getString(_kLegacy)]) {
      final phone = _digits(known ?? '');
      if (!_valid(phone)) continue;
      await prefs.setString(key, phone);
      if (server.ok && await ApiService.saveMyPhone(phone)) await prefs.remove(_kLegacy);
      return phone;
    }

    if (!context.mounted) return null;
    final entered = await showDialog<String>(context: context, builder: (_) => const _PhoneDialog());
    if (entered == null) return null;
    await prefs.setString(key, entered);
    await ApiService.saveMyPhone(entered); // if this fails, the next payment saves it from the device copy
    return entered;
  }

  /// Profile: change the saved number (it is read-only in the checkout).
  static Future<void> editPhone(BuildContext context) async {
    final server = await ApiService.myPhone();
    if (!context.mounted) return;
    void snack(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
    if (!server.ok) {
      snack('Could not reach the server. Please check your internet and try again.');
      return;
    }
    final entered = await showDialog<String>(
      context: context,
      builder: (_) => _PhoneDialog(initial: _digits(server.phone ?? ''), button: 'Save'),
    );
    if (entered == null) return;
    final saved = await ApiService.saveMyPhone(entered);
    if (saved) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kPhone(FirebaseAuth.instance.currentUser?.uid ?? 'guest'), entered);
      await prefs.remove(_kLegacy);
    }
    if (context.mounted) snack(saved ? 'Mobile number saved.' : 'Could not save the number. Please try again.');
  }

  /// Razorpay `prefill` + `readonly` options for the checkout.
  static Map<String, dynamic> checkoutOptions(String phone) {
    final email = FirebaseAuth.instance.currentUser?.email ?? '';
    return {
      'prefill': {'contact': '+91$phone', if (email.isNotEmpty) 'email': email},
      'readonly': {'contact': true, 'email': email.isNotEmpty},
    };
  }

  static String _digits(String s) {
    var d = s.replaceAll(RegExp(r'\D'), '');
    if (d.length == 12 && d.startsWith('91')) d = d.substring(2);
    return d;
  }

  static bool _valid(String s) => RegExp(r'^[6-9]\d{9}$').hasMatch(s);
}

class _PhoneDialog extends StatefulWidget {
  final String initial;
  final String button;
  const _PhoneDialog({this.initial = '', this.button = 'Continue'});

  @override
  State<_PhoneDialog> createState() => _PhoneDialogState();
}

class _PhoneDialogState extends State<_PhoneDialog> {
  late final _ctrl = TextEditingController(text: widget.initial);
  String? _error;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final d = PaymentContact._digits(_ctrl.text);
    if (!PaymentContact._valid(d)) {
      setState(() => _error = 'Enter a valid 10-digit mobile number');
      return;
    }
    Navigator.pop(context, d);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      title: Text('Mobile number', style: text.displayMedium?.copyWith(fontSize: 18)),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(
          'Needed for the payment receipt and UPI. It is saved to your account, so you are asked only once, and shared with Razorpay for payments.',
          style: text.bodySmall?.copyWith(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _ctrl,
          autofocus: true,
          keyboardType: TextInputType.phone,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(10)],
          decoration: InputDecoration(prefixText: '+91  ', hintText: '10-digit mobile number', errorText: _error),
          onSubmitted: (_) => _submit(),
        ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
        ElevatedButton(onPressed: _submit, child: Text(widget.button)),
      ],
    );
  }
}
