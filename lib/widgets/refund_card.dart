import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/refund_model.dart';
import '../utils/app_colors.dart';

/// Refunds of an order / booking: amount, status, dates and the bank reference (ARN) the customer
/// can give to their bank. Shown only when there is at least one refund.
class RefundCard extends StatelessWidget {
  final List<RefundInfo> refunds;
  const RefundCard({super.key, required this.refunds});

  static const Map<String, Map<String, String>> _t = {
    'title': {'en': 'Refund', 'kn': 'ಮರುಪಾವತಿ', 'hi': 'रिफ़ंड'},
    'pending': {'en': 'In progress', 'kn': 'ಪ್ರಗತಿಯಲ್ಲಿದೆ', 'hi': 'प्रगति में'},
    'processed': {'en': 'Refunded', 'kn': 'ಮರುಪಾವತಿಯಾಗಿದೆ', 'hi': 'रिफ़ंड हो गया'},
    'failed': {'en': 'Failed', 'kn': 'ವಿಫಲವಾಗಿದೆ', 'hi': 'विफल'},
    'pendingInfo': {
      'en': 'Usually reaches your original payment method in 5–7 working days.',
      'kn': 'ಸಾಮಾನ್ಯವಾಗಿ 5–7 ಕೆಲಸದ ದಿನಗಳಲ್ಲಿ ನೀವು ಪಾವತಿಸಿದ ಖಾತೆಗೆ ಬರುತ್ತದೆ.',
      'hi': 'आमतौर पर 5–7 कार्य दिवसों में आपके भुगतान वाले खाते में आ जाता है।',
    },
    'failedInfo': {
      'en': 'The refund could not be completed. Our team will contact you.',
      'kn': 'ಮರುಪಾವತಿ ಪೂರ್ಣಗೊಳ್ಳಲಿಲ್ಲ. ನಮ್ಮ ತಂಡ ನಿಮ್ಮನ್ನು ಸಂಪರ್ಕಿಸುತ್ತದೆ.',
      'hi': 'रिफ़ंड पूरा नहीं हो सका। हमारी टीम आपसे संपर्क करेगी।',
    },
    'started': {'en': 'Started', 'kn': 'ಆರಂಭ', 'hi': 'शुरू'},
    'done': {'en': 'Completed', 'kn': 'ಪೂರ್ಣ', 'hi': 'पूर्ण'},
    'arn': {'en': 'Bank reference (ARN)', 'kn': 'ಬ್ಯಾಂಕ್ ಉಲ್ಲೇಖ (ARN)', 'hi': 'बैंक संदर्भ (ARN)'},
    'copied': {'en': 'Copied', 'kn': 'ನಕಲಿಸಲಾಗಿದೆ', 'hi': 'कॉपी किया गया'},
    'arnHelp': {
      'en': 'If the money is not visible, share this reference with your bank.',
      'kn': 'ಹಣ ಕಾಣದಿದ್ದರೆ, ಈ ಉಲ್ಲೇಖವನ್ನು ನಿಮ್ಮ ಬ್ಯಾಂಕ್‌ಗೆ ನೀಡಿ.',
      'hi': 'अगर पैसा न दिखे तो यह संदर्भ अपने बैंक को दें।',
    },
  };

  @override
  Widget build(BuildContext context) {
    if (refunds.isEmpty) return const SizedBox.shrink();
    final lang = ['en', 'kn', 'hi'].contains(context.locale.languageCode) ? context.locale.languageCode : 'en';
    String tr(String k) => _t[k]?[lang] ?? _t[k]?['en'] ?? k;
    final text = Theme.of(context).textTheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFB39DDB)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Icon(Icons.currency_exchange_rounded, color: Color(0xFF6A1B9A), size: 20),
          const SizedBox(width: 8),
          Text(tr('title'), style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
        ]),
        for (final r in refunds) ...[
          const SizedBox(height: 10),
          _row(context, r, tr, lang),
        ],
      ]),
    );
  }

  Widget _row(BuildContext context, RefundInfo r, String Function(String) tr, String lang) {
    final text = Theme.of(context).textTheme;
    final (fg, bg) = switch (r.status) {
      'processed' => (AppColors.statusDelivered, AppColors.statusDeliveredBg),
      'failed' => (AppColors.statusCancelled, AppColors.statusCancelledBg),
      _ => (const Color(0xFF6A1B9A), const Color(0xFFF3E5F5)),
    };
    String date(DateTime? d) {
      if (d == null) return '—';
      final l = d.toLocal();
      return '${l.day.toString().padLeft(2, '0')}-${l.month.toString().padLeft(2, '0')}-${l.year}';
    }
    final amount = r.amount % 1 == 0 ? r.amount.toStringAsFixed(0) : r.amount.toStringAsFixed(2);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: bg.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('₹$amount', style: text.titleMedium?.copyWith(fontWeight: FontWeight.bold))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: fg.withValues(alpha: 0.4))),
            child: Text(tr(r.status), style: text.bodySmall?.copyWith(color: fg, fontWeight: FontWeight.bold)),
          ),
        ]),
        const SizedBox(height: 6),
        Text('${tr('started')}: ${date(r.createdAt)}${r.processedAt != null ? '   ·   ${tr('done')}: ${date(r.processedAt)}' : ''}',
            style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
        if (r.status == 'pending')
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(tr('pendingInfo'), style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ),
        if (r.status == 'failed')
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(tr('failedInfo'), style: text.bodySmall?.copyWith(color: AppColors.statusCancelled)),
          ),
        if (r.arn != null) ...[
          const SizedBox(height: 6),
          InkWell(
            onTap: () {
              Clipboard.setData(ClipboardData(text: r.arn!));
              ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('copied'))));
            },
            child: Row(children: [
              Flexible(
                child: Text('${tr('arn')}: ${r.arn}', style: text.bodySmall?.copyWith(fontWeight: FontWeight.w600)),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.copy_rounded, size: 14, color: AppColors.textSecondary),
            ]),
          ),
          Text(tr('arnHelp'), style: text.bodySmall?.copyWith(fontSize: 11, color: AppColors.textMuted)),
        ],
      ]),
    );
  }
}
