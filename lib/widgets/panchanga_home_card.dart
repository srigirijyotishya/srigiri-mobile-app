import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../models/panchanga_model.dart';
import '../screens/panchanga/panchanga_screen.dart';
import '../services/panchanga_repository.dart';
import '../utils/app_colors.dart';

/// Home "Today's Panchanga" hero card (floats where the Navagraha banner used to be).
/// Saffron gradient + mandala watermarks like the service cards, and three tiles:
/// current Gowri, the next Rahu Kala and the next Vivaha / Grihapravesha date. Updates every minute.
class PanchangaHomeCard extends StatefulWidget {
  const PanchangaHomeCard({super.key});

  /// Fixed height so the Home screen can float the card over the curved sheet.
  static double heightFor(BuildContext context) => MediaQuery.of(context).size.width >= 600 ? 186 : 178;

  @override
  State<PanchangaHomeCard> createState() => _PanchangaHomeCardState();
}

class _PanchangaHomeCardState extends State<PanchangaHomeCard> {
  DateTime _now = DateTime.now();
  Timer? _tick;

  static const Map<String, Map<String, String>> _t = {
    'title': {'en': "Today's Panchanga", 'kn': 'ಇಂದಿನ ಪಂಚಾಂಗ', 'hi': 'आज का पंचांग'},
    'gowri': {'en': 'Sri Giri Panchanga', 'kn': 'ಶ್ರೀ ಗಿರಿ ಪಂಚಾಂಗ', 'hi': 'श्री गिरि पंचांग'},
    'until': {'en': 'till', 'kn': 'ವರೆಗೆ', 'hi': 'तक'},
    'rahu': {'en': 'Rahu Kala', 'kn': 'ರಾಹು ಕಾಲ', 'hi': 'राहु काल'},
    'now': {'en': 'Now', 'kn': 'ಈಗ', 'hi': 'अभी'},
    'today': {'en': 'Today', 'kn': 'ಇಂದು', 'hi': 'आज'},
    'tonight': {'en': 'Tonight', 'kn': 'ಇಂದು ರಾತ್ರಿ', 'hi': 'आज रात'},
    'tomorrow': {'en': 'Tomorrow', 'kn': 'ನಾಳೆ', 'hi': 'कल'},
    'next': {'en': 'Muhurta', 'kn': 'ಮುಹೂರ್ತ', 'hi': 'मुहूर्त'},
    'open': {'en': 'Calendar & timings', 'kn': 'ಕ್ಯಾಲೆಂಡರ್ ಮತ್ತು ಸಮಯಗಳು', 'hi': 'कैलेंडर और समय'},
    'tap': {'en': 'Tap to load', 'kn': 'ತೆರೆಯಲು ಒತ್ತಿ', 'hi': 'खोलने के लिए दबाएं'},
  };

  String get _lang {
    final l = context.locale.languageCode;
    return ['en', 'kn', 'hi'].contains(l) ? l : 'en';
  }

