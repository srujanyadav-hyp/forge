import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

import '../models/enums.dart';
import 'task_repository.dart';

/// Bridges the Flutter app and the native Android home-screen widget.
///
/// Two responsibilities:
///   1. Push 14 days of per-day snapshots into SharedPreferences so the
///      widget can render the correct day natively, even after midnight
///      with no app launches.
///   2. Provide a pending-toggle queue used by the background isolate when
///      the user taps a row dot. The app drains the queue on next start /
///      resume and applies the toggles to Hive.
class HomeWidgetService {
  HomeWidgetService._();

  static const _androidProviderName = 'MyBucketWidget';
  static const _qualifiedProvider = 'com.example.mybucket.MyBucketWidget';
  static const _appGroupId = 'group.com.example.mybucket';

  static const int _daysAhead = 14;

  static const List<String> _monthsShort = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static bool _initialised = false;

  static Future<void> init() async {
    if (_initialised) return;
    try {
      await HomeWidget.setAppGroupId(_appGroupId);
    } catch (e) {
      if (kDebugMode) debugPrint('home_widget setAppGroupId failed: $e');
    }
    _initialised = true;
  }

  /// Compute snapshots for today + the next 13 days and push them all to the
  /// widget's SharedPreferences. Kotlin will pick the right one each refresh
  /// based on the device's current date.
  static Future<void> push(TaskRepository repo) async {
    if (!_initialised) await init();
    try {
      final today = _today();
      final streak = repo.currentStreak();
      final dateKeys = <String>[];

      for (int offset = 0; offset < _daysAhead; offset++) {
        final day = today.add(Duration(days: offset));
        final key = _dayKey(day);
        dateKeys.add(key);
        final json = _buildDaySnapshot(repo, day, streak: streak);
        await HomeWidget.saveWidgetData<String>('data_$key', json);
      }

      // Index of which date keys are populated, so old keys can be cleaned
      // up (or ignored) by Kotlin.
      await HomeWidget.saveWidgetData<String>('active_keys', dateKeys.join(','));
      await HomeWidget.saveWidgetData<String>('today_key', _dayKey(today));

      await HomeWidget.updateWidget(
        androidName: _androidProviderName,
        qualifiedAndroidName: _qualifiedProvider,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('home_widget push failed: $e');
    }
  }

  /// Drain queued toggles that the background isolate recorded while the
  /// app was closed, applying them to the repository.
  static Future<int> drainPendingToggles(TaskRepository repo) async {
    if (!_initialised) await init();
    try {
      final raw = await HomeWidget.getWidgetData<String>(
        'pending_toggles',
        defaultValue: '',
      );
      if (raw == null || raw.isEmpty) return 0;
      final list = (jsonDecode(raw) as List).cast<dynamic>();
      int applied = 0;
      for (final entry in list) {
        if (entry is! Map) continue;
        final id = entry['id'] as String?;
        final dayStr = entry['day'] as String?;
        if (id == null || dayStr == null) continue;
        final day = _parseDayKey(dayStr);
        if (day == null) continue;
        final task = repo.allTasks.firstWhere(
          (t) => t.id == id,
          orElse: () => throw _MissingTask(),
        );
        await repo.toggleCompletion(task, day);
        applied++;
      }
      await HomeWidget.saveWidgetData<String>('pending_toggles', '');
      return applied;
    } on _MissingTask {
      await HomeWidget.saveWidgetData<String>('pending_toggles', '');
      return 0;
    } catch (e) {
      if (kDebugMode) debugPrint('drainPendingToggles failed: $e');
      return 0;
    }
  }

  // -------- Static-safe helpers used by background isolate --------

  /// Called by the background isolate when a row dot is tapped. Mutates the
  /// widget's stored JSON for the affected day, appends to the pending
  /// queue, and triggers a widget re-render. Does NOT touch Hive — that
  /// happens later when the foreground app drains the queue.
  static Future<void> handleBackgroundToggle({
    required String taskId,
    required String dayKey,
  }) async {
    try {
      // 1. Patch the day's JSON snapshot for instant visual feedback.
      final raw = await HomeWidget.getWidgetData<String>(
        'data_$dayKey',
        defaultValue: '',
      );
      if (raw != null && raw.isNotEmpty) {
        final snap = jsonDecode(raw) as Map<String, dynamic>;
        final tasks = (snap['tasks'] as List).cast<Map<String, dynamic>>();
        int done = 0;
        int total = tasks.length;
        for (final t in tasks) {
          if (t['id'] == taskId) {
            t['status'] = t['status'] == 'done' ? 'pending' : 'done';
          }
          if (t['status'] == 'done') done++;
        }
        snap['done'] = done;
        snap['total'] = total;
        snap['percent'] = total == 0 ? 0 : ((done / total) * 100).round();
        await HomeWidget.saveWidgetData<String>(
          'data_$dayKey',
          jsonEncode(snap),
        );
      }

      // 2. Queue the toggle for the foreground app to apply to Hive.
      final queueRaw = await HomeWidget.getWidgetData<String>(
        'pending_toggles',
        defaultValue: '',
      );
      final List<dynamic> queue =
          (queueRaw == null || queueRaw.isEmpty) ? <dynamic>[] : jsonDecode(queueRaw);
      queue.add({'id': taskId, 'day': dayKey, 'ts': DateTime.now().toIso8601String()});
      await HomeWidget.saveWidgetData<String>(
        'pending_toggles',
        jsonEncode(queue),
      );

      // 3. Refresh the widget.
      await HomeWidget.updateWidget(
        androidName: _androidProviderName,
        qualifiedAndroidName: _qualifiedProvider,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('handleBackgroundToggle failed: $e');
    }
  }

  // -------- Internals --------

  static String _buildDaySnapshot(
    TaskRepository repo,
    DateTime day, {
    required int streak,
  }) {
    final items = repo.tasksForDay(day);
    final done = items.where((t) => t.isCompleted).length;
    final total = items.length;
    final pct = total == 0 ? 0 : ((done / total) * 100).round();
    // Pending first, then missed, then completed (so first 3 are most actionable).
    items.sort((a, b) {
      int rank(DayTask t) => t.isCompleted ? 2 : (t.isMissed ? 1 : 0);
      final r = rank(a).compareTo(rank(b));
      if (r != 0) return r;
      return a.task.title.toLowerCase().compareTo(b.task.title.toLowerCase());
    });
    return jsonEncode({
      'date': _formatDate(day),
      'header': _headerFor(day),
      'percent': pct,
      'done': done,
      'total': total,
      'streak': streak,
      'tasks': items
          .take(4)
          .map((t) => {
                'id': t.task.id,
                'title': t.task.title,
                'status': _statusString(t.status),
                'time': _formatTime(t.task.time),
                'isAvoid': t.task.isAvoidTask,
              })
          .toList(),
    });
  }

  static String _formatTime(DateTime? t) {
    if (t == null) return '';
    final h = t.hour.toString().padLeft(2, '0');
    final m = t.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String _statusString(OccurrenceStatus s) => switch (s) {
        OccurrenceStatus.completed => 'done',
        OccurrenceStatus.missed => 'missed',
        OccurrenceStatus.pending => 'pending',
      };

  static String _dayKey(DateTime d) {
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final day = d.day.toString().padLeft(2, '0');
    return '$y-$m-$day';
  }

  static DateTime? _parseDayKey(String key) {
    final parts = key.split('-');
    if (parts.length != 3) return null;
    return DateTime(
      int.parse(parts[0]),
      int.parse(parts[1]),
      int.parse(parts[2]),
    );
  }

  static String _formatDate(DateTime d) =>
      '${_monthsShort[d.month - 1]} ${d.day}';

  static String _headerFor(DateTime d) {
    final t = _today();
    final diff = d.difference(t).inDays;
    if (diff == 0) return 'TODAY';
    if (diff == 1) return 'TOMORROW';
    return _formatDate(d).toUpperCase();
  }

  static DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }
}

class _MissingTask implements Exception {}
