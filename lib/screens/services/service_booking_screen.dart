import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'package:razorpay_flutter/razorpay_flutter.dart';

import '../../models/service_booking_model.dart';
import '../../models/website_content_models.dart';
import '../../services/api_service.dart';
import '../../services/booking_api.dart';
import '../../services/pending_payment.dart';
import '../../utils/payment_contact.dart';
import '../../utils/app_colors.dart';
import '../../utils/privacy_consent.dart';
import '../bookings/booking_chat_screen.dart';

/// Step 2 of booking a service: shows the selected options and total, and collects the
/// details the admin configured for this service (birth details, home map photo, ...).
///
/// Payment (step 3) is not connected yet: the server-side booking + Razorpay order is built in the next phase.
class ServiceBookingScreen extends StatefulWidget {
  final WebsiteServiceCard service;
  final Set<String> selectedPointIds;
  final String lang;

  const ServiceBookingScreen({
    super.key,
    required this.service,
    required this.selectedPointIds,
    required this.lang,
  });

  @override
  State<ServiceBookingScreen> createState() => _ServiceBookingScreenState();
}

class _ServiceBookingScreenState extends State<ServiceBookingScreen> {
  static const int _maxFileBytes = 5 * 1024 * 1024;

  final _formKey = GlobalKey<FormState>();
  final Map<String, TextEditingController> _text = {};
  final Map<String, String?> _choice = {}; // select fields
  final Map<String, String?> _isoValue = {}; // date (YYYY-MM-DD) / time (HH:mm)
  final Map<String, PlatformFile?> _files = {};
  bool _prefilling = true;

