import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../models/task.dart';
import '../services/hive_service.dart';
import '../services/journal_repository.dart';
import '../services/preferences_service.dart';
import '../services/task_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/confidence_orb.dart';
import '../widgets/past_week_glimpse.dart';
import '../widgets/task_tile_3d.dart';
import 'add_task_screen.dart';
import 'calendar_screen.dart';
import 'redirect_modal.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.repo,
    required this.journalRepo,
  });

  final TaskRepository repo;
  final JournalRepository journalRepo;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _prefs = PreferencesService.instance;

  DateTime get _today {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  String get _greeting {
    final h = DateTime.now().hour;
    if (h < 5) return 'Late night focus';
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    if (h < 21) return 'Good evening';
    return 'Night session';
  }

  IconData get _greetingIcon {
    final h = DateTime.now().hour;
    if (h < 5 || h >= 21) return Icons.dark_mode_rounded;
    if (h < 12) return Icons.wb_sunny_rounded;
    if (h < 17) return Icons.wb_cloudy_rounded;
    return Icons.nights_stay_rounded;
  }

  void _openEdit([Task? task]) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AddTaskScreen(repo: widget.repo, existing: task),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    ).then((_) => setState(() {}));
  }

  void _openRedirect() {
    RedirectModal.show(context, journalRepo: widget.journalRepo);
  }

  void _openCalendar() {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => CalendarScreen(repo: widget.repo)),
    );
  }

  @override
  void initState() {
    super.initState();
    _prefs.addListener(_onPrefsChanged);
  }

  @override
  void dispose() {
    _prefs.removeListener(_onPrefsChanged);
    super.dispose();
  }

  void _onPrefsChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        child: ValueListenableBuilder<Box<Task>>(
          valueListenable: HiveService.tasks.listenable(),
          builder: (context, _, _) {
            return ValueListenableBuilder<Box<TaskOccurrence>>(
              valueListenable: HiveService.occurrences.listenable(),
              builder: (context, _, _) {
                final dayTasks = widget.repo.tasksForDay(_today);
                final completed =
                    dayTasks.where((t) => t.isCompleted).length;
                final total = dayTasks.length;
                final ratio = total == 0 ? 0.0 : completed / total;
                final isNight = _prefs.isNightMode;

                return ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 120),
                  children: [
                    _Header(
                      greeting: _greeting,
                      icon: _greetingIcon,
                      today: _today,
                      onSettings: _openSettings,
                    ),
                    const SizedBox(height: 16),
                    _RedirectButton(
                      onTap: _openRedirect,
                      isNight: isNight,
                    ),
                    const SizedBox(height: 26),
                    Center(
                      child: ConfidenceOrb(
                        ratio: ratio,
                        completed: completed,
                        total: total,
                      ),
                    ),
                    const SizedBox(height: 26),
                    PastWeekGlimpse(
                      repo: widget.repo,
                      onTap: _openCalendar,
                    ),
                    const SizedBox(height: 26),
                    _SectionLabel(
                      icon: Icons.today_rounded,
                      label: 'Today',
                      trailing: '$total task${total == 1 ? '' : 's'}',
                    ),
                    const SizedBox(height: 12),
                    if (dayTasks.isEmpty)
                      _EmptyTodayCard(onAdd: () => _openEdit())
                    else
                      ..._buildTaskList(dayTasks),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildTaskList(List<DayTask> items) {
    final widgets = <Widget>[];
    for (final dt in items) {
      widgets.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Task3DTile(
            dayTask: dt,
            onToggle: () => widget.repo.toggleCompletion(dt.task, dt.day),
            onLongPress: () => _openEdit(dt.task),
          ),
        ),
      );
    }
    return widgets;
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.greeting,
    required this.icon,
    required this.today,
    required this.onSettings,
  });

  final String greeting;
  final IconData icon;
  final DateTime today;
  final VoidCallback onSettings;

  @override
  Widget build(BuildContext context) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: AppColors.glowGradient(AppColors.accent),
          ),
          child: Icon(icon, color: Colors.white, size: 22),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                greeting,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                '${months[today.month - 1]} ${today.day}',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          icon: const Icon(Icons.settings_outlined,
              color: AppColors.textSecondary),
          onPressed: onSettings,
        ),
      ],
    );
  }
}

class _RedirectButton extends StatelessWidget {
  const _RedirectButton({required this.onTap, required this.isNight});

  final VoidCallback onTap;
  final bool isNight;

  @override
  Widget build(BuildContext context) {
    final accent = isNight ? AppColors.warning : AppColors.accent;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: EdgeInsets.symmetric(
          horizontal: 20,
          vertical: isNight ? 22 : 16,
        ),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: AppColors.glowGradient(accent),
          boxShadow:
              AppShadows.glow(accent, intensity: isNight ? 1.0 : 0.55),
          border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
        ),
        child: Row(
          children: [
            Icon(
              isNight
                  ? Icons.nights_stay_rounded
                  : Icons.shield_moon_rounded,
              color: Colors.white,
              size: isNight ? 28 : 24,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isNight ? 'Feeling the pull?' : 'Redirect',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: isNight ? 17 : 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    isNight
                        ? 'Tap. The urge passes in minutes.'
                        : 'Tap when you feel an urge.',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.92),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded,
                color: Colors.white, size: 22),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({
    required this.icon,
    required this.label,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 18),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 13,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        const Spacer(),
        if (trailing != null)
          Text(
            trailing!,
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
      ],
    );
  }
}

class _EmptyTodayCard extends StatelessWidget {
  const _EmptyTodayCard({required this.onAdd});

  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onAdd,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: AppColors.surfaceGradient,
          border: Border.all(
            color: AppColors.accent.withValues(alpha: 0.25),
          ),
        ),
        child: Column(
          children: [
            Icon(Icons.auto_awesome_rounded,
                color: AppColors.accent.withValues(alpha: 0.8), size: 28),
            const SizedBox(height: 10),
            const Text(
              'Empty canvas',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Tap to bucket your first win.',
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.85),
                fontSize: 12.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
