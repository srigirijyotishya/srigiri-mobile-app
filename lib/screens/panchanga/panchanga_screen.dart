import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/panchanga_model.dart';
import '../../services/panchanga_notifications.dart';
import '../../services/panchanga_repository.dart';
import '../../utils/app_colors.dart';
import '../../widgets/mandala_card.dart';

/// Panchanga: month calendar (weekday rows, like traditional Kannada calendars) with Vivaha /
/// Grihapravesha dates, and the selected day's Rahu / Gulika / Yamaganda, Gowri, Hora and Dina Muhurta.
class PanchangaScreen extends StatefulWidget {
  const PanchangaScreen({super.key});

  @override
  State<PanchangaScreen> createState() => _PanchangaScreenState();
}

class _PanchangaScreenState extends State<PanchangaScreen> {
  late DateTime _month; // first day of the shown month
  late DateTime _selected; // selected calendar date
  DateTime _now = DateTime.now();
  Timer? _tick;
  bool _loadingFirst = false;
  final Set<int> _openNotes = {}; // slot ids whose note is open

  static const Map<String, Map<String, String>> _t = {
    'title': {'en': 'Panchanga', 'kn': 'ಪಂಚಾಂಗ', 'hi': 'पंचांग'},
    'today': {'en': 'Today', 'kn': 'ಇಂದು', 'hi': 'आज'},
    'monthMuhurta': {'en': 'Muhurtas this month', 'kn': 'ಈ ತಿಂಗಳ ಮುಹೂರ್ತಗಳು', 'hi': 'इस महीने के मुहूर्त'},
    'noMuhurta': {'en': 'No muhurta dates this month.', 'kn': 'ಈ ತಿಂಗಳು ಯಾವುದೇ ಮುಹೂರ್ತ ದಿನಗಳಿಲ್ಲ.', 'hi': 'इस महीने कोई मुहूर्त तिथि नहीं।'},
    'kaala': {'en': 'Rahu · Gulika · Yamaganda', 'kn': 'ರಾಹು · ಗುಳಿಕ · ಯಮಗಂಡ', 'hi': 'राहु · गुलिक · यमगंड'},
    'day': {'en': 'Day', 'kn': 'ಹಗಲು', 'hi': 'दिन'},
    'night': {'en': 'Night', 'kn': 'ರಾತ್ರಿ', 'hi': 'रात्रि'},
    'now': {'en': 'Now', 'kn': 'ಈಗ', 'hi': 'अभी'},
    'nextDay': {'en': 'after midnight', 'kn': 'ಮಧ್ಯರಾತ್ರಿಯ ನಂತರ', 'hi': 'मध्यरात्रि के बाद'},
    'allOver': {'en': "Today's timings are over.", 'kn': 'ಇಂದಿನ ಸಮಯಗಳು ಮುಗಿದಿವೆ.', 'hi': 'आज के समय समाप्त हो गए।'},
    'loading': {'en': 'Loading panchanga…', 'kn': 'ಪಂಚಾಂಗ ಲೋಡ್ ಆಗುತ್ತಿದೆ…', 'hi': 'पंचांग लोड हो रहा है…'},
    'offline': {
      'en': 'Could not load the panchanga. Check your internet connection.',
      'kn': 'ಪಂಚಾಂಗ ಲೋಡ್ ಆಗಲಿಲ್ಲ. ಇಂಟರ್ನೆಟ್ ಪರಿಶೀಲಿಸಿ.',
      'hi': 'पंचांग लोड नहीं हुआ। इंटरनेट जांचें।'
    },
    'retry': {'en': 'Try again', 'kn': 'ಮತ್ತೆ ಪ್ರಯತ್ನಿಸಿ', 'hi': 'पुनः प्रयास करें'},
    'reminders': {'en': 'Reminders', 'kn': 'ಜ್ಞಾಪನೆಗಳು', 'hi': 'अनुस्मारक'},
    'note': {
      'en': 'Timings follow the reference book (sunrise 6 AM).',
      'kn': 'ಸಮಯಗಳು ಗ್ರಂಥದ ಪ್ರಕಾರ (ಸೂರ್ಯೋದಯ ಬೆಳಿಗ್ಗೆ 6).',
      'hi': 'समय ग्रंथ के अनुसार (सूर्योदय सुबह 6 बजे)।'
    },
  };

  String get _lang {
    final l = context.locale.languageCode;
    return ['en', 'kn', 'hi'].contains(l) ? l : 'en';
  }

  String tr(String key) => _t[key]?[_lang] ?? _t[key]?['en'] ?? key;

