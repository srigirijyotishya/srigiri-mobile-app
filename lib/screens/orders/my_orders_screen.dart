import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:easy_localization/easy_localization.dart';
import '../../models/order_model.dart';
import '../../services/api_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/google_translate_button.dart';
import 'order_detail_screen.dart';

class MyOrdersScreen extends StatefulWidget {
  final bool showBackButton;

  const MyOrdersScreen({
    super.key,
    this.showBackButton = true,
  });

  @override
  State<MyOrdersScreen> createState() => _MyOrdersScreenState();
}

class _MyOrdersScreenState extends State<MyOrdersScreen> {
  List<ProductOrderRecord> _orders = [];
  bool _isLoading = true;
  String _selectedFilter = 'all'; // all, active, delivered, cancelled_refund

  @override
  void initState() {
    super.initState();
    _loadOrders();
  }

  Future<void> _loadOrders() async {
    setState(() => _isLoading = true);
    try {
      final user = FirebaseAuth.instance.currentUser;
      final userId = user?.uid ?? 'guest_devotee';
      final orders = await ApiService.getUserOrders(userId);
      if (mounted) {
        setState(() {
          _orders = orders;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  List<ProductOrderRecord> get _filteredOrders {
    if (_selectedFilter == 'all') {
      return _orders;
    }
    if (_selectedFilter == 'accepted') {
      return _orders.where((o) => o.normalizedStatus == 'accepted').toList();
    }
    if (_selectedFilter == 'in_transit') {
      return _orders.where((o) => o.normalizedStatus == 'in_transit').toList();
    }
    if (_selectedFilter == 'delivered') {
      return _orders.where((o) => o.normalizedStatus == 'delivered').toList();
    }
    if (_selectedFilter == 'cancelled') {
      return _orders.where((o) => o.normalizedStatus == 'cancelled').toList();
    }
    return _orders;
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

  @override
  Widget build(BuildContext context) {
    String lang = context.locale.languageCode;
    if (!['kn', 'en', 'hi'].contains(lang)) {
      lang = 'kn';
    }

    final labels = {
      'title': {
        'kn': 'ನನ್ನ ಆದೇಶಗಳು',
        'en': 'My Orders',
        'hi': 'मेरे ऑर्डर्स',
      },
      'filter_all': {
        'kn': 'ಎಲ್ಲಾ',
        'en': 'All',
        'hi': 'सभी',
      },
      'filter_accepted': {
        'kn': 'ಸ್ವೀಕರಿಸಲಾಗಿದೆ',
        'en': 'Accepted',
        'hi': 'स्वीकृत',
      },
      'filter_in_transit': {
        'kn': 'ರವಾನೆಯಲ್ಲಿದೆ',
        'en': 'In Transit',
        'hi': 'पारगमन में',
      },
      'filter_delivered': {
        'kn': 'ವಿತರಿಸಲಾಗಿದೆ',
        'en': 'Delivered',
        'hi': 'वितरित',
      },
      'filter_cancelled': {
        'kn': 'ರದ್ದುಗೊಳಿಸಲಾಗಿದೆ',
        'en': 'Cancelled',
        'hi': 'रद्द किया गया',
      },
      'empty_title': {
        'kn': 'ಯಾವುದೇ ಆದೇಶಗಳು ಕಂಡುಬಂದಿಲ್ಲ',
        'en': 'No Orders Found',
        'hi': 'कोई ऑर्डर नहीं मिला',
      },
      'empty_desc': {
        'kn': 'ನೀವು ಇನ್ನೂ ಯಾವುದೇ ಪವಿತ್ರ ಯಂತ್ರ ಅಥವಾ ವಸ್ತುಗಳನ್ನು ಆರ್ಡರ್ ಮಾಡಿಲ್ಲ.',
        'en': 'You have not placed any sacred product orders yet.',
        'hi': 'आपने अभी तक कोई पवित्र उत्पाद ऑर्डर नहीं किया है।',
      },
      'explore_store': {
        'kn': 'ಪವಿತ್ರ ವಸ್ತುಗಳನ್ನು ಅನ್ವೇಷಿಸಿ',
        'en': 'Explore Sacred Store',
        'hi': 'पवित्र वस्तुएं देखें',
      },
      'items': {
        'kn': 'ವಸ್ತುಗಳು',
        'en': 'Items',
        'hi': 'सामग्री',
      },
      'total': {
        'kn': 'ಒಟ್ಟು ಮೊತ್ತ',
        'en': 'Total Amount',
        'hi': 'कुल राशि',
      },
      'view_details': {
        'kn': 'ವಿವರಗಳನ್ನು ನೋಡಿ',
        'en': 'View Details',
        'hi': 'विवरण देखें',
      },
      'more_items': {
        'kn': 'ಇನ್ನಷ್ಟು ವಸ್ತುಗಳು',
        'en': 'more items',
        'hi': 'और वस्तुएं',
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
                // Header Bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      if (widget.showBackButton)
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
                        )
                      else
                        const SizedBox(width: 36),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          tr('title'),
                          style: Theme.of(context).textTheme.displayMedium?.copyWith(
                                fontSize: 20,
                              ),
                        ),
                      ),
                      const GoogleTranslateButton(),
                    ],
                  ),
                ),

                // Filter Chips Row
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Row(
                    children: [
                      _buildFilterChip('all', tr('filter_all')),
                      const SizedBox(width: 8),
                      _buildFilterChip('accepted', tr('filter_accepted')),
                      const SizedBox(width: 8),
                      _buildFilterChip('in_transit', tr('filter_in_transit')),
                      const SizedBox(width: 8),
                      _buildFilterChip('delivered', tr('filter_delivered')),
                      const SizedBox(width: 8),
                      _buildFilterChip('cancelled', tr('filter_cancelled')),
                    ],
                  ),
                ),

                const SizedBox(height: 6),

                // Body content
                Expanded(
                  child: _isLoading
                      ? const Center(
                          child: CircularProgressIndicator(color: AppColors.primary),
                        )
                      : RefreshIndicator(
                          color: AppColors.primary,
                          onRefresh: _loadOrders,
                          child: _filteredOrders.isEmpty
                              ? _buildEmptyState(tr)
                              : ListView.builder(
                                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                                  itemCount: _filteredOrders.length,
                                  itemBuilder: (context, index) {
                                    final order = _filteredOrders[index];
                                    return _buildOrderCard(context, order, lang, tr);
                                  },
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

  Widget _buildFilterChip(String key, String label) {
    final isSelected = _selectedFilter == key;
    return GestureDetector(
      onTap: () => setState(() => _selectedFilter = key),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected ? AppColors.primaryDark : AppColors.border,
            width: 1,
          ),
        ),
        child: Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: isSelected ? AppColors.surface : AppColors.textPrimary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                fontSize: 13,
              ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(String Function(String) tr) {
    return ListView(
      padding: const EdgeInsets.all(32),
      children: [
        const SizedBox(height: 48),
        Center(
          child: Container(
            width: 86,
            height: 86,
            decoration: const BoxDecoration(
              color: AppColors.serviceAstrologyBg,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.local_mall_outlined,
              size: 44,
              color: AppColors.primaryDark,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          tr('empty_title'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 18),
        ),
        const SizedBox(height: 8),
        Text(
          tr('empty_desc'),
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppColors.textSecondary,
              ),
        ),
        const SizedBox(height: 24),
        Center(
          child: ElevatedButton.icon(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.explore_outlined, size: 18),
            label: Text(tr('explore_store')),
          ),
        ),
      ],
    );
  }

  Widget _refundChip(BuildContext context, ProductOrderRecord order, String lang) {
    const labels = {
      'pending': {'en': 'Refund in progress', 'kn': 'ಮರುಪಾವತಿ ಪ್ರಗತಿಯಲ್ಲಿದೆ', 'hi': 'रिफ़ंड प्रगति में'},
      'partial': {'en': 'Partly refunded', 'kn': 'ಭಾಗಶಃ ಮರುಪಾವತಿ', 'hi': 'आंशिक रिफ़ंड'},
      'refunded': {'en': 'Refunded', 'kn': 'ಮರುಪಾವತಿಯಾಗಿದೆ', 'hi': 'रिफ़ंड हो गया'},
      'failed': {'en': 'Refund failed', 'kn': 'ಮರುಪಾವತಿ ವಿಫಲ', 'hi': 'रिफ़ंड विफल'},
    };
    final st = order.refundStatus!;
    final label = labels[st]?[lang] ?? labels[st]?['en'] ?? st;
    final color = st == 'failed' ? AppColors.statusCancelled : (st == 'pending' ? const Color(0xFF6A1B9A) : AppColors.statusDelivered);
    final amount = order.refundedAmount > 0
        ? ' · ₹${order.refundedAmount % 1 == 0 ? order.refundedAmount.toStringAsFixed(0) : order.refundedAmount.toStringAsFixed(2)}'
        : '';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.currency_exchange_rounded, size: 12, color: color),
        const SizedBox(width: 4),
        Text('$label$amount', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
      ]),
    );
  }

  Widget _buildOrderCard(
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
      margin: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => OrderDetailScreen(orderId: order.id, initialOrder: order),
            ),
          ).then((_) => _loadOrders());
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top Row: Order Number & Status Badge
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Text(
                      order.orderNumber,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: statusBgColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: statusColor, width: 1),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(statusIcon, size: 13, color: statusColor),
                        const SizedBox(width: 4),
                        Text(
                          statusTitle,
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                color: statusColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 11,
                              ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              // Refund chip (in progress / refunded / partly refunded / failed)
              if (order.refundStatus != null) ...[
                const SizedBox(height: 6),
                _refundChip(context, order, lang),
              ],

              const SizedBox(height: 6),

              // Date and Items summary
              Row(
                children: [
                  const Icon(Icons.access_time_rounded, size: 13, color: AppColors.textMuted),
                  const SizedBox(width: 4),
                  Text(
                    _formatDate(order.createdAt),
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          color: AppColors.textMuted,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '•',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.textMuted,
                        ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${order.totalItems} ${tr('items')}',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                  ),
                ],
              ),

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Divider(color: AppColors.border, height: 1),
              ),

              // Items preview
              ...order.items.take(2).map((item) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: Container(
                          width: 40,
                          height: 40,
                          color: AppColors.serviceAstrologyBg,
                          child: item.imageUrl.isNotEmpty
                              ? Image.network(
                                  item.imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) => const Icon(
                                    Icons.image_not_supported_outlined,
                                    size: 20,
                                    color: AppColors.textMuted,
                                  ),
                                )
                              : const Icon(
                                  Icons.spa_outlined,
                                  size: 20,
                                  color: AppColors.primary,
                                ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.productName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                            Text(
                              'Qty: ${item.quantity} × ₹${item.unitPrice.toStringAsFixed(0)}',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    fontSize: 12,
                                    color: AppColors.textSecondary,
                                  ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        '₹${item.totalPrice.toStringAsFixed(0)}',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primaryDark,
                            ),
                      ),
                    ],
                  ),
                );
              }),

              if (order.items.length > 2) ...[
                Text(
                  '+ ${order.items.length - 2} ${tr('more_items')}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontSize: 12,
                        color: AppColors.primaryDark,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 6),
              ],

              const Padding(
                padding: EdgeInsets.symmetric(vertical: 8),
                child: Divider(color: AppColors.border, height: 1),
              ),

              // Bottom Row: Total & Action
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tr('total'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontSize: 11,
                              color: AppColors.textMuted,
                            ),
                      ),
                      Text(
                        '₹${order.totalAmount.toStringAsFixed(2)}',
                        style: Theme.of(context).textTheme.displayMedium?.copyWith(
                              fontSize: 16,
                              color: AppColors.primaryDark,
                            ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Text(
                        tr('view_details'),
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.arrow_forward_ios_rounded,
                        size: 13,
                        color: AppColors.primary,
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
