import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import '../models/force_update_model.dart';
import '../services/api_service.dart';
import '../screens/update/force_update_screen.dart';

/// Centralized Application Version Checker & OTA Force Update Controller.
/// Checks installed version against the backend `force_update` database table.
class AppVersionChecker {
  /// =========================================================================
  /// APPLICATION CURRENT VERSION
  /// =========================================================================
  /// Read from the installed app at start-up ([init]), i.e. `version:` in `flutter/pubspec.yaml`.
  /// Release steps: 1) bump `version:` in pubspec.yaml  2) publish on Play Store
  /// 3) only after it is live, set `current_version` in the `force_update` table.
  /// =========================================================================
  static String currentAppVersion = '0.0.0';

  /// Bumped by the update screen's "Check again" button; [AppVersionGate] listens and re-checks.
  static final ValueNotifier<int> recheckRequests = ValueNotifier(0);

  /// Call once before runApp (main.dart).
  static Future<void> init() async {
    try {
      currentAppVersion = (await PackageInfo.fromPlatform()).version;
    } catch (e) {
      debugPrint('[AppVersionChecker] Could not read app version: $e');
    }
  }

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
  /// 2. If app version is strictly less than server's `current_version`
  /// 3. Or if app version is less than `min_supported_version`
  static bool isUpdateRequired(ForceUpdateModel config) {
    if (!config.isActive) return false;

    // Unknown own version → never block the user
    if (currentAppVersion == '0.0.0') return false;

    // Only an OLDER app is outdated. A newer app (server setting not updated yet) is never blocked.
    final isOutdated = compareVersions(currentAppVersion, config.currentVersion) < 0;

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
    AppVersionChecker.recheckRequests.addListener(_checkVersion);
    // Initial check when app opens
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkVersion();
    });
  }

  @override
  void dispose() {
    AppVersionChecker.recheckRequests.removeListener(_checkVersion);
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