  @override
  void initState() {
    super.initState();
    // Open on the running vaara: between midnight and 6 AM that is still yesterday's panchanga
    final today = Panchanga.vaaraDate(_now);
    _selected = today;
    _month = DateTime(today.year, today.month);
    _tick = Timer.periodic(const Duration(seconds: 30), (_) => setState(() => _now = DateTime.now()));
    _ensureData();
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  Future<void> _ensureData() async {
    if (PanchangaRepository.data.value == null) setState(() => _loadingFirst = true);
    await PanchangaRepository.sync(force: PanchangaRepository.data.value == null);
    if (mounted) setState(() => _loadingFirst = false);
  }

  void _goMonth(int delta) => setState(() => _month = DateTime(_month.year, _month.month + delta));

  void _select(DateTime d) => setState(() {
        _selected = d;
        _month = DateTime(d.year, d.month);
      });

  bool _same(DateTime a, DateTime b) => a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(tr('title')),
        backgroundColor: AppColors.surface,
        surfaceTintColor: AppColors.surface,
        foregroundColor: AppColors.textPrimary,
        elevation: 0,
        systemOverlayStyle: SystemUiOverlayStyle.dark.copyWith(statusBarColor: AppColors.surface),
        actions: [
          if (PanchangaNotifications.supported)
            ValueListenableBuilder<PanchangaData?>(
              valueListenable: PanchangaRepository.data,
              builder: (_, data, _) => IconButton(
                tooltip: tr('reminders'),
                icon: const Icon(Icons.notifications_active_outlined),
                onPressed: data == null ? null : () => _openReminders(data),
              ),
            ),
        ],
      ),
      body: Stack(children: [
        Positioned.fill(child: Image.asset('assets/images/navagrahBG.png', fit: BoxFit.cover)),
        ValueListenableBuilder<PanchangaData?>(
          valueListenable: PanchangaRepository.data,
          builder: (_, data, _) {
            if (data == null) return _emptyState();
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () => PanchangaRepository.sync(force: true),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(14, 14, 14, 32),
                    children: [
                      _calendar(data),
                      const SizedBox(height: 14),
                      _monthMuhurtas(data),
                      const SizedBox(height: 14),
                      _dayHeader(data),
                      const SizedBox(height: 14),
                      _kaalaCard(data),
                      for (final code in const ['gowri', 'hora', 'dina_muhurta'])
                        if (data.section(code) != null)
                          _SlotsCard(section: data.section(code)!, date: _selected, now: _now, lang: _lang, tr: tr),
                      const SizedBox(height: 14),
                      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                        const Icon(Icons.wb_twilight_rounded, size: 16, color: AppColors.textMuted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(tr('note'), textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textMuted)),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ]),
    );
  }

  Widget _emptyState() {
    final text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: _loadingFirst
            ? Column(mainAxisSize: MainAxisSize.min, children: [
                const CircularProgressIndicator(color: AppColors.primary),
                const SizedBox(height: 12),
                Text(tr('loading'), style: text.bodyMedium),
              ])
            : Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.wifi_off_rounded, size: 40, color: AppColors.textMuted),
                const SizedBox(height: 12),
                Text(tr('offline'), textAlign: TextAlign.center, style: text.bodyMedium),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _ensureData, child: Text(tr('retry'))),
              ]),
      ),
    );
  }

  // ------------------------------------------------------------------ calendar (weekday rows)

  static const _weekdayColors = [
    AppColors.statusCancelled, // Sun
    AppColors.statusInTransit, // Mon
    AppColors.statusAccepted, // Tue
    AppColors.statusReadyForPickup, // Wed
    AppColors.primaryDark, // Thu
    AppColors.statusDelivered, // Fri
    AppColors.accent, // Sat
  ];

  Widget _calendar(PanchangaData data) {
    final text = Theme.of(context).textTheme;
    final first = _month;
    final daysInMonth = DateTime(first.year, first.month + 1, 0).day;
    final offset = Panchanga.weekdayOf(first); // Sunday = 0
    final columns = ((offset + daysInMonth) / 7).ceil();
    final today = DateTime(_now.year, _now.month, _now.day);

    Widget navButton(IconData icon, VoidCallback onTap) => Material(
          color: AppColors.surface.withValues(alpha: 0.85),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Padding(padding: const EdgeInsets.all(6), child: Icon(icon, color: AppColors.panchangaMandala)),
          ),
        );

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: AppColors.textPrimary.withValues(alpha: 0.08), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        // Month header band (saffron gradient + mandala, like the Home panchanga card)
        MandalaCard(
          palette: CardPalette.panchanga,
          radius: 0,
          mandalaSize: 120,
          mandalaOpacity: 0.35,
          gradientBegin: Alignment.centerLeft,
          gradientEnd: Alignment.centerRight,
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
          child: Row(children: [
            navButton(Icons.chevron_left_rounded, () => _goMonth(-1)),
            Expanded(
              child: Column(children: [
                Text(
                  '${Panchanga.monthName(first.month, _lang)} ${first.year}',
                  textAlign: TextAlign.center,
                  style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary, fontSize: 18),
                ),
                if (!_isCurrentVaara(_selected, _now) || _month.month != today.month || _month.year != today.year)
                  GestureDetector(
                    onTap: () => _select(Panchanga.vaaraDate(_now)),
                    child: Container(
                      margin: const EdgeInsets.only(top: 4),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
                      decoration: BoxDecoration(color: AppColors.surface.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(12)),
                      child: Text(tr('today'), style: text.bodySmall?.copyWith(color: AppColors.panchangaMandala, fontWeight: FontWeight.bold)),
                    ),
                  ),
              ]),
            ),
            navButton(Icons.chevron_right_rounded, () => _goMonth(1)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
          child: Column(children: [
          // 7 weekday rows × N week columns
          for (var w = 0; w < 7; w++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(children: [
                Container(
                  width: 50,
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [_weekdayColors[w].withValues(alpha: 0.85), _weekdayColors[w]],
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  // One line always: long names (ಸೋಮ, ಮಂಗಳ) shrink instead of wrapping
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      Panchanga.weekdayShort(w, _lang),
                      maxLines: 1,
                      softWrap: false,
                      style: text.bodySmall?.copyWith(color: AppColors.surface, fontWeight: FontWeight.bold, height: 1.1),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                for (var c = 0; c < columns; c++)
                  Expanded(child: _dayCell(data, c * 7 + w - offset + 1, daysInMonth, w, today)),
              ]),
            ),
          const SizedBox(height: 10),
          // Legend
          Wrap(spacing: 8, runSpacing: 6, alignment: WrapAlignment.center, children: [
            for (final t in data.muhurtaTypes)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(color: t.color.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(14)),
                child: Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(width: 8, height: 8, decoration: BoxDecoration(color: t.color, shape: BoxShape.circle)),
                  const SizedBox(width: 6),
                  Text(t.name.of(_lang), style: text.bodySmall?.copyWith(fontSize: 12, color: AppColors.textPrimary)),
                ]),
              ),
          ]),
          ]),
        ),
      ]),
    );
  }

  Widget _dayCell(PanchangaData data, int day, int daysInMonth, int weekday, DateTime today) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 42);
    final date = DateTime(_month.year, _month.month, day);
    final isToday = _same(date, today);
    final isSelected = _same(date, _selected);
    final muhurtas = data.muhurtasOn(date);
    final text = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => _select(date),
        child: Container(
          height: 42,
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary : (muhurtas.isNotEmpty ? muhurtas.first.$1.color.withValues(alpha: 0.10) : null),
            borderRadius: BorderRadius.circular(10),
            border: isToday && !isSelected ? Border.all(color: AppColors.primary, width: 2) : null,
          ),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(
              '$day',
              style: text.bodyMedium?.copyWith(
                fontWeight: isToday || isSelected ? FontWeight.bold : FontWeight.w600,
                color: isSelected ? AppColors.surface : (weekday == 0 ? AppColors.statusCancelled : AppColors.textPrimary),
              ),
            ),
            if (muhurtas.isNotEmpty)
              Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                for (final m in muhurtas.take(3))
                  Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 1, vertical: 2),
                    decoration: BoxDecoration(color: isSelected ? AppColors.surface : m.$1.color, shape: BoxShape.circle),
                  ),
              ]),
          ]),
        ),
      ),
    );
  }

  Widget _monthMuhurtas(PanchangaData data) {
    final text = Theme.of(context).textTheme;
    final items = <(DateTime, MuhurtaType, MuhurtaDate)>[
      for (final t in data.muhurtaTypes)
        for (final d in t.dates)
          if (d.date.year == _month.year && d.date.month == _month.month) (d.date, t, d),
    ]..sort((a, b) => a.$1.compareTo(b.$1));

    return MandalaCard(
      palette: CardPalette.spiritual,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle(Icons.celebration_rounded, tr('monthMuhurta'), CardPalette.spiritual.mandala),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(tr('noMuhurta'), style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ),
        for (final (date, type, md) in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Material(
              color: _same(date, _selected) ? type.color.withValues(alpha: 0.14) : AppColors.surface.withValues(alpha: 0.85),
              borderRadius: BorderRadius.circular(14),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => _select(date),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(children: [
                    // Date "tile"
                    Container(
                      width: 46,
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(color: type.color, borderRadius: BorderRadius.circular(10)),
                      child: Column(children: [
                        Text('${date.day}', style: text.bodyLarge?.copyWith(color: AppColors.surface, fontWeight: FontWeight.bold, height: 1.1)),
                        FittedBox(
                          child: Text(Panchanga.weekdayShort(Panchanga.weekdayOf(date), _lang),
                              style: text.bodySmall?.copyWith(color: AppColors.surface, fontSize: 10, height: 1.1)),
                        ),
                      ]),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(type.name.of(_lang), style: text.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
                        if (md.start != null)
                          Text('${Panchanga.time12(md.start!)} – ${Panchanga.time12(md.end!)}',
                              style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
                      ]),
                    ),
                    Icon(Icons.chevron_right_rounded, color: type.color),
                  ]),
                ),
              ),
            ),
          ),
      ]),
    );
  }

  Widget _sectionTitle(IconData icon, String title, Color color) => Row(children: [
        IconBadge(icon, color: color, size: 34),
        const SizedBox(width: 10),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        ),
      ]);

  // ------------------------------------------------------------------ selected day

  Widget _dayHeader(PanchangaData data) {
    final text = Theme.of(context).textTheme;
    final w = Panchanga.weekdayOf(_selected);
    final muhurtas = data.muhurtasOn(_selected);
    final isToday = _isCurrentVaara(_selected, _now);

    // "Now" chips for the running vaara: current Gowri and Hora
    final nowChips = <Widget>[];
    if (isToday) {
      for (final code in const ['gowri', 'hora']) {
        final s = data.section(code);
        final slot = s?.current(_now);
        final label = slot == null ? null : s!.label(slot.labelId);
        if (label != null) {
          nowChips.add(_heroChip(
            '${s!.name.of(_lang)}: ${label.name.of(_lang)}',
            switch (label.nature) {
              'good' => AppColors.statusDelivered,
              'bad' => AppColors.statusCancelled,
              _ => AppColors.panchangaMandala,
            },
          ));
        }
      }
    }

    return MandalaCard(
      palette: CardPalette.panchanga,
      gradientBegin: Alignment.topLeft,
      gradientEnd: Alignment.bottomRight,
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          // Big date block
          Container(
            width: 64,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [BoxShadow(color: AppColors.panchangaMandala.withValues(alpha: 0.25), blurRadius: 8)],
            ),
            child: Column(children: [
              Text('${_selected.day}',
                  style: text.displayMedium?.copyWith(fontSize: 26, height: 1.0, color: AppColors.panchangaMandala, fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              FittedBox(
                child: Text(Panchanga.monthName(_selected.month, _lang),
                    style: text.bodySmall?.copyWith(fontSize: 11, color: AppColors.textSecondary)),
              ),
            ]),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(
                    Panchanga.weekdayName(w, _lang),
                    style: text.displayMedium?.copyWith(fontSize: 22, color: AppColors.textPrimary),
                  ),
                ),
                if (isToday)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                    decoration: BoxDecoration(color: AppColors.panchangaMandala, borderRadius: BorderRadius.circular(12)),
                    child: Text(tr('today'), style: text.bodySmall?.copyWith(color: AppColors.surface, fontWeight: FontWeight.bold)),
                  ),
              ]),
              Text(Panchanga.date(_selected, _lang), style: text.bodyMedium?.copyWith(color: AppColors.textPrimary.withValues(alpha: 0.75))),
            ]),
          ),
        ]),
        if (nowChips.isNotEmpty || muhurtas.isNotEmpty) ...[
          const SizedBox(height: 12),
          Wrap(spacing: 8, runSpacing: 8, children: [
            ...nowChips,
            for (final (type, md) in muhurtas)
              _heroChip(
                [
                  type.name.of(_lang),
                  if (md.start != null) '${Panchanga.time12(md.start!)} – ${Panchanga.time12(md.end!)}',
                  if (md.note != null && !md.note!.isEmpty) md.note!.of(_lang),
                ].join(' · '),
                type.color,
                icon: Icons.celebration_rounded,
              ),
          ]),
        ],
      ]),
    );
  }

  Widget _heroChip(String label, Color color, {IconData icon = Icons.circle}) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: AppColors.surface.withValues(alpha: 0.9),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: 0.6)),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: icon == Icons.circle ? 8 : 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textPrimary, fontWeight: FontWeight.w600)),
          ),
        ]),
      );

  static const _kaalaColors = {
    'rahu_kala': AppColors.statusCancelled,
    'gulika': AppColors.statusReadyForPickup,
    'yamaganda': AppColors.accent,
  };

  /// Rahu / Gulika / Yamaganda of the selected day as one time-ordered list (day and night).
  /// For today, the ones already over are left out.
  Widget _kaalaCard(PanchangaData data) {
    final text = Theme.of(context).textTheme;
    final w = Panchanga.weekdayOf(_selected);
    final hidePast = _isCurrentVaara(_selected, _now);
    final entries = <(PanchangaSection, PanchangaSlot)>[
      for (final code in const ['rahu_kala', 'gulika', 'yamaganda'])
        if (data.section(code) != null)
          for (final period in const ['day', 'night'])
            for (final slot in data.section(code)!.slotsFor(w, period))
              if (!hidePast || _now.isBefore(slot.endOn(_selected))) (data.section(code)!, slot),
    ]..sort((a, b) => a.$2.startOn(_selected).compareTo(b.$2.startOn(_selected)));

    return MandalaCard(
      palette: CardPalette.navagraha,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _sectionTitle(Icons.do_not_disturb_on_rounded, tr('kaala'), AppColors.statusCancelled),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(tr('allOver'), style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ),
        for (final (s, slot) in entries) _kaalaRow(s, slot),
      ]),
    );
  }

  Widget _kaalaRow(PanchangaSection s, PanchangaSlot slot) {
    final text = Theme.of(context).textTheme;
    final color = _kaalaColors[s.code] ?? AppColors.textSecondary;
    final active = _isActive(slot);
    final note = _noteOf(s, slot, _lang);
    final open = note != null && _openNotes.contains(slot.id);
    final row = Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.fromLTRB(0, 0, 10, 0),
      decoration: BoxDecoration(
        color: active ? AppColors.statusCancelledBg : AppColors.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: active ? AppColors.statusCancelled : AppColors.surface, width: active ? 1.4 : 1),
      ),
      child: IntrinsicHeight(
        child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Container(
            width: 5,
            decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.horizontal(left: Radius.circular(12))),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(s.name.of(_lang), maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: color)),
                Text(
                  '${slot.period == 'night' ? '☾ ${tr('night')}' : '☀ ${tr('day')}'}${slot.startNextDay ? ' · ${tr('nextDay')}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(fontSize: 11, color: AppColors.textMuted),
                ),
              ]),
            ),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.end, mainAxisAlignment: MainAxisAlignment.center, children: [
            Text(Panchanga.rangeShort(slot), style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            if (active)
              Text(tr('now'), style: text.bodySmall?.copyWith(fontSize: 11, color: AppColors.statusCancelled, fontWeight: FontWeight.bold)),
          ]),
          if (note != null) _NoteArrow(open: open, color: color),
        ]),
      ),
    );
    if (note == null) return row;
    return _NoteAccordion(
      row: row,
      note: note,
      open: open,
      color: color,
      onTap: () => setState(() => open ? _openNotes.remove(slot.id) : _openNotes.add(slot.id)),
    );
  }

  bool _isActive(PanchangaSlot slot) {
    final st = slot.startOn(_selected);
    final en = slot.endOn(_selected);
    return !_now.isBefore(st) && _now.isBefore(en);
  }

  // ------------------------------------------------------------------ reminders

  Future<void> _openReminders(PanchangaData data) => showPanchangaReminders(context);
}

