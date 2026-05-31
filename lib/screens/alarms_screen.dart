import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

import '../models/alarm_record.dart';
import '../services/alarm_service.dart';
import '../services/hive_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/neumorphic.dart';
import 'alarm_editor_screen.dart';

class AlarmsScreen extends StatelessWidget {
  const AlarmsScreen({super.key});

  /// Opens the editor with a fresh alarm draft. Used by both the inline edit
  /// taps here and the shell's edge-tab "add" affordance on the Wake tab.
  static Future<void> openNewEditor(BuildContext context) {
    final draft = AlarmRecord(
      id: const Uuid().v4(),
      hour: 6,
      minute: 30,
      label: '',
      weekdayMask: 0x1F, // weekdays default
      enabled: true,
    );
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AlarmEditorScreen(record: draft, isNew: true),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: const Text('Wake up'),
      ),
      body: ValueListenableBuilder<Box<AlarmRecord>>(
        valueListenable: HiveService.alarms.listenable(),
        builder: (context, box, _) {
          final alarms = box.values.toList()
            ..sort((a, b) {
              final am = a.hour * 60 + a.minute;
              final bm = b.hour * 60 + b.minute;
              return am.compareTo(bm);
            });

          if (alarms.isEmpty) {
            return const _EmptyState();
          }

          final next = _nextAcrossAll(alarms);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 140),
            children: [
              if (next != null) _NextUpBanner(record: next),
              const SizedBox(height: 16),
              for (final r in alarms) ...[
                _AlarmTile(record: r, onTap: () => _openExisting(context, r)),
                const SizedBox(height: 12),
              ],
            ],
          );
        },
      ),
    );
  }

  AlarmRecord? _nextAcrossAll(List<AlarmRecord> alarms) {
    final enabled = alarms.where((a) => a.enabled).toList();
    if (enabled.isEmpty) return null;
    enabled.sort((a, b) => a.nextFireTime().compareTo(b.nextFireTime()));
    return enabled.first;
  }

  Future<void> _openExisting(BuildContext context, AlarmRecord existing) {
    return Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AlarmEditorScreen(record: existing, isNew: false),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: AppColors.glowGradient(AppColors.warning),
                boxShadow: AppShadows.glow(AppColors.warning, intensity: 0.6),
              ),
              child: const Icon(
                Icons.wb_sunny_rounded,
                color: Colors.white,
                size: 44,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'No alarms yet',
              style: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 18,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Set one. Tomorrow morning starts the day you said you wanted.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.textSecondary.withValues(alpha: 0.85),
                fontSize: 13,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NextUpBanner extends StatelessWidget {
  const _NextUpBanner({required this.record});

  final AlarmRecord record;

  @override
  Widget build(BuildContext context) {
    final next = record.nextFireTime();
    final delta = next.difference(DateTime.now());

    String fromNow;
    if (delta.inMinutes < 1) {
      fromNow = 'in less than a minute';
    } else if (delta.inHours < 1) {
      fromNow = 'in ${delta.inMinutes} min';
    } else if (delta.inHours < 24) {
      final h = delta.inHours;
      final m = delta.inMinutes - h * 60;
      fromNow = m == 0 ? 'in $h h' : 'in $h h $m min';
    } else {
      fromNow = 'in ${delta.inDays} d ${delta.inHours - delta.inDays * 24} h';
    }

    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF2A1F0E), Color(0xFF13110E)],
        ),
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.35),
        ),
        boxShadow: AppShadows.glow(AppColors.warning, intensity: 0.4),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.alarm_on_rounded,
            color: AppColors.warning,
            size: 22,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Next: ${_fmtTime(record.hour, record.minute)}',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  fromNow,
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.85),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _fmtTime(int h, int m) {
    final dt = DateTime(2000, 1, 1, h, m);
    return DateFormat.jm().format(dt);
  }
}

class _AlarmTile extends StatelessWidget {
  const _AlarmTile({required this.record, required this.onTap});

  final AlarmRecord record;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final time = DateTime(2000, 1, 1, record.hour, record.minute);
    final timeText = DateFormat('h:mm').format(time);
    final amPm = DateFormat('a').format(time);

    return NeumorphicSurface(
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      timeText,
                      style: TextStyle(
                        color: record.enabled
                            ? AppColors.textPrimary
                            : AppColors.textMuted,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        amPm,
                        style: TextStyle(
                          color: record.enabled
                              ? AppColors.warning
                              : AppColors.textMuted,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  record.label.isEmpty
                      ? record.repeatLabel
                      : '${record.label} · ${record.repeatLabel}',
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.9),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: record.enabled,
            activeThumbColor: AppColors.warning,
            onChanged: (v) => AlarmService.setEnabled(record, v),
          ),
        ],
      ),
    );
  }
}
