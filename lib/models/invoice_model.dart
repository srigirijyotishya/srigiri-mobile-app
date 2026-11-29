class InvoiceModel {
  final int id;
  final String invoiceNumber;
  final int orderId;
  final String userId;
  final String userName;
  final String? userEmail;
  final String serviceSlug;
  final String serviceTitle;
  final double amount;
  final String currency;
  final String razorpayPaymentId;
  final String razorpayOrderId;
  final String issuedAt;

  InvoiceModel({
    required this.id,
    required this.invoiceNumber,
    required this.orderId,
    required this.userId,
    required this.userName,
    this.userEmail,
    required this.serviceSlug,
    required this.serviceTitle,
    required this.amount,
    required this.currency,
    required this.razorpayPaymentId,
    required this.razorpayOrderId,
    required this.issuedAt,
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    return InvoiceModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      invoiceNumber: json['invoice_number']?.toString() ?? 'INV-0000',
      orderId: int.tryParse(json['order_id']?.toString() ?? '0') ?? 0,
      userId: json['user_id']?.toString() ?? '',
      userName: json['user_name']?.toString() ?? 'Devotee',
      userEmail: json['user_email']?.toString(),
      serviceSlug: json['service_slug']?.toString() ?? 'navagraha_chintamani',
      serviceTitle: json['service_title']?.toString() ?? 'Navagraha Chintamani',
      amount: double.tryParse(json['amount']?.toString() ?? '21.0') ?? 21.0,
      currency: json['currency']?.toString() ?? 'INR',
      razorpayPaymentId: json['razorpay_payment_id']?.toString() ?? '',
      razorpayOrderId: json['razorpay_order_id']?.toString() ?? '',
      issuedAt: json['issued_at']?.toString() ?? '',
    );
  }
}
