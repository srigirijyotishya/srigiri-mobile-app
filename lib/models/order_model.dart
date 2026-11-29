import 'package:flutter/material.dart';
import '../utils/app_colors.dart';
import 'refund_model.dart';

class ProductOrderItemRecord {
  final int id;
  final int orderId;
  final String productId;
  final String productName;
  final String? productSlug;
  final int quantity;
  final double unitPrice;
  final double totalPrice;
  final String imageUrl;

  const ProductOrderItemRecord({
    required this.id,
    required this.orderId,
    required this.productId,
    required this.productName,
    this.productSlug,
    required this.quantity,
    required this.unitPrice,
    required this.totalPrice,
    required this.imageUrl,
  });

  factory ProductOrderItemRecord.fromJson(Map<String, dynamic> json) {
    return ProductOrderItemRecord(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      orderId: json['order_id'] is int
          ? json['order_id'] as int
          : int.tryParse(json['order_id']?.toString() ?? '0') ?? 0,
      productId: json['product_id']?.toString() ?? '',
      productName: json['product_name']?.toString() ?? 'Sacred Item',
      productSlug: json['product_slug']?.toString(),
      quantity: json['quantity'] is int
          ? json['quantity'] as int
          : int.tryParse(json['quantity']?.toString() ?? '1') ?? 1,
      unitPrice: double.tryParse(json['unit_price']?.toString() ?? '0.0') ?? 0.0,
      totalPrice: double.tryParse(json['total_price']?.toString() ?? '0.0') ?? 0.0,
      imageUrl: json['image_url']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_id': orderId,
      'product_id': productId,
      'product_name': productName,
      'product_slug': productSlug,
      'quantity': quantity,
      'unit_price': unitPrice,
      'total_price': totalPrice,
      'image_url': imageUrl,
    };
  }
}

class ProductOrderRecord {
  final int id;
  final String orderNumber;
  final String? userId;
  final String customerName;
  final String customerPhone;
  final String? customerEmail;
  final String shippingAddress;
  final String city;
  final String state;
  final String pincode;
  final int totalItems;
  final double subtotal;
  final double deliveryFee;
  final double totalAmount;
  final String currency;
  final String? razorpayOrderId;
  final String? razorpayPaymentId;
  final String? razorpaySignature;
  final String paymentStatus;
  final String orderStatus;
  final bool adminWhatsappNotified;
  final String? notes;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final List<ProductOrderItemRecord> items;

  /// Delivery details and a note from the shop (set in the admin panel)
  final String? courierName;
  final String? trackingNumber;
  final String? adminNote;

  /// Refunds: total already refunded, summary status (pending | partial | refunded | failed) and each refund
  final double refundedAmount;
  final String? refundStatus;
  final List<RefundInfo> refunds;

  const ProductOrderRecord({
    required this.id,
    required this.orderNumber,
    this.userId,
    required this.customerName,
    required this.customerPhone,
    this.customerEmail,
    required this.shippingAddress,
    required this.city,
    required this.state,
    required this.pincode,
    required this.totalItems,
    required this.subtotal,
    required this.deliveryFee,
    required this.totalAmount,
    required this.currency,
    this.razorpayOrderId,
    this.razorpayPaymentId,
    this.razorpaySignature,
    required this.paymentStatus,
    required this.orderStatus,
    required this.adminWhatsappNotified,
    this.notes,
    this.createdAt,
    this.updatedAt,
    required this.items,
    this.courierName,
    this.trackingNumber,
    this.adminNote,
    this.refundedAmount = 0,
    this.refundStatus,
    this.refunds = const [],
  });

