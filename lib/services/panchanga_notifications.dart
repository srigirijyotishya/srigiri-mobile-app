import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models/panchanga_model.dart';
import 'panchanga_repository.dart';

/// Local (on-device) panchanga reminders — Android only, no server push.
///
/// Each enabled timing becomes a weekly repeating notification (daily for sections that are the same
/// every day), 1 minute before it starts, in India time. Night timings after midnight are scheduled on
/// the next calendar day. Rescheduled whenever the data, the language or the user's choices change.
class PanchangaNotifications {
  static final _plugin = FlutterLocalNotificationsPlugin();
  static bool _ready = false;
  static late tz.Location _ist;

  static const _channelId = 'panchanga_reminders';
  static const _minutesBefore = 1;
  static const _maxScheduled = 450; // Android allows ~500 alarms per app

  static const _kInitialised = 'pn_initialised';
  static const _kSections = 'pn_sections';
  static const _kQuietNight = 'pn_quiet_night';
  static const _kScheduledKey = 'pn_scheduled_key';
  static const _kAskedOnLaunch = 'pn_asked_on_launch';
  static const _kRahuDefaultDone = 'pn_rahu_default_done';
  static const _rahu = 'rahu_kala';

  static bool get supported => !kIsWeb && Platform.isAndroid;

