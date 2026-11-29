import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/panchanga_model.dart';
import 'api_service.dart';
import 'panchanga_notifications.dart';
import 'translation_service.dart';

/// Panchanga data kept on the phone.
///
/// - First launch: downloads GET /api/panchanga and saves it to a file.
/// - Later: checks GET /api/panchanga/version (tiny); downloads again only when the admin changed something
///   (and the server answers 304 Not Modified when nothing changed).
/// - After new data arrives, the local reminders are rescheduled.
class PanchangaRepository {
  PanchangaRepository._();

  static final ValueNotifier<PanchangaData?> data = ValueNotifier<PanchangaData?>(null);

  static const _fileName = 'panchanga.json';
  static bool _syncing = false;
  static DateTime? _lastSync;

  static Future<File> _file() async => File('${(await getApplicationSupportDirectory()).path}/$_fileName');

  /// Load the saved copy (instant, works offline).
  static Future<void> loadCached() async {
    if (data.value != null) return;
    try {
      final f = await _file();
      if (!await f.exists()) return;
      final j = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      data.value = PanchangaData.fromJson(Map<String, dynamic>.from(j['data'] as Map));
    } catch (e) {
      debugPrint('Panchanga cache read failed: $e');
    }
  }

  /// Load the cache, then fetch from the server if the version changed. Safe to call often
  /// (app start, app resume, opening the screen): at most one check every 10 minutes unless [force].
  static Future<void> sync({bool force = false}) async {
    if (_syncing) return;
    if (!force && _lastSync != null && DateTime.now().difference(_lastSync!) < const Duration(minutes: 10)) return;
    _syncing = true;
    try {
      await loadCached();
      final serverVersion = await _serverVersion();
      final local = data.value?.version;
      if (serverVersion == null) return; // offline: keep the cached copy
      _lastSync = DateTime.now();
      if (local != null && local == serverVersion) {
        // Data unchanged: make sure reminders exist (e.g. first run after an update)
        await PanchangaNotifications.rescheduleIfNeeded(data.value!, TranslationService.currentLanguage);
        return;
      }
      final fresh = await _download(local);
      if (fresh != null) {
        data.value = fresh;
        await PanchangaNotifications.reschedule(fresh, TranslationService.currentLanguage);
      }
    } catch (e) {
      debugPrint('Panchanga sync failed: $e');
    } finally {
      _syncing = false;
    }
  }

  static Future<int?> _serverVersion() async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 6);
    try {
      final req = await client.getUrl(Uri.parse('${ApiService.baseUrl}/panchanga/version'));
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      final res = await req.close().timeout(const Duration(seconds: 10));
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) return null;
      final j = jsonDecode(body) as Map<String, dynamic>;
      return ((j['data'] as Map?)?['version'] as num?)?.toInt();
    } catch (_) {
      return null;
    } finally {
      client.close();
    }
  }

  static Future<PanchangaData?> _download(int? localVersion) async {
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    client.autoUncompress = true;
    try {
      final req = await client.getUrl(Uri.parse('${ApiService.baseUrl}/panchanga'));
      req.headers.set(HttpHeaders.acceptHeader, 'application/json');
      req.headers.set(HttpHeaders.acceptEncodingHeader, 'gzip');
      if (localVersion != null) req.headers.set(HttpHeaders.ifNoneMatchHeader, '"panchanga-v$localVersion"');
      final res = await req.close().timeout(const Duration(seconds: 25));
      if (res.statusCode == 304) return null;
      final body = await res.transform(utf8.decoder).join();
      if (res.statusCode != 200) return null;
      final j = jsonDecode(body) as Map<String, dynamic>;
      if (j['success'] != true || j['data'] is! Map) return null;
      final parsed = PanchangaData.fromJson(Map<String, dynamic>.from(j['data'] as Map));
      await (await _file()).writeAsString(body, flush: true);
      return parsed;
    } catch (e) {
      debugPrint('Panchanga download failed: $e');
      return null;
    } finally {
      client.close();
    }
  }
}
