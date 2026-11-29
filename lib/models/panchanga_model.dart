// Panchanga data from GET /api/panchanga (managed in the admin panel).
//
// Weekly timings belong to a Hindu vaara (0 = Sunday … 6 = Saturday), which changes at sunrise.
// The data uses a fixed 6 AM sunrise: day ≈ 06:00–18:00, night ≈ 18:00–06:00, and night times
// before noon fall on the NEXT calendar date (startNextDay / endNextDay).

import 'dart:ui' show Color;

/// Text in kn / en / hi.
class PText {
  final Map<String, String?> _m;
  const PText(this._m);

  static PText? fromJson(dynamic j) {
    if (j is! Map) return null;
    return PText({for (final e in j.entries) e.key.toString(): e.value?.toString()});
  }

  String of(String lang) {
    final v = _m[lang];
    if (v != null && v.trim().isNotEmpty) return v;
    return _m['en'] ?? _m['kn'] ?? '';
  }

  bool get isEmpty => _m.values.every((v) => v == null || v.trim().isEmpty);
}

class PanchangaLabel {
  final int id;
  final String code;
  final PText name;
  final String nature; // good | bad | neutral
  final PText? notifyTitle;
  final PText? notifyBody;

  const PanchangaLabel({required this.id, required this.code, required this.name, required this.nature, this.notifyTitle, this.notifyBody});

  factory PanchangaLabel.fromJson(Map<String, dynamic> j) {
    final notify = j['notify'] is Map ? Map<String, dynamic>.from(j['notify'] as Map) : const <String, dynamic>{};
    return PanchangaLabel(
      id: (j['id'] as num).toInt(),
      code: (j['code'] ?? '').toString(),
      name: PText.fromJson(j['name']) ?? const PText({}),
      nature: (j['nature'] ?? 'neutral').toString(),
      notifyTitle: PText.fromJson(notify['title']),
      notifyBody: PText.fromJson(notify['body']),
    );
  }
}

class PanchangaSlot {
  final int id;
  final int labelId;
  final int? weekday; // null = every day
  final String period; // day | night
  final String start; // "HH:MM"
  final String end;
  final bool startNextDay;
  final bool endNextDay;

  const PanchangaSlot({
    required this.id,
    required this.labelId,
    required this.weekday,
    required this.period,
    required this.start,
    required this.end,
    required this.startNextDay,
    required this.endNextDay,
  });

  factory PanchangaSlot.fromJson(Map<String, dynamic> j) => PanchangaSlot(
        id: (j['id'] as num).toInt(),
        labelId: (j['label_id'] as num).toInt(),
        weekday: (j['weekday'] as num?)?.toInt(),
        period: (j['period'] ?? 'day').toString(),
        start: (j['start'] ?? '00:00').toString(),
        end: (j['end'] ?? '00:00').toString(),
        startNextDay: j['start_next_day'] == true,
        endNextDay: j['end_next_day'] == true,
      );

  static DateTime _at(DateTime vaaraDate, String hm, bool nextDay) {
    final p = hm.split(':');
    final d = DateTime(vaaraDate.year, vaaraDate.month, vaaraDate.day + (nextDay ? 1 : 0));
    return DateTime(d.year, d.month, d.day, int.parse(p[0]), int.parse(p[1]));
  }

  /// Real start time of this slot for the vaara that begins on [vaaraDate].
  DateTime startOn(DateTime vaaraDate) => _at(vaaraDate, start, startNextDay);

  DateTime endOn(DateTime vaaraDate) => _at(vaaraDate, end, endNextDay);

  bool appliesTo(int vaaraWeekday) => weekday == null || weekday == vaaraWeekday;
}

class PanchangaSection {
  final String code;
  final PText name;
  final PText? description;
  final bool perWeekday;
  final bool defaultNotify;
  final List<PanchangaLabel> labels;
  final List<PanchangaSlot> slots;
  final Map<int, PanchangaLabel> _labelById;

