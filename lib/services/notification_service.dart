import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import '../models/task.dart';

class NotificationService {
  NotificationService._();

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const _channelId = 'mybucket_tasks';
  static const _channelName = 'Task reminders';
  static const _channelDesc = 'Reminders for your scheduled tasks';

  static bool _initialised = false;

  static Future<void> init() async {
    if (_initialised) return;
    tz.initializeTimeZones();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidInit);
    await _plugin.initialize(initSettings);

    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    await androidImpl?.createNotificationChannel(const AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDesc,
      importance: Importance.high,
    ));
    _initialised = true;
  }

  static Future<bool> requestPermissions() async {
    final status = await Permission.notification.request();
    return status.isGranted;
  }

  /// Cancels all reminders for [task] across the next 30 days and re-schedules
  /// based on its current settings.
  ///
  /// For regular tasks: one notification per active day at `task.time`.
  /// For interval reminders: multiple notifications per day at `intervalHours`
  /// intervals inside `[intervalStartHour, intervalEndHour]`.
  static Future<void> rescheduleTask(Task task) async {
    if (!_initialised) await init();
    await cancelTask(task.id);
    if (task.archived) return;

    final now = DateTime.now();

    // Interval-reminder mode: ping multiple times per day.
    if (task.isIntervalReminder) {
      final times = _intervalTimes(
        task.intervalStartHour,
        task.intervalEndHour,
        task.intervalHours,
      );
      // Limit to 14 days of pings (otherwise we'd schedule hundreds).
      for (int dayOffset = 0; dayOffset < 14; dayOffset++) {
        final day = DateTime(now.year, now.month, now.day)
            .add(Duration(days: dayOffset));
        if (!task.isActiveOn(day)) continue;
        for (int slot = 0; slot < times.length; slot++) {
          final hm = times[slot];
          final when = DateTime(day.year, day.month, day.day, hm.$1, hm.$2);
          if (when.isBefore(now)) continue;
          final id = _intervalNotificationId(task.id, day, slot);
          try {
            await _plugin.zonedSchedule(
              id,
              task.title,
              _intervalBody(task.title),
              tz.TZDateTime.from(when, tz.local),
              NotificationDetails(
                android: AndroidNotificationDetails(
                  _channelId,
                  _channelName,
                  channelDescription: _channelDesc,
                  importance: Importance.high,
                  priority: Priority.high,
                  styleInformation: BigTextStyleInformation(task.title),
                ),
              ),
              androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
              uiLocalNotificationDateInterpretation:
                  UILocalNotificationDateInterpretation.absoluteTime,
            );
          } catch (e) {
            if (kDebugMode) debugPrint('interval schedule failed $id: $e');
          }
        }
      }
      return;
    }

    // Regular single-time mode.
    final time = task.time;
    if (time == null) return;

    for (int i = 0; i < 30; i++) {
      final day = DateTime(now.year, now.month, now.day).add(Duration(days: i));
      if (!task.isActiveOn(day)) continue;
      final when = DateTime(day.year, day.month, day.day, time.hour, time.minute);
      if (when.isBefore(now)) continue;
      final id = _notificationId(task.id, day);
      try {
        await _plugin.zonedSchedule(
          id,
          task.title,
          'Tap to mark complete in Forge',
          tz.TZDateTime.from(when, tz.local),
          NotificationDetails(
            android: AndroidNotificationDetails(
              _channelId,
              _channelName,
              channelDescription: _channelDesc,
              importance: Importance.high,
              priority: Priority.high,
              styleInformation: BigTextStyleInformation(task.title),
            ),
          ),
          androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
          uiLocalNotificationDateInterpretation:
              UILocalNotificationDateInterpretation.absoluteTime,
        );
      } catch (e) {
        if (kDebugMode) debugPrint('schedule failed for $id: $e');
      }
    }
  }

  /// Generates the list of (hour, minute) ping times for an interval task.
  static List<(int, int)> intervalTimes(
    int startHour,
    int endHour,
    int intervalHours,
  ) =>
      _intervalTimes(startHour, endHour, intervalHours);

  static List<(int, int)> _intervalTimes(
    int startHour,
    int endHour,
    int intervalHours,
  ) {
    if (intervalHours <= 0) return const [];
    final times = <(int, int)>[];
    int h = startHour;
    while (h <= endHour) {
      times.add((h, 0));
      h += intervalHours;
    }
    return times;
  }

  static String _intervalBody(String title) {
    if (title.toLowerCase().contains('water')) return 'Time to drink water 💧';
    if (title.toLowerCase().contains('stretch')) return 'Stand up and stretch.';
    if (title.toLowerCase().contains('posture')) return 'Check your posture.';
    return 'Reminder · stay on track.';
  }

  static Future<void> cancelTask(String taskId) async {
    if (!_initialised) await init();
    final pending = await _plugin.pendingNotificationRequests();
    final prefix = _taskIdHash(taskId);
    for (final p in pending) {
      if ((p.id >> 16) == prefix) {
        await _plugin.cancel(p.id);
      }
    }
  }

  /// Stable but small int derived from the task id, used as the high 16 bits
  /// of every notification id we schedule for it.
  static int _taskIdHash(String id) {
    int h = 0;
    for (final c in id.codeUnits) {
      h = (h * 31 + c) & 0xFFFF;
    }
    return h;
  }

  static int _notificationId(String taskId, DateTime day) {
    final low = day.year * 372 + day.month * 31 + day.day;
    return (_taskIdHash(taskId) << 16) | (low & 0xFFFF);
  }

  /// Per-day-per-slot notification id for interval reminders.
  /// Slot 0..23 maps into the lower bits beside the day key.
  static int _intervalNotificationId(String taskId, DateTime day, int slot) {
    // Combine day (year-relative) and slot into the low 16 bits.
    final dayOfYear = day.month * 31 + day.day; // collision-free within a month
    final low = ((dayOfYear & 0x3FF) << 6) | (slot & 0x3F);
    return (_taskIdHash(taskId) << 16) | (low & 0xFFFF);
  }
}
