class ConsultationHistoryModel {
  final int id;
  final int orderId;
  final String userId;
  final String serviceSlug;
  final int questionId;
  final String questionKn;
  final String questionEn;
  final String questionHi;
  final int answerId;
  final String answerKn;
  final String answerEn;
  final String answerHi;
  final double amount;
  final String currency;
  final String razorpayPaymentId;
  final String razorpayOrderId;
  final String? invoiceNumber;
  final String createdAt;

  ConsultationHistoryModel({
    required this.id,
    required this.orderId,
    required this.userId,
    required this.serviceSlug,
    required this.questionId,
    required this.questionKn,
    required this.questionEn,
    required this.questionHi,
    required this.answerId,
    required this.answerKn,
    required this.answerEn,
    required this.answerHi,
    required this.amount,
    required this.currency,
    required this.razorpayPaymentId,
    required this.razorpayOrderId,
    this.invoiceNumber,
    required this.createdAt,
  });

  factory ConsultationHistoryModel.fromJson(Map<String, dynamic> json) {
    return ConsultationHistoryModel(
      id: int.tryParse(json['id']?.toString() ?? '0') ?? 0,
      orderId: int.tryParse(json['order_id']?.toString() ?? '0') ?? 0,
      userId: json['user_id']?.toString() ?? '',
      serviceSlug: json['service_slug']?.toString() ?? 'navagraha_chintamani',
      questionId: int.tryParse(json['question_id']?.toString() ?? '1') ?? 1,
      questionKn: json['question_kn']?.toString() ?? '',
      questionEn: json['question_en']?.toString() ?? '',
      questionHi: json['question_hi']?.toString() ?? '',
      answerId: int.tryParse(json['answer_id']?.toString() ?? '1') ?? 1,
      answerKn: json['answer_kn']?.toString() ?? '',
      answerEn: json['answer_en']?.toString() ?? '',
      answerHi: json['answer_hi']?.toString() ?? '',
      amount: double.tryParse(json['amount']?.toString() ?? '21.0') ?? 21.0,
      currency: json['currency']?.toString() ?? 'INR',
      razorpayPaymentId: json['razorpay_payment_id']?.toString() ?? '',
      razorpayOrderId: json['razorpay_order_id']?.toString() ?? '',
      invoiceNumber: json['invoice_number']?.toString(),
      createdAt: json['created_at']?.toString() ?? '',
    );
  }

  String getQuestion(String lang) {
    if (lang == 'en' && questionEn.isNotEmpty) return questionEn;
    if (lang == 'hi' && questionHi.isNotEmpty) return questionHi;
    return questionKn.isNotEmpty ? questionKn : questionEn;
  }

  String getAnswer(String lang) {
    if (lang == 'en' && answerEn.isNotEmpty) return answerEn;
    if (lang == 'hi' && answerHi.isNotEmpty) return answerHi;
    return answerKn.isNotEmpty ? answerKn : answerEn;
  }
}