/// Opens the Panchanga "Reminders" sheet (which timings notify, quiet night, on-time delivery).
/// Used by the bell on the Panchanga screen and by Profile → Notifications.
/// Downloads the Panchanga data first if this phone does not have it yet.
Future<void> showPanchangaReminders(BuildContext context) async {
  final langCode = context.locale.languageCode;
  final lang = ['en', 'kn', 'hi'].contains(langCode) ? langCode : 'en';
  var data = PanchangaRepository.data.value;
  if (data == null) {
    await PanchangaRepository.sync(force: true);
    data = PanchangaRepository.data.value;
  }
  if (!context.mounted) return;
  if (data == null) {
    const msg = {
      'en': 'Could not load the panchanga. Check your internet connection.',
      'kn': 'ಪಂಚಾಂಗ ಲೋಡ್ ಆಗಲಿಲ್ಲ. ಇಂಟರ್ನೆಟ್ ಪರಿಶೀಲಿಸಿ.',
      'hi': 'पंचांग लोड नहीं हुआ। इंटरनेट जांचें।',
    };
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg[lang]!)));
    return;
  }
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
    builder: (_) => _RemindersSheet(data: data!, lang: lang),
  );
}

/// True when [date] is the vaara running now (the Hindu day changes at 6 AM): its finished timings are hidden.
bool _isCurrentVaara(DateTime date, DateTime now) {
  final v = Panchanga.vaaraDate(now);
  return v.year == date.year && v.month == date.month && v.day == date.day;
}

