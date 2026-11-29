import 'package:flutter/material.dart';
import 'app_colors.dart';

// [Chat #18: "i am not statisfied fonts, due to this everywhere in btn i am able to see alignment missmatch which look like unprofessional, lets change the fonts"]
class AppTheme {
  static ThemeData get lightTheme {
    return ThemeData(
      primaryColor: AppColors.primary,
      fontFamily: 'Poppins',
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primary,
        secondary: AppColors.accent,
        surface: AppColors.surface,
        error: AppColors.errorBg,
      ),
      textTheme: const TextTheme(
        // Heading 1 - 28px, Bold (Cinzel for sacred, divine elegance)
        displayLarge: TextStyle(
          fontFamily: 'Cinzel',
          fontFamilyFallback: ['Noto Serif Kannada', 'Noto Sans Kannada'],
          fontSize: 28,
          fontWeight: FontWeight.bold,
          color: AppColors.textPrimary,
        ),
        // Heading 2 - 20px, SemiBold (Cinzel)
        displayMedium: TextStyle(
          fontFamily: 'Cinzel',
          fontFamilyFallback: ['Noto Serif Kannada', 'Noto Sans Kannada'],
          fontSize: 20,
          fontWeight: FontWeight.w600,
          color: AppColors.textPrimary,
        ),
        // Body Large - 16px, Regular (Poppins for clean, modern readability)
        bodyLarge: TextStyle(
          fontFamily: 'Poppins',
          fontFamilyFallback: ['Noto Sans Kannada'],
          fontSize: 16,
          fontWeight: FontWeight.normal,
          color: AppColors.textSecondary,
        ),
        // Body Medium - 14px, Regular
        bodyMedium: TextStyle(
          fontFamily: 'Poppins',
          fontFamilyFallback: ['Noto Sans Kannada'],
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: AppColors.textPrimary,
        ),
        // Caption - 14px, Regular
        bodySmall: TextStyle(
          fontFamily: 'Poppins',
          fontFamilyFallback: ['Noto Sans Kannada'],
          fontSize: 14,
          fontWeight: FontWeight.normal,
          color: AppColors.textMuted,
        ),
        // Label Large (Used by buttons & action chips)
        labelLarge: TextStyle(
          fontFamily: 'Poppins',
          fontFamilyFallback: ['Noto Sans Kannada'],
          fontSize: 15,
          fontWeight: FontWeight.w600,
          color: AppColors.surface,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          alignment: Alignment.center,
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontFamilyFallback: ['Noto Sans Kannada'],
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          alignment: Alignment.center,
          foregroundColor: AppColors.primary,
          side: const BorderSide(color: AppColors.primary, width: 1.5),
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontFamilyFallback: ['Noto Sans Kannada'],
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          alignment: Alignment.center,
          textStyle: const TextStyle(
            fontFamily: 'Poppins',
            fontFamilyFallback: ['Noto Sans Kannada'],
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      cardTheme: const CardThemeData(
        color: AppColors.surface,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          side: BorderSide(color: AppColors.border, width: 1),
        ),
      ),
    );
  }
}
