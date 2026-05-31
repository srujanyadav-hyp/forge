import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../models/enums.dart';
import '../models/task.dart';
import '../services/notification_service.dart';
import '../services/task_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/glow_button.dart';
import '../widgets/neumorphic.dart';
import '../widgets/task_icons.dart';

class AddTaskScreen extends StatefulWidget {
  const AddTaskScreen({super.key, required this.repo, this.existing});

  final TaskRepository repo;
  final Task? existing;

  @override
  State<AddTaskScreen> createState() => _AddTaskScreenState();
}

class _AddTaskScreenState extends State<AddTaskScreen> {
  static const _uuid = Uuid();

  // Curated icon set keyed by category.
  static const Map<TaskCategory, List<IconData>> _icons = {
    TaskCategory.work: [
      Icons.work_outline_rounded,
      Icons.code_rounded,
      Icons.computer_rounded,
      Icons.event_note_rounded,
      Icons.assignment_rounded,
    ],
    TaskCategory.health: [
      Icons.fitness_center_rounded,
      Icons.directions_run_rounded,
      Icons.self_improvement_rounded,
      Icons.restaurant_rounded,
      Icons.water_drop_rounded,
      Icons.bedtime_rounded,
    ],
    TaskCategory.learning: [
      Icons.menu_book_rounded,
      Icons.school_rounded,
      Icons.psychology_rounded,
      Icons.language_rounded,
      Icons.science_rounded,
    ],
    TaskCategory.personal: [
      Icons.checklist_rounded,
      Icons.home_rounded,
      Icons.shopping_bag_rounded,
      Icons.cleaning_services_rounded,
    ],
    TaskCategory.finance: [
      Icons.savings_rounded,
      Icons.attach_money_rounded,
      Icons.account_balance_rounded,
      Icons.trending_up_rounded,
    ],
    TaskCategory.creative: [
      Icons.brush_rounded,
      Icons.music_note_rounded,
      Icons.camera_alt_rounded,
      Icons.edit_note_rounded,
    ],
    TaskCategory.social: [
      Icons.people_alt_rounded,
      Icons.favorite_rounded,
      Icons.celebration_rounded,
      Icons.coffee_rounded,
    ],
  };

  late final TextEditingController _title;
  late DateTime _startDate;
  DateTime? _time;
  late Recurrence _recurrence;
  late int _weekdayMask;
  late TaskCategory _category;
  late int _careerWeight;
  late int _colorValue;
  late int _iconCode;
  late bool _isAvoidTask;
  late int _intervalHours;
  late int _intervalStartHour;
  late int _intervalEndHour;