/// The note written in the admin panel for this timing (the same text its notification shows), or null.
String? _noteOf(PanchangaSection section, PanchangaSlot slot, String lang) {
  final note = section.label(slot.labelId)?.notifyBody?.of(lang).trim() ?? '';
  return note.isEmpty ? null : note;
}

class _NoteArrow extends StatelessWidget {
  final bool open;
  final Color color;
  const _NoteArrow({required this.open, required this.color});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 6),
        child: Center(
          child: AnimatedRotation(
            turns: open ? 0.5 : 0,
            duration: const Duration(milliseconds: 180),
            child: Icon(Icons.expand_more_rounded, size: 20, color: color),
          ),
        ),
      );
}

/// A timing row that opens its note when tapped.
class _NoteAccordion extends StatelessWidget {
  final Widget row;
  final String note;
  final bool open;
  final Color color;
  final VoidCallback onTap;
  const _NoteAccordion({required this.row, required this.note, required this.open, required this.color, required this.onTap});

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          row,
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            alignment: Alignment.topCenter,
            child: !open
                ? const SizedBox(width: double.infinity)
                : Container(
                    margin: const EdgeInsets.only(bottom: 4),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.surface.withValues(alpha: 0.88),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: color.withValues(alpha: 0.35)),
                    ),
                    child: Text(note, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textPrimary, height: 1.4)),
                  ),
          ),
        ]),
      );
}