  PanchangaSection({
    required this.code,
    required this.name,
    required this.description,
    required this.perWeekday,
    required this.defaultNotify,
    required this.labels,
    required this.slots,
  }) : _labelById = {for (final l in labels) l.id: l};

  PanchangaLabel? label(int id) => _labelById[id];

  factory PanchangaSection.fromJson(Map<String, dynamic> j) {
    List<Map<String, dynamic>> list(String k) =>
        (j[k] as List<dynamic>? ?? const []).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
    return PanchangaSection(
      code: (j['code'] ?? '').toString(),
      name: PText.fromJson(j['name']) ?? const PText({}),
      description: PText.fromJson(j['description']),
      perWeekday: j['per_weekday'] != false,
      defaultNotify: j['default_notify'] == true,
      labels: list('labels').map(PanchangaLabel.fromJson).toList(),
      slots: list('slots').map(PanchangaSlot.fromJson).toList(),
    );
  }

  /// Slots of one vaara and period, in time order (night times after midnight last).
  List<PanchangaSlot> slotsFor(int vaaraWeekday, String period) {
    final out = slots.where((s) => s.appliesTo(vaaraWeekday) && s.period == period).toList();
    int key(PanchangaSlot s) {
      final p = s.start.split(':');
      return int.parse(p[0]) * 60 + int.parse(p[1]) + (s.startNextDay ? 1440 : 0);
    }

    out.sort((a, b) => key(a).compareTo(key(b)));
    return out;
  }

  /// The slot running at [now], if any.
  PanchangaSlot? current(DateTime now) {
    final vaara = Panchanga.vaaraDate(now);
    final w = Panchanga.weekdayOf(vaara);
    for (final s in slots) {
      if (!s.appliesTo(w)) continue;
      final st = s.startOn(vaara);
      final en = s.endOn(vaara);
      if (!now.isBefore(st) && now.isBefore(en)) return s;
    }
    return null;
  }
}

class MuhurtaDate {
  final DateTime date;
  final String? start;
  final String? end;
  final PText? note;

  const MuhurtaDate({required this.date, this.start, this.end, this.note});

  factory MuhurtaDate.fromJson(Map<String, dynamic> j) => MuhurtaDate(
        date: DateTime.parse(j['date'].toString()),
        start: j['start']?.toString(),
        end: j['end']?.toString(),
        note: PText.fromJson(j['note']),
      );
}

class MuhurtaType {
  final String code;
  final PText name;
  final Color color;
  final List<MuhurtaDate> dates;

  const MuhurtaType({required this.code, required this.name, required this.color, required this.dates});

  factory MuhurtaType.fromJson(Map<String, dynamic> j) {
    final hex = (j['color'] ?? '#FFA500').toString().replaceFirst('#', '');
    return MuhurtaType(
      code: (j['code'] ?? '').toString(),
      name: PText.fromJson(j['name']) ?? const PText({}),
      color: Color(int.tryParse('FF$hex', radix: 16) ?? 0xFFFFA500),
      dates: (j['dates'] as List<dynamic>? ?? const [])
          .whereType<Map>()
          .map((m) => MuhurtaDate.fromJson(Map<String, dynamic>.from(m)))
          .toList(),
    );
  }
}

class PanchangaData {
  final int version;
  final List<PanchangaSection> sections;
  final List<MuhurtaType> muhurtaTypes;

  const PanchangaData({required this.version, required this.sections, required this.muhurtaTypes});

