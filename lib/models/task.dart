import 'package:hive/hive.dart';

import 'enums.dart';

/// Master record describing what a task is. Each calendar appearance
/// of a task is a [TaskOccurrence] keyed by date.
class Task extends HiveObject {
  Task({
    required this.id,
    required this.title,
    required this.iconCode,
    required this.colorValue,
    required this.startDate,
    this.time,
    this.recurrence = Recurrence.none,
    this.weekdayMask = 0,
    this.category = TaskCategory.personal,
    this.careerWeight = 3,
    DateTime? createdAt,
    this.archived = false,
    this.isAvoidTask = false,
    this.intervalHours = 0,
    this.intervalStartHour = 9,
    this.intervalEndHour = 21,
  }) : createdAt = createdAt ?? DateTime.now();

  String id;
  String title;

  /// Stored as an int code so we can use any [IconData] (codePoint).
  int iconCode;

  /// Accent color stored as 0xAARRGGBB.
  int colorValue;

  /// First day the task is active.
  DateTime startDate;

  /// Optional time of day. Only hour & minute are meaningful.
  DateTime? time;

  Recurrence recurrence;

  /// For weekly recurrence — bitmask of weekdays (bit 0 = Monday).
  int weekdayMask;

  TaskCategory category;

  /// 1..5 — how heavily missing this task dings career impact.
  int careerWeight;

  DateTime createdAt;
  bool archived;

  /// When true, success means NOT doing the thing (e.g. "stay clean").
  /// "completed" status = held the line that day; "missed" = slipped.
  bool isAvoidTask;

  /// Hours between reminder pings. 0 = not a reminder task.
  /// e.g. 3 = ping every 3 hours within [intervalStartHour, intervalEndHour].
  int intervalHours;

  /// Hour of day to start firing reminders (0-23). Inclusive.
  int intervalStartHour;

  /// Hour of day at which the last reminder of the day can fire (0-23). Inclusive.
  int intervalEndHour;

  bool get isIntervalReminder => intervalHours > 0;

  bool isActiveOn(DateTime day) {
    if (archived) return false;
    final d = DateTime(day.year, day.month, day.day);
    final start = DateTime(startDate.year, startDate.month, startDate.day);
    if (d.isBefore(start)) return false;
    switch (recurrence) {
      case Recurrence.none:
        return d.isAtSameMomentAs(start);
      case Recurrence.daily:
        return true;
      case Recurrence.weekly:
        if (weekdayMask == 0) {
          // Default: same weekday as the start date.
          return d.weekday == start.weekday;
        }
        return (weekdayMask & (1 << (d.weekday - 1))) != 0;
      case Recurrence.monthly:
        return d.day == start.day;
    }
  }
}

class TaskAdapter extends TypeAdapter<Task> {
  @override
  final int typeId = 1;

  @override
  Task read(BinaryReader reader) {
    final n = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < n; i++) reader.readByte(): reader.read(),
    };
    return Task(
      id: fields[0] as String,
      title: fields[1] as String,
      iconCode: fields[2] as int,
      colorValue: fields[3] as int,
      startDate: fields[4] as DateTime,
      time: fields[5] as DateTime?,
      recurrence: fields[6] as Recurrence,
      weekdayMask: fields[7] as int? ?? 0,
      category: fields[8] as TaskCategory? ?? TaskCategory.personal,
      careerWeight: fields[9] as int? ?? 3,
      createdAt: fields[10] as DateTime?,
      archived: fields[11] as bool? ?? false,
      isAvoidTask: fields[12] as bool? ?? false,
      intervalHours: fields[13] as int? ?? 0,
      intervalStartHour: fields[14] as int? ?? 9,
      intervalEndHour: fields[15] as int? ?? 21,
    );
  }

  @override
  void write(BinaryWriter writer, Task obj) {
    writer
      ..writeByte(16)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.iconCode)
      ..writeByte(3)
      ..write(obj.colorValue)
      ..writeByte(4)
      ..write(obj.startDate)
      ..writeByte(5)
      ..write(obj.time)
      ..writeByte(6)
      ..write(obj.recurrence)
      ..writeByte(7)
      ..write(obj.weekdayMask)
      ..writeByte(8)
      ..write(obj.category)
      ..writeByte(9)
      ..write(obj.careerWeight)
      ..writeByte(10)
      ..write(obj.createdAt)
      ..writeByte(11)
      ..write(obj.archived)
      ..writeByte(12)
      ..write(obj.isAvoidTask)
      ..writeByte(13)
      ..write(obj.intervalHours)
      ..writeByte(14)
      ..write(obj.intervalStartHour)
      ..writeByte(15)
      ..write(obj.intervalEndHour);
  }
}

/// Per-day state for a task. Recurring tasks generate one of these per day
/// the first time the user interacts with that day.
class TaskOccurrence extends HiveObject {
  TaskOccurrence({
    required this.taskId,
    required this.date,
    this.status = OccurrenceStatus.pending,
    this.completedAt,
  });

  String taskId;

  /// Normalised to local midnight.
  DateTime date;

  OccurrenceStatus status;
  DateTime? completedAt;

  /// Composite key used in the box: `taskId|yyyy-mm-dd`.
  static String keyFor(String taskId, DateTime day) {
    final d = DateTime(day.year, day.month, day.day);
    final y = d.year.toString().padLeft(4, '0');
    final m = d.month.toString().padLeft(2, '0');
    final dd = d.day.toString().padLeft(2, '0');
    return '$taskId|$y-$m-$dd';
  }
}

class TaskOccurrenceAdapter extends TypeAdapter<TaskOccurrence> {
  @override
  final int typeId = 2;

  @override
  TaskOccurrence read(BinaryReader reader) {
    final n = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < n; i++) reader.readByte(): reader.read(),
    };
    return TaskOccurrence(
      taskId: fields[0] as String,
      date: fields[1] as DateTime,
      status: fields[2] as OccurrenceStatus,
      completedAt: fields[3] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, TaskOccurrence obj) {
    writer
      ..writeByte(4)
      ..writeByte(0)
      ..write(obj.taskId)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.status)
      ..writeByte(3)
      ..write(obj.completedAt);
  }
}