/// Gowri / Hora / Dina Muhurta for the selected day, with a Day / Night switch and the running slot highlighted.
/// For today, timings that are already over are not shown.
class _SlotsCard extends StatefulWidget {
  final PanchangaSection section;
  final DateTime date;
  final DateTime now;
  final String lang;
  final String Function(String) tr;

  const _SlotsCard({required this.section, required this.date, required this.now, required this.lang, required this.tr});

  @override
  State<_SlotsCard> createState() => _SlotsCardState();
}

class _SlotsCardState extends State<_SlotsCard> {
  String? _period;
  bool _showInfo = false;
  final Set<int> _openNotes = {};

  bool get _hidePast => _isCurrentVaara(widget.date, widget.now);

  List<PanchangaSlot> _visible(String period) {
    final all = widget.section.slotsFor(Panchanga.weekdayOf(widget.date), period);
    if (!_hidePast) return all;
    return all.where((s) => widget.now.isBefore(s.endOn(widget.date))).toList();
  }

  /// Day, unless all of today's day timings are over.
  String _defaultPeriod() => _visible('day').isEmpty ? 'night' : 'day';

  @override
  void didUpdateWidget(covariant _SlotsCard old) {
    super.didUpdateWidget(old);
    if (old.date != widget.date) _period = null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final s = widget.section;
    final period = _period ?? _defaultPeriod();
    final slots = _visible(period);
    final description = s.description;

    final (palette, icon) = switch (s.code) {
      'gowri' => (CardPalette.astrology, Icons.brightness_5_rounded),
      'hora' => (CardPalette.chandrodaya, Icons.public_rounded),
      _ => (CardPalette.rashi, Icons.hourglass_bottom_rounded),
    };

    Widget toggle(String value, String label) {
      final on = period == value;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _period = value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(vertical: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: on ? palette.mandala : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(label,
                style: text.bodySmall?.copyWith(fontWeight: FontWeight.bold, color: on ? AppColors.surface : AppColors.textSecondary)),
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: MandalaCard(
        palette: palette,
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            IconBadge(icon, color: palette.mandala, size: 34),
            const SizedBox(width: 10),
            Expanded(
              child: Text(s.name.of(widget.lang), style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            ),
            if (description != null && !description.isEmpty)
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(_showInfo ? Icons.info : Icons.info_outline, size: 20, color: palette.mandala),
                onPressed: () => setState(() => _showInfo = !_showInfo),
              ),
          ]),
          if (_showInfo && description != null)
            Container(
              margin: const EdgeInsets.only(top: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: AppColors.surface.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(12)),
              child: Text(description.of(widget.lang), style: text.bodySmall?.copyWith(color: AppColors.textPrimary)),
            ),
          const SizedBox(height: 10),
          // Day / Night pill switch
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(color: AppColors.surface.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(22)),
            child: Row(children: [
              toggle('day', '☀  ${widget.tr('day')}'),
              toggle('night', '☾  ${widget.tr('night')}'),
            ]),
          ),
          const SizedBox(height: 8),
          if (slots.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(widget.tr('allOver'), style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
            ),
          for (final slot in slots) _row(slot, palette.mandala),
        ]),
      ),
    );
  }

  Widget _row(PanchangaSlot slot, Color accent) {
    final text = Theme.of(context).textTheme;
    final label = widget.section.label(slot.labelId);
    final st = slot.startOn(widget.date);
    final en = slot.endOn(widget.date);
    final active = !widget.now.isBefore(st) && widget.now.isBefore(en);
    final (fg, bg) = switch (label?.nature) {
      'good' => (AppColors.statusDelivered, AppColors.statusDeliveredBg),
      'bad' => (AppColors.statusCancelled, AppColors.statusCancelledBg),
      _ => (AppColors.textSecondary, AppColors.background),
    };

    final note = _noteOf(widget.section, slot, widget.lang);
    final open = note != null && _openNotes.contains(slot.id);
    final row = Container(
      margin: const EdgeInsets.symmetric(vertical: 3),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: active ? AppColors.surface : AppColors.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: active ? accent : AppColors.surface, width: active ? 1.8 : 1),
        boxShadow: active ? [BoxShadow(color: accent.withValues(alpha: 0.25), blurRadius: 8)] : null,
      ),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(Panchanga.range(slot), style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
            if (slot.startNextDay)
              Text(widget.tr('nextDay'), style: text.bodySmall?.copyWith(fontSize: 10, color: AppColors.textMuted)),
          ]),
        ),
        if (active)
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(10)),
              child: Text(widget.tr('now'), style: text.bodySmall?.copyWith(color: AppColors.surface, fontWeight: FontWeight.bold, fontSize: 11)),
            ),
          ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(12), border: Border.all(color: fg.withValues(alpha: 0.5))),
          child: Text(label?.name.of(widget.lang) ?? '—', style: text.bodySmall?.copyWith(color: fg, fontWeight: FontWeight.bold)),
        ),
        if (note != null) _NoteArrow(open: open, color: accent),
      ]),
    );
    if (note == null) return row;
    return _NoteAccordion(
      row: row,
      note: note,
      open: open,
      color: accent,
      onTap: () => setState(() => open ? _openNotes.remove(slot.id) : _openNotes.add(slot.id)),
    );
  }
}