  static const Map<String, Map<String, String>> _t = {
    'title': {'en': 'Your details', 'kn': 'ನಿಮ್ಮ ವಿವರಗಳು', 'hi': 'आपका विवरण'},
    'summary': {'en': 'Booking summary', 'kn': 'ಬುಕಿಂಗ್ ಸಾರಾಂಶ', 'hi': 'बुकिंग सारांश'},
    'fee': {'en': 'Consultation fee', 'kn': 'ಸಮಾಲೋಚನಾ ಶುಲ್ಕ', 'hi': 'परामर्श शुल्क'},
    'total': {'en': 'Total', 'kn': 'ಒಟ್ಟು', 'hi': 'कुल'},
    'details': {
      'en': 'The astrologer needs these details',
      'kn': 'ಜ್ಯೋತಿಷಿಗೆ ಈ ವಿವರಗಳು ಬೇಕು',
      'hi': 'ज्योतिषी को ये विवरण चाहिए'
    },
    'noDetails': {
      'en': 'No extra details are needed for this service.',
      'kn': 'ಈ ಸೇವೆಗೆ ಹೆಚ್ಚುವರಿ ವಿವರಗಳು ಬೇಕಿಲ್ಲ.',
      'hi': 'इस सेवा के लिए अतिरिक्त विवरण आवश्यक नहीं है।'
    },
    'required': {'en': 'This field is required', 'kn': 'ಈ ಕ್ಷೇತ್ರ ಕಡ್ಡಾಯ', 'hi': 'यह फ़ील्ड आवश्यक है'},
    'number': {'en': 'Enter a valid number', 'kn': 'ಸರಿಯಾದ ಸಂಖ್ಯೆ ನಮೂದಿಸಿ', 'hi': 'सही संख्या दर्ज करें'},
    'choose': {'en': 'Select', 'kn': 'ಆಯ್ಕೆಮಾಡಿ', 'hi': 'चुनें'},
    'photo': {'en': 'Choose photo', 'kn': 'ಫೋಟೋ ಆಯ್ಕೆಮಾಡಿ', 'hi': 'फ़ोटो चुनें'},
    'file': {'en': 'Choose file', 'kn': 'ಫೈಲ್ ಆಯ್ಕೆಮಾಡಿ', 'hi': 'फ़ाइल चुनें'},
    'tooBig': {'en': 'File must be 5 MB or smaller', 'kn': 'ಫೈಲ್ 5 MB ಗಿಂತ ಕಡಿಮೆ ಇರಬೇಕು', 'hi': 'फ़ाइल 5 MB या उससे छोटी होनी चाहिए'},
    'pay': {'en': 'Pay & book', 'kn': 'ಪಾವತಿಸಿ ಬುಕ್ ಮಾಡಿ', 'hi': 'भुगतान करें और बुक करें'},
    'confirm': {'en': 'Confirm booking', 'kn': 'ಬುಕಿಂಗ್ ದೃಢೀಕರಿಸಿ', 'hi': 'बुकिंग की पुष्टि करें'},
    'shareNote': {
      'en': 'Your details and files are shared only with the astrologer handling this booking. Files are deleted 30 days after the consultation.',
      'kn': 'ನಿಮ್ಮ ವಿವರಗಳು ಮತ್ತು ಫೈಲ್‌ಗಳನ್ನು ಈ ಬುಕಿಂಗ್ ನೋಡಿಕೊಳ್ಳುವ ಜ್ಯೋತಿಷಿಯೊಂದಿಗೆ ಮಾತ್ರ ಹಂಚಲಾಗುತ್ತದೆ. ಸಮಾಲೋಚನೆಯ 30 ದಿನಗಳ ನಂತರ ಫೈಲ್‌ಗಳನ್ನು ಅಳಿಸಲಾಗುತ್ತದೆ.',
      'hi': 'आपका विवरण और फ़ाइलें केवल इस बुकिंग को संभालने वाले ज्योतिषी के साथ साझा की जाती हैं। परामर्श के 30 दिन बाद फ़ाइलें हटा दी जाती हैं।'
    },
    'policy': {'en': 'Privacy policy', 'kn': 'ಗೌಪ್ಯತಾ ನೀತಿ', 'hi': 'गोपनीयता नीति'},
    'fix': {
      'en': 'Please fill the highlighted fields.',
      'kn': 'ಗುರುತಿಸಿದ ಕ್ಷೇತ್ರಗಳನ್ನು ಭರ್ತಿ ಮಾಡಿ.',
      'hi': 'कृपया चिह्नित फ़ील्ड भरें।'
    },
    'failed': {
      'en': 'Could not start the booking. Please try again.',
      'kn': 'ಬುಕಿಂಗ್ ಪ್ರಾರಂಭಿಸಲು ಸಾಧ್ಯವಾಗಲಿಲ್ಲ. ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ.',
      'hi': 'बुकिंग शुरू नहीं हो सकी। कृपया पुनः प्रयास करें।'
    },
    'payFailed': {'en': 'Payment not completed.', 'kn': 'ಪಾವತಿ ಪೂರ್ಣಗೊಂಡಿಲ್ಲ.', 'hi': 'भुगतान पूरा नहीं हुआ।'},
    'verifyFailed': {
      'en': 'We could not confirm your payment yet. If money was deducted, contact us with booking number',
      'kn': 'ನಿಮ್ಮ ಪಾವತಿಯನ್ನು ಇನ್ನೂ ದೃಢೀಕರಿಸಲಾಗಲಿಲ್ಲ. ಹಣ ಕಡಿತವಾಗಿದ್ದರೆ ಬುಕಿಂಗ್ ಸಂಖ್ಯೆಯೊಂದಿಗೆ ನಮ್ಮನ್ನು ಸಂಪರ್ಕಿಸಿ',
      'hi': 'आपका भुगतान अभी पुष्टि नहीं हो सका। पैसे कटे हों तो बुकिंग नंबर के साथ संपर्क करें'
    },
  };

  String tr(String key) => _t[key]?[widget.lang] ?? _t[key]?['en'] ?? key;

