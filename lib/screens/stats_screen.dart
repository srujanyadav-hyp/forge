import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/enums.dart';
import '../models/task.dart';
import '../services/hive_service.dart';
import '../services/task_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/career_impact_card.dart';
import '../widgets/neumorphic.dart';
import '../widgets/progress_arc.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key, required this.repo});

  final TaskRepository repo;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(title: const Text('Discipline')),
      body: ValueListenableBuilder<Box<Task>>(
        valueListenable: HiveService.tasks.listenable(),
        builder: (context, _, _) {
          return ValueListenableBuilder<Box<TaskOccurrence>>(
            valueListenable: HiveService.occurrences.listenable(),
            builder: (context, _, _) {
              final streak = repo.currentStreak();
              final impact = repo.careerImpact();
              final categoryBreakdown = _categoryBreakdown(repo);

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 120),
                children: [
                  _BigStreakCard(streak: streak),
                  const SizedBox(height: 18),
                  CareerImpactCard(impact: impact, streak: streak),
                  const SizedBox(height: 18),
                  NeumorphicSurface(
                    padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const _SectionLabel(
                          icon: Icons.donut_small_rounded,
                          label: 'Where the discipline lives',
                        ),
                        const SizedBox(height: 16),
                        if (categoryBreakdown.isEmpty)
                          Text(
                            'Start completing tasks to see your map.',
                            style: TextStyle(
                              color: AppColors.textSecondary
                                  .withValues(alpha: 0.85),
                              fontSize: 12.5,
                            ),
                          )
                        else
                          ...categoryBreakdown.map(
                            (e) => Padding(
                              padding: const EdgeInsets.only(bottom: 12),
                              child: _CategoryRow(
                                label: e.label,
                                ratio: e.ratio,
                                color: e.color,
                                completed: e.completed,
                                total: e.total,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  List<_CategoryStat> _categoryBreakdown(TaskRepository repo) {
    final today = DateTime.now();
    final t = DateTime(today.year, today.month, today.day);
    final agg = <String, _CatAcc>{};
    for (int i = 0; i < 14; i++) {
      final d = t.subtract(Duration(days: i));
      for (final dt in repo.tasksForDay(d)) {
        final k = dt.task.category.label;
        final acc = agg.putIfAbsent(
            k,
            () => _CatAcc(
                label: k, color: Color(dt.task.colorValue)));
        acc.total += 1;
        if (dt.isCompleted) acc.completed += 1;
      }
    }
    final list = agg.values
        .map((a) => _CategoryStat(
              label: a.label,
              color: a.color,
              completed: a.completed,
              total: a.total,
              ratio: a.total == 0 ? 0 : a.completed / a.total,
            ))
        .toList();
    list.sort((a, b) => b.total.compareTo(a.total));
    return list;
  }
}

class _CatAcc {
  _CatAcc({required this.label, required this.color});
  final String label;
  final Color color;
  int total = 0;
  int completed = 0;
}

class _CategoryStat {
  const _CategoryStat({
    required this.label,
    required this.color,
    required this.completed,
    required this.total,
    required this.ratio,
  });

  final String label;
  final Color color;
  final int completed;
  final int total;
  final double ratio;
}

class _BigStreakCard extends StatelessWidget {
  const _BigStreakCard({required this.streak});

  final int streak;

  String get _message {
    if (streak == 0) return 'Streak starts today.';
    if (streak == 1) return 'Day 1. The hardest one is behind you.';
    if (streak <= 3) return 'Building.';
    if (streak <= 6) return 'You\'re in it.';
    if (streak <= 13) return 'Week strong. Keep showing up.';
    if (streak <= 29) return 'Two weeks. This is who you are now.';
    if (streak <= 59) return 'A month. That\'s identity, not effort.';
    if (streak <= 99) return 'Two months. Muscle memory now.';
    return 'Triple digits. Quietly impressive.';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF3A2A0E), Color(0xFF1A1410)],
        ),
        boxShadow: [
          ...AppShadows.raised(intensity: 1.0),
          ...AppShadows.glow(AppColors.warning, intensity: 0.4),
        ],
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.35),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.glowGradient(AppColors.warning),
              boxShadow: AppShadows.glow(AppColors.warning, intensity: 0.6),
            ),
            child: const Icon(
              Icons.local_fire_department_rounded,
              color: Colors.white,
              size: 36,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$streak',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        streak == 1 ? 'day' : 'days',
                        style: TextStyle(
                          color: AppColors.warning,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  _message,
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.95),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({
    required this.label,
    required this.ratio,
    required this.color,
    required this.completed,
    required this.total,
  });

  final String label;
  final double ratio;
  final Color color;
  final int completed;
  final int total;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        ProgressArc(
          value: ratio,
          color: color,
          size: 38,
          stroke: 4,
          center: Text(
            '${(ratio * 100).round()}',
            style: TextStyle(
              color: color,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: SizedBox(
                  height: 6,
                  child: Stack(
                    children: [
                      Container(color: AppColors.surfaceLow),
                      FractionallySizedBox(
                        widthFactor: ratio,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: AppColors.glowGradient(color),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$completed/$total',
          style: TextStyle(
            color: AppColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