/// Which sections send reminders (1 minute before), quiet night hours and on-time delivery.
class _RemindersSheet extends StatefulWidget {
  final PanchangaData data;
  final String lang;

  const _RemindersSheet({required this.data, required this.lang});

  @override
  State<_RemindersSheet> createState() => _RemindersSheetState();
}

class _RemindersSheetState extends State<_RemindersSheet> with WidgetsBindingObserver {
  Set<String> _enabled = {};
  bool _quiet = true;
  bool _allowed = false;
  bool _exact = false;
  bool _busy = false;

  static const Map<String, Map<String, String>> _t = {
    'title': {'en': 'Reminders', 'kn': 'ಜ್ಞಾಪನೆಗಳು', 'hi': 'अनुस्मारक'},
    'sub': {
      'en': 'A notification 1 minute before each timing starts.',
      'kn': 'ಪ್ರತಿ ಸಮಯ ಆರಂಭವಾಗುವ 1 ನಿಮಿಷ ಮೊದಲು ಸೂಚನೆ.',
      'hi': 'हर समय शुरू होने से 1 मिनट पहले सूचना।'
    },
    'quiet': {'en': 'No reminders from 10 PM to 6 AM', 'kn': 'ರಾತ್ರಿ 10 ರಿಂದ ಬೆಳಿಗ್ಗೆ 6 ರವರೆಗೆ ಜ್ಞಾಪನೆ ಬೇಡ', 'hi': 'रात 10 से सुबह 6 तक अनुस्मारक नहीं'},
    'blocked': {
      'en': 'Notifications are off for this app. Allow them to get reminders.',
      'kn': 'ಈ ಆ್ಯಪ್‌ಗೆ ಸೂಚನೆಗಳು ಆಫ್ ಆಗಿವೆ. ಜ್ಞಾಪನೆ ಪಡೆಯಲು ಅನುಮತಿಸಿ.',
      'hi': 'इस ऐप की सूचनाएं बंद हैं। अनुस्मारक के लिए अनुमति दें।'
    },
    'allow': {'en': 'Allow notifications', 'kn': 'ಸೂಚನೆಗಳನ್ನು ಅನುಮತಿಸಿ', 'hi': 'सूचनाओं की अनुमति दें'},
    'exactOff': {
      'en': 'Reminders may arrive a few minutes late. Allow "Alarms & reminders" for on-time reminders.',
      'kn': 'ಜ್ಞಾಪನೆಗಳು ಕೆಲವು ನಿಮಿಷ ತಡವಾಗಬಹುದು. ಸರಿಯಾದ ಸಮಯಕ್ಕೆ "Alarms & reminders" ಅನುಮತಿಸಿ.',
      'hi': 'अनुस्मारक कुछ मिनट देर से आ सकते हैं। सही समय के लिए "Alarms & reminders" अनुमति दें।'
    },
    'exactOn': {'en': 'On-time reminders are on.', 'kn': 'ಸರಿಯಾದ ಸಮಯದ ಜ್ಞಾಪನೆ ಆನ್ ಆಗಿದೆ.', 'hi': 'समय पर अनुस्मारक चालू हैं।'},
    'openSettings': {'en': 'Open setting', 'kn': 'ಸೆಟ್ಟಿಂಗ್ ತೆರೆಯಿರಿ', 'hi': 'सेटिंग खोलें'},
    'many': {
      'en': 'Hora and Dina Muhurta send many reminders a day.',
      'kn': 'ಹೋರಾ ಮತ್ತು ದಿನ ಮುಹೂರ್ತ ದಿನಕ್ಕೆ ಹಲವು ಜ್ಞಾಪನೆಗಳನ್ನು ಕಳುಹಿಸುತ್ತವೆ.',
      'hi': 'होरा और दिन मुहूर्त दिन में कई अनुस्मारक भेजते हैं।'
    },
  };

