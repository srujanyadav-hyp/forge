import 'package:flutter/material.dart';

import '../services/task_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// In-app preview of the home-screen widget. Lets the user complete
/// upcoming tasks from a glanceable surface mirroring the Android widget design.
class HomeWidgetPanel extends StatelessWidget {
  const HomeWidgetPanel({
    super.key,
    required this.upcoming,
    required this.onToggle,
  });

  final List<DayTask> upcoming;
  final void Function(DayTask) onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1F1340), Color(0xFF0E0C1B)],
        ),
        boxShadow: [
          ...AppShadows.raised(intensity: 1.1),
          BoxShadow(
            color: AppColors.accent.withValues(alpha: 0.18),
            blurRadius: 32,
            spreadRadius: 1,
          ),
        ],
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
                  gradient: AppColors.glowGradient(AppColors.accent),
                ),
                child: const Icon(Icons.widgets_rounded,
                    color: Colors.white, size: 16),
              ),
              const SizedBox(width: 10),
              const Text(
                'Home widget',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.4,
                ),
              ),
              const Spacer(),
              Text(
                'Tap to complete',
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (upcoming.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 18),
              child: Center(
                child: Text(
                  'No upcoming tasks. Breathe.',
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.85),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            )
          else
            ...upcoming.take(3).map(
                  (dt) => _WidgetRow(
                    dayTask: dt,
                    onTap: () => onToggle(dt),
                  ),
                ),
        ],
      ),
    );
  }
}

class _WidgetRow extends StatelessWidget {
  const _WidgetRow({required this.dayTask, required this.onTap});

  final DayTask dayTask;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = Color(dayTask.task.colorValue);
    final done = dayTask.isCompleted;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              color: Colors.white.withValues(alpha: 0.05),
              border: Border.all(
                color: done
                    ? color.withValues(alpha: 0.45)
                    : Colors.white.withValues(alpha: 0.07),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: done ? AppColors.glowGradient(color) : null,
                    color: done ? null : color.withValues(alpha: 0.18),
                    border: Border.all(
                      color: color.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Icon(
                    done
                        ? Icons.check_rounded
                        : IconData(dayTask.task.iconCode,
                            fontFamily: 'MaterialIcons'),
                    color: done ? Colors.white : color,
                    size: 16,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    dayTask.task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      decoration: done ? TextDecoration.lineThrough : null,
                      decorationColor:
                          AppColors.textSecondary.withValues(alpha: 0.6),
                    ),
                  ),
                ),
                if (dayTask.task.time != null)
                  Text(
                    _formatTime(dayTask.task.time!),
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.85),
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatTime(DateTime t) {
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}
