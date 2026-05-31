import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Raised neumorphic surface — soft outer shadows on a tinted gradient.
class NeumorphicSurface extends StatelessWidget {
  const NeumorphicSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.radius = 28,
    this.gradient,
    this.borderColor,
    this.shadowIntensity = 1.0,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Gradient? gradient;
  final Color? borderColor;
  final double shadowIntensity;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: shape,
        gradient: gradient ?? AppColors.surfaceGradient,
        border: Border.all(
          color: borderColor ?? Colors.white.withValues(alpha: 0.04),
          width: 1,
        ),
        boxShadow: AppShadows.raised(intensity: shadowIntensity),
      ),
      child: child,
    );
    if (onTap == null) return content;
    return Material(
      color: Colors.transparent,
      borderRadius: shape,
      child: InkWell(
        onTap: onTap,
        borderRadius: shape,
        child: content,
      ),
    );
  }
}

/// Inset neumorphic well — for inputs, slider tracks, glow channels.
class NeumorphicInset extends StatelessWidget {
  const NeumorphicInset({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(14),
    this.radius = 22,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        color: AppColors.surfaceLow,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.03),
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.shadowDark.withValues(alpha: 0.95),
            offset: const Offset(4, 5),
            blurRadius: 12,
          ),
        ],
      ),
      child: child,
    );
  }
}