  List<ServiceFormField> get _fields => widget.service.formFields;

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay()
      ..on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess)
      ..on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError)
      ..on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    for (final f in _fields) {
      if (_usesTextController(f.type)) {
        _text[f.id] = TextEditingController();
      }
    }
    _prefillFromProfile();
  }

  @override
  void dispose() {
    _razorpay.clear();
    for (final c in _text.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _usesTextController(ServiceFormFieldType t) =>
      t == ServiceFormFieldType.text ||
      t == ServiceFormFieldType.textarea ||
      t == ServiceFormFieldType.number ||
      t == ServiceFormFieldType.place ||
      t == ServiceFormFieldType.date ||
      t == ServiceFormFieldType.time;

  // ---------------------------------------------------------------- prefill

  Future<void> _prefillFromProfile() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final needsProfile = _fields.any((f) => f.profileKey != null);
    Map<String, dynamic>? profile;
    if (uid != null && needsProfile) {
      profile = await ApiService.getUserDetails(uid);
    }
    if (!mounted) return;

    final fbUser = FirebaseAuth.instance.currentUser;
    for (final f in _fields) {
      final key = f.profileKey;
      if (key == null) continue;
      var value = (profile?[key] ?? '').toString().trim();
      if (value.isEmpty && key == 'name') value = fbUser?.displayName ?? '';
      if (value.isEmpty && key == 'phone') value = fbUser?.phoneNumber ?? '';
      if (value.isEmpty || value == 'null') continue;

      switch (f.type) {
        case ServiceFormFieldType.date:
          final d = DateTime.tryParse(value);
          if (d != null) _setDate(f, d);
          break;
        case ServiceFormFieldType.time:
          final m = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value);
          if (m != null) _setTime(f, TimeOfDay(hour: int.parse(m.group(1)!), minute: int.parse(m.group(2)!)));
          break;
        case ServiceFormFieldType.select:
          final match = f.options.where((o) => o.toLowerCase() == value.toLowerCase()).firstOrNull;
          if (match != null) _choice[f.id] = match;
          break;
        case ServiceFormFieldType.image:
        case ServiceFormFieldType.file:
          break;
        default:
          _text[f.id]?.text = value;
      }
    }
    setState(() => _prefilling = false);
  }

  // ---------------------------------------------------------------- formatting

  static const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

  String _two(int n) => n.toString().padLeft(2, '0');

  void _setDate(ServiceFormField f, DateTime d) {
    _isoValue[f.id] = '${d.year}-${_two(d.month)}-${_two(d.day)}';
    _text[f.id]?.text = '${_two(d.day)} ${_months[d.month - 1]} ${d.year}';
  }

  void _setTime(ServiceFormField f, TimeOfDay t) {
    _isoValue[f.id] = '${_two(t.hour)}:${_two(t.minute)}';
    final h12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    _text[f.id]?.text = '$h12:${_two(t.minute)} ${t.period == DayPeriod.am ? 'AM' : 'PM'}';
  }

  String _money(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  // ---------------------------------------------------------------- pickers

  Future<void> _pickDate(ServiceFormField f) async {
    final now = DateTime.now();
    final current = DateTime.tryParse(_isoValue[f.id] ?? '');
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? DateTime(now.year - 25, now.month, now.day),
      firstDate: DateTime(1900),
      lastDate: DateTime(now.year + 5, 12, 31),
    );
    if (picked != null) setState(() => _setDate(f, picked));
  }

  Future<void> _pickTime(ServiceFormField f) async {
    final m = RegExp(r'^(\d{2}):(\d{2})$').firstMatch(_isoValue[f.id] ?? '');
    final picked = await showTimePicker(
      context: context,
      initialTime: m != null ? TimeOfDay(hour: int.parse(m.group(1)!), minute: int.parse(m.group(2)!)) : const TimeOfDay(hour: 6, minute: 0),
    );
    if (picked != null) setState(() => _setTime(f, picked));
  }

  Future<void> _pickFile(ServiceFormField f, FormFieldState<PlatformFile> state) async {
    try {
      final picked = await FilePicker.pickFiles(
        type: f.type == ServiceFormFieldType.image ? FileType.image : FileType.custom,
        allowedExtensions: f.type == ServiceFormFieldType.image ? null : const ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
      );
      if (picked.isEmpty) return;
      final file = picked.first;
      final size = file.lengthSync() ?? await file.length() ?? 0;
      if (!mounted) return;
      if (size > _maxFileBytes) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('tooBig'))));
        return;
      }
      setState(() => _files[f.id] = file);
      state.didChange(file);
    } catch (e) {
      debugPrint('File pick failed: $e');
    }
  }

  // ---------------------------------------------------------------- submit

  /// Text answers keyed by field id (files are sent separately).
  Map<String, String?> _collectAnswers() {
    final answers = <String, String?>{};
    for (final f in _fields) {
      switch (f.type) {
        case ServiceFormFieldType.date:
        case ServiceFormFieldType.time:
          answers[f.id] = _isoValue[f.id];
          break;
        case ServiceFormFieldType.select:
          answers[f.id] = _choice[f.id];
          break;
        case ServiceFormFieldType.image:
        case ServiceFormFieldType.file:
          break;
        default:
          answers[f.id] = _text[f.id]?.text.trim();
      }
    }
    return answers;
  }

  // ---------------------------------------------------------------- booking + payment

  late final Razorpay _razorpay;
  bool _submitting = false;
  BookingCreateResult? _pending; // booking created, waiting for payment

  void _snack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _continue() async {
    if (_submitting) return;
    final ok = _formKey.currentState?.validate() ?? true;
    if (!ok) {
      _snack(tr('fix'));
      return;
    }

    // A previous booking that was paid after all (app closed during UPI): open it, don't charge again
    if (_pending == null && await PendingPayment.settleBeforeNewPayment(context, kind: PaymentKind.booking)) return;
    if (!mounted) return;

    setState(() => _submitting = true);

    var pending = _pending;
    if (pending == null) {
      final files = <String, PlatformFile>{};
      _files.forEach((id, f) {
        if (f != null) files[id] = f;
      });
      final res = await BookingApi.create(
        cardId: widget.service.id,
        pointIds: widget.selectedPointIds,
        answers: _collectAnswers(),
        files: files,
      );
      if (!mounted) return;
      if (!res.ok) {
        setState(() => _submitting = false);
        _snack(res.message ?? tr('failed'));
        return;
      }
      pending = res.data!;
      _pending = pending;
    }

    if (!pending.paymentRequired) {
      setState(() => _submitting = false);
      _openBooking(pending.booking.bookingNo); // free service: already confirmed
      return;
    }

    // Mobile number for Razorpay (asked once in the app instead of on Razorpay's own page)
    final phone = await PaymentContact.ensurePhone(context);
    if (!mounted) return;
    if (phone == null) {
      setState(() => _submitting = false);
      return;
    }
    final options = <String, dynamic>{
      'key': pending.keyId,
      'amount': pending.amountPaise,
      'name': 'Shrigiri Jyotishya',
      'description': widget.service.title,
      'timeout': 600,
      ...PaymentContact.checkoutOptions(phone),
      'notes': {'booking_no': pending.booking.bookingNo},
      'theme': {'color': '#FFA500'},
    };
    final orderId = pending.razorpayOrderId ?? '';
    if (!pending.isFallbackOrder && orderId.startsWith('order_')) {
      options['order_id'] = orderId;
      // Kept on the phone until the server confirms it (see PendingPayment)
      await PendingPayment.saveBooking(bookingNo: pending.booking.bookingNo, razorpayOrderId: orderId);
      if (!mounted) return;
    }

    try {
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Razorpay open failed: $e');
      setState(() => _submitting = false);
      _snack(tr('failed'));
    }
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse r) async {
    final pending = _pending;
    if (pending == null) return;
    final orderId = r.orderId ?? pending.razorpayOrderId ?? '';

    // Full-screen loader while the server confirms; if verify fails, ask the server twice more
    // whether Razorpay has the money before showing an error.
    Future<bool> confirm() async {
      final res = await BookingApi.verifyPayment(orderId: orderId, paymentId: r.paymentId ?? '', signature: r.signature ?? '');
      if (res.ok) return true;
      for (var i = 0; i < 2; i++) {
        await Future<void>.delayed(const Duration(seconds: 2));
        final rc = await BookingApi.reconcile(orderId);
        if (rc.ok && rc.data!['paid'] == true) return true;
      }
      return false;
    }

    final ok = mounted ? await PendingPayment.withLoader(context, confirm) : await confirm();
    if (ok) await PendingPayment.clear(orderId);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      _openBooking(pending.booking.bookingNo);
    } else {
      // Not confirmed yet: the webhook / cron confirm it if Razorpay has the money.
      // Show the booking number so support can match it.
      _snack('${tr('verifyFailed')} (${pending.booking.bookingNo})');
    }
  }

  Future<void> _onPaymentError(PaymentFailureResponse r) async {
    // Razorpay can report an error ("Something went wrong") although the UPI payment went through:
    // ask the server (which asks Razorpay) before telling the user it failed.
    final pending = _pending;
    final orderId = pending?.razorpayOrderId ?? '';
    if (pending != null && orderId.startsWith('order_') && mounted) {
      final check = await PendingPayment.confirmWithLoader(context, orderId, kind: PaymentKind.booking);
      if (!mounted) return;
      if (check.paid) {
        setState(() => _submitting = false);
        _openBooking(pending.booking.bookingNo);
        return;
      }
    }

    // The devotee may change answers before retrying: next tap creates a fresh booking.
    // (The unpaid one stays "awaiting payment" and is hidden after a day.)
    _pending = null;
    if (!mounted) return;
    setState(() => _submitting = false);
    _snack('${tr('payFailed')} ${r.message ?? ''}'.trim());
  }

  void _onExternalWallet(ExternalWalletResponse r) {}

  void _openBooking(String bookingNo) {
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => BookingChatScreen(bookingNo: bookingNo)),
      (route) => route.isFirst,
    );
  }

  // ---------------------------------------------------------------- UI

  @override
  Widget build(BuildContext context) {
    final service = widget.service;
    final total = service.totalFor(widget.selectedPointIds);
    final selected = service.pricedPoints.where((p) => widget.selectedPointIds.contains(p.id)).toList();
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(service.title, overflow: TextOverflow.ellipsis),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            // Summary
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tr('summary'), style: textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 10),
                    if (service.hasPricedPoints)
                      ...selected.map((p) => _summaryRow(p.text, '₹${_money(p.price)}'))
                    else
                      _summaryRow(tr('fee'), '₹${_money(service.consultationFee)}'),
                    const Divider(height: 20, color: AppColors.border),
                    _summaryRow(tr('total'), '₹${_money(total)}', bold: true),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Details form
            Text(_fields.isEmpty ? tr('noDetails') : tr('details'),
                style: _fields.isEmpty
                    ? textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)
                    : textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (_prefilling && _fields.any((f) => f.profileKey != null))
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: LinearProgressIndicator(color: AppColors.primary, backgroundColor: AppColors.border),
              ),
            ..._fields.map((f) => Padding(padding: const EdgeInsets.only(bottom: 14), child: _buildField(f))),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            // Play Store disclosure: what is shared, with whom
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Padding(
                padding: EdgeInsets.only(top: 2),
                child: Icon(Icons.lock_outline, size: 16, color: AppColors.textMuted),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(tr('shareNote'), style: textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
              ),
              if (PrivacyConsent.policyUri != null)
                TextButton(
                  style: TextButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 6), minimumSize: Size.zero),
                  onPressed: PrivacyConsent.openPolicy,
                  child: Text(tr('policy'), style: textTheme.bodySmall?.copyWith(color: AppColors.primaryDark)),
                ),
            ]),
            const SizedBox(height: 6),
            ElevatedButton(
              onPressed: _submitting ? null : _continue,
              child: _submitting
                  ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.surface))
                  : Text(total > 0 ? '${tr('pay')} · ₹${_money(total)}' : tr('confirm')),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _summaryRow(String label, String value, {bool bold = false}) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: bold ? FontWeight.bold : FontWeight.w500,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(label, style: style)),
          const SizedBox(width: 12),
          Text(value, style: style),
        ],
      ),
    );
  }

  InputDecoration _decoration(ServiceFormField f, {Widget? suffixIcon, String? suffixText}) {
    return InputDecoration(
      labelText: '${f.labelFor(widget.lang)}${f.required ? ' *' : ''}',
      helperText: f.help.isEmpty ? null : f.help,
      helperMaxLines: 3,
      suffixIcon: suffixIcon,
      suffixText: suffixText,
      filled: true,
      fillColor: AppColors.surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  String? _requiredCheck(ServiceFormField f, String? value) =>
      f.required && (value == null || value.trim().isEmpty) ? tr('required') : null;

  Widget _buildField(ServiceFormField f) {
    switch (f.type) {
      case ServiceFormFieldType.text:
      case ServiceFormFieldType.place:
        return TextFormField(
          controller: _text[f.id],
          decoration: _decoration(
            f,
            suffixIcon: f.type == ServiceFormFieldType.place ? const Icon(Icons.place_outlined) : null,
          ),
          textCapitalization: TextCapitalization.words,
          maxLength: 200,
          buildCounter: (_, {required currentLength, required isFocused, maxLength}) => null,
          validator: (v) => _requiredCheck(f, v),
        );

      case ServiceFormFieldType.textarea:
        return TextFormField(
          controller: _text[f.id],
          decoration: _decoration(f),
          minLines: 3,
          maxLines: 6,
          maxLength: 2000,
          validator: (v) => _requiredCheck(f, v),
        );

      case ServiceFormFieldType.number:
        return TextFormField(
          controller: _text[f.id],
          decoration: _decoration(f, suffixText: f.unit.isEmpty ? null : f.unit),
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (v) {
            final req = _requiredCheck(f, v);
            if (req != null) return req;
            if (v != null && v.trim().isNotEmpty && double.tryParse(v.trim()) == null) return tr('number');
            return null;
          },
        );

      case ServiceFormFieldType.date:
        return TextFormField(
          controller: _text[f.id],
          readOnly: true,
          onTap: () => _pickDate(f),
          decoration: _decoration(f, suffixIcon: const Icon(Icons.calendar_today_outlined)),
          validator: (v) => _requiredCheck(f, v),
        );

      case ServiceFormFieldType.time:
        return TextFormField(
          controller: _text[f.id],
          readOnly: true,
          onTap: () => _pickTime(f),
          decoration: _decoration(f, suffixIcon: const Icon(Icons.access_time)),
          validator: (v) => _requiredCheck(f, v),
        );

      case ServiceFormFieldType.select:
        return DropdownButtonFormField<String>(
          initialValue: _choice[f.id],
          isExpanded: true,
          decoration: _decoration(f),
          hint: Text(tr('choose')),
          items: f.options.map((o) => DropdownMenuItem(value: o, child: Text(o))).toList(),
          onChanged: (v) => setState(() => _choice[f.id] = v),
          validator: (v) => _requiredCheck(f, v),
        );

      case ServiceFormFieldType.image:
      case ServiceFormFieldType.file:
        return FormField<PlatformFile>(
          initialValue: _files[f.id],
          validator: (v) => f.required && v == null ? tr('required') : null,
          builder: (state) {
            final file = _files[f.id];
            return InputDecorator(
              decoration: _decoration(f).copyWith(errorText: state.errorText),
              child: Row(
                children: [
                  Icon(
                    f.type == ServiceFormFieldType.image ? Icons.image_outlined : Icons.attach_file,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      file?.name ?? '-',
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  if (file != null)
                    IconButton(
                      tooltip: 'Remove',
                      icon: const Icon(Icons.close),
                      onPressed: () {
                        setState(() => _files[f.id] = null);
                        state.didChange(null);
                      },
                    ),
                  TextButton(
                    onPressed: () => _pickFile(f, state),
                    child: Text(f.type == ServiceFormFieldType.image ? tr('photo') : tr('file')),
                  ),
                ],
              ),
            );
          },
        );
    }
  }
}