  factory PanchangaData.fromJson(Map<String, dynamic> j) => PanchangaData(
        version: (j['version'] as num?)?.toInt() ?? 0,
        sections: (j['sections'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((m) => PanchangaSection.fromJson(Map<String, dynamic>.from(m)))
            .toList(),
        muhurtaTypes: (j['muhurta_types'] as List<dynamic>? ?? const [])
            .whereType<Map>()
            .map((m) => MuhurtaType.fromJson(Map<String, dynamic>.from(m)))
            .toList(),
      );

  PanchangaSection? section(String code) {
    for (final s in sections) {
      if (s.code == code) return s;
    }
    return null;
  }

  /// Muhurta types that have [date] (calendar dots).
  List<(MuhurtaType, MuhurtaDate)> muhurtasOn(DateTime date) => [
        for (final t in muhurtaTypes)
          for (final d in t.dates)
            if (d.date.year == date.year && d.date.month == date.month && d.date.day == date.day) (t, d),
      ];
}

/// Shared helpers: vaara rules, names, formatting.
class Panchanga {
  /// Sunrise assumed by the reference book (vaara changes here).
  static const int sunriseHour = 6;

  /// The date whose vaara is running at [now] (before 6 AM it is still the previous vaara).
  static DateTime vaaraDate(DateTime now) {
    final d = DateTime(now.year, now.month, now.day);
    return now.hour < sunriseHour ? DateTime(d.year, d.month, d.day - 1) : d;
  }

  /// 0 = Sunday … 6 = Saturday.
  static int weekdayOf(DateTime d) => d.weekday % 7;

  static const Map<String, List<String>> weekdays = {
    'kn': ['ರವಿವಾರ', 'ಸೋಮವಾರ', 'ಮಂಗಳವಾರ', 'ಬುಧವಾರ', 'ಗುರುವಾರ', 'ಶುಕ್ರವಾರ', 'ಶನಿವಾರ'],
    'en': ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'],
    'hi': ['रविवार', 'सोमवार', 'मंगलवार', 'बुधवार', 'गुरुवार', 'शुक्रवार', 'शनिवार'],
  };

  static const Map<String, List<String>> weekdaysShort = {
    'kn': ['ರವಿ', 'ಸೋಮ', 'ಮಂಗಳ', 'ಬುಧ', 'ಗುರು', 'ಶುಕ್ರ', 'ಶನಿ'],
    'en': ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'],
    'hi': ['रवि', 'सोम', 'मंगल', 'बुध', 'गुरु', 'शुक्र', 'शनि'],
  };

  static const Map<String, List<String>> months = {
    'kn': ['ಜನವರಿ', 'ಫೆಬ್ರವರಿ', 'ಮಾರ್ಚ್', 'ಏಪ್ರಿಲ್', 'ಮೇ', 'ಜೂನ್', 'ಜುಲೈ', 'ಆಗಸ್ಟ್', 'ಸೆಪ್ಟೆಂಬರ್', 'ಅಕ್ಟೋಬರ್', 'ನವೆಂಬರ್', 'ಡಿಸೆಂಬರ್'],
    'en': ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'],
    'hi': ['जनवरी', 'फ़रवरी', 'मार्च', 'अप्रैल', 'मई', 'जून', 'जुलाई', 'अगस्त', 'सितंबर', 'अक्टूबर', 'नवंबर', 'दिसंबर'],
  };

  static String weekdayName(int w, String lang) => (weekdays[lang] ?? weekdays['en']!)[w];

  static String weekdayShort(int w, String lang) => (weekdaysShort[lang] ?? weekdaysShort['en']!)[w];

  static String monthName(int m, String lang) => (months[lang] ?? months['en']!)[m - 1];

  /// "16:30" → "4:30 PM"
  static String time12(String hm) {
    final p = hm.split(':');
    final h = int.parse(p[0]);
    final suffix = h < 12 ? 'AM' : 'PM';
    final hour = h % 12 == 0 ? 12 : h % 12;
    return '$hour:${p[1]} $suffix';
  }

  static String range(PanchangaSlot s) => '${time12(s.start)} – ${time12(s.end)}';

  /// Compact range that fits small spaces: "4:30 – 6:00 PM" (AM/PM written once when both match).
  static String rangeShort(PanchangaSlot s) {
    final a = time12(s.start), b = time12(s.end);
    final sa = a.substring(a.length - 2), sb = b.substring(b.length - 2);
    return sa == sb ? '${a.substring(0, a.length - 3)} – $b' : '$a – $b';
  }

  static String date(DateTime d, String lang) => '${d.day} ${monthName(d.month, lang)} ${d.year}';
}
