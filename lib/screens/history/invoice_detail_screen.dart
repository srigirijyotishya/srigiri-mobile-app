import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/invoice_model.dart';
import '../../utils/app_colors.dart';
import '../../widgets/google_translate_button.dart';
import '../../widgets/app_button_content.dart';

class InvoiceDetailScreen extends StatelessWidget {
  final InvoiceModel invoice;

  const InvoiceDetailScreen({
    super.key,
    required this.invoice,
  });

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    final labels = {
      'title': {
        'kn': 'ಪಾವತಿ ರಸೀದಿ / ಇನ್‌ವಾಯ್ಸ್',
        'en': 'Payment Invoice',
        'hi': 'भुगतान रसीद / इनवॉइस',
      },
      'paid_badge': {
        'kn': 'ಪಾವತಿಸಲಾಗಿದೆ (PAID)',
        'en': 'PAID',
        'hi': 'भुगतान सफल (PAID)',
      },
      'invoice_no': {
        'kn': 'ಇನ್‌ವಾಯ್ಸ್ ಸಂಖ್ಯೆ',
        'en': 'Invoice Number',
        'hi': 'इनवॉइस संख्या',
      },
      'date': {
        'kn': 'ದಿನಾಂಕ',
        'en': 'Date & Time',
        'hi': 'दिनांक और समय',
      },
      'devotee': {
        'kn': 'ಭಕ್ತರ ಹೆಸರು',
        'en': 'Devotee Name',
        'hi': 'भक्त का नाम',
      },
      'service': {
        'kn': 'ಸೇವೆ',
        'en': 'Service',
        'hi': 'सेवा',
      },
      'payment_id': {
        'kn': 'ಪಾವತಿ ಐಡಿ (Payment ID)',
        'en': 'Razorpay Payment ID',
        'hi': 'भुगतान आईडी (Payment ID)',
      },
      'order_id': {
        'kn': 'ಆರ್ಡರ್ ಐಡಿ (Order ID)',
        'en': 'Order ID',
        'hi': 'ऑर्डर आईडी (Order ID)',
      },
      'total': {
        'kn': 'ಒಟ್ಟು ಪಾವತಿಸಿದ ಮೊತ್ತ',
        'en': 'Total Amount Paid',
        'hi': 'कुल भुगतान राशि',
      },
      'thank_you': {
        'kn': 'ಶ್ರೀಗಿರಿ ಜ್ಯೋತಿಷ್ಯ ಸೇವೆಯನ್ನು ಬಳಸಿದ್ದಕ್ಕಾಗಿ ಧನ್ಯವಾದಗಳು.',
        'en': 'Thank you for seeking divine guidance with Shrigiri Jyotishya.',
        'hi': 'श्रीगिरि ज्योतिष सेवा का उपयोग करने के लिए धन्यवाद।',
      },
      'done': {
        'kn': 'ಹಿಂತಿರುಗಿ',
        'en': 'Close Invoice',
        'hi': 'वापस जाएँ',
      },
    };

    String trLabel(String key) =>
        labels[key]?[lang] ?? labels[key]?['en'] ?? '';

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/images/navagrahBG.png',
              fit: BoxFit.cover,
            ),
          ),
          SafeArea(
            child: Column(
              children: [
                // Top Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: AppColors.surface,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_back_ios_new,
                            size: 18,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          trLabel('title'),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.displayMedium,
                        ),
                      ),
                      const GoogleTranslateButton(),
                    ],
                  ),
                ),

                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20.0),
                    child: Column(
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Header with Temple Title & PAID status
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Shrigiri Jyotishya',
                                            style: Theme.of(context).textTheme.displayMedium,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            invoice.invoiceNumber,
                                            style: Theme.of(context).textTheme.bodySmall,
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.successBg,
                                        borderRadius: BorderRadius.circular(8),
                                        border: Border.all(color: AppColors.gold),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          const Icon(
                                            Icons.verified,
                                            size: 16,
                                            color: AppColors.primaryDark,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            trLabel('paid_badge'),
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  color: AppColors.textPrimary,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16.0),
                                  child: Divider(color: AppColors.border, thickness: 1),
                                ),

                                _buildInvoiceRow(context, trLabel('invoice_no'), invoice.invoiceNumber),
                                const SizedBox(height: 12),
                                _buildInvoiceRow(context, trLabel('date'), invoice.issuedAt),
                                const SizedBox(height: 12),
                                _buildInvoiceRow(context, trLabel('devotee'), invoice.userName),
                                const SizedBox(height: 12),
                                _buildInvoiceRow(context, trLabel('service'), invoice.serviceTitle),
                                const SizedBox(height: 12),
                                _buildInvoiceRow(context, trLabel('payment_id'), invoice.razorpayPaymentId),
                                const SizedBox(height: 12),
                                _buildInvoiceRow(context, trLabel('order_id'), invoice.razorpayOrderId),

                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 16.0),
                                  child: Divider(color: AppColors.border, thickness: 1.5),
                                ),

                                // Total Paid Row
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        trLabel('total'),
                                        style: Theme.of(context).textTheme.displayMedium,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '₹ ${invoice.amount.toStringAsFixed(2)}',
                                      style: Theme.of(context).textTheme.displayLarge?.copyWith(
                                            color: AppColors.primaryDark,
                                          ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 24),
                                Center(
                                  child: Text(
                                    trLabel('thank_you'),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodySmall,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: () => Navigator.pop(context),
                            child: AppButtonContent(
                              icon: const Icon(Icons.check_circle_outline, size: 18),
                              label: Text(trLabel('done'), textAlign: TextAlign.center),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceRow(BuildContext context, String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}
