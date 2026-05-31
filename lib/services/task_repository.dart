import 'package:flutter/foundation.dart';

import '../models/enums.dart';
import '../models/task.dart';
import 'hive_service.dart';

/// A single instance of a task on a specific day, hydrated for the UI.
@immutable
class DayTask {
  const DayTask({
    required this.task,
    required this.day,
    required this.status,
    required this.occurrenceKey,
    this.completedAt,
  });

  final Task task;
  final DateTime day;
  final OccurrenceStatus status;
  final String occurrenceKey;
  final DateTime? completedAt;

  bool get isCompleted => status == OccurrenceStatus.completed;
  bool get isMissed => status == OccurrenceStatus.missed;
  bool get isPending => status == OccurrenceStatus.pending;
}

/// Central read/write surface for tasks & occurrences. UI listens to the
/// two box ValueListenables directly via ValueListenableBuilder.
class TaskRepository extends ChangeNotifier {
  TaskRepository();

  // --------- Tasks ---------

  Iterable<Task> get allTasks => HiveService.tasks.values;

  Future<void> saveTask(Task task) async {
    await HiveService.tasks.put(task.id, task);
    notifyListeners();
  }

  Future<void> archiveTask(String id) async {
    final t = HiveService.tasks.get(id);
    if (t == null) return;
    t.archived = true;
    await t.save();
    notifyListeners();
  }

  Future<void> deleteTask(String id) async {
    await HiveService.tasks.delete(id);
    // Cascade delete its occurrences.
    final keysToDelete = HiveService.occurrences.keys
        .where((k) => k is String && k.startsWith('$id|'))
        .toList();
    await HiveService.occurrences.deleteAll(keysToDelete);
    notifyListeners();
  }

  // --------- Occurrences ---------

  List<DayTask> tasksForDay(DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    final result = <DayTask>[];
    for (final task in HiveService.tasks.values) {
      if (!task.isActiveOn(d)) continue;
      final key = TaskOccurrence.keyFor(task.id, d);
      final occ = HiveService.occurrences.get(key);
      final status = _resolveStatus(occ, d);
      result.add(DayTask(
        task: task,
        day: d,
        status: status,
        occurrenceKey: key,
        completedAt: occ?.completedAt,
      ));
    }
    // Sort: pending first, then time of day, then title.
    result.sort((a, b) {
      final sa = _sortRank(a.status);
      final sb = _sortRank(b.status);
      if (sa != sb) return sa.compareTo(sb);
      final ta = a.task.time;
      final tb = b.task.time;
      if (ta != null && tb != null) {
        final cmp = (ta.hour * 60 + ta.minute).compareTo(tb.hour * 60 + tb.minute);
        if (cmp != 0) return cmp;
      } else if (ta != null) {
        return -1;
      } else if (tb != null) {
        return 1;
      }
      return a.task.title.toLowerCase().compareTo(b.task.title.toLowerCase());
    });
    return result;
  }

  int _sortRank(OccurrenceStatus s) => switch (s) {
        OccurrenceStatus.pending => 0,
        OccurrenceStatus.missed => 1,
        OccurrenceStatus.completed => 2,
      };

  OccurrenceStatus _resolveStatus(TaskOccurrence? occ, DateTime day) {
    if (occ != null) return occ.status;
    final today = _today();
    final d = DateTime(day.year, day.month, day.day);
    if (d.isBefore(today)) return OccurrenceStatus.missed;
    return OccurrenceStatus.pending;
  }

  Future<void> toggleCompletion(Task task, DateTime day) async {
    final d = DateTime(day.year, day.month, day.day);
    final key = TaskOccurrence.keyFor(task.id, d);
    final existing = HiveService.occurrences.get(key);
    if (existing == null) {
      await HiveService.occurrences.put(
        key,
        TaskOccurrence(
          taskId: task.id,
          date: d,
          status: OccurrenceStatus.completed,
          completedAt: DateTime.now(),
        ),
      );
    } else {
      if (existing.status == OccurrenceStatus.completed) {
        existing.status = OccurrenceStatus.pending;
        existing.completedAt = null;
      } else {
        existing.status = OccurrenceStatus.completed;
        existing.completedAt = DateTime.now();
      }
      await existing.save();
    }
    notifyListeners();
  }

  // --------- Aggregations ---------

  /// Completion ratio for a given day (0..1). Returns null if there are no
  /// active tasks for that day.
  double? completionRatio(DateTime day) {
    final items = tasksForDay(day);
    if (items.isEmpty) return null;
    final done = items.where((t) => t.isCompleted).length;
    return done / items.length;
  }

  /// Number of consecutive days (including today if today has tasks) with
  /// every active task completed. Counts back until a non-completed day.
  int currentStreak({DateTime? from}) {
    final start = from ?? _today();
    int streak = 0;
    var cursor = start;
    for (int i = 0; i < 365; i++) {
      final ratio = completionRatio(cursor);
      if (ratio == null) {
        // No tasks that day: skip without breaking streak.
        cursor = cursor.subtract(const Duration(days: 1));
        continue;
      }
      if (ratio >= 1.0) {
        streak += 1;
      } else {
        // Allow today to be partially done without breaking momentum.
        if (i == 0) {
          cursor = cursor.subtract(const Duration(days: 1));
          continue;
        }
        break;
      }
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  /// Confidence score 0..100 over the last 14 days.
  double confidenceScore() {
    final today = _today();
    int totalWeight = 0;
    int doneWeight = 0;
    for (int i = 0; i < 14; i++) {
      final d = today.subtract(Duration(days: i));
      for (final dt in tasksForDay(d)) {
        totalWeight += dt.task.careerWeight;
        if (dt.isCompleted) doneWeight += dt.task.careerWeight;
      }
    }
    if (totalWeight == 0) return 50;
    return (doneWeight / totalWeight) * 100;
  }

  /// Career impact score in the range -100..+100. Missed high-weight tasks
  /// push it negative; completed high-weight tasks push it positive.
  double careerImpact() {
    final today = _today();
    double score = 0;
    int considered = 0;
    for (int i = 0; i < 30; i++) {
      final d = today.subtract(Duration(days: i));
      for (final dt in tasksForDay(d)) {
        considered += 1;
        final w = dt.task.careerWeight;
        if (dt.isCompleted) {
          score += w.toDouble();
        } else if (dt.isMissed) {
          score -= w * 1.4;
        }
      }
    }
    if (considered == 0) return 0;
    final raw = (score / (considered * 5)) * 100;
    return raw.clamp(-100, 100);
  }

  DateTime _today() {
    final n = DateTime.now();
    return DateTime(n.year, n.month, n.day);
  }
}
