import 'package:flutter/material.dart';

import '../models/enums.dart';
import '../services/task_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'progress_arc.dart';
import 'task_icons.dart';

/// A 3D-feeling task tile. Tap = toggle complete, long press = the on*LongPress
/// callback (typically open edit).
class Task3DTile extends StatefulWidget {
  const Task3DTile({
    super.key,
    required this.dayTask,
    required this.onToggle,
    this.onLongPress,
    this.compact = false,
  });

  final DayTask dayTask;
  final VoidCallback onToggle;
  final VoidCallback? onLongPress;
  final bool compact;

  @override
  State<Task3DTile> createState() => _Task3DTileState();
}

class _Task3DTileState extends State<Task3DTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 220),
    lowerBound: 0.95,
    upperBound: 1.0,
    value: 1.0,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _onTap() async {
    await _controller.animateTo(0.95, duration: const Duration(milliseconds: 90));
    await _controller.animateTo(1.0, duration: const Duration(milliseconds: 180));
    widget.onToggle();
  }

  @override
  Widget build(BuildContext context) {
    final dt = widget.dayTask;
    final color = Color(dt.task.colorValue);
    final completed = dt.isCompleted;
    final missed = dt.isMissed;

    return ScaleTransition(
      scale: _controller,
      child: GestureDetector(
        onTap: _onTap,
        onLongPress: widget.onLongPress,
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: 18,
            vertical: widget.compact ? 12 : 16,
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: completed
                  ? [
                      color.withValues(alpha: 0.32),
                      color.withValues(alpha: 0.08),
                    ]
                  : [
                      AppColors.surfaceHigh,
                      AppColors.surface,
                    ],
            ),
            border: Border.all(
              color: completed
                  ? color.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.04),
            ),
            boxShadow: [
              ...AppShadows.raised(intensity: 0.9),
              if (completed) ...AppShadows.glow(color, intensity: 0.45),
            ],
          ),
          child: Row(
            children: [
              ProgressArc(
                value: completed ? 1.0 : (missed ? 0.0 : 0.18),
                color: color,
                size: widget.compact ? 44 : 52,
                stroke: 5,
                center: Icon(
                  dt.task.isAvoidTask
                      ? Icons.shield_rounded
                      : dt.task.isIntervalReminder
                          ? Icons.notifications_active_rounded
                          : taskIconFor(dt.task.iconCode),
                  color: completed ? Colors.white : color,
                  size: widget.compact ? 18 : 22,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dt.task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: completed
                            ? AppColors.textPrimary
                            : AppColors.textPrimary,
                        fontSize: widget.compact ? 14 : 16,
                        fontWeight: FontWeight.w700,
                        decoration:
                            completed ? TextDecoration.lineThrough : null,
                        decorationColor:
                            AppColors.textSecondary.withValues(alpha: 0.7),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        if (dt.task.isAvoidTask)
                          _MetaChip(
                            color: AppColors.danger,
                            label: 'AVOID',
                          )
                        else if (dt.task.isIntervalReminder)
                          _MetaChip(
                            color: AppColors.info,
                            label: 'every ${dt.task.intervalHours}h',
                          )
                        else
                          _MetaChip(
                            color: color,
                            label: dt.task.category.label,
                          ),
                        if (dt.task.isIntervalReminder) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.notifications_active_rounded,
                            size: 12,
                            color: AppColors.info.withValues(alpha: 0.85),
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${dt.task.intervalStartHour.toString().padLeft(2, '0')}-${dt.task.intervalEndHour.toString().padLeft(2, '0')}h',
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ] else if (dt.task.time != null) ...[
                          const SizedBox(width: 8),
                          _TimePill(time: dt.task.time!),
                        ],
                        if (dt.task.recurrence != Recurrence.none) ...[
                          const SizedBox(width: 8),
                          Icon(
                            Icons.refresh_rounded,
                            size: 14,
                            color:
                                AppColors.textSecondary.withValues(alpha: 0.8),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _StatusBadge(status: dt.status, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: color.withValues(alpha: 0.16),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _TimePill extends StatelessWidget {
  const _TimePill({required this.time});

  final DateTime time;

  @override
  Widget build(BuildContext context) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          Icons.schedule_rounded,
          size: 12,
          color: AppColors.textSecondary.withValues(alpha: 0.8),
        ),
        const SizedBox(width: 3),
        Text(
          '$h:$m',
          style: const TextStyle(
            color: AppColors.textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  const _StatusBadge({required this.status, required this.color});

  final OccurrenceStatus status;
  final Color color;

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color c;
    switch (status) {
      case OccurrenceStatus.completed:
        icon = Icons.check_rounded;
        c = AppColors.success;
        break;
      case OccurrenceStatus.missed:
        icon = Icons.close_rounded;
        c = AppColors.danger;
        break;
      case OccurrenceStatus.pending:
        icon = Icons.circle_outlined;
        c = color;
        break;
    }
    return Container(
      width: 34,
      height: 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: status == OccurrenceStatus.pending
            ? null
            : AppColors.glowGradient(c),
        color: status == OccurrenceStatus.pending
            ? AppColors.surfaceLow
            : null,
        border: Border.all(
          color: status == OccurrenceStatus.pending
              ? c.withValues(alpha: 0.55)
              : Colors.white.withValues(alpha: 0.2),
        ),
        boxShadow: status == OccurrenceStatus.completed
            ? AppShadows.glow(c, intensity: 0.5)
            : null,
      ),
      child: Icon(icon, color: Colors.white, size: 18),
    );
  }
}
