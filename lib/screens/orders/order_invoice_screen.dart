import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/order_model.dart';
import '../../utils/app_colors.dart';
import '../../widgets/google_translate_button.dart';

class OrderInvoiceScreen extends StatelessWidget {
  final ProductOrderRecord order;

  const OrderInvoiceScreen({
    super.key,
    required this.order,
  });

  String _formatDate(DateTime? dt) {
    if (dt == null) return '';
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    final day = dt.day.toString().padLeft(2, '0');
    final month = months[dt.month - 1];
    final year = dt.year;
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final minute = dt.minute.toString().padLeft(2, '0');
    final ampm = dt.hour >= 12 ? 'PM' : 'AM';
    return '$day $month $year, $hour:$minute $ampm';
  }

  String _generateInvoicePlainText() {
    final buffer = StringBuffer();
    buffer.writeln('====================================================');
    buffer.writeln('          SHRIGIRI JYOTISHYA - TAX INVOICE          ');
    buffer.writeln('       Divine Guidance & Sacred Pooja Essentials    ');
    buffer.writeln('====================================================');
    buffer.writeln('Invoice / Order No: ${order.orderNumber}');
    buffer.writeln('Date & Time       : ${_formatDate(order.createdAt)}');
    buffer.writeln('Payment Status    : ${order.paymentStatus.toUpperCase()} (Online Razorpay)');
    buffer.writeln('Payment ID        : ${order.razorpayPaymentId ?? 'N/A'}');
    buffer.writeln('Order Status      : ${order.normalizedStatus.toUpperCase()}');
    buffer.writeln('----------------------------------------------------');
    buffer.writeln('CUSTOMER & SHIPPING DETAILS:');
    buffer.writeln('Devotee Name : ${order.customerName}');
    buffer.writeln('Phone        : ${order.customerPhone}');
    if (order.customerEmail != null && order.customerEmail!.isNotEmpty) {
      buffer.writeln('Email        : ${order.customerEmail}');
    }
    buffer.writeln('Address      : ${order.shippingAddress}');
    buffer.writeln('Location     : ${order.city}, ${order.state} - ${order.pincode}');
    buffer.writeln('----------------------------------------------------');
    buffer.writeln('PURCHASED ITEMS:');
    for (int i = 0; i < order.items.length; i++) {
      final it = order.items[i];
      buffer.writeln('${i + 1}. ${it.productName}');
      buffer.writeln('   Qty: ${it.quantity} x ₹${it.unitPrice.toStringAsFixed(2)} = ₹${it.totalPrice.toStringAsFixed(2)}');
    }
    buffer.writeln('----------------------------------------------------');
    buffer.writeln('Subtotal      : ₹${order.subtotal.toStringAsFixed(2)}');
    buffer.writeln('Delivery Fee  : ${order.deliveryFee > 0 ? "₹${order.deliveryFee.toStringAsFixed(2)}" : "FREE"}');
    buffer.writeln('----------------------------------------------------');
    buffer.writeln('TOTAL PAID    : ₹${order.totalAmount.toStringAsFixed(2)}');
    buffer.writeln('====================================================');
    buffer.writeln('Thank you for seeking divine grace with Shrigiri Jyotishya.');
    buffer.writeln('For support, WhatsApp: +91 9739304496');
    buffer.writeln('Website: https://shrigirijyotishya.com/');
    buffer.writeln('====================================================');
    return buffer.toString();
  }