  factory ProductOrderRecord.fromJson(Map<String, dynamic> json) {
    var rawItems = json['items'];
    List<ProductOrderItemRecord> parsedItems = [];
    if (rawItems is List) {
      parsedItems = rawItems
          .map((i) => ProductOrderItemRecord.fromJson(Map<String, dynamic>.from(i as Map)))
          .toList();
    }

    DateTime? parsedCreated;
    if (json['created_at'] != null) {
      parsedCreated = DateTime.tryParse(json['created_at'].toString());
    }

    DateTime? parsedUpdated;
    if (json['updated_at'] != null) {
      parsedUpdated = DateTime.tryParse(json['updated_at'].toString());
    }

    return ProductOrderRecord(
      id: json['id'] is int ? json['id'] as int : int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      orderNumber: json['order_number']?.toString() ?? '',
      userId: json['user_id']?.toString(),
      customerName: json['customer_name']?.toString() ?? '',
      customerPhone: json['customer_phone']?.toString() ?? '',
      customerEmail: json['customer_email']?.toString(),
      shippingAddress: json['shipping_address']?.toString() ?? '',
      city: json['city']?.toString() ?? 'Bengaluru',
      state: json['state']?.toString() ?? 'Karnataka',
      pincode: json['pincode']?.toString() ?? '',
      totalItems: json['total_items'] is int
          ? json['total_items'] as int
          : int.tryParse(json['total_items']?.toString() ?? '1') ?? 1,
      subtotal: double.tryParse(json['subtotal']?.toString() ?? '0.0') ?? 0.0,
      deliveryFee: double.tryParse(json['delivery_fee']?.toString() ?? '0.0') ?? 0.0,
      totalAmount: double.tryParse(json['total_amount']?.toString() ?? '0.0') ?? 0.0,
      currency: json['currency']?.toString() ?? 'INR',
      razorpayOrderId: json['razorpay_order_id']?.toString(),
      razorpayPaymentId: json['razorpay_payment_id']?.toString(),
      razorpaySignature: json['razorpay_signature']?.toString(),
      paymentStatus: (json['payment_status']?.toString() ?? 'pending').toLowerCase(),
      orderStatus: (json['order_status']?.toString() ?? 'accepted').toLowerCase(),
      adminWhatsappNotified: json['admin_whatsapp_notified'] == 1 || json['admin_whatsapp_notified'] == true,
      notes: json['notes']?.toString(),
      createdAt: parsedCreated,
      updatedAt: parsedUpdated,
      items: parsedItems,
      courierName: _str(json['courier_name']),
      trackingNumber: _str(json['tracking_number']),
      adminNote: _str(json['admin_note']),
      refundedAmount: double.tryParse(json['refunded_amount']?.toString() ?? '0') ?? 0,
      refundStatus: _str(json['refund_status']),
      refunds: RefundInfo.listFrom(json['refunds']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'order_number': orderNumber,
      'user_id': userId,
      'customer_name': customerName,
      'customer_phone': customerPhone,
      'customer_email': customerEmail,
      'shipping_address': shippingAddress,
      'city': city,
      'state': state,
      'pincode': pincode,
      'total_items': totalItems,
      'subtotal': subtotal,
      'delivery_fee': deliveryFee,
      'total_amount': totalAmount,
      'currency': currency,
      'razorpay_order_id': razorpayOrderId,
      'razorpay_payment_id': razorpayPaymentId,
      'razorpay_signature': razorpaySignature,
      'payment_status': paymentStatus,
      'order_status': orderStatus,
      'admin_whatsapp_notified': adminWhatsappNotified ? 1 : 0,
      'notes': notes,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'items': items.map((i) => i.toJson()).toList(),
      'courier_name': courierName,
      'tracking_number': trackingNumber,
      'admin_note': adminNote,
      'refunded_amount': refundedAmount,
      'refund_status': refundStatus,
      'refunds': refunds.map((r) => r.toJson()).toList(),
    };
  }

  static String? _str(dynamic v) {
    final s = v?.toString().trim() ?? '';
    return s.isEmpty ? null : s;
  }

  /// Normalized status key (accepted, in_transit, delivered, cancelled)
  String get normalizedStatus {
    final s = orderStatus.trim().toLowerCase().replaceAll('-', '_');
    if (s == 'cancelled' || s == 'cancel' || s == 'canceled' || s == 'refund' || s == 'refunded') {
      return 'cancelled';
    }
    if (s == 'delivered' || s == 'complete' || s == 'completed') {
      return 'delivered';
    }
    if (s == 'in_transit' || s == 'transit' || s == 'shipped' || s == 'dispatch' || s == 'dispatched') {
      return 'in_transit';
    }
    // Default to accepted (including confirmed, placed, pending, ready_for_pickup)
    return 'accepted';
  }

  /// Localized status title
  String getStatusTitle(String langCode) {
    switch (normalizedStatus) {
      case 'in_transit':
        if (langCode == 'kn') return 'ರವಾನೆಯಲ್ಲಿದೆ';
        if (langCode == 'hi') return 'पारगमन में';
        return 'In Transit';
      case 'delivered':
        if (langCode == 'kn') return 'ವಿತರಿಸಲಾಗಿದೆ';
        if (langCode == 'hi') return 'वितरित';
        return 'Delivered';
      case 'cancelled':
        if (langCode == 'kn') return 'ರದ್ದುಗೊಳಿಸಲಾಗಿದೆ';
        if (langCode == 'hi') return 'रद्द किया गया';
        return 'Cancelled';
      case 'accepted':
      default:
        if (langCode == 'kn') return 'ಸ್ವೀಕರಿಸಲಾಗಿದೆ';
        if (langCode == 'hi') return 'स्वीकृत';
        return 'Accepted';
    }
  }

  /// Status badge foreground color
  Color get statusColor {
    switch (normalizedStatus) {
      case 'in_transit':
        return AppColors.statusInTransit;
      case 'delivered':
        return AppColors.statusDelivered;
      case 'cancelled':
        return AppColors.statusCancelled;
      case 'accepted':
      default:
        return AppColors.statusAccepted;
    }
  }

  /// Status badge background container color
  Color get statusBgColor {
    switch (normalizedStatus) {
      case 'in_transit':
        return AppColors.statusInTransitBg;
      case 'delivered':
        return AppColors.statusDeliveredBg;
      case 'cancelled':
        return AppColors.statusCancelledBg;
      case 'accepted':
      default:
        return AppColors.statusAcceptedBg;
    }
  }

  /// Status icon
  IconData get statusIcon {
    switch (normalizedStatus) {
      case 'in_transit':
        return Icons.local_shipping_outlined;
      case 'delivered':
        return Icons.task_alt_outlined;
      case 'cancelled':
        return Icons.cancel_outlined;
      case 'accepted':
      default:
        return Icons.check_circle_outline;
    }
  }

  /// Stepper index: 0 = Accepted, 1 = In Transit, 2 = Delivered
  int get currentStep {
    switch (normalizedStatus) {
      case 'in_transit':
        return 1;
      case 'delivered':
        return 2;
      case 'accepted':
      default:
        return 0;
    }
  }

  bool get isCancelled => normalizedStatus == 'cancelled';
}
