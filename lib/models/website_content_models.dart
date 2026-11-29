class WebsiteHtmlHelper {
  static String stripHtml(String htmlString) {
    if (htmlString.isEmpty) return '';
    return htmlString
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&quot;', '"')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}

// ============================================================================
// 1. SERVICES MODELS (`GET /services`)
// ============================================================================

class WebsiteServicePoint {
  final String id;
  final String icon;
  final String text;

  /// Paid option: shown with a checkbox and [price] (rupees).
  final bool priceEnabled;
  final double price;

  const WebsiteServicePoint({
    required this.id,
    required this.icon,
    required this.text,
    this.priceEnabled = false,
    this.price = 0,
  });

  factory WebsiteServicePoint.fromJson(Map<String, dynamic> json) {
    final priceEnabled = json['priceEnabled'] == true;
    return WebsiteServicePoint(
      id: (json['_id'] ?? '').toString(),
      icon: (json['icon'] ?? 'Star').toString(),
      text: WebsiteHtmlHelper.stripHtml((json['text'] ?? '').toString()),
      priceEnabled: priceEnabled,
      price: priceEnabled ? (double.tryParse((json['price'] ?? '0').toString()) ?? 0) : 0,
    );
  }
}

/// Answer types an admin can choose for a booking form field.
enum ServiceFormFieldType { text, textarea, number, date, time, place, select, image, file }

/// One question the devotee answers when booking a service (configured in the admin panel).
class ServiceFormField {
  final String id;
  final Map<String, String> label; // en, kn, hi
  final ServiceFormFieldType type;
  final bool required;
  final List<String> options;
  final String unit;
  final String help;

  /// Pre-fill from the user's profile: name, dob, birth_time, birth_place, gender, phone.
  final String? profileKey;

  const ServiceFormField({
    required this.id,
    required this.label,
    required this.type,
    required this.required,
    this.options = const [],
    this.unit = '',
    this.help = '',
    this.profileKey,
  });

  String labelFor(String lang) {
    final l = label[lang];
    return (l != null && l.trim().isNotEmpty) ? l : (label['en'] ?? '');
  }

  static ServiceFormField? tryParse(Map<String, dynamic> json) {
    final typeName = (json['type'] ?? '').toString();
    final type = ServiceFormFieldType.values.where((t) => t.name == typeName).firstOrNull;
    if (type == null) return null; // unknown type from a newer backend: skip it

    final rawLabel = json['label'];
    final label = <String, String>{};
    if (rawLabel is Map) {
      rawLabel.forEach((k, v) => label[k.toString()] = (v ?? '').toString());
    } else if (rawLabel != null) {
      label['en'] = rawLabel.toString();
    }
    if ((label['en'] ?? '').trim().isEmpty) return null;

    final profileKey = json['profileKey']?.toString();
    return ServiceFormField(
      id: (json['_id'] ?? '').toString(),
      label: label,
      type: type,
      required: json['required'] == true,
      options: (json['options'] as List<dynamic>? ?? const []).map((o) => o.toString()).where((o) => o.trim().isNotEmpty).toList(),
      unit: (json['unit'] ?? '').toString(),
      help: (json['help'] ?? '').toString(),
      profileKey: (profileKey == null || profileKey.isEmpty || profileKey == 'null') ? null : profileKey,
    );
  }
}

class WebsiteServiceCard {
  final String id;
  final String icon;
  final String title;
  final String description;
  final double consultationFee;
  final bool consultationFeeStatus;
  final bool cardStatus;
  final List<WebsiteServicePoint> points;
  final List<ServiceFormField> formFields;

  const WebsiteServiceCard({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
    required this.consultationFee,
    required this.consultationFeeStatus,
    required this.cardStatus,
    required this.points,
    this.formFields = const [],
  });

  /// Pricing rule: if any point has a price, the devotee must pick at least one priced point and
  /// pays the sum of the selected ones. Otherwise the devotee pays [consultationFee].
  bool get hasPricedPoints => points.any((p) => p.priceEnabled);

  List<WebsiteServicePoint> get pricedPoints => points.where((p) => p.priceEnabled).toList();

  List<WebsiteServicePoint> get infoPoints => points.where((p) => !p.priceEnabled).toList();

  /// Amount to pay for a selection of point ids (display only; the server recalculates on payment).
  double totalFor(Set<String> selectedPointIds) {
    if (!hasPricedPoints) return consultationFee;
    return pricedPoints.where((p) => selectedPointIds.contains(p.id)).fold(0.0, (sum, p) => sum + p.price);
  }

  /// "From ₹X" for cards priced by points, else the consultation fee.
  double get startingPrice {
    if (!hasPricedPoints) return consultationFee;
    return pricedPoints.map((p) => p.price).reduce((a, b) => a < b ? a : b);
  }

  factory WebsiteServiceCard.fromJson(Map<String, dynamic> json) {
    final rawPoints = json['points'] as List<dynamic>? ?? const [];
    final rawFields = json['formFields'] as List<dynamic>? ?? const [];
    return WebsiteServiceCard(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      icon: (json['icon'] ?? 'Star').toString(),
      title: (json['title'] ?? '').toString(),
      description: WebsiteHtmlHelper.stripHtml(
        (json['description'] ?? '').toString(),
      ),
      consultationFee:
          double.tryParse((json['consultationFee'] ?? '0').toString()) ?? 0,
      consultationFeeStatus: json['consultationFeeStatus'] == true,
      cardStatus: json['cardStatus'] != false,
      points: rawPoints
          .whereType<Map>()
          .map(
            (p) => WebsiteServicePoint.fromJson(Map<String, dynamic>.from(p)),
          )
          .toList(),
      formFields: rawFields
          .whereType<Map>()
          .map((f) => ServiceFormField.tryParse(Map<String, dynamic>.from(f)))
          .whereType<ServiceFormField>()
          .toList(),
    );
  }
}

class WebsiteServicesData {
  final String title;
  final String description;
  final List<WebsiteServiceCard> cards;

  const WebsiteServicesData({
    required this.title,
    required this.description,
    required this.cards,
  });

  factory WebsiteServicesData.fromJson(Map<String, dynamic> json) {
    final rawCards = json['cards'] as List<dynamic>? ?? const [];
    return WebsiteServicesData(
      title: (json['title'] ?? 'ನಮ್ಮ ಸೇವೆಗಳು').toString(),
      description: WebsiteHtmlHelper.stripHtml(
        (json['description'] ?? '').toString(),
      ),
      cards: rawCards
          .whereType<Map>()
          .map((c) => WebsiteServiceCard.fromJson(Map<String, dynamic>.from(c)))
          .where((c) => c.cardStatus)
          .toList(),
    );
  }
}

// ============================================================================
// 2. ABOUT US MODELS (`GET /about-us`)
// ============================================================================

class AboutCardItem {
  final String id;
  final String icon;
  final String title;
  final String description;

  const AboutCardItem({
    required this.id,
    required this.icon,
    required this.title,
    required this.description,
  });

  factory AboutCardItem.fromJson(Map<String, dynamic> json) {
    return AboutCardItem(
      id: (json['_id'] ?? '').toString(),
      icon: (json['icon'] ?? 'Star').toString(),
      title: (json['title'] ?? '').toString(),
      description: WebsiteHtmlHelper.stripHtml(
        (json['description'] ?? '').toString(),
      ),
    );
  }
}

class AboutSectionOne {
  final String title;
  final String description;
  final String imageUrl;
  final bool status;

  const AboutSectionOne({
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.status,
  });

  factory AboutSectionOne.fromJson(Map<String, dynamic> json) {
    return AboutSectionOne(
      title: (json['title'] ?? '').toString(),
      description: WebsiteHtmlHelper.stripHtml(
        (json['description'] ?? '').toString(),
      ),
      imageUrl: (json['image'] ?? '').toString(),
      status: json['status'] != false,
    );
  }
}

class AboutSectionGroup {
  final String title;
  final String description;
  final bool status;
  final List<AboutCardItem> cards;

  const AboutSectionGroup({
    required this.title,
    required this.description,
    required this.status,
    required this.cards,
  });

  factory AboutSectionGroup.fromJson(Map<String, dynamic> json) {
    final rawCards = json['cards'] as List<dynamic>? ?? const [];
    return AboutSectionGroup(
      title: (json['title'] ?? '').toString(),
      description: WebsiteHtmlHelper.stripHtml(
        (json['description'] ?? '').toString(),
      ),
      status: json['status'] != false,
      cards: rawCards
          .whereType<Map>()
          .map((c) => AboutCardItem.fromJson(Map<String, dynamic>.from(c)))
          .toList(),
    );
  }
}

class AboutUsData {
  final String title;
  final String smallDescription;
  final AboutSectionOne? sectionOne;
  final AboutSectionGroup? sectionTwo;
  final AboutSectionGroup? sectionThree;
  final AboutSectionGroup? sectionFour;
  final AboutSectionGroup? sectionFive;

  const AboutUsData({
    required this.title,
    required this.smallDescription,
    this.sectionOne,
    this.sectionTwo,
    this.sectionThree,
    this.sectionFour,
    this.sectionFive,
  });

  factory AboutUsData.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? toMap(dynamic v) =>
        v is Map ? Map<String, dynamic>.from(v) : null;

    final s1 = toMap(json['sectionOne']);
    final s2 = toMap(json['sectionTwo']);
    final s3 = toMap(json['sectionThree']);
    final s4 = toMap(json['sectionFour']);
    final s5 = toMap(json['sectionFive']);

    return AboutUsData(
      title: (json['title'] ?? 'ಶ್ರೀ ಗಿರಿ ವೈದಿಕ ಜ್ಯೋತಿಷ್ಯ').toString(),
      smallDescription: WebsiteHtmlHelper.stripHtml(
        (json['smallDescription'] ?? '').toString(),
      ),
      sectionOne: s1 != null ? AboutSectionOne.fromJson(s1) : null,
      sectionTwo: s2 != null ? AboutSectionGroup.fromJson(s2) : null,
      sectionThree: s3 != null ? AboutSectionGroup.fromJson(s3) : null,
      sectionFour: s4 != null ? AboutSectionGroup.fromJson(s4) : null,
      sectionFive: s5 != null ? AboutSectionGroup.fromJson(s5) : null,
    );
  }
}
