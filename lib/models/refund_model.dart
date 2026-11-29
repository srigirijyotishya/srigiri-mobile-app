/// A Razorpay refund as the customer sees it (product order or service booking).
class RefundInfo {
  final int id;
  final double amount;
  final String status; // pending | processed | failed
  final String? arn; // bank reference once processed
  final DateTime? createdAt;
  final DateTime? processedAt;

  const RefundInfo({required this.id, required this.amount, required this.status, this.arn, this.createdAt, this.processedAt});

  factory RefundInfo.fromJson(Map<String, dynamic> j) => RefundInfo(
        id: (j['id'] as num?)?.toInt() ?? int.tryParse('${j['id']}') ?? 0,
        amount: double.tryParse('${j['amount']}') ?? 0,
        status: (j['status'] ?? 'pending').toString(),
        arn: (j['arn'] as String?)?.trim().isEmpty == true ? null : j['arn'] as String?,
        createdAt: _date(j['created_at']),
        processedAt: _date(j['processed_at']),
      );

  static List<RefundInfo> listFrom(dynamic raw) => raw is List
      ? raw.whereType<Map>().map((e) => RefundInfo.fromJson(Map<String, dynamic>.from(e))).toList()
      : const [];

  static DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString().replaceFirst(' ', 'T'));

  Map<String, dynamic> toJson() => {
        'id': id,
        'amount': amount,
        'status': status,
        'arn': arn,
        'created_at': createdAt?.toIso8601String(),
        'processed_at': processedAt?.toIso8601String(),
      };
}