  bool get _editing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _title = TextEditingController(text: e?.title ?? '');
    _startDate = e?.startDate ?? _today();
    _time = e?.time;
    _recurrence = e?.recurrence ?? Recurrence.none;
    _weekdayMask = e?.weekdayMask ?? 0;
    _category = e?.category ?? TaskCategory.personal;
    _careerWeight = e?.careerWeight ?? 3;
    _colorValue = e?.colorValue ?? AppColors.tilePalette[0].toARGB32();
    _iconCode = e?.iconCode ?? _icons[_category]!.first.codePoint;
    _isAvoidTask = e?.isAvoidTask ?? false;
    _intervalHours = e?.intervalHours ?? 0;
    _intervalStartHour = e?.intervalStartHour ?? 9;
    _intervalEndHour = e?.intervalEndHour ?? 21;
  }

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2099),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(
            primary: AppColors.accent,
            surface: AppColors.surface,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) setState(() => _startDate = picked);
  }

  Future<void> _pickTime() async {
    final initial = _time != null
        ? TimeOfDay(hour: _time!.hour, minute: _time!.minute)
        : const TimeOfDay(hour: 9, minute: 0);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: ColorScheme.dark(
            primary: AppColors.accent,
            surface: AppColors.surface,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _time =
          DateTime(2000, 1, 1, picked.hour, picked.minute));
    }
  }

  Future<void> _save() async {
    final title = _title.text.trim();
    if (title.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Give it a name first')),
      );
      return;
    }
    final task = Task(
      id: widget.existing?.id ?? _uuid.v4(),
      title: title,
      iconCode: _iconCode,
      colorValue: _colorValue,
      startDate: _startDate,
      time: _time,
      recurrence: _recurrence,
      weekdayMask: _weekdayMask,
      category: _category,
      careerWeight: _careerWeight,
      createdAt: widget.existing?.createdAt,
      archived: widget.existing?.archived ?? false,
      isAvoidTask: _isAvoidTask,
      intervalHours: _intervalHours,
      intervalStartHour: _intervalStartHour,
      intervalEndHour: _intervalEndHour,
    );
    await widget.repo.saveTask(task);
    await NotificationService.rescheduleTask(task);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final t = widget.existing;
    if (t == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete this task?'),
        content: const Text(
          'All history for this task will be removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(
                foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await NotificationService.cancelTask(t.id);
    await widget.repo.deleteTask(t.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final color = Color(_colorValue);
    final icons = _icons[_category]!;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(_editing ? 'Edit task' : 'New task'),
        actions: [
          if (_editing)
            IconButton(
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.danger),
              onPressed: _delete,
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 6, 20, 120),
        children: [
          // Preview card
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(28),
              gradient: LinearGradient(
                colors: [
                  color.withValues(alpha: 0.45),
                  color.withValues(alpha: 0.10),
                ],
              ),
              boxShadow: [
                ...AppShadows.glow(color, intensity: 0.45),
                ...AppShadows.raised(intensity: 0.6),
              ],
              border:
                  Border.all(color: color.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.18),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3)),
                  ),
                  child: Icon(
                    taskIconFor(_iconCode),
                    color: Colors.white,
                    size: 28,
                  ),
                ),
                const SizedBox(width: 18),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _title.text.isEmpty ? 'New ritual' : _title.text,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${_category.label} · ${_recurrence.label}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // Avoid-task toggle
          _AvoidToggle(
            value: _isAvoidTask,
            color: color,
            onChanged: (v) => setState(() => _isAvoidTask = v),
          ),
          const SizedBox(height: 18),

          // Title input
          NeumorphicInset(
            child: TextField(
              controller: _title,
              onChanged: (_) => setState(() {}),
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
              decoration: InputDecoration(
                hintText: _isAvoidTask
                    ? 'What to stay away from'
                    : 'Give it a short name',
                hintStyle: const TextStyle(color: AppColors.textMuted),
                border: InputBorder.none,
                isDense: true,
              ),
            ),
          ),
          const SizedBox(height: 22),

          _SectionLabel(icon: Icons.category_rounded, label: 'Category'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: TaskCategory.values.map((c) {
              final selected = c == _category;
              return _Pill(
                label: c.label,
                selected: selected,
                color: color,
                onTap: () => setState(() {
                  _category = c;
                  _iconCode = _icons[c]!.first.codePoint;
                }),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),

          _SectionLabel(icon: Icons.emoji_emotions_rounded, label: 'Icon'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: icons.map((ic) {
              final selected = ic.codePoint == _iconCode;
              return GestureDetector(
                onTap: () => setState(() => _iconCode = ic.codePoint),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: selected
                        ? AppColors.glowGradient(color)
                        : null,
                    color: selected ? null : AppColors.surfaceLow,
                    border: Border.all(
                      color: selected
                          ? Colors.white.withValues(alpha: 0.18)
                          : Colors.white.withValues(alpha: 0.05),
                    ),
                    boxShadow: selected
                        ? AppShadows.glow(color, intensity: 0.4)
                        : null,
                  ),
                  child: Icon(
                    ic,
                    color: selected ? Colors.white : AppColors.textSecondary,
                    size: 22,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),

          _SectionLabel(icon: Icons.palette_rounded, label: 'Accent'),
          const SizedBox(height: 10),
          Row(
            children: AppColors.tilePalette.map((c) {
              final v = c.toARGB32();
              final selected = v == _colorValue;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: GestureDetector(
                  onTap: () => setState(() => _colorValue = v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    width: selected ? 38 : 30,
                    height: selected ? 38 : 30,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: AppColors.glowGradient(c),
                      boxShadow:
                          selected ? AppShadows.glow(c, intensity: 0.5) : null,
                      border: Border.all(
                        color: selected
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.08),
                        width: selected ? 1.4 : 1,
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 22),

          _SectionLabel(icon: Icons.event_rounded, label: 'When'),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _RowAction(
                  icon: Icons.calendar_today_rounded,
                  label: _formatDate(_startDate),
                  onTap: _pickDate,
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _RowAction(
                  icon: Icons.schedule_rounded,
                  label: _time == null
                      ? 'No time'
                      : '${_time!.hour.toString().padLeft(2, '0')}:${_time!.minute.toString().padLeft(2, '0')}',
                  onTap: _pickTime,
                  color: color,
                  trailing: _time != null
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded, size: 18),
                          color: AppColors.textMuted,
                          onPressed: () => setState(() => _time = null),
                        )
                      : null,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          _SectionLabel(icon: Icons.repeat_rounded, label: 'Repeat'),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: Recurrence.values.map((r) {
              final selected = r == _recurrence;
              return _Pill(
                label: r.label,
                selected: selected,
                color: color,
                onTap: () => setState(() => _recurrence = r),
              );
            }).toList(),
          ),
          if (_recurrence == Recurrence.weekly) ...[
            const SizedBox(height: 12),
            _WeekdayPicker(
              mask: _weekdayMask,
              color: color,
              onChanged: (m) => setState(() => _weekdayMask = m),
            ),
          ],
          const SizedBox(height: 22),

          _SectionLabel(
            icon: Icons.notifications_active_rounded,
            label: 'Reminder mode',
          ),
          const SizedBox(height: 6),
          Text(
            'Ping multiple times per day (water, stretch, posture, etc).',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          _IntervalSection(
            intervalHours: _intervalHours,
            startHour: _intervalStartHour,
            endHour: _intervalEndHour,
            color: color,
            onChanged: (h, s, e) => setState(() {
              _intervalHours = h;
              _intervalStartHour = s;
              _intervalEndHour = e;
            }),
          ),
          const SizedBox(height: 22),

          _SectionLabel(
              icon: Icons.trending_up_rounded, label: 'Career weight'),
          const SizedBox(height: 4),
          Text(
            'How much missing this affects your growth.',
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: List.generate(5, (i) {
              final idx = i + 1;
              final selected = idx <= _careerWeight;
              return Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _careerWeight = idx),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        gradient: selected
                            ? AppColors.glowGradient(color)
                            : null,
                        color: selected ? null : AppColors.surfaceLow,
                        border: Border.all(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.18)
                              : Colors.white.withValues(alpha: 0.05),
                        ),
                      ),
                      child: Center(
                        child: Icon(
                          Icons.bolt_rounded,
                          color: selected
                              ? Colors.white
                              : AppColors.textMuted,
                          size: 18,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: GlowButton(
          onTap: _save,
          color: color,
          padding:
              const EdgeInsets.symmetric(horizontal: 30, vertical: 16),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.check_rounded),
              const SizedBox(width: 8),
              Text(_editing ? 'Save changes' : 'Add to bucket'),
            ],
          ),
        ),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }

  String _formatDate(DateTime d) {
    final months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${months[d.month - 1]} ${d.day}';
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

class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          gradient: selected ? AppColors.glowGradient(color) : null,
          color: selected ? null : AppColors.surfaceLow,
          border: Border.all(
            color: selected
                ? Colors.white.withValues(alpha: 0.18)
                : Colors.white.withValues(alpha: 0.05),
          ),
          boxShadow:
              selected ? AppShadows.glow(color, intensity: 0.3) : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontWeight: FontWeight.w700,
            fontSize: 12.5,
          ),
        ),
      ),
    );
  }
}

class _RowAction extends StatelessWidget {
  const _RowAction({
    required this.icon,
    required this.label,
    required this.onTap,
    required this.color,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: AppColors.surfaceLow,
            border: Border.all(
                color: Colors.white.withValues(alpha: 0.05)),
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color.withValues(alpha: 0.18),
                  border:
                      Border.all(color: color.withValues(alpha: 0.45)),
                ),
                child: Icon(icon, color: color, size: 16),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}

class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({
    required this.mask,
    required this.color,
    required this.onChanged,
  });

  final int mask;
  final Color color;
  final ValueChanged<int> onChanged;

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(7, (i) {
        final bit = 1 << i;
        final selected = (mask & bit) != 0;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 3),
            child: GestureDetector(
              onTap: () => onChanged(mask ^ bit),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                height: 38,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: selected
                      ? AppColors.glowGradient(color)
                      : null,
                  color: selected ? null : AppColors.surfaceLow,
                  border: Border.all(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.18)
                        : Colors.white.withValues(alpha: 0.05),
                  ),
                ),
                child: Center(
                  child: Text(
                    _labels[i],
                    style: TextStyle(
                      color: selected
                          ? Colors.white
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _IntervalSection extends StatelessWidget {
  const _IntervalSection({
    required this.intervalHours,
    required this.startHour,
    required this.endHour,
    required this.color,
    required this.onChanged,
  });

  final int intervalHours;
  final int startHour;
  final int endHour;
  final Color color;
  final void Function(int hours, int startHour, int endHour) onChanged;

  static const _intervalChoices = [0, 1, 2, 3, 4, 6];

  List<String> _previewTimes() {
    if (intervalHours <= 0) return const [];
    final out = <String>[];
    int h = startHour;
    while (h <= endHour) {
      out.add('${h.toString().padLeft(2, '0')}:00');
      h += intervalHours;
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final times = _previewTimes();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _intervalChoices.map((h) {
            final selected = h == intervalHours;
            return GestureDetector(
              onTap: () => onChanged(h, startHour, endHour),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: selected
                      ? AppColors.glowGradient(color)
                      : null,
                  color: selected ? null : AppColors.surfaceLow,
                  border: Border.all(
                    color: selected
                        ? Colors.white.withValues(alpha: 0.18)
                        : Colors.white.withValues(alpha: 0.05),
                  ),
                ),
                child: Text(
                  h == 0 ? 'Off' : 'Every ${h}h',
                  style: TextStyle(
                    color:
                        selected ? Colors.white : AppColors.textSecondary,
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
        if (intervalHours > 0) ...[
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _HourField(
                  label: 'Start',
                  hour: startHour,
                  color: color,
                  onChanged: (h) {
                    final newEnd =
                        endHour < h + intervalHours ? h + intervalHours : endHour;
                    onChanged(intervalHours, h, newEnd.clamp(0, 23));
                  },
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _HourField(
                  label: 'End',
                  hour: endHour,
                  color: color,
                  onChanged: (h) {
                    onChanged(intervalHours, startHour, h);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              color: color.withValues(alpha: 0.08),
              border: Border.all(color: color.withValues(alpha: 0.3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${times.length} ping${times.length == 1 ? '' : 's'} per day',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  times.join('  ·  '),
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _HourField extends StatelessWidget {
  const _HourField({
    required this.label,
    required this.hour,
    required this.color,
    required this.onChanged,
  });

  final String label;
  final int hour;
  final Color color;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        color: AppColors.surfaceLow,
        border: Border.all(color: Colors.white.withValues(alpha: 0.05)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label.toUpperCase(),
            style: TextStyle(
              color: AppColors.textMuted,
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.remove_circle_outline_rounded,
                    color: color, size: 22),
                onPressed:
                    hour > 0 ? () => onChanged(hour - 1) : null,
              ),
              Text(
                '${hour.toString().padLeft(2, '0')}:00',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.add_circle_outline_rounded,
                    color: color, size: 22),
                onPressed:
                    hour < 23 ? () => onChanged(hour + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AvoidToggle extends StatelessWidget {
  const _AvoidToggle({
    required this.value,
    required this.color,
    required this.onChanged,
  });

  final bool value;
  final Color color;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final accent = value ? AppColors.danger : color;
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: AppColors.surface,
          border: Border.all(color: accent.withValues(alpha: 0.4)),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: accent.withValues(alpha: 0.18),
                border: Border.all(color: accent.withValues(alpha: 0.5)),
              ),
              child: Icon(
                value ? Icons.block_rounded : Icons.check_circle_outline_rounded,
                color: accent,
                size: 20,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    value ? 'Avoid task' : 'Regular task',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value
                        ? 'Success = NOT doing it today.'
                        : 'Success = doing it today.',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeThumbColor: AppColors.danger,
            ),
          ],
        ),
      ),
    );
  }
}
