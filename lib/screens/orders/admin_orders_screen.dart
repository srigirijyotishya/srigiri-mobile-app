import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/order_model.dart';
import '../../services/booking_api.dart';
import '../../utils/app_colors.dart';
import '../../widgets/refund_card.dart';

/// Admin (app): paid product orders to pack and ship. Status, courier, tracking number and a note
/// for the customer can be changed here; refunds are done in the admin panel (Orders & Refunds).
class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  static const _filters = <String?, String>{
    'accepted': 'New',
    'in_transit': 'Shipped',
    'delivered': 'Delivered',
    'cancelled': 'Cancelled',
    null: 'All',
  };

  String? _status = 'accepted';
  final List<ProductOrderRecord> _orders = [];
  int _total = 0;
  int _page = 1;
  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool more = false}) async {
    setState(() {
      if (more) {
        _loadingMore = true;
      } else {
        _loading = true;
        _error = null;
      }
    });
    final page = more ? _page + 1 : 1;
    final res = await BookingApi.adminOrders(status: _status, page: page);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _loadingMore = false;
      if (!res.ok) {
        _error = res.message;
        return;
      }
      if (!more) _orders.clear();
      _orders.addAll(res.data!.items);
      _total = res.data!.total;
      _page = page;
    });
  }

  Future<void> _open(ProductOrderRecord o) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => _OrderSheet(orderNumber: o.orderNumber),
    );
    if (mounted) _load(); // status / tracking may have changed
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Orders to handle'),
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(statusBarColor: AppColors.surface),
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              children: [
                for (final e in _filters.entries)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(e.value),
                      selected: _status == e.key,
                      selectedColor: AppColors.primary.withValues(alpha: 0.2),
                      onSelected: (_) {
                        setState(() => _status = e.key);
                        _load();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 12),
                          ElevatedButton(onPressed: _load, child: const Text('Try again')),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: _load,
                    child: _orders.isEmpty
                        ? ListView(
                            children: [
                              const SizedBox(height: 120),
                              Center(
                                child: Text('No orders here', style: text.bodyMedium?.copyWith(color: AppColors.textMuted)),
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(12, 4, 12, 24),
                            itemCount: _orders.length + (_orders.length < _total ? 1 : 0),
                            itemBuilder: (_, i) {
                              if (i == _orders.length) {
                                return Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Center(
                                    child: _loadingMore
                                        ? const CircularProgressIndicator(color: AppColors.primary)
                                        : OutlinedButton(onPressed: () => _load(more: true), child: const Text('Load more')),
                                  ),
                                );
                              }
                              return _card(_orders[i]);
                            },
                          ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _card(ProductOrderRecord o) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(o),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(o.orderNumber, style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
                  ),
                  _statusChip(o),
                ],
              ),
              const SizedBox(height: 6),
              Text('${o.customerName} · ${o.customerPhone}', style: text.bodyMedium),
              Text('${o.city} - ${o.pincode}', style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: 6),
              Row(
                children: [
                  Text(
                    '₹${o.totalAmount.toStringAsFixed(0)} · ${o.totalItems} item${o.totalItems == 1 ? '' : 's'}',
                    style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const Spacer(),
                  if (o.refundStatus != null)
                    Text(
                      o.refundStatus == 'pending' ? 'Refund in progress' : (o.refundStatus == 'failed' ? 'Refund failed' : 'Refunded'),
                      style: text.bodySmall?.copyWith(color: const Color(0xFF6A1B9A), fontWeight: FontWeight.bold),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusChip(ProductOrderRecord o) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
    decoration: BoxDecoration(
      color: o.statusBgColor,
      borderRadius: BorderRadius.circular(14),
      border: Border.all(color: o.statusColor),
    ),
    child: Text(
      _label(o.normalizedStatus),
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: o.statusColor, fontWeight: FontWeight.bold, fontSize: 11),
    ),
  );

  static String _label(String s) => switch (s) {
    'in_transit' => 'Shipped',
    'delivered' => 'Delivered',
    'cancelled' => 'Cancelled',
    _ => 'New',
  };
}

/// Order details + fulfilment form.
class _OrderSheet extends StatefulWidget {
  final String orderNumber;
  const _OrderSheet({required this.orderNumber});

  @override
  State<_OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<_OrderSheet> {
  AdminOrderDetail? _d;
  String? _error;
  String? _status;
  final _courier = TextEditingController();
  final _tracking = TextEditingController();
  final _note = TextEditingController();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _courier.dispose();
    _tracking.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final res = await BookingApi.adminOrder(widget.orderNumber);
    if (!mounted) return;
    setState(() {
      if (!res.ok) {
        _error = res.message;
        return;
      }
      _apply(res.data!);
    });
  }

  void _apply(AdminOrderDetail d) {
    _d = d;
    _status = d.order.orderStatus;
    _courier.text = d.order.courierName ?? '';
    _tracking.text = d.order.trackingNumber ?? '';
    _note.text = d.order.adminNote ?? '';
  }

  Future<void> _save() async {
    final d = _d!;
    if (_status == 'cancelled' && d.order.orderStatus != 'cancelled') {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('Cancel this order?'),
          content: const Text('Cancelling does not refund the customer. Refunds are done in the admin panel → Orders & Refunds.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('No')),
            ElevatedButton(onPressed: () => Navigator.pop(c, true), child: const Text('Cancel order')),
          ],
        ),
      );
      if (ok != true) return;
    }
    setState(() => _saving = true);
    final res = await BookingApi.updateAdminOrder(
      d.order.orderNumber,
      status: _status != d.order.orderStatus ? _status : null,
      courier: _courier.text.trim(),
      tracking: _tracking.text.trim(),
      note: _note.text.trim(),
    );
    if (!mounted) return;
    setState(() {
      _saving = false;
      if (res.ok) _apply(res.data!);
    });
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(res.ok ? 'Order updated' : (res.message ?? 'Could not save'))));
  }

  static const _labels = {'accepted': 'New / Accepted', 'in_transit': 'Shipped', 'delivered': 'Delivered', 'cancelled': 'Cancelled'};

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final d = _d;
    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.9,
      maxChildSize: 0.95,
      builder: (_, controller) => d == null
          ? Center(child: _error != null ? Text(_error!) : const CircularProgressIndicator(color: AppColors.primary))
          : ListView(
              controller: controller,
              padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + MediaQuery.of(context).viewInsets.bottom),
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                const SizedBox(height: 12),
                Text(d.order.orderNumber, style: text.displayMedium?.copyWith(fontSize: 18)),
                const SizedBox(height: 4),
                Text('Paid ₹${d.order.totalAmount.toStringAsFixed(0)}', style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                const Divider(height: 24),
                Text(d.order.customerName, style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
                InkWell(
                  onTap: () => launchUrl(Uri.parse('tel:${d.order.customerPhone}')),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        const Icon(Icons.call, size: 16, color: AppColors.primaryDark),
                        const SizedBox(width: 6),
                        Text(d.order.customerPhone, style: text.bodyMedium?.copyWith(color: AppColors.primaryDark)),
                      ],
                    ),
                  ),
                ),
                Text('${d.order.shippingAddress}, ${d.order.city}, ${d.order.state} - ${d.order.pincode}', style: text.bodySmall),
                if (d.order.notes != null && d.order.notes!.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text('Customer note: ${d.order.notes}', style: text.bodySmall?.copyWith(fontStyle: FontStyle.italic)),
                ],
                const Divider(height: 24),
                for (final i in d.order.items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      children: [
                        Expanded(child: Text('${i.productName} × ${i.quantity}', style: text.bodyMedium)),
                        Text('₹${i.totalPrice.toStringAsFixed(0)}', style: text.bodyMedium),
                      ],
                    ),
                  ),
                const Divider(height: 24),
                Text('Fulfilment', style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: [
                    for (final s in {d.order.orderStatus, ...d.allowedNextStatuses})
                      DropdownMenuItem(value: s, child: Text(_labels[s] ?? s)),
                  ],
                  onChanged: d.allowedNextStatuses.isEmpty ? null : (v) => setState(() => _status = v),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _courier,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Courier', counterText: ''),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _tracking,
                  maxLength: 100,
                  decoration: const InputDecoration(labelText: 'Tracking number', counterText: ''),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _note,
                  maxLength: 1000,
                  maxLines: 3,
                  minLines: 1,
                  decoration: const InputDecoration(labelText: 'Note for the customer (shown in My Orders)', counterText: ''),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: _saving ? null : _save,
                    child: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.surface))
                        : const Text('Save'),
                  ),
                ),
                const SizedBox(height: 16),
                RefundCard(refunds: d.order.refunds),
                if (d.refundableAmount > 0) ...[
                  const SizedBox(height: 8),
                  Text(
                    'To refund (up to ₹${d.refundableAmount.toStringAsFixed(0)}), use the admin panel → Orders & Refunds.',
                    style: text.bodySmall?.copyWith(color: AppColors.textMuted),
                  ),
                ],
              ],
            ),
    );
  }
}
