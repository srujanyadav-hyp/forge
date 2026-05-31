import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';

import '../models/alarm_record.dart';
import 'hive_service.dart';

/// Bridges our [AlarmRecord] (the source of truth in Hive) with the
/// platform-level `alarm` package that actually wakes the device.
///
/// Pattern:
///   - User edits an [AlarmRecord] → we save to Hive → we call [_apply]
///   - On boot / app start → [rescheduleAll] re-arms every enabled alarm
///   - When an alarm fires → app navigates to the ringing screen via the
///     [Alarm.ringing] stream listener wired in main.dart.
class AlarmService {
  AlarmService._();

  static bool _initialized = false;

  static Future<void> init() async {
    if (_initialized) return;
    await Alarm.init();
    _initialized = true;
    // Make sure everything in Hive that's enabled has a corresponding
    // platform schedule. Boot resurrects alarms, but app re-open also benefits.
    await rescheduleAll();
  }

  /// Save an alarm record and (re)schedule it on the platform.
  static Future<void> upsert(AlarmRecord record) async {
    await HiveService.alarms.put(record.id, record);
    await _apply(record);
  }

  /// Toggle the on/off switch from the list.
  static Future<void> setEnabled(AlarmRecord record, bool enabled) async {
    record.enabled = enabled;
    await record.save();
    await _apply(record);
  }

  /// Permanently remove an alarm.
  static Future<void> delete(AlarmRecord record) async {
    await Alarm.stop(record.alarmId);
    await HiveService.alarms.delete(record.id);
  }

  /// Re-arm every enabled alarm. Safe to call repeatedly.
  static Future<void> rescheduleAll() async {
    for (final r in HiveService.alarms.values) {
      await _apply(r);
    }
  }

  /// After an alarm fires, advance recurring alarms to the next occurrence.
  /// One-shot alarms get disabled (turned off in the list).
  static Future<void> handleRang(int alarmId) async {
    final record = _findById(alarmId);
    if (record == null) return;

    if (record.isOneShot) {
      record.enabled = false;
      await record.save();
    } else {
      // Recurring — schedule the next firing window.
      await _apply(record);
    }
  }

  static AlarmRecord? _findById(int alarmId) {
    for (final r in HiveService.alarms.values) {
      if (r.alarmId == alarmId) return r;
    }
    return null;
  }

  static Future<void> _apply(AlarmRecord record) async {
    // Always stop the existing platform alarm first so changes take effect.
    await Alarm.stop(record.alarmId);

    if (!record.enabled) return;

    final next = record.nextFireTime();
    final settings = AlarmSettings(
      id: record.alarmId,
      dateTime: next,
      assetAudioPath: record.soundAsset,
      loopAudio: true,
      vibrate: record.vibrate,
      androidFullScreenIntent: true,
      warningNotificationOnKill: true,
      androidStopAlarmOnTermination: false,
      volumeSettings: record.fadeInSeconds > 0
          ? VolumeSettings.fade(
              fadeDuration: Duration(seconds: record.fadeInSeconds),
              volume: record.volume,
            )
          : VolumeSettings.fixed(volume: record.volume),
      notificationSettings: NotificationSettings(
        title: record.label.isEmpty ? 'Wake up' : record.label,
        body: 'Tap to open Forge',
        stopButton: 'Stop',
        iconColor: const Color(0xFFFFB23A),
      ),
      payload: record.id,
    );

    await Alarm.set(alarmSettings: settings);
  }
}
