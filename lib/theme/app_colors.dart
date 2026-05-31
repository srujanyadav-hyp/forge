import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // Base — deep, slightly cool night
  static const Color bg = Color(0xFF0E1014);
  static const Color surface = Color(0xFF161A22);
  static const Color surfaceHigh = Color(0xFF1D222C);
  static const Color surfaceLow = Color(0xFF0A0C10);

  // Neumorphic shadows
  static const Color shadowDark = Color(0xFF05070A);
  static const Color shadowLight = Color(0xFF272D39);

  // Text
  static const Color textPrimary = Color(0xFFF3F5FA);
  static const Color textSecondary = Color(0xFF9AA3B2);
  static const Color textMuted = Color(0xFF5B6271);

  // Accent / glow
  static const Color accent = Color(0xFF7C5CFF); // primary violet
  static const Color accentGlow = Color(0xFFB7A4FF);
  static const Color success = Color(0xFF36E2A0); // mint glow for completion
  static const Color warning = Color(0xFFFFC857);
  static const Color danger = Color(0xFFFF5577);
  static const Color info = Color(0xFF4ECDC4);

  // Task accent palette (used by 3D tiles, arcs)
  static const List<Color> tilePalette = [
    Color(0xFF7C5CFF), // violet
    Color(0xFF36E2A0), // mint
    Color(0xFFFFC857), // amber
    Color(0xFFFF5577), // pink
    Color(0xFF4ECDC4), // teal
    Color(0xFFFF8A3D), // orange
    Color(0xFF5B8DEF), // sky
    Color(0xFFB57BFF), // lilac
  ];

  static LinearGradient glowGradient(Color c) => LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [c.withValues(alpha: 0.95), c.withValues(alpha: 0.55)],
      );

  static LinearGradient surfaceGradient = const LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1B2030), Color(0xFF12151C)],
  );
}
