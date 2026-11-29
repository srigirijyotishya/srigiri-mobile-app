import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:easy_localization/easy_localization.dart';

/// Centralized Translation & Session Language Service
/// Handles persistence in SharedPreferences, reactive language notifications,
/// and Google Free translation for backend content across the entire app.
class TranslationService {
  static const String _prefKey = 'shrigiri_app_language';
  static final Map<String, String> _cache = {};

  /// Reactive notifier for the currently selected language ('kn', 'en', 'hi')
  static final ValueNotifier<String> activeLanguageNotifier =
      ValueNotifier<String>('kn');

  /// Current active language code
  static String get currentLanguage => activeLanguageNotifier.value;

  /// Supported language metadata
  static const List<Map<String, String>> supportedLanguages = [
    {
      'code': 'kn',
      'name': 'ಕನ್ನಡ',
      'label': 'Kannada',
      'badge': 'KN',
    },
    {
      'code': 'en',
      'name': 'English',
      'label': 'English',
      'badge': 'EN',
    },
    {
      'code': 'hi',
      'name': 'हिन्दी',
      'label': 'Hindi',
      'badge': 'HI',
    },
  ];

  /// Initialize language from persistent session storage
  static Future<void> init() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedLang = prefs.getString(_prefKey);
      if (savedLang != null && ['kn', 'en', 'hi'].contains(savedLang)) {
        activeLanguageNotifier.value = savedLang;
      } else {
        activeLanguageNotifier.value = 'kn';
      }
    } catch (e) {
      debugPrint('TranslationService.init error: $e');
      activeLanguageNotifier.value = 'kn';
    }
  }

  /// Change language globally:
  /// 1. Updates reactive ValueNotifier for all listening screens
  /// 2. Saves to SharedPreferences session
  /// 3. Updates EasyLocalization locale if context provided
  static Future<void> setLanguage(String langCode, {BuildContext? context}) async {
    if (!['kn', 'en', 'hi'].contains(langCode)) return;

    activeLanguageNotifier.value = langCode;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_prefKey, langCode);
    } catch (e) {
      debugPrint('Error saving language session: $e');
    }

    if (context != null && context.mounted) {
      try {
        await context.setLocale(Locale(langCode));
      } catch (e) {
        debugPrint('Error setting easy_localization locale: $e');
      }
    }
  }

  /// Translates text using Google Free Translation endpoint
  /// [from]: Source language (default: 'kn' for Kannada backend content)
  /// [to]: Target language (defaults to active session language)
  /// Already-translated text from the in-memory cache, or null. Lets widgets show the translation
  /// in their very first frame (no height jump while scrolling back to them).
  static String? cached(String text, {String from = 'kn', String? to}) {
    final targetLang = to ?? currentLanguage;
    final trimmed = text.trim();
    if (trimmed.isEmpty || from == targetLang) return text;
    return _cache['$from->$targetLang:$trimmed'];
  }

  static Future<String> translate(
    String text, {
    String from = 'kn',
    String? to,
  }) async {
    final targetLang = to ?? currentLanguage;
    final trimmed = text.trim();
    if (trimmed.isEmpty || from == targetLang) {
      return text;
    }

    final cacheKey = '$from->$targetLang:$trimmed';
    if (_cache.containsKey(cacheKey)) {
      return _cache[cacheKey]!;
    }

    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final encoded = Uri.encodeComponent(trimmed);
      final uri = Uri.parse(
        'https://translate.googleapis.com/translate_a/single?client=gtx&sl=$from&tl=$targetLang&dt=t&q=$encoded',
      );
      final request = await client.getUrl(uri);
      request.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final response =
          await request.close().timeout(const Duration(seconds: 8));
      final body = await response.transform(utf8.decoder).join();

      if (response.statusCode >= 200 && response.statusCode < 300) {
        final decoded = json.decode(body);
        if (decoded is List && decoded.isNotEmpty && decoded[0] is List) {
          final segments = decoded[0] as List;
          final StringBuffer sb = StringBuffer();
          for (final seg in segments) {
            if (seg is List && seg.isNotEmpty && seg[0] != null) {
              sb.write(seg[0].toString());
            }
          }
          final translated = sb.toString().trim();
          if (translated.isNotEmpty) {
            _cache[cacheKey] = translated;
            return translated;
          }
        }
      }
    } catch (e) {
      debugPrint('Translation error ($from->$targetLang): $e');
    } finally {
      client.close();
    }

    return text;
  }

  /// Translates a batch of texts concurrently
  static Future<List<String>> translateList(
    List<String> texts, {
    String from = 'kn',
    String? to,
  }) async {
    final targetLang = to ?? currentLanguage;
    if (from == targetLang || texts.isEmpty) return texts;
    return Future.wait(
      texts.map((t) => translate(t, from: from, to: targetLang)),
    );
  }

  /// Translates a map of key-value text pairs concurrently
  static Future<Map<String, String>> translateMap(
    Map<String, String> keyTextMap, {
    String from = 'kn',
    String? to,
  }) async {
    final targetLang = to ?? currentLanguage;
    if (from == targetLang || keyTextMap.isEmpty) return keyTextMap;

    final keys = keyTextMap.keys.toList();
    final values = keyTextMap.values.toList();
    final translatedValues = await translateList(values, from: from, to: targetLang);

    final result = <String, String>{};
    for (int i = 0; i < keys.length; i++) {
      result[keys[i]] = translatedValues[i];
    }
    return result;
  }
}
