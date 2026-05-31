import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:table_calendar/table_calendar.dart';

import '../models/task.dart';
import '../services/hive_service.dart';
import '../services/task_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/neumorphic.dart';
import '../widgets/task_tile_3d.dart';
import 'add_task_screen.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.repo});

  final TaskRepository repo;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _focused = DateTime.now();
  DateTime _selected = _normalised(DateTime.now());
  CalendarFormat _format = CalendarFormat.month;

  static DateTime _normalised(DateTime d) =>
      DateTime(d.year, d.month, d.day);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Calendar'),
        actions: [
          IconButton(
            tooltip: 'Today',
            icon: const Icon(Icons.today_rounded),
            onPressed: () => setState(() {
              _focused = DateTime.now();
              _selected = _normalised(DateTime.now());
            }),
          ),
        ],
      ),
      body: ValueListenableBuilder<Box<Task>>(
        valueListenable: HiveService.tasks.listenable(),
        builder: (context, _, _) {
          return ValueListenableBuilder<Box<TaskOccurrence>>(
            valueListenable: HiveService.occurrences.listenable(),
            builder: (context, _, _) {
              final tasksForSelected =
                  widget.repo.tasksForDay(_selected);

              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 140),
                children: [
                  NeumorphicSurface(
                    padding: const EdgeInsets.fromLTRB(10, 14, 10, 8),
                    child: TableCalendar(
                      firstDay: DateTime(2020),
                      lastDay: DateTime(2099, 12, 31),
                      focusedDay: _focused,
                      selectedDayPredicate: (d) =>
                          isSameDay(d, _selected),
                      onDaySelected: (sel, foc) => setState(() {
                        _selected = _normalised(sel);
                        _focused = foc;
                      }),
                      calendarFormat: _format,
                      availableCalendarFormats: const {
                        CalendarFormat.month: 'Month',
                        CalendarFormat.twoWeeks: '2 weeks',
                        CalendarFormat.week: 'Week',
                      },
                      onFormatChanged: (f) =>
                          setState(() => _format = f),
                      headerStyle: HeaderStyle(
                        titleCentered: true,
                        formatButtonShowsNext: false,
                        formatButtonDecoration: BoxDecoration(
                          color:
                              AppColors.accent.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                              color: AppColors.accent
                                  .withValues(alpha: 0.4)),
                        ),
                        formatButtonTextStyle: const TextStyle(
                          color: AppColors.accentGlow,
                          fontWeight: FontWeight.w700,
                          fontSize: 12,
                        ),
                        titleTextStyle: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                        leftChevronIcon: const Icon(
                          Icons.chevron_left_rounded,
                          color: AppColors.textSecondary,
                        ),
                        rightChevronIcon: const Icon(
                          Icons.chevron_right_rounded,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      daysOfWeekStyle: const DaysOfWeekStyle(
                        weekdayStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                        weekendStyle: TextStyle(
                          color: AppColors.textMuted,
                          fontWeight: FontWeight.w700,
                          fontSize: 11,
                        ),
                      ),
                      calendarBuilders: CalendarBuilders(
                        defaultBuilder: (context, day, _) => _DayCell(
                          day: day,
                          ratio: widget.repo.completionRatio(day),
                        ),
                        outsideBuilder: (context, day, _) => Opacity(
                          opacity: 0.35,
                          child: _DayCell(
                            day: day,
                            ratio: widget.repo.completionRatio(day),
                          ),
                        ),
                        selectedBuilder: (context, day, _) => _DayCell(
                          day: day,
                          ratio: widget.repo.completionRatio(day),
                          selected: true,
                        ),
                        todayBuilder: (context, day, _) => _DayCell(
                          day: day,
                          ratio: widget.repo.completionRatio(day),
                          today: true,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _SelectedDayHeader(
                    day: _selected,
                    total: tasksForSelected.length,
                  ),
                  const SizedBox(height: 10),
                  if (tasksForSelected.isEmpty)
                    NeumorphicSurface(
                      padding: const EdgeInsets.symmetric(vertical: 26),
                      child: Center(
                        child: Text(
                          'Nothing scheduled.',
                          style: TextStyle(
                            color: AppColors.textSecondary
                                .withValues(alpha: 0.9),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    )
                  else
                    ...tasksForSelected.map(
                      (dt) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Task3DTile(
                          dayTask: dt,
                          onToggle: () => widget.repo
                              .toggleCompletion(dt.task, dt.day),
                          onLongPress: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => AddTaskScreen(
                                repo: widget.repo,
                                existing: dt.task,
                              ),
                            ),
                          ),
                          compact: true,
                        ),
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
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.ratio,
    this.selected = false,
    this.today = false,
  });

  final DateTime day;
  final double? ratio;
  final bool selected;
  final bool today;

  Color _ringColor() {
    final r = ratio;
    if (r == null) return AppColors.textMuted.withValues(alpha: 0.4);
    if (r >= 1.0) return AppColors.success;
    if (r >= 0.5) return AppColors.accent;
    if (r > 0) return AppColors.warning;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    final ring = _ringColor();
    final isPast = day.isBefore(
        DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day));
    return Center(
      child: Container(
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: selected
              ? AppColors.glowGradient(AppColors.accent)
              : null,
          color: selected ? null : Colors.transparent,
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.2)
                : today
                    ? AppColors.accent.withValues(alpha: 0.7)
                    : ratio != null
                        ? ring.withValues(alpha: 0.45)
                        : Colors.transparent,
            width: selected ? 1.2 : 1.4,
          ),
          boxShadow: selected
              ? AppShadows.glow(AppColors.accent, intensity: 0.5)
              : null,
        ),
        child: SizedBox(
          width: 36,
          height: 36,
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: TextStyle(
                    color: selected
                        ? Colors.white
                        : isPast && ratio == null
                            ? AppColors.textMuted
                            : AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                if (ratio != null)
                  Container(
                    margin: const EdgeInsets.only(top: 2),
                    width: 6,
                    height: 6,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: selected ? Colors.white : ring,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectedDayHeader extends StatelessWidget {
  const _SelectedDayHeader({required this.day, required this.total});

  final DateTime day;
  final int total;

  @override
  Widget build(BuildContext context) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final weekdays = [
      'Monday', 'Tuesday', 'Wednesday', 'Thursday',
      'Friday', 'Saturday', 'Sunday'
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: AppColors.glowGradient(AppColors.accent),
            ),
            child: Center(
              child: Text(
                '${day.day}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  weekdays[day.weekday - 1],
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${months[day.month - 1]} ${day.day}, ${day.year}',
                  style: TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '$total task${total == 1 ? '' : 's'}',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
