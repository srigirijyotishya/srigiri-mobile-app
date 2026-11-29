import 'package:flutter_test/flutter_test.dart';
import 'package:srigiri/models/panchanga_model.dart';

/// Vaara rules: the Hindu day changes at sunrise (6 AM in the book); night timings after midnight
/// fall on the next calendar date but belong to the previous vaara.
void main() {
  final data = PanchangaData.fromJson({
    'version': 3,
    'sections': [
      {
        'code': 'rahu_kala',
        'name': {'en': 'Rahu Kala', 'kn': 'ರಾಹು ಕಾಲ'},
        'per_weekday': true,
        'default_notify': true,
        'labels': [
          {'id': 11, 'code': 'rahu_kala', 'name': {'en': 'Rahu Kala'}, 'nature': 'bad'},
        ],
        'slots': [
          // Monday (1) day 07:30–09:00 and Monday night 03:00–04:30 (= Tuesday early morning)
          {'id': 1, 'label_id': 11, 'weekday': 1, 'period': 'day', 'start': '07:30', 'end': '09:00', 'start_next_day': false, 'end_next_day': false},
          {'id': 2, 'label_id': 11, 'weekday': 1, 'period': 'night', 'start': '03:00', 'end': '04:30', 'start_next_day': true, 'end_next_day': true},
          // Wednesday (3) night 22:30–00:00 (ends exactly at midnight)
          {'id': 3, 'label_id': 11, 'weekday': 3, 'period': 'night', 'start': '22:30', 'end': '00:00', 'start_next_day': false, 'end_next_day': true},
        ],
      },
      {
        'code': 'dina_muhurta',
        'name': {'en': 'Dina Muhurta'},
        'per_weekday': false,
        'default_notify': false,
        'labels': [
          {'id': 50, 'code': 'm22', 'name': {'en': 'Agni'}, 'nature': 'neutral'},
          {'id': 51, 'code': 'm01', 'name': {'en': 'Shiva'}, 'nature': 'neutral'},
        ],
        'slots': [
          {'id': 10, 'label_id': 51, 'weekday': null, 'period': 'day', 'start': '07:00', 'end': '07:46', 'start_next_day': false, 'end_next_day': false},
          {'id': 11, 'label_id': 50, 'weekday': null, 'period': 'night', 'start': '23:24', 'end': '00:15', 'start_next_day': false, 'end_next_day': true},
        ],
      },
    ],
    'muhurta_types': [
      {
        'code': 'vivaha',
        'name': {'en': 'Vivaha'},
        'color': '#C2185B',
        'dates': [
          {'date': '2026-12-02', 'start': null, 'end': null, 'note': null},
        ],
      },
    ],
  });

  final rahu = data.section('rahu_kala')!;
  final muhurta = data.section('dina_muhurta')!;

  test('vaara changes at 6 AM, not midnight', () {
    expect(Panchanga.vaaraDate(DateTime(2026, 12, 1, 5, 59)), DateTime(2026, 11, 30)); // Tue 05:59 → still Monday
    expect(Panchanga.vaaraDate(DateTime(2026, 12, 1, 6, 0)), DateTime(2026, 12, 1));
    expect(Panchanga.weekdayOf(DateTime(2026, 11, 29)), 0); // Sunday
    expect(Panchanga.weekdayOf(DateTime(2026, 11, 30)), 1); // Monday
  });

  test('Monday-night Rahu 03:00 falls on Tuesday morning', () {
    final slot = rahu.slots.firstWhere((s) => s.id == 2);
    final monday = DateTime(2026, 11, 30);
    expect(slot.startOn(monday), DateTime(2026, 12, 1, 3, 0));
    expect(slot.endOn(monday), DateTime(2026, 12, 1, 4, 30));
  });

  test('current() finds the after-midnight slot of the previous vaara', () {
    expect(rahu.current(DateTime(2026, 12, 1, 3, 30))?.id, 2); // Tuesday 03:30 → Monday-night Rahu
    expect(rahu.current(DateTime(2026, 11, 30, 8, 0))?.id, 1); // Monday 08:00
    expect(rahu.current(DateTime(2026, 11, 30, 10, 0)), isNull);
  });

  test('slot ending at midnight and daily muhurta crossing midnight', () {
    final wed = rahu.slots.firstWhere((s) => s.id == 3);
    final wednesday = DateTime(2026, 12, 2);
    expect(wed.endOn(wednesday), DateTime(2026, 12, 3, 0, 0));
    expect(rahu.current(DateTime(2026, 12, 2, 23, 59))?.id, 3);
    expect(muhurta.current(DateTime(2026, 12, 6, 0, 5))?.id, 11); // Sunday 00:05 → Saturday-night Agni
  });

  test('night slots sort after evening ones; muhurta dates found', () {
    expect(muhurta.slotsFor(0, 'night').map((s) => s.id), [11]);
    expect(data.muhurtasOn(DateTime(2026, 12, 2)).length, 1);
    expect(data.muhurtasOn(DateTime(2026, 12, 3)), isEmpty);
    expect(Panchanga.time12('00:15'), '12:15 AM');
    expect(Panchanga.time12('16:30'), '4:30 PM');
  });
}
