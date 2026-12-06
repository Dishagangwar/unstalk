import 'package:flutter/material.dart';

/// Lavender / purple identity taken from the design mockup.
class AppColors {
  static const primary = Color(0xFF6B46C1);
  static const primaryDark = Color(0xFF4C2A9E);
  static const deep = Color(0xFF3B1F86);
  static const ink = Color(0xFF2A1B4D);
  static const muted = Color(0xFF6E6290);
  static const lavender = Color(0xFFF3ECFF);
  static const lavenderMid = Color(0xFFE2D5FA);
  static const border = Color(0xFFD7C8F5);
  static const teal = Color(0xFF2E9E9B);
  static const tealSoft = Color(0xFFDDF3F1);
  static const gold = Color(0xFFF5A524);
  static const night = Color(0xFF1A0F33);
  static const nightMid = Color(0xFF2B1A55);
  static const danger = Color(0xFFD14B6A);
}

class AppTheme {
  static ThemeData light() {
    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      brightness: Brightness.light,
    ).copyWith(primary: AppColors.primary, surface: Colors.white);

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: AppColors.lavender,
      splashFactory: InkSparkle.splashFactory,
      textTheme: const TextTheme(
        headlineMedium: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w700,
          color: AppColors.ink,
          height: 1.2,
        ),
        titleMedium: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: AppColors.ink,
        ),
        bodyMedium: TextStyle(
          fontSize: 15,
          color: AppColors.muted,
          height: 1.4,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.ink,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    );
  }
}
