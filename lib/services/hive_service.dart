import 'package:hive_flutter/hive_flutter.dart';

import '../models/alarm_record.dart';
import '../models/enums.dart';
import '../models/journal_entry.dart';
import '../models/task.dart';

class HiveService {
  HiveService._();

  static const String tasksBoxName = 'tasks';
  static const String occurrencesBoxName = 'occurrences';
  static const String settingsBoxName = 'settings';
  static const String journalsBoxName = 'journals';
  static const String alarmsBoxName = 'alarms';

  static late Box<Task> tasks;
  static late Box<TaskOccurrence> occurrences;
  static late Box settings;
  static late Box<JournalEntry> journals;
  static late Box<AlarmRecord> alarms;

  static Future<void> init() async {
    await Hive.initFlutter();

    Hive.registerAdapter(TaskAdapter());
    Hive.registerAdapter(TaskOccurrenceAdapter());
    Hive.registerAdapter(RecurrenceAdapter());
    Hive.registerAdapter(OccurrenceStatusAdapter());
    Hive.registerAdapter(TaskCategoryAdapter());
    Hive.registerAdapter(JournalEntryAdapter());
    Hive.registerAdapter(AlarmRecordAdapter());

    tasks = await Hive.openBox<Task>(tasksBoxName);
    occurrences = await Hive.openBox<TaskOccurrence>(occurrencesBoxName);
    settings = await Hive.openBox(settingsBoxName);
    journals = await Hive.openBox<JournalEntry>(journalsBoxName);
    alarms = await Hive.openBox<AlarmRecord>(alarmsBoxName);
  }
}
