import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../models/order_model.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/google_translate_button.dart';
import '../../widgets/refund_card.dart';
import 'order_invoice_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  final int orderId;
  final ProductOrderRecord? initialOrder;

  const OrderDetailScreen({
    super.key,
    required this.orderId,
    this.initialOrder,
  });

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  ProductOrderRecord? _order;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _order = widget.initialOrder;
    // Always refresh: status, tracking number and refunds may have changed since the list loaded
    _fetchOrder();
  }

  Future<void> _fetchOrder() async {
    setState(() => _isLoading = true);
    final fresh = await ApiService.getOrderById(widget.orderId);
    if (mounted) {
      setState(() {
        if (fresh != null) {
          _order = fresh;
        }
        _isLoading = false;
      });
    }
  }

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

  Future<void> _openSupportWhatsApp(ProductOrderRecord order, String lang) async {
    const phone = '919739304496';
    final itemsList = order.items
        .map((it) => '• ${it.productName} (Qty: ${it.quantity})')
        .join('\n');

    final emailText = (order.customerEmail != null && order.customerEmail!.trim().isNotEmpty)
        ? '• Email: ${order.customerEmail}\n'
        : '';

    final message = '''
🌺 *SHRIGIRI JYOTISHYA - ORDER SUPPORT* 🌺

Namaste, I need assistance regarding my sacred order:

📋 *Order Details:*
• Order No: ${order.orderNumber}
• Order Date: ${_formatDate(order.createdAt)}
• Order Status: ${order.getStatusTitle(lang)}
• Total Amount: ₹${order.totalAmount.toStringAsFixed(2)}
• Payment ID: ${order.razorpayPaymentId ?? 'N/A'}

👤 *Devotee Information:*
• Name: ${order.customerName}
• Phone: ${order.customerPhone}
$emailText• Address: ${order.shippingAddress}, ${order.city}, ${order.state} - ${order.pincode}

📦 *Purchased Items:*
$itemsList

Please assist me with this order. Thank you! 🙏
''';

    final uri = Uri.parse('https://wa.me/$phone?text=${Uri.encodeComponent(message.trim())}');
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    final labels = {
      'title': {
        'kn': 'ಆದೇಶದ ವಿವರಗಳು',
        'en': 'Order Details',
        'hi': 'ऑर्डर विवरण',
      },
      'status_tracker': {
        'kn': 'ಆದೇಶ ಸ್ಥಿತಿ ಪ್ರಗತಿ',
        'en': 'Order Progress Tracker',
        'hi': 'ऑर्डर प्रगति ट्रैकर',
      },
      'step_accepted': {
        'kn': 'ಸ್ವೀಕರಿಸಲಾಗಿದೆ',
        'en': 'Accepted',
        'hi': 'स्वीकृत',
      },
      'step_transit': {
        'kn': 'ರವಾನೆಯಲ್ಲಿದೆ',
        'en': 'In Transit',
        'hi': 'पारगमन में',
      },
      'step_delivered': {
        'kn': 'ವಿತರಿಸಲಾಗಿದೆ',
        'en': 'Delivered',
        'hi': 'वितरित',
      },
      'cancelled_banner': {
        'kn': 'ಈ ಆದೇಶವನ್ನು ರದ್ದುಗೊಳಿಸಲಾಗಿದೆ.',
        'en': 'This order has been cancelled.',
        'hi': 'यह ऑर्डर रद्द कर दिया गया है।',
      },
      'items_header': {
        'kn': 'ಖರೀದಿಸಿದ ವಸ್ತುಗಳು',
        'en': 'Items in this Order',
        'hi': 'ऑर्डर की गई सामग्री',
      },
      'delivery_header': {
        'kn': 'ರವಾನೆ ವಿವರಗಳು',
        'en': 'Delivery Details',
        'hi': 'डिलीवरी विवरण',
      },
      'payment_header': {
        'kn': 'ಪಾವತಿ ವಿವರಗಳು',
        'en': 'Payment Information',
        'hi': 'भुगतान विवरण',
      },
      'subtotal': {
        'kn': 'ಉಪಮೊತ್ತ',
        'en': 'Subtotal',
        'hi': 'उप-योग',
      },
      'delivery_fee': {
        'kn': 'ರವಾನೆ ಶುಲ್ಕ',
        'en': 'Delivery Fee',
        'hi': 'डिलीवरी शुल्क',
      },
      'total_paid': {
        'kn': 'ಒಟ್ಟು ಪಾವತಿಸಿದ ಮೊತ್ತ',
        'en': 'Total Amount Paid',
        'hi': 'कुल भुगतान राशि',
      },
      'payment_id': {
        'kn': 'ಪಾವತಿ ಐಡಿ',
        'en': 'Razorpay Payment ID',
        'hi': 'भुगतान आईडी',
      },
      'payment_status': {
        'kn': 'ಪಾವತಿ ಸ್ಥಿತಿ',
        'en': 'Payment Status',
        'hi': 'भुगतान स्थिति',
      },
      'paid': {
        'kn': 'ಪಾವತಿಸಲಾಗಿದೆ (PAID)',
        'en': 'PAID (Verified)',
        'hi': 'भुगतान सफल (PAID)',
      },
      'view_invoice': {
        'kn': 'ಇನ್‌ವಾಯ್ಸ್ ರಸೀದಿ ವೀಕ್ಷಿಸಿ',
        'en': 'View Invoice Receipt',
        'hi': 'इनवॉइस रसीद देखें',
      },
      'contact_support': {
        'kn': 'ಸಹಾಯ ಬೇಕೇ? ವಾಟ್ಸಾಪ್ ಸಂಪರ್ಕಿಸಿ',
        'en': 'Need Help? Chat on WhatsApp',
        'hi': 'मदद चाहिए? व्हाट्सएप पर संपर्क करें',
      },
      'shipping_header': {
        'kn': 'ಸಾಗಣೆ ಮಾಹಿತಿ',
        'en': 'Shipping',
        'hi': 'शिपिंग',
      },
      'courier': {
        'kn': 'ಕೊರಿಯರ್',
        'en': 'Courier',
        'hi': 'कूरियर',
      },
      'tracking': {
        'kn': 'ಟ್ರ್ಯಾಕಿಂಗ್ ಸಂಖ್ಯೆ',
        'en': 'Tracking number',
        'hi': 'ट्रैकिंग नंबर',
      },
      'shop_note': {
        'kn': 'ಅಂಗಡಿಯಿಂದ ಸಂದೇಶ',
        'en': 'Message from the shop',
        'hi': 'दुकान से संदेश',
      },
      'tracking_copied': {
        'kn': 'ಟ್ರ್ಯಾಕಿಂಗ್ ಸಂಖ್ಯೆ ನಕಲಿಸಲಾಗಿದೆ',
        'en': 'Tracking number copied',
        'hi': 'ट्रैकिंग नंबर कॉपी किया गया',
      },
      'copied': {
        'kn': 'ಪಾವತಿ ಐಡಿ ನಕಲಿಸಲಾಗಿದೆ',
        'en': 'Payment ID copied to clipboard',
        'hi': 'भुगतान आईडी कॉपी की गई',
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
                // Top App Bar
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
                          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                fontSize: 20,
                              ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const GoogleTranslateButton(),
                    ],
                  ),
                ),

                // Main Content
                Expanded(
                  child: _isLoading && _order == null
                      ? const Center(
                          child: CircularProgressIndicator(color: AppColors.primary),
                        )
                      : _order == null
                          ? Center(
                              child: Text(
                                'Order record not found',
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            )
                          : RefreshIndicator(
                              color: AppColors.primary,
                              onRefresh: _fetchOrder,
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(16, 6, 16, 32),
                                child: Column(
                                  children: [
                                    // Order Status Card & Stepper
                                    _buildStatusTrackerCard(context, _order!, lang, tr),
                                    const SizedBox(height: 14),

                                    // Courier / tracking number / note from the shop (set in the admin panel)
                                    if (_order!.courierName != null || _order!.trackingNumber != null || _order!.adminNote != null) ...[
                                      _buildShippingCard(context, _order!, tr),
                                      const SizedBox(height: 14),
                                    ],

                                    // Refunds (Razorpay): amount, status, bank reference
                                    if (_order!.refunds.isNotEmpty) ...[
                                      RefundCard(refunds: _order!.refunds),
                                      const SizedBox(height: 14),
                                    ],

                                    // Items Ordered Card
                                    _buildItemsCard(context, _order!, tr),
                                    const SizedBox(height: 14),

                                    // Delivery Address Card
                                    _buildDeliveryAddressCard(context, _order!, tr),
                                    const SizedBox(height: 14),

                                    // Billing & Payment Card
                                    _buildPaymentCard(context, _order!, tr),
                                    const SizedBox(height: 22),

                                    // WhatsApp Support Button (Primary, includes user & order details)
                                    SizedBox(
                                      width: double.infinity,
                                      child: ElevatedButton.icon(
                                        onPressed: () => _openSupportWhatsApp(_order!, lang),
                                        icon: const Icon(Icons.chat_rounded, size: 20),
                                        label: Text(tr('contact_support')),
                                      ),
                                    ),
                                    const SizedBox(height: 10),

                                    // View Invoice Receipt Button (Secondary)
                                    SizedBox(
                                      width: double.infinity,
                                      child: OutlinedButton.icon(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => OrderInvoiceScreen(order: _order!),
                                            ),
                                          );
                                        },
                                        icon: const Icon(Icons.receipt_long_rounded, size: 18),
                                        label: Text(tr('view_invoice')),
                                      ),
                                    ),
                                  ],
                                ),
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

  Widget _buildShippingCard(BuildContext context, ProductOrderRecord order, String Function(String) tr) {
    final text = Theme.of(context).textTheme;
    Widget row(String label, String value, {bool copy = false}) => Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(width: 120, child: Text(label, style: text.bodySmall?.copyWith(color: AppColors.textSecondary))),
            Expanded(child: Text(value, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600))),
            if (copy)
              InkWell(
                onTap: () {
                  Clipboard.setData(ClipboardData(text: value));
                  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(tr('tracking_copied'))));
                },
                child: const Padding(
                  padding: EdgeInsets.only(left: 6),
                  child: Icon(Icons.copy_rounded, size: 16, color: AppColors.textSecondary),
                ),
              ),
          ]),
        );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Icon(Icons.local_shipping_outlined, color: AppColors.primaryDark, size: 20),
            const SizedBox(width: 8),
            Text(tr('shipping_header'), style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
          ]),
          if (order.courierName != null) row(tr('courier'), order.courierName!),
          if (order.trackingNumber != null) row(tr('tracking'), order.trackingNumber!, copy: true),
          if (order.adminNote != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.statusAcceptedBg, borderRadius: BorderRadius.circular(10)),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('shop_note'), style: text.bodySmall?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text(order.adminNote!, style: text.bodySmall),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _buildStatusTrackerCard(
    BuildContext context,
    ProductOrderRecord order,
    String lang,
    String Function(String) tr,
  ) {
    final statusTitle = order.getStatusTitle(lang);
    final statusColor = order.statusColor;
    final statusBgColor = order.statusBgColor;
    final statusIcon = order.statusIcon;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Order No and Badge
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.orderNumber,
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                              fontSize: 17,
                              color: AppColors.textPrimary,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatDate(order.createdAt),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: statusBgColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: statusColor, width: 1),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, size: 14, color: statusColor),
                      const SizedBox(width: 4),
                      Text(
                        statusTitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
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

            // Stepper or Alert Banner
            if (order.isCancelled)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: statusBgColor,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: statusColor.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    Icon(statusIcon, color: statusColor, size: 24),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        tr('cancelled_banner'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: statusColor,
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                    ),
                  ],
                ),
              )
            else
              _buildStepper(context, order, tr),
          ],
        ),
      ),
    );
  }

  Widget _buildStepper(
    BuildContext context,
    ProductOrderRecord order,
    String Function(String) tr,
  ) {
    final currentStep = order.currentStep; // 0: Accepted, 1: In Transit, 2: Delivered

    final steps = [
      {'title': tr('step_accepted'), 'icon': Icons.check_circle_outline},
      {'title': tr('step_transit'), 'icon': Icons.local_shipping_outlined},
      {'title': tr('step_delivered'), 'icon': Icons.task_alt_outlined},
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(steps.length, (idx) {
            final isCompleted = idx <= currentStep;
            final isCurrent = idx == currentStep;
            final step = steps[idx];

            return Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      if (idx > 0)
                        Expanded(
                          child: Container(
                            height: 3,
                            color: idx <= currentStep
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        )
                      else
                        const Spacer(),

                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          color: isCompleted ? AppColors.primary : AppColors.surface,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isCompleted ? AppColors.primaryDark : AppColors.border,
                            width: isCurrent ? 2 : 1,
                          ),
                        ),
                        child: Icon(
                          step['icon'] as IconData,
                          size: 16,
                          color: isCompleted ? AppColors.surface : AppColors.textMuted,
                        ),
                      ),

                      if (idx < steps.length - 1)
                        Expanded(
                          child: Container(
                            height: 3,
                            color: idx < currentStep
                                ? AppColors.primary
                                : AppColors.border,
                          ),
                        )
                      else
                        const Spacer(),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    step['title'] as String,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 10,
                          fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                          color: isCompleted ? AppColors.textPrimary : AppColors.textMuted,
                        ),
                  ),
                ],
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildItemsCard(
    BuildContext context,
    ProductOrderRecord order,
    String Function(String) tr,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.shopping_bag_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  '${tr('items_header')} (${order.items.length})',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ...order.items.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        width: 50,
                        height: 50,
                        color: AppColors.serviceAstrologyBg,
                        child: item.imageUrl.isNotEmpty
                            ? Image.network(
                                item.imageUrl,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) => const Icon(
                                  Icons.image_not_supported_outlined,
                                  size: 24,
                                  color: AppColors.textMuted,
                                ),
                              )
                            : const Icon(
                                Icons.spa_outlined,
                                size: 24,
                                color: AppColors.primary,
                              ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.productName,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Quantity: ${item.quantity} × ₹${item.unitPrice.toStringAsFixed(0)}',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '₹${item.totalPrice.toStringAsFixed(2)}',
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.primaryDark,
                          ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildDeliveryAddressCard(
    BuildContext context,
    ProductOrderRecord order,
    String Function(String) tr,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  tr('delivery_header'),
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              order.customerName,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 2),
            Text(
              'Phone: ${order.customerPhone}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
            ),
            if (order.customerEmail != null && order.customerEmail!.isNotEmpty) ...[
              const SizedBox(height: 2),
              Text(
                'Email: ${order.customerEmail}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 13),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              '${order.shippingAddress}, ${order.city}, ${order.state} - ${order.pincode}',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaymentCard(
    BuildContext context,
    ProductOrderRecord order,
    String Function(String) tr,
  ) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.receipt_long_outlined,
                  size: 20,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  tr('payment_header'),
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 16),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Payment Status
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('payment_status'), style: Theme.of(context).textTheme.bodySmall),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: AppColors.successBg,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.gold),
                  ),
                  child: Text(
                    tr('paid'),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.primaryDark,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                  ),
                ),
              ],
            ),

            if (order.razorpayPaymentId != null) ...[
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(tr('payment_id'), style: Theme.of(context).textTheme.bodySmall),
                  Row(
                    children: [
                      Text(
                        order.razorpayPaymentId!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary,
                            ),
                      ),
                      const SizedBox(width: 4),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: order.razorpayPaymentId!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              backgroundColor: AppColors.primaryDark,
                              content: Text(tr('copied')),
                              duration: const Duration(seconds: 2),
                            ),
                          );
                        },
                        child: const Icon(Icons.copy_rounded, size: 14, color: AppColors.primary),
                      ),
                    ],
                  ),
                ],
              ),
            ],

            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(color: AppColors.border, height: 1),
            ),

            // Subtotal
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('subtotal'), style: Theme.of(context).textTheme.bodySmall),
                Text(
                  '₹${order.subtotal.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
            const SizedBox(height: 6),

            // Delivery Fee
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(tr('delivery_fee'), style: Theme.of(context).textTheme.bodySmall),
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
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Divider(color: AppColors.border, height: 1.5),
            ),

            // Grand Total
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  tr('total_paid'),
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 16),
                ),
                Text(
                  '₹${order.totalAmount.toStringAsFixed(2)}',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(
                        color: AppColors.primaryDark,
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
