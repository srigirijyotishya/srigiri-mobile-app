import 'package:flutter/material.dart';
import '../models/force_update_model.dart';
import '../services/api_service.dart';
import '../screens/update/force_update_screen.dart';

/// Centralized Application Version Checker & OTA Force Update Controller.
/// Checks installed version against the backend `force_update` database table.
class AppVersionChecker {
  /// =========================================================================
  /// APPLICATION CURRENT VERSION
  /// =========================================================================
  /// Current release version of this mobile application.
  /// Keep in sync with `version: 1.0.0+1` in `flutter/pubspec.yaml`.
  /// Whenever a new version is released:
  ///   1. Update `flutter/pubspec.yaml`
  ///   2. Update [currentAppVersion] here
  ///   3. Update `force_update` table in the database
  /// =========================================================================
  static const String currentAppVersion = '1.0.0';

  /// Cached active configuration
  static ForceUpdateModel? _cachedConfig;
  static ForceUpdateModel? get lastConfig => _cachedConfig;

  /// Cleans and normalizes a version string (e.g., '1.0.0+1' -> '1.0.0', 'v1.0.1' -> '1.0.1')
  static String cleanVersion(String version) {
    var v = version.trim();
    if (v.startsWith('v') || v.startsWith('V')) {
      v = v.substring(1).trim();
    }
    if (v.contains('+')) {
      v = v.split('+').first.trim();
    }
    return v;
  }

  /// Compares two semantic version strings (e.g., "1.0.0" vs "1.0.1").
  /// Returns:
  ///   < 0 if v1 is older than v2
  ///     0 if v1 is equal to v2
  ///   > 0 if v1 is newer than v2
  static int compareVersions(String v1, String v2) {
    final clean1 = cleanVersion(v1);
    final clean2 = cleanVersion(v2);

    final parts1 = clean1.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final parts2 = clean2.split('.').map((e) => int.tryParse(e) ?? 0).toList();

    final maxLen = parts1.length > parts2.length ? parts1.length : parts2.length;
    for (int i = 0; i < maxLen; i++) {
      final p1 = i < parts1.length ? parts1[i] : 0;
      final p2 = i < parts2.length ? parts2[i] : 0;
      if (p1 != p2) {
        return p1.compareTo(p2);
      }
    }
    return 0;
  }

  /// Evaluates whether an update is required based on the database configuration:
  /// 1. Table entry must be active (`is_active = 1`)
  /// 2. If app version is strictly less than server's `current_version` or does not match
  /// 3. Or if app version is less than `min_supported_version`
  static bool isUpdateRequired(ForceUpdateModel config) {
    if (!config.isActive) return false;

    final comparison = compareVersions(currentAppVersion, config.currentVersion);
    final isOutdated = comparison < 0 || cleanVersion(currentAppVersion) != cleanVersion(config.currentVersion);

    final minComparison = compareVersions(currentAppVersion, config.minSupportedVersion);
    final isBelowMin = minComparison < 0;

    return isOutdated || isBelowMin;
  }

  /// Fetches latest update configuration from backend
  static Future<ForceUpdateModel?> fetchConfig({String platform = 'android'}) async {
    try {
      final config = await ApiService.getForceUpdateConfig(platform: platform);
      if (config != null) {
        _cachedConfig = config;
      }
      return config;
    } catch (e) {
      debugPrint('[AppVersionChecker] Error fetching config: $e');
      return null;
    }
  }

  /// Checks if update is still required (e.g. called from "Check Again" button)
  static Future<bool> checkIfUpdateStillRequired({String platform = 'android'}) async {
    final config = await fetchConfig(platform: platform);
    if (config == null) return false;
    return isUpdateRequired(config);
  }

  /// Logic executed whenever the app opens.
  /// If the version does not match, shows the full screen ForceUpdateScreen.
  static Future<void> checkOnAppOpen(BuildContext context) async {
    try {
      final config = await fetchConfig();
      if (config == null) return;

      if (isUpdateRequired(config)) {
        if (!context.mounted) return;

        if (config.isForceUpdate) {
          // Non-dismissible full-screen replacement
          Navigator.of(context).pushAndRemoveUntil(
            MaterialPageRoute(
              builder: (context) => ForceUpdateScreen(config: config),
            ),
            (route) => false,
          );
        } else {
          // Standard full-screen
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => ForceUpdateScreen(config: config),
            ),
          );
        }
      }
    } catch (e) {
      debugPrint('[AppVersionChecker] Error in checkOnAppOpen: $e');
    }
  }
}

/// A lifecycle-aware gate widget that checks for updates whenever the app is opened
/// or brought to the foreground from the background.
class AppVersionGate extends StatefulWidget {
  final Widget child;

  const AppVersionGate({super.key, required this.child});

  @override
  State<AppVersionGate> createState() => _AppVersionGateState();
}

class _AppVersionGateState extends State<AppVersionGate> with WidgetsBindingObserver {
  ForceUpdateModel? _blockingConfig;
  bool _isChecking = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Initial check when app opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkVersion();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Whenever devotee opens or switches back to the app from background
    if (state == AppLifecycleState.resumed) {
      _checkVersion();
    }
  }

  Future<void> _checkVersion() async {
    if (_isChecking) return;
    _isChecking = true;

    try {
      final config = await AppVersionChecker.fetchConfig();
      if (config != null && AppVersionChecker.isUpdateRequired(config)) {
        if (mounted) {
          setState(() {
            _blockingConfig = config;
          });
        }
      } else {
        if (mounted && _blockingConfig != null) {
          setState(() {
            _blockingConfig = null;
          });
        }
      }
    } catch (e) {
      debugPrint('[AppVersionGate] Check error: $e');
    } finally {
      _isChecking = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_blockingConfig != null) {
      return ForceUpdateScreen(config: _blockingConfig!);
    }
    return widget.child;
  }
}