  static AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static Future<void> init() async {
    if (_ready || !supported) return;
    tzdata.initializeTimeZones();
    _ist = tz.getLocation('Asia/Kolkata'); // timings in the book are Indian time
    await _plugin.initialize(
      settings: const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    _ready = true;
  }

  // ------------------------------------------------------------------ user choices

  /// Sections with reminders on. First run: Rahu Kala + the sections marked "on by default" in the admin panel.
  static Future<Set<String>> enabledSections(PanchangaData data) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kInitialised) != true) {
      return data.sections.where((s) => s.defaultNotify || s.code == _rahu).map((s) => s.code).toSet();
    }
    return (prefs.getStringList(_kSections) ?? const []).toSet();
  }

  /// Rahu Kala is switched on once, when notifications are first allowed. A phone that already had
  /// reminders scheduled keeps the user's own choice, and switching it off later is respected.
  static Future<void> _enableRahuOnce() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kRahuDefaultDone) == true) return;
    final firstTime = prefs.getString(_kScheduledKey) == null;
    if (firstTime && prefs.getBool(_kInitialised) == true) {
      final set = (prefs.getStringList(_kSections) ?? const <String>[]).toSet()..add(_rahu);
      await prefs.setStringList(_kSections, set.toList());
    }
    await prefs.setBool(_kRahuDefaultDone, true);
  }

  static Future<void> setSectionEnabled(PanchangaData data, String code, bool on, String lang) async {
    final prefs = await SharedPreferences.getInstance();
    final set = await enabledSections(data);
    on ? set.add(code) : set.remove(code);
    await prefs.setBool(_kInitialised, true);
    await prefs.setStringList(_kSections, set.toList());
    await reschedule(data, lang);
  }

  /// When on (default), no reminders between 10 PM and 6 AM.
  static Future<bool> quietNight() async => (await SharedPreferences.getInstance()).getBool(_kQuietNight) ?? true;

  static Future<void> setQuietNight(PanchangaData data, bool on, String lang) async {
    await (await SharedPreferences.getInstance()).setBool(_kQuietNight, on);
    await reschedule(data, lang);
  }

  // ------------------------------------------------------------------ permissions

  static Future<bool> notificationsAllowed() async {
    if (!supported) return false;
    await init();
    return await _android?.areNotificationsEnabled() ?? false;
  }

  /// Standard Android 13+ system dialog.
  static Future<bool> requestPermission() async {
    if (!supported) return false;
    await init();
    return await _android?.requestNotificationsPermission() ?? false;
  }

  /// Asked once, the first time the Home screen opens (standard Android dialog; Android 12 and
  /// below have no dialog). Then the reminders are scheduled with the freshly granted permission.
  static Future<void> askOnFirstLaunch(String lang) async {
    if (!supported) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_kAskedOnLaunch) == true) return;
    await prefs.setBool(_kAskedOnLaunch, true);
    await requestPermission();
    final data = PanchangaRepository.data.value;
    if (data != null) await reschedule(data, lang);
  }

  static Future<bool> exactAllowed() async {
    if (!supported) return false;
    await init();
    return await _android?.canScheduleExactNotifications() ?? false;
  }

  /// Opens the system "Alarms & reminders" setting so reminders can arrive exactly on time.
  static Future<void> requestExact() async {
    if (!supported) return;
    await init();
    await _android?.requestExactAlarmsPermission();
  }

  // ------------------------------------------------------------------ scheduling

  /// Reschedule only if data / language / choices changed since the last time.
  static Future<void> rescheduleIfNeeded(PanchangaData data, String lang) async {
    if (!supported) return;
    final key = await _stateKey(data, lang);
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_kScheduledKey) == key) return;
    await reschedule(data, lang);
  }

  static Future<String> _stateKey(PanchangaData data, String lang) async {
    final sections = (await enabledSections(data)).toList()..sort();
    return 'v${data.version}|$lang|${sections.join(',')}|${await quietNight()}|${await exactAllowed()}|${await notificationsAllowed()}';
  }

  static Future<void> reschedule(PanchangaData data, String lang) async {
    if (!supported) return;
    try {
      await init();
      await _plugin.cancelAll();
      if (!await notificationsAllowed()) {
        // Nothing is scheduled now: forget the old state, so allowing later always schedules again
        // (also after a reinstall, where Android restores the saved settings but not the alarms)
        await (await SharedPreferences.getInstance()).remove(_kScheduledKey);
        return;
      }
      await _enableRahuOnce();

      final enabled = await enabledSections(data);
      final quiet = await quietNight();
      final mode = await exactAllowed() ? AndroidScheduleMode.exactAllowWhileIdle : AndroidScheduleMode.inexactAllowWhileIdle;
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName(lang),
          channelDescription: _channelDescription(lang),
          importance: Importance.high,
          priority: Priority.high,
          category: AndroidNotificationCategory.reminder,
        ),
      );

      var count = 0;
      for (final section in data.sections) {
        if (!enabled.contains(section.code)) continue;
        for (final slot in section.slots) {
          if (count >= _maxScheduled) break;
          final label = section.label(slot.labelId);
          if (label == null) continue;

          // Reminder time-of-day and calendar weekday (night slots after midnight → next day)
          final p = slot.start.split(':');
          var minutes = int.parse(p[0]) * 60 + int.parse(p[1]) - _minutesBefore;
          var dayShift = slot.startNextDay ? 1 : 0;
          if (minutes < 0) {
            minutes += 1440;
            dayShift -= 1;
          }
          final hour = minutes ~/ 60;
          final minute = minutes % 60;
          if (quiet && (hour >= 22 || hour < 6)) continue;

          final title = (label.notifyTitle != null && !label.notifyTitle!.isEmpty)
              ? label.notifyTitle!.of(lang)
              : '${label.name.of(lang)} · ${section.name.of(lang)}';
          final when = '${Panchanga.range(slot)} · ${_startsIn(lang)}';
          final body = (label.notifyBody != null && !label.notifyBody!.isEmpty) ? '$when\n${label.notifyBody!.of(lang)}' : when;

          final weekly = slot.weekday != null;
          await _plugin.zonedSchedule(
            id: slot.id,
            title: title,
            body: body,
            scheduledDate: _next(weekly ? (slot.weekday! + dayShift) % 7 : null, hour, minute),
            notificationDetails: details,
            androidScheduleMode: mode,
            matchDateTimeComponents: weekly ? DateTimeComponents.dayOfWeekAndTime : DateTimeComponents.time,
          );
          count++;
        }
      }

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kScheduledKey, await _stateKey(data, lang));
      debugPrint('Panchanga reminders scheduled: $count');
    } catch (e) {
      debugPrint('Panchanga reminders failed: $e');
    }
  }

  /// Next occurrence (India time) of [weekday] (0 = Sunday; null = any day) at hour:minute.
  static tz.TZDateTime _next(int? weekday, int hour, int minute) {
    final now = tz.TZDateTime.now(_ist);
    var t = tz.TZDateTime(_ist, now.year, now.month, now.day, hour, minute);
    if (weekday != null) {
      while (t.weekday % 7 != weekday) {
        t = t.add(const Duration(days: 1));
      }
    }
    if (!t.isAfter(now)) t = t.add(Duration(days: weekday != null ? 7 : 1));
    return t;
  }

  static String _channelName(String lang) =>
      {'kn': 'ಪಂಚಾಂಗ ಜ್ಞಾಪನೆಗಳು', 'hi': 'पंचांग अनुस्मारक'}[lang] ?? 'Panchanga reminders';

  static String _channelDescription(String lang) =>
      {'kn': 'ರಾಹು ಕಾಲ, ಶ್ರೀ ಗಿರಿ ಪಂಚಾಂಗ ಮುಂತಾದ ಸಮಯಗಳ ಜ್ಞಾಪನೆ', 'hi': 'राहु काल, श्री गिरि पंचांग आदि के समय की याद'}[lang] ??
      'Reminders for Rahu Kala, Sri Giri Panchanga and other timings';

  static String _startsIn(String lang) =>
      {'kn': '1 ನಿಮಿಷದಲ್ಲಿ ಆರಂಭ', 'hi': '1 मिनट में आरंभ'}[lang] ?? 'starts in 1 minute';
}