  String tr(String k) => _t[k]?[widget.lang] ?? _t[k]?['en'] ?? k;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _load();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _load(); // back from system settings
  }

  Future<void> _load() async {
    final enabled = await PanchangaNotifications.enabledSections(widget.data);
    final quiet = await PanchangaNotifications.quietNight();
    final allowed = await PanchangaNotifications.notificationsAllowed();
    final exact = await PanchangaNotifications.exactAllowed();
    if (!mounted) return;
    setState(() {
      _enabled = enabled;
      _quiet = quiet;
      _allowed = allowed;
      _exact = exact;
    });
    await PanchangaNotifications.rescheduleIfNeeded(widget.data, widget.lang);
  }

  Future<void> _toggle(String code, bool on) async {
    setState(() => _busy = true);
    if (on && !_allowed) {
      _allowed = await PanchangaNotifications.requestPermission(); // standard Android dialog
    }
    await PanchangaNotifications.setSectionEnabled(widget.data, code, on, widget.lang);
    await _load();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            Text(tr('title'), style: text.displayMedium?.copyWith(fontSize: 18)),
            const SizedBox(height: 4),
            Text(tr('sub'), style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
            if (!_allowed) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: AppColors.statusAcceptedBg, borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(tr('blocked'), style: text.bodySmall?.copyWith(color: AppColors.textPrimary)),
                  TextButton(
                    onPressed: () async {
                      await PanchangaNotifications.requestPermission();
                      await _load();
                    },
                    child: Text(tr('allow')),
                  ),
                ]),
              ),
            ],
            const SizedBox(height: 8),
            for (final s in widget.data.sections)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _enabled.contains(s.code),
                onChanged: _busy ? null : (v) => _toggle(s.code, v),
                title: Text(s.name.of(widget.lang), style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                subtitle: (s.code == 'hora' || s.code == 'dina_muhurta')
                    ? Text(tr('many'), style: text.bodySmall?.copyWith(color: AppColors.textMuted))
                    : null,
                activeThumbColor: AppColors.primary,
              ),
            const Divider(color: AppColors.border),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _quiet,
              onChanged: _busy
                  ? null
                  : (v) async {
                      await PanchangaNotifications.setQuietNight(widget.data, v, widget.lang);
                      await _load();
                    },
              title: Text(tr('quiet'), style: text.bodyMedium),
              activeThumbColor: AppColors.primary,
            ),
            const SizedBox(height: 4),
            Row(children: [
              Icon(_exact ? Icons.check_circle_outline : Icons.schedule, size: 18, color: _exact ? AppColors.statusDelivered : AppColors.textMuted),
              const SizedBox(width: 8),
              Expanded(child: Text(_exact ? tr('exactOn') : tr('exactOff'), style: text.bodySmall?.copyWith(color: AppColors.textSecondary))),
              if (!_exact) TextButton(onPressed: PanchangaNotifications.requestExact, child: Text(tr('openSettings'))),
            ]),
          ]),
        ),
      ),
    );
  }
}
