class ZodiacSignModel {
  final String id;
  final String zodiacSignName;
  final String zodiacIcon;
  final int order;

  const ZodiacSignModel({
    required this.id,
    required this.zodiacSignName,
    required this.zodiacIcon,
    required this.order,
  });

  factory ZodiacSignModel.fromJson(Map<String, dynamic> json) {
    return ZodiacSignModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      zodiacSignName: (json['zodiacSignName'] ?? '').toString(),
      zodiacIcon: (json['zodiacIcon'] ?? '♈').toString(),
      order: int.tryParse((json['order'] ?? 0).toString()) ?? 0,
    );
  }

  /// Asset path for the 12 Rashi illustrations copied from the website
  String get assetImagePath => 'assets/images/rashi_${order.clamp(0, 11)}.png';

  /// Multilingual Rashi full name (kn, en, hi)
  String getName(String lang) {
    const rashiNames = {
      0: {'kn': 'ಮೇಷ', 'en': 'Aries (Mesha)', 'hi': 'मेष'},
      1: {'kn': 'ವೃಷಭ', 'en': 'Taurus (Vrishabha)', 'hi': 'वृषभ'},
      2: {'kn': 'ಮಿಥುನ', 'en': 'Gemini (Mithuna)', 'hi': 'मिथुन'},
      3: {'kn': 'ಕರ್ಕಾಟಕ', 'en': 'Cancer (Karkataka)', 'hi': 'कर्क'},
      4: {'kn': 'ಸಿಂಹ', 'en': 'Leo (Simha)', 'hi': 'सिंह'},
      5: {'kn': 'ಕನ್ಯಾ', 'en': 'Virgo (Kanya)', 'hi': 'कन्या'},
      6: {'kn': 'ತುಲಾ', 'en': 'Libra (Tula)', 'hi': 'तुला'},
      7: {'kn': 'ವೃಶ್ಚಿಕ', 'en': 'Scorpio (Vrischika)', 'hi': 'वृश्चिक'},
      8: {'kn': 'ಧನು', 'en': 'Sagittarius (Dhanu)', 'hi': 'धनु'},
      9: {'kn': 'ಮಕರ', 'en': 'Capricorn (Makara)', 'hi': 'मकर'},
      10: {'kn': 'ಕುಂಭ', 'en': 'Aquarius (Kumbha)', 'hi': 'कुंभ'},
      11: {'kn': 'ಮೀನ', 'en': 'Pisces (Meena)', 'hi': 'मीन'},
    };
    final map = rashiNames[order.clamp(0, 11)];
    if (map != null && map.containsKey(lang)) {
      return map[lang]!;
    }
    return zodiacSignName;
  }

  /// Multilingual Rashi short name for grid display
  String getShortName(String lang) {
    const rashiShortNames = {
      0: {'kn': 'ಮೇಷ', 'en': 'Aries', 'hi': 'मेष'},
      1: {'kn': 'ವೃಷಭ', 'en': 'Taurus', 'hi': 'वृषभ'},
      2: {'kn': 'ಮಿಥುನ', 'en': 'Gemini', 'hi': 'मिथुन'},
      3: {'kn': 'ಕರ್ಕಾಟಕ', 'en': 'Cancer', 'hi': 'कर्क'},
      4: {'kn': 'ಸಿಂಹ', 'en': 'Leo', 'hi': 'सिंह'},
      5: {'kn': 'ಕನ್ಯಾ', 'en': 'Virgo', 'hi': 'कन्या'},
      6: {'kn': 'ತುಲಾ', 'en': 'Libra', 'hi': 'तुला'},
      7: {'kn': 'ವೃಶ್ಚಿಕ', 'en': 'Scorpio', 'hi': 'वृश्चिक'},
      8: {'kn': 'ಧನು', 'en': 'Sagittarius', 'hi': 'धनु'},
      9: {'kn': 'ಮಕರ', 'en': 'Capricorn', 'hi': 'मकर'},
      10: {'kn': 'ಕುಂಭ', 'en': 'Aquarius', 'hi': 'कुंभ'},
      11: {'kn': 'ಮೀನ', 'en': 'Pisces', 'hi': 'मीन'},
    };
    final map = rashiShortNames[order.clamp(0, 11)];
    if (map != null && map.containsKey(lang)) {
      return map[lang]!;
    }
    return zodiacSignName;
  }
}

class WeeklyHoroscopeModel {
  final String id;
  final String zodiacSignId;
  final String zodiacSignName;
  final String zodiacIcon;
  final String title;
  final String descriptionHtml;
  final String weekStartDate;
  final String weekEndDate;

  const WeeklyHoroscopeModel({
    required this.id,
    required this.zodiacSignId,
    required this.zodiacSignName,
    required this.zodiacIcon,
    required this.title,
    required this.descriptionHtml,
    required this.weekStartDate,
    required this.weekEndDate,
  });

  factory WeeklyHoroscopeModel.fromJson(Map<String, dynamic> json) {
    final signObj = json['zodiacSignId'] is Map
        ? Map<String, dynamic>.from(json['zodiacSignId'] as Map)
        : <String, dynamic>{};

    return WeeklyHoroscopeModel(
      id: (json['_id'] ?? '').toString(),
      zodiacSignId: (signObj['_id'] ?? '').toString(),
      zodiacSignName: (signObj['zodiacSignName'] ?? '').toString(),
      zodiacIcon: (signObj['zodiacIcon'] ?? '♈').toString(),
      title: (json['title'] ?? '').toString(),
      descriptionHtml: (json['description'] ?? '').toString(),
      weekStartDate: (json['weekStartDate'] ?? '').toString(),
      weekEndDate: (json['weekEndDate'] ?? '').toString(),
    );
  }

  /// Extracts main horoscope text without HTML tags and without Parihara section
  String get mainPredictionText {
    final full = _stripHtml(descriptionHtml);
    final pariharaIdx = full.indexOf('ಪರಿಹಾರ');
    if (pariharaIdx != -1) {
      return full.substring(0, pariharaIdx).trim();
    }
    return full.trim();
  }

  /// Extracts the Parihara (Remedy) text if present
  String? get pariharaText {
    final full = _stripHtml(descriptionHtml);
    final pariharaIdx = full.indexOf('ಪರಿಹಾರ');
    if (pariharaIdx != -1) {
      return full
          .substring(pariharaIdx)
          .replaceFirst(RegExp(r'^ಪರಿಹಾರ\s*[:\-]+\s*'), '')
          .trim();
    }
    return null;
  }

  static String _stripHtml(String htmlString) {
    return htmlString
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }
}
