import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import 'package:firebase_auth/firebase_auth.dart';

import 'utils/app_colors.dart';
import 'utils/app_theme.dart';
import 'services/auth_service.dart';
import 'services/translation_service.dart';
import 'services/app_update_service.dart';
import 'services/panchanga_repository.dart';
import 'utils/app_version_checker.dart';
import 'screens/login_screen.dart';
import 'screens/home_screen.dart';
import 'screens/maintenance/maintenance_screen.dart';

/// ============================================================================
/// APPLICATION MAINTENANCE MODE TOGGLE
/// ============================================================================
/// Set to `true` to immediately lock the entire application to the MaintenanceScreen.
/// Displays: "We're Working On Improvements - We will be on soon".
/// While `true`, NO OTHER PAGES (login, homescreen, services, etc.) can be accessed.
/// Set to `false` when you are ready to open the app for devotees again.
/// ============================================================================
const bool isMaintenanceMode = false;

void main() async {
  // Ensure widgets are bound
  WidgetsFlutterBinding.ensureInitialized();

  // Hide mobile default bottom navigation bar if on, while preserving the status bar
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.manual,
    overlays: [SystemUiOverlay.top],
  );
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: AppColors.transparent,
      statusBarIconBrightness: Brightness.dark,
      systemNavigationBarColor: AppColors.transparent,
      systemNavigationBarDividerColor: AppColors.transparent,
      systemNavigationBarIconBrightness: Brightness.dark,
    ),
  );
  
  // Initialize Localization
  await EasyLocalization.ensureInitialized();

  // Initialize DotEnv
  await dotenv.load(fileName: ".env");

  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize Google Sign-In strictly once at startup
  await AuthService.ensureInitialized();

  // Initialize Translation Service & Session
  await TranslationService.init();

  // Installed app version (from pubspec.yaml), used by the force-update check
  await AppVersionChecker.init();

  // Asynchronously check for Shorebird OTA patches & Google Play in-app updates
  AppUpdateService.instance.checkForUpdates();

  // Panchanga: show the saved copy instantly, then check the server for changes in the background
  // (re-downloads only when the admin changed something, and reschedules the local reminders)
  PanchangaRepository.loadCached().then((_) => PanchangaRepository.sync());

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('hi'), Locale('kn')],
      path: 'assets/translations',
      fallbackLocale: const Locale('en'),
      startLocale: Locale(TranslationService.currentLanguage),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ScreenUtil init for responsiveness based on standard mobile design (375x812)
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Shrigiri Jyotishya',
          
          // Localization Setup
          localizationsDelegates: context.localizationDelegates,
          supportedLocales: context.supportedLocales,
          locale: context.locale,
          
          // Theme Setup
          theme: AppTheme.lightTheme,
          
          // Force text scaling to remain consistent regardless of device accessibility settings
          builder: (context, widget) {
            return MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: const TextScaler.linear(1.0)),
              child: widget!,
            );
          },

          home: isMaintenanceMode
              ? const MaintenanceScreen()
              : AppVersionGate(
                  child: FirebaseAuth.instance.currentUser != null
                      ? const HomeScreen()
                      : const LoginScreen(),
                ),
        );
      },
    );
  }
}
