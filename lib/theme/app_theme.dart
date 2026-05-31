import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'app_colors.dart';

class AppTheme {
  AppTheme._();

  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    final textTheme = GoogleFonts.spaceGroteskTextTheme(base.textTheme).apply(
      bodyColor: AppColors.textPrimary,
      displayColor: AppColors.textPrimary,
    );

    return base.copyWith(
      scaffoldBackgroundColor: AppColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: AppColors.accent,
        secondary: AppColors.success,
        surface: AppColors.surface,
        error: AppColors.danger,
        onPrimary: Colors.white,
        onSurface: AppColors.textPrimary,
      ),
      textTheme: textTheme,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.bg,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          letterSpacing: 0.2,
        ),
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
      ),
      iconTheme: const IconThemeData(color: AppColors.textPrimary),
      splashFactory: NoSplash.splashFactory,
      highlightColor: Colors.transparent,
    );
  }
}

// ---------- Reusable shadow recipes ----------

class AppShadows {
  AppShadows._();

  /// Outer neumorphic raised shadow set.
  static List<BoxShadow> raised({double intensity = 1.0}) => [
        BoxShadow(
          color: AppColors.shadowDark.withValues(alpha: 0.85 * intensity),
          offset: const Offset(10, 12),
          blurRadius: 28,
        ),
        BoxShadow(
          color: AppColors.shadowLight.withValues(alpha: 0.20 * intensity),
          offset: const Offset(-8, -10),
          blurRadius: 24,
        ),
      ];

  /// Soft glow halo around an accent shape.
  static List<BoxShadow> glow(Color color, {double intensity = 1.0}) => [
        BoxShadow(
          color: color.withValues(alpha: 0.55 * intensity),
          blurRadius: 28 * intensity,
          spreadRadius: 1.0,
        ),
        BoxShadow(
          color: color.withValues(alpha: 0.25 * intensity),
          blurRadius: 60 * intensity,
          spreadRadius: 4,
        ),
      ];
}