  Future<void> _shareOnWhatsApp(BuildContext context) async {
    final text = Uri.encodeComponent(_generateInvoicePlainText());
    final uri = Uri.parse('https://wa.me/?text=$text');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        await Clipboard.setData(ClipboardData(text: _generateInvoicePlainText()));
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              backgroundColor: AppColors.primaryDark,
              content: Text('Invoice copied to clipboard.'),
            ),
          );
        }
      }
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: _generateInvoicePlainText()));
    }
  }

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    final labels = {
      'title': {
        'kn': 'ತೆರಿಗೆ ಇನ್‌ವಾಯ್ಸ್ ರಸೀದಿ',
        'en': 'Tax Invoice Receipt',
        'hi': 'टैक्स इनवॉइस रसीद',
      },
      'close_btn': {
        'kn': 'ಮುಚ್ಚಿ',
        'en': 'Close',
        'hi': 'बंद करें',
      },
      'share_btn': {
        'kn': 'ಇನ್‌ವಾಯ್ಸ್ ಹಂಚಿಕೊಳ್ಳಿ',
        'en': 'Share Invoice via WhatsApp',
        'hi': 'इनवॉइस साझा करें',
      },
      'paid_badge': {
        'kn': 'ಪಾವತಿಸಲಾಗಿದೆ (PAID)',
        'en': 'PAID (Verified)',
        'hi': 'भुगतान सफल (PAID)',
      },
      'invoice_no': {
        'kn': 'ಆರ್ಡರ್ ಸಂಖ್ಯೆ',
        'en': 'Order Number',
        'hi': 'ऑर्डर संख्या',
      },
      'date': {
        'kn': 'ದಿನಾಂಕ & ಸಮಯ',
        'en': 'Date & Time',
        'hi': 'दिनांक और समय',
      },
      'devotee': {
        'kn': 'ಭಕ್ತರ ಹೆಸರು',
        'en': 'Devotee Name',
        'hi': 'भक्त का नाम',
      },
      'phone': {
        'kn': 'ದೂರವಾಣಿ ಸಂಖ್ಯೆ',
        'en': 'Phone Number',
        'hi': 'फ़ोन नंबर',
      },
      'shipping_addr': {
        'kn': 'ರವಾನೆ ವಿಳಾಸ',
        'en': 'Shipping Address',
        'hi': 'डिलीवरी का पता',
      },
      'payment_id': {
        'kn': 'ಪಾವತಿ ಐಡಿ',
        'en': 'Razorpay Payment ID',
        'hi': 'भुगतान आईडी',
      },
      'items_label': {
        'kn': 'ಖರೀದಿಸಿದ ವಸ್ತುಗಳು',
        'en': 'Purchased Items',
        'hi': 'खरीदी गई वस्तुएं',
      },
      'subtotal': {
        'kn': 'ಉಪಮೊತ್ತ',
        'en': 'Subtotal',
        'hi': 'उप-योग',
      },
      'delivery': {
        'kn': 'ರವಾನೆ ಶುಲ್ಕ',
        'en': 'Delivery Fee',
        'hi': 'डिलीवरी शुल्क',
      },
      'total': {
        'kn': 'ಒಟ್ಟು ಪಾವತಿಸಿದ ಮೊತ್ತ',
        'en': 'Total Amount Paid',
        'hi': 'कुल भुगतान राशि',
      },
      'thank_you': {
        'kn': 'ಶ್ರೀಗಿರಿ ಜ್ಯೋತಿಷ್ಯ ಪವಿತ್ರ ಸೇವೆಯನ್ನು ಬಳಸಿದ್ದಕ್ಕಾಗಿ ಹೃತ್ಪೂರ್ವಕ ಧನ್ಯವಾದಗಳು.',
        'en': 'Thank you for your sacred purchase with Shrigiri Jyotishya.',
        'hi': 'श्रीगिरि ज्योतिष के साथ पवित्र खरीदारी के लिए धन्यवाद।',
      },
    };

    String tr(String key) => labels[key]?[lang] ?? labels[key]?['en'] ?? '';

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
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: AppColors.border),
                          ),
                          child: const Icon(
                            Icons.arrow_back,
                            color: AppColors.textPrimary,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tr('title'),
                          style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 19),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const GoogleTranslateButton(),
                    ],
                  ),
                ),

                // Main Invoice Scrollable Card
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                    child: Column(
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Temple Branding Header & PAID status
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Shrigiri Jyotishya',
                                            style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                                  fontSize: 20,
                                                  color: AppColors.primaryDark,
                                                ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Sacred Vedic Store',
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  fontSize: 12,
                                                ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            order.orderNumber,
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                  color: AppColors.textPrimary,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                                            size: 15,
                                            color: AppColors.primaryDark,
                                          ),
                                          const SizedBox(width: 4),
                                          Text(
                                            tr('paid_badge'),
                                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                                  color: AppColors.textPrimary,
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: 11,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Divider(color: AppColors.border, height: 1),
                                ),

                                // Key Information Rows
                                _buildInvoiceRow(context, tr('invoice_no'), order.orderNumber),
                                const SizedBox(height: 10),
                                _buildInvoiceRow(context, tr('date'), _formatDate(order.createdAt)),
                                const SizedBox(height: 10),
                                _buildInvoiceRow(context, tr('devotee'), order.customerName),
                                const SizedBox(height: 10),
                                _buildInvoiceRow(context, tr('phone'), order.customerPhone),
                                const SizedBox(height: 10),
                                _buildInvoiceRow(
                                  context,
                                  tr('shipping_addr'),
                                  '${order.shippingAddress}, ${order.city}, ${order.state} - ${order.pincode}',
                                ),
                                if (order.razorpayPaymentId != null) ...[
                                  const SizedBox(height: 10),
                                  _buildInvoiceRow(
                                    context,
                                    tr('payment_id'),
                                    order.razorpayPaymentId!,
                                  ),
                                ],

                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Divider(color: AppColors.border, height: 1),
                                ),

                                // Line Items Table
                                Text(
                                  tr('items_label'),
                                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                ),
                                const SizedBox(height: 8),

                                ...order.items.map((item) {
                                  return Padding(
                                    padding: const EdgeInsets.symmetric(vertical: 5),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Expanded(
                                          child: Text(
                                            '${item.productName} (x${item.quantity})',
                                            style: Theme.of(context).textTheme.bodyMedium,
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '₹${item.totalPrice.toStringAsFixed(2)}',
                                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),

                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Divider(color: AppColors.border, height: 1),
                                ),

                                // Subtotal & Delivery
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      tr('subtotal'),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                    Text(
                                      '₹${order.subtotal.toStringAsFixed(2)}',
                                      style: Theme.of(context).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      tr('delivery'),
                                      style: Theme.of(context).textTheme.bodySmall,
                                    ),
                                    Text(
                                      order.deliveryFee > 0
                                          ? '₹${order.deliveryFee.toStringAsFixed(2)}'
                                          : 'FREE',
                                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                            color: AppColors.primaryDark,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),

                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Divider(color: AppColors.border, height: 1.5),
                                ),

                                // Grand Total
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        tr('total'),
                                        style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 17),
                                      ),
                                    ),
                                    Text(
                                      '₹${order.totalAmount.toStringAsFixed(2)}',
                                      style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                            color: AppColors.primaryDark,
                                            fontSize: 20,
                                            fontWeight: FontWeight.bold,
                                          ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 20),
                                Center(
                                  child: Text(
                                    tr('thank_you'),
                                    textAlign: TextAlign.center,
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                          fontSize: 12,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Action Buttons: Share and Close
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: () => _shareOnWhatsApp(context),
                            icon: const Icon(Icons.share_rounded, size: 20),
                            label: Text(tr('share_btn')),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.check_circle_outline, size: 18),
                            label: Text(tr('close_btn')),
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
            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
        ),
      ],
    );
  }
}
