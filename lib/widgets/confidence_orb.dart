import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'progress_arc.dart';

/// Large central orb showing today's completion ratio with a glow halo.
class ConfidenceOrb extends StatelessWidget {
  const ConfidenceOrb({
    super.key,
    required this.ratio,
    required this.completed,
    required this.total,
  });

  /// 0..1
  final double ratio;
  final int completed;
  final int total;

  Color get _accent {
    if (ratio >= 0.85) return AppColors.success;
    if (ratio >= 0.5) return AppColors.accent;
    if (ratio > 0) return AppColors.warning;
    return AppColors.danger;
  }

  String get _moodLabel {
    if (total == 0) return 'Plan a win';
    if (ratio >= 1.0) return 'Unstoppable';
    if (ratio >= 0.75) return 'On a roll';
    if (ratio >= 0.5) return 'Keep going';
    if (ratio > 0) return 'Momentum building';
    return 'Make a move';
  }

  @override
  Widget build(BuildContext context) {
    final color = _accent;
    return Container(
      width: 220,
      height: 220,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            AppColors.surfaceHigh,
            AppColors.surface,
            AppColors.surfaceLow,
          ],
          radius: 0.95,
        ),
        boxShadow: [
          ...AppShadows.raised(intensity: 1.2),
          ...AppShadows.glow(color, intensity: 0.6),
        ],
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Center(
        child: ProgressArc(
          value: ratio,
          color: color,
          size: 180,
          stroke: 14,
          center: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                total == 0 ? '–' : '${(ratio * 100).round()}%',
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _moodLabel,
                style: TextStyle(
                  fontSize: 12,
                  color: color,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                total == 0 ? 'No tasks today' : '$completed / $total done',
                style: const TextStyle(
                  fontSize: 11,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
