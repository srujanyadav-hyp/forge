import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

class GlowButton extends StatelessWidget {
  const GlowButton({
    super.key,
    required this.onTap,
    required this.child,
    this.color = AppColors.accent,
    this.padding = const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
    this.radius = 22,
    this.compact = false,
  });

  final VoidCallback? onTap;
  final Widget child;
  final Color color;
  final EdgeInsetsGeometry padding;
  final double radius;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    return Material(
      color: Colors.transparent,
      borderRadius: shape,
      child: InkWell(
        onTap: onTap,
        borderRadius: shape,
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: shape,
            gradient: AppColors.glowGradient(color),
            boxShadow: AppShadows.glow(color, intensity: compact ? 0.5 : 1.0),
            border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
          ),
          child: DefaultTextStyle.merge(
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.3,
            ),
            child: IconTheme(
              data: const IconThemeData(color: Colors.white, size: 20),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class GlowFab extends StatelessWidget {
  const GlowFab({super.key, required this.onTap, this.color = AppColors.accent});

  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColors.glowGradient(color),
          boxShadow: AppShadows.glow(color),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 32),
      ),
    );
  }
}
