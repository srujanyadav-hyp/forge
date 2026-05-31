import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'neumorphic.dart';
import 'progress_arc.dart';

/// Shows the user's 30-day career trajectory as a circular impact orb.
class CareerImpactCard extends StatelessWidget {
  const CareerImpactCard({
    super.key,
    required this.impact,
    required this.streak,
  });

  /// -100..+100
  final double impact;
  final int streak;

  Color get _color {
    if (impact >= 25) return AppColors.success;
    if (impact >= 0) return AppColors.accent;
    if (impact >= -25) return AppColors.warning;
    return AppColors.danger;
  }

  String get _headline {
    if (impact >= 25) return 'Rising';
    if (impact >= 0) return 'Steady';
    if (impact >= -25) return 'Slipping';
    return 'At risk';
  }

  String get _sub {
    if (impact >= 25) return 'Compound effect — discipline moving you forward.';
    if (impact >= 0) return 'Holding the line. One more push lifts the curve.';
    if (impact >= -25) return 'A few misses are eroding progress. Reset today.';
    return 'Missed commitments stacking up. Restart the streak.';
  }

  @override
  Widget build(BuildContext context) {
    final color = _color;
    final isPositive = impact >= 0;
    final arcValue = (impact.abs() / 100).clamp(0.0, 1.0);

    return NeumorphicSurface(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      child: Column(
        children: [
          // ─── The orb ─────────────────────────────────────────
          Container(
            width: 170,
            height: 170,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const RadialGradient(
                colors: [
                  AppColors.surfaceHigh,
                  AppColors.surface,
                  AppColors.surfaceLow,
                ],
                radius: 0.95,
              ),
              boxShadow: [
                ...AppShadows.raised(intensity: 0.9),
                ...AppShadows.glow(color, intensity: 0.5),
              ],
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
            child: Center(
              child: ProgressArc(
                value: arcValue,
                color: color,
                size: 140,
                stroke: 11,
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${isPositive ? '+' : ''}${impact.round()}',
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 36,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'IMPACT',
                      style: TextStyle(
                        color: color,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ─── Trajectory label ────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'Career trajectory · ',
                style: TextStyle(
                  color: AppColors.textSecondary.withValues(alpha: 0.85),
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                _headline,
                style: TextStyle(
                  color: color,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.3,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            _sub,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.textSecondary.withValues(alpha: 0.85),
              fontSize: 12.5,
              height: 1.5,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 18),

          // ─── Footer: streak + period ─────────────────────────
          Row(
            children: [
              const Icon(Icons.local_fire_department_rounded,
                  color: AppColors.warning, size: 18),
              const SizedBox(width: 6),
              Text(
                '$streak day streak',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              Text(
                'Past 30 days',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
