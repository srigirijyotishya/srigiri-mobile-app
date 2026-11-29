class ServicePriceModel {
  final int id;
  final String slug;
  final String titleEn;
  final String titleKn;
  final String titleHi;
  final double price;
  final String currency;
  final String keyId;

  ServicePriceModel({
    required this.id,
    required this.slug,
    required this.titleEn,
    required this.titleKn,
    required this.titleHi,
    required this.price,
    required this.currency,
    required this.keyId,
  });

  factory ServicePriceModel.fromJson(Map<String, dynamic> json, {String? keyId}) {
    return ServicePriceModel(
      id: int.tryParse(json['id']?.toString() ?? '1') ?? 1,
      slug: json['slug']?.toString() ?? '',
      titleEn: json['title_en']?.toString() ?? '',
      titleKn: json['title_kn']?.toString() ?? '',
      titleHi: json['title_hi']?.toString() ?? '',
      price: double.tryParse(json['price']?.toString() ?? '21.0') ?? 21.0,
      currency: json['currency']?.toString() ?? 'INR',
      keyId: keyId ?? json['key_id']?.toString() ?? '',
    );
  }
}