  String tr(String k) => _t[k]?[_lang] ?? _t[k]?['en'] ?? k;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(minutes: 1), (_) => setState(() => _now = DateTime.now()));
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  void _open() => Navigator.push(context, MaterialPageRoute(builder: (_) => const PanchangaScreen()));

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<PanchangaData?>(
      valueListenable: PanchangaRepository.data,
      builder: (_, data, _) => _card(data),
    );
  }

  /// Next Rahu Kala that has not ended yet: today's day one, tonight's, else tomorrow's day one.
  (PanchangaSlot, DateTime vaara, String when)? _nextRahu(PanchangaSection rahu) {
    final vaara = Panchanga.vaaraDate(_now);
    final candidates = [
      (vaara, 'day', 'today'),
      (vaara, 'night', 'tonight'),
      (vaara.add(const Duration(days: 1)), 'day', 'tomorrow'),
    ];
    for (final (date, period, whenKey) in candidates) {
      final slots = rahu.slotsFor(Panchanga.weekdayOf(date), period);
      if (slots.isEmpty) continue;
      final s = slots.first;
      if (_now.isBefore(s.endOn(date))) {
        return (s, date, !_now.isBefore(s.startOn(date)) ? 'now' : whenKey);
      }
    }
    return null;
  }

  Widget _card(PanchangaData? data) {
    final text = Theme.of(context).textTheme;
    final vaara = Panchanga.vaaraDate(_now);
    final w = Panchanga.weekdayOf(vaara);
    final tiles = <Widget>[];

    if (data != null) {
      // 1. Gowri now
      final gowri = data.section('gowri');
      final g = gowri?.current(_now);
      final gl = g == null ? null : gowri!.label(g.labelId);
      if (g != null && gl != null) {
        tiles.add(_tile(
          icon: Icons.brightness_5_rounded,
          label: tr('gowri'),
          value: gl.name.of(_lang),
          sub: '${Panchanga.time12(g.end)} ${tr('until')}',
          accent: switch (gl.nature) {
            'good' => AppColors.statusDelivered,
            'bad' => AppColors.statusCancelled,
            _ => AppColors.panchangaMandala,
          },
        ));
      }

      // 2. Next Rahu Kala (past ones are skipped)
      final rahu = data.section('rahu_kala');
      final r = rahu == null ? null : _nextRahu(rahu);
      if (r != null) {
        final (slot, _, whenKey) = r;
        tiles.add(_tile(
          icon: Icons.do_not_disturb_on_rounded,
          label: tr('rahu'),
          value: Panchanga.rangeShort(slot),
          sub: tr(whenKey),
          accent: AppColors.statusCancelled,
          highlight: whenKey == 'now',
        ));
      }

      // 3. Next muhurta date
      final today = DateTime(_now.year, _now.month, _now.day);
      (DateTime, MuhurtaType)? next;
      for (final t in data.muhurtaTypes) {
        for (final d in t.dates) {
          if (!d.date.isBefore(today) && (next == null || d.date.isBefore(next.$1))) next = (d.date, t);
        }
      }
      if (next != null) {
        tiles.add(_tile(
          icon: Icons.event_available_rounded,
          label: tr('next'),
          value: '${next.$1.day} ${Panchanga.monthName(next.$1.month, _lang)}',
          sub: next.$2.name.of(_lang),
          accent: next.$2.color,
        ));
      }
    }

    return GestureDetector(
      onTap: _open,
      child: Container(
        height: PanchangaHomeCard.heightFor(context),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [AppColors.panchangaGradientStart, AppColors.panchangaGradientMid, AppColors.panchangaGradientEnd],
          ),
          boxShadow: [BoxShadow(color: AppColors.panchangaMandala.withValues(alpha: 0.25), blurRadius: 18, offset: const Offset(0, 8))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(children: [
          // Mandala watermark in the bottom-left corner, as on the service cards
          Positioned(left: -35, bottom: -35, child: _mandala(185, 0.40)),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
            child: Column(children: [
              // Header
              Row(children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surface.withValues(alpha: 0.85),
                    boxShadow: [BoxShadow(color: AppColors.panchangaMandala.withValues(alpha: 0.25), blurRadius: 6)],
                  ),
                  child: const Icon(Icons.wb_twilight_rounded, color: AppColors.panchangaMandala, size: 24),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(
                      tr('title'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyLarge?.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary, height: 1.2),
                    ),
                    Text(
                      '${Panchanga.weekdayName(w, _lang)} · ${Panchanga.date(DateTime(_now.year, _now.month, _now.day), _lang)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodySmall?.copyWith(color: AppColors.textPrimary.withValues(alpha: 0.75), height: 1.2),
                    ),
                  ]),
                ),
                const SizedBox(width: 8),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: AppColors.serviceCardButtonBg,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.serviceCardButtonBorder, width: 1.2),
                  ),
                  child: const Icon(Icons.arrow_forward_rounded, size: 17, color: AppColors.serviceCardButtonIcon),
                ),
              ]),
              const SizedBox(height: 10),
              // Tiles
              Expanded(
                child: tiles.isEmpty
                    ? Container(
                        width: double.infinity,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: AppColors.surface.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(14)),
                        child: Text(
                          data == null ? tr('tap') : tr('open'),
                          style: text.bodyMedium?.copyWith(color: AppColors.panchangaMandala, fontWeight: FontWeight.bold),
                        ),
                      )
                    : Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        for (var i = 0; i < tiles.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(child: tiles[i]),
                        ],
                      ]),
              ),
            ]),
          ),
        ]),
      ),
    );
  }

  Widget _mandala(double size, double alpha) => IgnorePointer(
        child: Image.asset(
          'assets/images/mandal.png',
          width: size,
          height: size,
          color: AppColors.panchangaMandala.withValues(alpha: alpha),
          colorBlendMode: BlendMode.srcIn,
        ),
      );

  Widget _tile({
    required IconData icon,
    required String label,
    required String value,
    required String sub,
    required Color accent,
    bool highlight = false,
  }) {
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(9, 8, 8, 8),
      decoration: BoxDecoration(
        color: highlight ? AppColors.statusCancelledBg : AppColors.surface.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlight ? accent : AppColors.surface, width: highlight ? 1.4 : 1),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Row(children: [
          Icon(icon, size: 14, color: accent),
          const SizedBox(width: 4),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.bodySmall?.copyWith(fontSize: 11, color: AppColors.textSecondary, height: 1.2),
            ),
          ),
        ]),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(value, maxLines: 1, style: text.bodyMedium?.copyWith(fontWeight: FontWeight.bold, color: accent, height: 1.2)),
        ),
        Text(
          sub,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: text.bodySmall?.copyWith(
            fontSize: 11,
            color: highlight ? accent : AppColors.textPrimary,
            fontWeight: highlight ? FontWeight.bold : FontWeight.w500,
            height: 1.2,
          ),
        ),
      ]),
    );
  }
}
