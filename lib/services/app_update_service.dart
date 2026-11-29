import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart';

/// Centralized App Update Service
/// Combines Shorebird Over-The-Air (instant patches) and Google Play In-App Updates.
class AppUpdateService {
  static final AppUpdateService instance = AppUpdateService._();
  AppUpdateService._();

  final ShorebirdUpdater _shorebird = ShorebirdUpdater();

  /// Check for both Shorebird OTA patches and Google Play Store updates.
  Future<void> checkForUpdates({bool forcePlayUpdate = false}) async {
    // 1. Check Shorebird Code Push OTA patch
    _checkShorebirdPatch();

    // 2. Check Google Play In-App Update (Android only)
    if (!kIsWeb && Platform.isAndroid) {
      _checkGooglePlayUpdate(force: forcePlayUpdate);
    }
  }

  /// Shorebird OTA Code Push: Downloads patches seamlessly in background
  Future<void> _checkShorebirdPatch() async {
    try {
      if (!_shorebird.isAvailable) {
        debugPrint('[Shorebird] Shorebird engine not active on this runtime.');
        return;
      }

      final status = await _shorebird.checkForUpdate();
      if (status == UpdateStatus.outdated) {
        debugPrint('[Shorebird] New OTA patch available. Downloading in background...');
        await _shorebird.update();
        debugPrint('[Shorebird] Patch downloaded successfully. It will activate on next launch.');
      } else {
        debugPrint('[Shorebird] App is up to date.');
      }
    } catch (e) {
      debugPrint('[Shorebird] Error checking patch: $e');
    }
  }

  /// Google Play In-App Update: Prompts user inside app using native Google Play UI
  Future<void> _checkGooglePlayUpdate({bool force = false}) async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        if (force || (info.updatePriority >= 4)) {
          // Full-screen immediate blocking update handled by Google Play
          debugPrint('[GooglePlay] Initiating Immediate Force Update...');
          await InAppUpdate.performImmediateUpdate();
        } else {
          // Flexible background download
          debugPrint('[GooglePlay] Initiating Flexible Background Update...');
          await InAppUpdate.startFlexibleUpdate();
          await InAppUpdate.completeFlexibleUpdate();
        }
      }
    } catch (e) {
      // In local debug APKs or non-Play Store builds, Google Play Core throws an exception.
      // Gracefully catch and log without interrupting the user experience.
      debugPrint('[GooglePlay] In-app update check: $e');
    }
  }
}
