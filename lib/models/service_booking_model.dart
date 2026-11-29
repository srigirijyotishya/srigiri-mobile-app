import 'refund_model.dart';

/// A devotee's service booking (PHP backend: service_bookings).
class ServiceBooking {
  final String bookingNo;
  final String serviceTitle;
  final String pricingMode; // fixed | options
  final double amount;
  final String status; // pending_payment | confirmed | in_progress | completed | cancelled
  final String? astrologerNote;
  final DateTime? createdAt;
  final DateTime? paidAt;
  final String? customerName; // inbox / handler view only

  // Detail view only
  final List<BookingItem> items;
  final List<BookingAnswer> answers;
  final List<BookingFile> files;
  final List<String> astrologerNames;
  final bool canManage;
  final List<String> allowedNextStatuses;
  final String? customerEmail;
  final String? customerPhone;

  // Refunds (Razorpay)
  final double refundedAmount;
  final String? refundStatus; // pending | partial | refunded | failed
  final List<RefundInfo> refunds;

  // List view: chat summary
  final int unreadCount;
  final DateTime? lastMessageAt;
  final String? lastMessageType; // text | image | document | system
  final String? lastMessagePreview; // text, or a system key
  final String? lastMessageRole;

  const ServiceBooking({
    this.unreadCount = 0,
    this.lastMessageAt,
    this.lastMessageType,
    this.lastMessagePreview,
    this.lastMessageRole,
    required this.bookingNo,
    required this.serviceTitle,
    required this.pricingMode,
    required this.amount,
    required this.status,
    this.astrologerNote,
    this.createdAt,
    this.paidAt,
    this.customerName,
    this.items = const [],
    this.answers = const [],
    this.files = const [],
    this.astrologerNames = const [],
    this.canManage = false,
    this.allowedNextStatuses = const [],
    this.customerEmail,
    this.customerPhone,
    this.refundedAmount = 0,
    this.refundStatus,
    this.refunds = const [],
  });

  static DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString().replaceFirst(' ', 'T'));

  factory ServiceBooking.fromJson(Map<String, dynamic> j) {
    final customer = j['customer'] is Map ? Map<String, dynamic>.from(j['customer'] as Map) : const <String, dynamic>{};
    List<Map<String, dynamic>> list(String key) =>
        (j[key] as List<dynamic>? ?? const []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();

    final last = j['last_message'] is Map ? Map<String, dynamic>.from(j['last_message'] as Map) : null;
    return ServiceBooking(
      unreadCount: (j['unread_count'] as num?)?.toInt() ?? 0,
      lastMessageAt: _date(j['last_message_at']),
      lastMessageType: last?['type']?.toString(),
      lastMessagePreview: last?['preview']?.toString(),
      lastMessageRole: last?['sender_role']?.toString(),
      bookingNo: (j['booking_no'] ?? '').toString(),
      serviceTitle: (j['service_title'] ?? '').toString(),
      pricingMode: (j['pricing_mode'] ?? 'fixed').toString(),
      amount: double.tryParse((j['amount'] ?? '0').toString()) ?? 0,
      status: (j['status'] ?? '').toString(),
      astrologerNote: (j['astrologer_note'] as String?)?.trim().isEmpty == true ? null : j['astrologer_note'] as String?,
      createdAt: _date(j['created_at']),
      paidAt: _date(j['paid_at']),
      customerName: (j['customer_name'] ?? customer['name'])?.toString(),
      items: list('items').map(BookingItem.fromJson).toList(),
      answers: list('answers').map(BookingAnswer.fromJson).toList(),
      files: list('files').map(BookingFile.fromJson).toList(),
      astrologerNames: list('astrologers').map((a) => (a['display_name'] ?? '').toString()).where((n) => n.isNotEmpty).toList(),
      canManage: j['can_manage'] == true,
      allowedNextStatuses: (j['allowed_next_statuses'] as List<dynamic>? ?? const []).map((s) => s.toString()).toList(),
      customerEmail: customer['email']?.toString(),
      customerPhone: customer['phone']?.toString(),
      refundedAmount: double.tryParse((j['refunded_amount'] ?? '0').toString()) ?? 0,
      refundStatus: j['refund_status']?.toString(),
      refunds: RefundInfo.listFrom(j['refunds']),
    );
  }
}

