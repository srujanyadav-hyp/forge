import 'package:flutter/material.dart';

import '../services/task_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'neumorphic.dart';

/// Compact "how was the last 7 days" strip for the home screen.
/// Seven colored dots + a single emotional line that frames the past
/// in a way that points forward. Tap → opens the full Calendar screen.
class PastWeekGlimpse extends StatelessWidget {
  const PastWeekGlimpse({
    super.key,
    required this.repo,
    required this.onTap,
  });

  final TaskRepository repo;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final today = _today();
    final days = List<_DayData>.generate(7, (i) {
      final day = today.subtract(Duration(days: 6 - i));
      return _DayData(
        day: day,
        ratio: repo.completionRatio(day),
        isToday: day.isAtSameMomentAs(today),
      );
    });

    int perfect = 0;
    int strong = 0;
    int totalData = 0;
    for (final d in days) {
      final r = d.ratio;
      if (r != null) {
        totalData++;
        if (r >= 1.0) perfect++;
        if (r >= 0.5) strong++;
      }
    }
    final message = _message(strong, totalData, perfect);
    final messageColor = _messageColor(strong, totalData, perfect);

    return NeumorphicSurface(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history_rounded,
                  size: 16,
                  color: AppColors.textSecondary.withValues(alpha: 0.9)),
              const SizedBox(width: 8),
              const Text(
                'THE LAST 7 DAYS',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const Spacer(),
              Icon(Icons.chevron_right_rounded,
                  size: 20,
                  color: AppColors.textMuted.withValues(alpha: 0.7)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (final d in days)
                Expanded(child: _DayDot(data: d)),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: messageColor.withValues(alpha: 0.10),
              border: Border.all(
                color: messageColor.withValues(alpha: 0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(_messageIcon(strong, totalData, perfect),
                    size: 16, color: messageColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _message(int strong, int totalData, int perfect) {
    if (totalData == 0) return 'No tasks last week. Add one. Start the line.';
    if (perfect == 7) return 'A perfect week. Don\'t break the spell.';
    if (strong >= 6) return 'Strong week. Keep the rhythm going today.';
    if (strong >= 3) return 'Mixed week. Today is the swing day.';
    if (strong >= 1) return 'Slow week. One win today flips the momentum.';
    return 'A reset week. Pick one task today. Just one.';
  }

  Color _messageColor(int strong, int totalData, int perfect) {
    if (totalData == 0) return AppColors.textMuted;
    if (perfect == 7) return AppColors.success;
    if (strong >= 6) return AppColors.success;
    if (strong >= 3) return AppColors.accent;
    if (strong >= 1) return AppColors.warning;
    return AppColors.danger;
  }

  IconData _messageIcon(int strong, int totalData, int perfect) {
    if (totalData == 0) return Icons.add_circle_outline_rounded;
    if (perfect == 7) return Icons.workspace_premium_rounded;
    if (strong >= 6) return Icons.local_fire_department_rounded;
    if (strong >= 3) return Icons.trending_up_rounded;
    if (strong >= 1) return Icons.bolt_rounded;
    return Icons.refresh_rounded;
  }

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }
}

class _DayData {
  _DayData({
    required this.day,
    required this.ratio,
    required this.isToday,
  });

  final DateTime day;
  final double? ratio;
  final bool isToday;
}

class _DayDot extends StatelessWidget {
  const _DayDot({required this.data});

  final _DayData data;

  Color _dotColor() {
    final r = data.ratio;
    if (r == null) return AppColors.textMuted.withValues(alpha: 0.4);
    if (r >= 1.0) return AppColors.success;
    if (r >= 0.5) return AppColors.accent;
    if (r > 0) return AppColors.warning;
    return AppColors.danger;
  }

  String _label() {
    if (data.isToday) return 'Today';
    const initials = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
    return initials[data.day.weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final color = _dotColor();
    final hasData = data.ratio != null;
    final isPerfect = (data.ratio ?? 0) >= 1.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(
              color: data.isToday
                  ? Colors.white.withValues(alpha: 0.9)
                  : Colors.white.withValues(alpha: 0.08),
              width: data.isToday ? 2 : 1,
            ),
            boxShadow: (hasData && isPerfect)
                ? AppShadows.glow(color, intensity: 0.35)
                : null,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          _label(),
          style: TextStyle(
            color: data.isToday
                ? AppColors.textPrimary
                : AppColors.textMuted,
            fontSize: data.isToday ? 11 : 10.5,
            fontWeight:
                data.isToday ? FontWeight.w800 : FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
