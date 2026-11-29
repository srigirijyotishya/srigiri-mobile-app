import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/service_booking_model.dart';
import '../../services/booking_api.dart';
import '../../widgets/refund_card.dart';
import '../../utils/app_colors.dart';
import 'file_viewers.dart';

/// One service booking. The devotee sees their booking; the assigned astrologer / an admin
/// also sees the customer's contact details and can update the status and leave a note.
class BookingDetailScreen extends StatefulWidget {
  final String bookingNo;

  /// Shown right after a successful payment.
  final bool justBooked;

  const BookingDetailScreen({super.key, required this.bookingNo, this.justBooked = false});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  ServiceBooking? _booking;
  String? _error;
  bool _loading = true;
  int? _openingFileId;

  static const Map<String, Map<String, String>> _t = {
    'title': {'en': 'Booking', 'kn': 'ಬುಕಿಂಗ್', 'hi': 'बुकिंग'},
    'booked': {'en': 'Booking confirmed! 🙏', 'kn': 'ಬುಕಿಂಗ್ ದೃಢೀಕರಿಸಲಾಗಿದೆ! 🙏', 'hi': 'बुकिंग की पुष्टि हुई! 🙏'},
    'bookedSub': {
      'en': 'The astrologer will review your details and get back to you.',
      'kn': 'ಜ್ಯೋತಿಷಿಗಳು ನಿಮ್ಮ ವಿವರಗಳನ್ನು ಪರಿಶೀಲಿಸಿ ನಿಮ್ಮನ್ನು ಸಂಪರ್ಕಿಸುತ್ತಾರೆ.',
      'hi': 'ज्योतिषी आपके विवरण देखकर आपसे संपर्क करेंगे।'
    },
    'paid': {'en': 'Amount', 'kn': 'ಮೊತ್ತ', 'hi': 'राशि'},
    'options': {'en': 'Selected options', 'kn': 'ಆಯ್ಕೆಗಳು', 'hi': 'चुने गए विकल्प'},
    'details': {'en': 'Details shared', 'kn': 'ಹಂಚಿಕೊಂಡ ವಿವರಗಳು', 'hi': 'साझा किए गए विवरण'},
    'message': {'en': 'Message from the astrologer', 'kn': 'ಜ್ಯೋತಿಷಿಗಳ ಸಂದೇಶ', 'hi': 'ज्योतिषी का संदेश'},
    'astrologer': {'en': 'Astrologer', 'kn': 'ಜ್ಯೋತಿಷಿ', 'hi': 'ज्योतिषी'},
    'removed': {'en': 'Removed', 'kn': 'ಅಳಿಸಲಾಗಿದೆ', 'hi': 'हटाया गया'},
    'view': {'en': 'View', 'kn': 'ನೋಡಿ', 'hi': 'देखें'},
    'customer': {'en': 'Devotee', 'kn': 'ಭಕ್ತರು', 'hi': 'भक्त'},
    'manage': {'en': 'Update booking', 'kn': 'ಬುಕಿಂಗ್ ನವೀಕರಿಸಿ', 'hi': 'बुकिंग अपडेट करें'},
    'noteLabel': {'en': 'Message to the devotee', 'kn': 'ಭಕ್ತರಿಗೆ ಸಂದೇಶ', 'hi': 'भक्त को संदेश'},
    'saveNote': {'en': 'Save message', 'kn': 'ಸಂದೇಶ ಉಳಿಸಿ', 'hi': 'संदेश सहेजें'},
    'to_in_progress': {'en': 'Start working', 'kn': 'ಕೆಲಸ ಆರಂಭಿಸಿ', 'hi': 'काम शुरू करें'},
    'to_completed': {'en': 'Mark completed', 'kn': 'ಪೂರ್ಣಗೊಂಡಿದೆ ಎಂದು ಗುರುತಿಸಿ', 'hi': 'पूर्ण चिह्नित करें'},
    'to_cancelled': {'en': 'Cancel booking', 'kn': 'ಬುಕಿಂಗ್ ರದ್ದುಮಾಡಿ', 'hi': 'बुकिंग रद्द करें'},
    'sure': {'en': 'Are you sure?', 'kn': 'ಖಚಿತವೇ?', 'hi': 'क्या आप निश्चित हैं?'},
    'cancelWarn': {
      'en': 'The devotee has paid. Arrange the refund from the Razorpay dashboard.',
      'kn': 'ಭಕ್ತರು ಪಾವತಿಸಿದ್ದಾರೆ. Razorpay ಡ್ಯಾಶ್‌ಬೋರ್ಡ್‌ನಿಂದ ಮರುಪಾವತಿ ಮಾಡಿ.',
      'hi': 'भक्त ने भुगतान किया है। Razorpay डैशबोर्ड से रिफंड करें।'
    },
    'yes': {'en': 'Yes', 'kn': 'ಹೌದು', 'hi': 'हाँ'},
    'no': {'en': 'No', 'kn': 'ಇಲ್ಲ', 'hi': 'नहीं'},
    'updated': {'en': 'Booking updated', 'kn': 'ಬುಕಿಂಗ್ ನವೀಕರಿಸಲಾಗಿದೆ', 'hi': 'बुकिंग अपडेट हुई'},
    'retry': {'en': 'Retry', 'kn': 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ', 'hi': 'पुनः प्रयास करें'},
  };

  String get _lang {
    final l = context.locale.languageCode;
    return ['en', 'kn', 'hi'].contains(l) ? l : 'en';
  }

  String tr(String key) => _t[key]?[_lang] ?? _t[key]?['en'] ?? key;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final res = await BookingApi.detail(widget.bookingNo);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _booking = res.data;
      _error = res.ok ? null : res.message;
    });
  }

  Future<void> _openFile(BookingFile f) async {
    setState(() => _openingFileId = f.id);
    final res = await BookingApi.fileUrl(widget.bookingNo, f.id);
    if (!mounted) return;
    setState(() => _openingFileId = null);
    final uri = res.data;
    if (uri == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.message ?? 'Could not open the file.')));
      return;
    }
    // Photos and PDFs open inside the app
    await openBookingFile(
      context,
      url: uri,
      downloadUrl: uri.replace(queryParameters: {...uri.queryParameters, 'download': '1'}),
      name: f.originalName,
      isImage: f.isImage,
    );
  }

  String _money(double v) => '₹${v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2)}';

  String _date(DateTime? d) {
    if (d == null) return '';
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final h = d.hour % 12 == 0 ? 12 : d.hour % 12;
    return '${d.day} ${m[d.month - 1]} ${d.year}, $h:${d.minute.toString().padLeft(2, '0')} ${d.hour < 12 ? 'AM' : 'PM'}';
  }

  String _answerValue(BookingAnswer a) {
    final v = a.value;
    if (v == null || v.isEmpty) return '-';
    if (a.type == 'date') {
      final d = DateTime.tryParse(v);
      if (d != null) return '${d.day.toString().padLeft(2, '0')}-${d.month.toString().padLeft(2, '0')}-${d.year}';
    }
    if (a.type == 'time') {
      final p = v.split(':');
      final h = int.tryParse(p[0]) ?? 0;
      return '${h % 12 == 0 ? 12 : h % 12}:${p.length > 1 ? p[1] : '00'} ${h < 12 ? 'AM' : 'PM'}';
    }
    return v;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('title')),
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(statusBarColor: AppColors.surface),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _booking == null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text(_error ?? '', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium),
                      const SizedBox(height: 12),
                      ElevatedButton(onPressed: _load, child: Text(tr('retry'))),
                    ]),
                  ),
                )
              : Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 760),
                    child: RefreshIndicator(color: AppColors.primary, onRefresh: _load, child: _content(_booking!)),
                  ),
                ),
    );
  }

  Widget _content(ServiceBooking b) {
    final text = Theme.of(context).textTheme;
    final nonFileAnswers = b.answers.where((a) => !a.isFile).toList();

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        if (widget.justBooked && b.status != 'pending_payment')
          Card(
            color: AppColors.successBg,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('booked'), style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.statusDelivered)),
                const SizedBox(height: 4),
                Text(tr('bookedSub'), style: text.bodySmall?.copyWith(color: AppColors.textPrimary)),
              ]),
            ),
          ),

        // Header
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(child: Text(b.serviceTitle, style: text.displayMedium?.copyWith(fontSize: 18))),
                BookingStatusChip(status: b.status, lang: _lang),
              ]),
              const SizedBox(height: 6),
              Text('${b.bookingNo} · ${_date(b.createdAt)}', style: text.bodySmall?.copyWith(color: AppColors.textMuted)),
              const Divider(height: 20, color: AppColors.border),
              ...b.items.map((i) => _row(i.text, _money(i.price))),
              _row(tr('paid'), _money(b.amount), bold: true),
              if (b.astrologerNames.isNotEmpty) ...[
                const SizedBox(height: 6),
                _row(tr('astrologer'), b.astrologerNames.join(', ')),
              ],
            ]),
          ),
        ),

        // Refunds (devotee and handler both see them)
        if (b.refunds.isNotEmpty) ...[
          const SizedBox(height: 8),
          RefundCard(refunds: b.refunds),
        ],

        // Message from astrologer (devotee view)
        if (!b.canManage && b.astrologerNote != null) ...[
          const SizedBox(height: 8),
          Card(
            color: AppColors.infoBg,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('message'), style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Text(b.astrologerNote!, style: text.bodyMedium),
              ]),
            ),
          ),
        ],

        // Customer (handler view)
        if (b.canManage && b.customerName != null) ...[
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person_outline, color: AppColors.primary),
              title: Text('${tr('customer')}: ${b.customerName}', style: text.bodyLarge?.copyWith(fontWeight: FontWeight.w600)),
              subtitle: Text([b.customerPhone, b.customerEmail].whereType<String>().where((s) => s.isNotEmpty).join(' · ')),
              trailing: (b.customerPhone ?? '').isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Call',
                      icon: const Icon(Icons.call, color: AppColors.primary),
                      onPressed: () => launchUrl(Uri(scheme: 'tel', path: b.customerPhone)),
                    ),
            ),
          ),
        ],

        // Answers + files
        if (b.answers.isNotEmpty) ...[
          const SizedBox(height: 8),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('details'), style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ...nonFileAnswers.map((a) => _row(a.label, _answerValue(a))),
                ...b.files.map((f) => Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Row(children: [
                        Icon(f.isImage ? Icons.image_outlined : Icons.picture_as_pdf_outlined, color: AppColors.textSecondary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text('${f.fieldLabel}\n${f.originalName}',
                              style: text.bodySmall?.copyWith(color: AppColors.textPrimary)),
                        ),
                        f.deleted
                            ? Text(tr('removed'), style: text.bodySmall?.copyWith(color: AppColors.textMuted))
                            : _openingFileId == f.id
                            ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                            : TextButton(onPressed: () => _openFile(f), child: Text(tr('view'))),
                      ]),
                    )),
              ]),
            ),
          ),
        ],

      ],
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    final style = Theme.of(context).textTheme.bodyMedium?.copyWith(
          color: AppColors.textPrimary,
          fontWeight: bold ? FontWeight.bold : FontWeight.normal,
        );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(flex: 5, child: Text(label, style: style?.copyWith(color: AppColors.textSecondary))),
        const SizedBox(width: 12),
        Expanded(flex: 6, child: Text(value, style: style, textAlign: TextAlign.right)),
      ]),
    );
  }
}

/// Coloured status pill used in booking lists and details.
class BookingStatusChip extends StatelessWidget {
  final String status;
  final String lang;

  const BookingStatusChip({super.key, required this.status, required this.lang});

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = switch (status) {
      'confirmed' => (AppColors.statusAccepted, AppColors.statusAcceptedBg),
      'in_progress' => (AppColors.statusInTransit, AppColors.statusInTransitBg),
      'completed' => (AppColors.statusDelivered, AppColors.statusDeliveredBg),
      'cancelled' => (AppColors.statusCancelled, AppColors.statusCancelledBg),
      _ => (AppColors.textMuted, AppColors.background),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: fg)),
      child: Text(
        BookingStatusText.label(status, lang),
        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: fg, fontWeight: FontWeight.bold),
      ),
    );
  }
}