class BookingItem {
  final String text;
  final double price;

  const BookingItem(this.text, this.price);

  factory BookingItem.fromJson(Map<String, dynamic> j) =>
      BookingItem((j['text'] ?? '').toString(), double.tryParse((j['price'] ?? '0').toString()) ?? 0);
}

class BookingAnswer {
  final String fieldId;
  final String label;
  final String type;
  final String? value;

  const BookingAnswer({required this.fieldId, required this.label, required this.type, this.value});

  factory BookingAnswer.fromJson(Map<String, dynamic> j) => BookingAnswer(
        fieldId: (j['field_id'] ?? '').toString(),
        label: (j['label'] ?? '').toString(),
        type: (j['type'] ?? 'text').toString(),
        value: j['value']?.toString(),
      );

  bool get isFile => type == 'image' || type == 'file';
}

class BookingFile {
  final int id;
  final String fieldId;
  final String fieldLabel;
  final String originalName;
  final String mimeType;
  final int sizeBytes;
  final bool deleted; // removed after the 30-day retention

  const BookingFile({
    required this.id,
    required this.fieldId,
    required this.fieldLabel,
    required this.originalName,
    required this.mimeType,
    required this.sizeBytes,
    this.deleted = false,
  });

  factory BookingFile.fromJson(Map<String, dynamic> j) => BookingFile(
        id: int.tryParse((j['id'] ?? '0').toString()) ?? 0,
        fieldId: (j['field_id'] ?? '').toString(),
        fieldLabel: (j['field_label'] ?? '').toString(),
        originalName: (j['original_name'] ?? 'file').toString(),
        mimeType: (j['mime_type'] ?? '').toString(),
        sizeBytes: int.tryParse((j['size_bytes'] ?? '0').toString()) ?? 0,
        deleted: j['deleted'] == true,
      );

  bool get isImage => mimeType.startsWith('image/');
}

/// Response of POST /service-bookings.
class BookingCreateResult {
  final ServiceBooking booking;
  final bool paymentRequired;
  final String? razorpayOrderId;
  final int amountPaise;
  final String? keyId;
  final bool isFallbackOrder;

  const BookingCreateResult({
    required this.booking,
    required this.paymentRequired,
    this.razorpayOrderId,
    this.amountPaise = 0,
    this.keyId,
    this.isFallbackOrder = false,
  });

  factory BookingCreateResult.fromJson(Map<String, dynamic> j) {
    final p = j['payment'] is Map ? Map<String, dynamic>.from(j['payment'] as Map) : const <String, dynamic>{};
    return BookingCreateResult(
      booking: ServiceBooking.fromJson(Map<String, dynamic>.from(j['booking'] as Map)),
      paymentRequired: j['payment_required'] == true,
      razorpayOrderId: p['razorpay_order_id']?.toString(),
      amountPaise: int.tryParse((p['amount_paise'] ?? '0').toString()) ?? 0,
      keyId: p['key_id']?.toString(),
      isFallbackOrder: p['is_fallback'] == true,
    );
  }
}

/// Labels + colours-free helpers shared by booking screens.
class BookingStatusText {
  static const Map<String, Map<String, String>> _labels = {
    'pending_payment': {'en': 'Awaiting payment', 'kn': 'ಪಾವತಿ ಬಾಕಿ', 'hi': 'भुगतान बाकी'},
    'confirmed': {'en': 'Confirmed', 'kn': 'ದೃಢೀಕರಿಸಲಾಗಿದೆ', 'hi': 'पुष्टि हुई'},
    'in_progress': {'en': 'In progress', 'kn': 'ಪ್ರಗತಿಯಲ್ಲಿದೆ', 'hi': 'प्रगति में'},
    'completed': {'en': 'Completed', 'kn': 'ಪೂರ್ಣಗೊಂಡಿದೆ', 'hi': 'पूर्ण'},
    'cancelled': {'en': 'Cancelled', 'kn': 'ರದ್ದಾಗಿದೆ', 'hi': 'रद्द'},
  };

  static String label(String status, String lang) => _labels[status]?[lang] ?? _labels[status]?['en'] ?? status;
}
