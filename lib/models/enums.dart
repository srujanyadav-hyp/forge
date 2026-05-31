import 'package:hive/hive.dart';

enum Recurrence { none, daily, weekly, monthly }

enum OccurrenceStatus { pending, completed, missed }

enum TaskCategory { work, health, learning, personal, finance, creative, social }

extension RecurrenceX on Recurrence {
  String get label => switch (this) {
        Recurrence.none => 'Once',
        Recurrence.daily => 'Daily',
        Recurrence.weekly => 'Weekly',
        Recurrence.monthly => 'Monthly',
      };
}

extension TaskCategoryX on TaskCategory {
  String get label => switch (this) {
        TaskCategory.work => 'Work',
        TaskCategory.health => 'Health',
        TaskCategory.learning => 'Learn',
        TaskCategory.personal => 'Personal',
        TaskCategory.finance => 'Finance',
        TaskCategory.creative => 'Create',
        TaskCategory.social => 'Social',
      };
}

class RecurrenceAdapter extends TypeAdapter<Recurrence> {
  @override
  final int typeId = 10;

  @override
  Recurrence read(BinaryReader reader) {
    final i = reader.readByte();
    return Recurrence.values[i.clamp(0, Recurrence.values.length - 1)];
  }

  @override
  void write(BinaryWriter writer, Recurrence obj) {
    writer.writeByte(obj.index);
  }
}

class OccurrenceStatusAdapter extends TypeAdapter<OccurrenceStatus> {
  @override
  final int typeId = 11;

  @override
  OccurrenceStatus read(BinaryReader reader) {
    final i = reader.readByte();
    return OccurrenceStatus.values[i.clamp(0, OccurrenceStatus.values.length - 1)];
  }

  @override
  void write(BinaryWriter writer, OccurrenceStatus obj) {
    writer.writeByte(obj.index);
  }
}

class TaskCategoryAdapter extends TypeAdapter<TaskCategory> {
  @override
  final int typeId = 12;

  @override
  TaskCategory read(BinaryReader reader) {
    final i = reader.readByte();
    return TaskCategory.values[i.clamp(0, TaskCategory.values.length - 1)];
  }

  @override
  void write(BinaryWriter writer, TaskCategory obj) {
    writer.writeByte(obj.index);
  }
}
