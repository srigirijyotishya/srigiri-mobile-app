import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_colors.dart';

/// Mobile number for Razorpay checkout.
///
/// Google sign-in gives no phone number, so Razorpay used to open its own "Contact details"
/// page (which looked like an unexpected login). We ask once inside the app, remember the
/// number on the device and pre-fill it (read-only) in every checkout.
class PaymentContact {
  static const _kPhone = 'payment_contact_phone';

  /// The saved / account number, or asks the user. Returns null if the user cancels.
  static Future<String?> ensurePhone(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kPhone);
    if (saved != null && _valid(saved)) return saved;

    final fromAccount = _digits(FirebaseAuth.instance.currentUser?.phoneNumber ?? '');
    if (_valid(fromAccount)) return fromAccount;

    if (!context.mounted) return null;
    final entered = await showDialog<String>(context: context, builder: (_) => const _PhoneDialog());
    if (entered == null) return null;
    await prefs.setString(_kPhone, entered);
    return entered;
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
  const _PhoneDialog();

  @override
  State<_PhoneDialog> createState() => _PhoneDialogState();
}

class _PhoneDialogState extends State<_PhoneDialog> {
  final _ctrl = TextEditingController();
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
          'Needed once for the payment receipt and UPI. It is shared only with Razorpay for this payment.',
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
        ElevatedButton(onPressed: _submit, child: const Text('Continue')),
      ],
    );
  }
}
