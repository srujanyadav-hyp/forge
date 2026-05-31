import 'package:hive/hive.dart';

/// A single wake-up alarm. Stored in Hive; mirrored to the [alarm] package
/// for actual ringing. We keep our own record so we can show a list,
/// edit/delete, and reschedule after reboot.
class AlarmRecord extends HiveObject {
  AlarmRecord({
    required this.id,
    required this.hour,
    required this.minute,
    this.label = '',
    this.weekdayMask = 0,
    this.enabled = true,
    this.soundAsset =
        'assets/sounds/freesound_community-birds-in-the-morning-24147.mp3',
    this.volume = 0.8,
    this.fadeInSeconds = 60,
    this.vibrate = true,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  /// Stable id. Also used to derive the integer alarmId for the [alarm]
  /// package via [alarmId].
  String id;

  /// 0..23
  int hour;

  /// 0..59
  int minute;

  /// Optional label shown on the ringing screen ("Workout", "Meditation").
  String label;

  /// Bitmask of weekdays. Bit 0 = Monday … Bit 6 = Sunday.
  /// 0 means "one-shot" — fires once at the next occurrence.
  int weekdayMask;

  bool enabled;

  /// Path to a bundled asset under assets/sounds/.
  String soundAsset;

  /// 0..1 — max volume the ringer ramps up to.
  double volume;

  /// Seconds to fade in from 0 → [volume]. 0 disables fade.
  int fadeInSeconds;

  bool vibrate;

  DateTime createdAt;

  bool get isOneShot => weekdayMask == 0;

  /// Stable 32-bit-ish integer key for the alarm package. Derived from [id].
  int get alarmId {
    var h = 0;
    for (final cu in id.codeUnits) {
      h = (h * 31 + cu) & 0x7fffffff;
    }
    // Avoid 0 — some platforms treat 0 as "no alarm".
    return h == 0 ? 1 : h;
  }

  /// Returns the next DateTime this alarm should fire, relative to [from].
  DateTime nextFireTime({DateTime? from}) {
    final now = from ?? DateTime.now();
    final todayAt = DateTime(
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (isOneShot) {
      if (todayAt.isAfter(now)) return todayAt;
      return todayAt.add(const Duration(days: 1));
    }

    // Recurring — find the next weekday in the mask.
    for (int i = 0; i < 8; i++) {
      final candidate = todayAt.add(Duration(days: i));
      final bit = 1 << (candidate.weekday - 1);
      if ((weekdayMask & bit) != 0 && candidate.isAfter(now)) {
        return candidate;
      }
    }
    // Should never reach — fallback to tomorrow.
    return todayAt.add(const Duration(days: 1));
  }

  /// Human label of repeat days. "Every day" / "Weekdays" / "Mon, Wed" /
  /// "Once".
  String get repeatLabel {
    if (isOneShot) return 'Once';
    if (weekdayMask == 0x7F) return 'Every day';
    if (weekdayMask == 0x1F) return 'Weekdays';
    if (weekdayMask == 0x60) return 'Weekends';
    const names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final out = <String>[];
    for (int i = 0; i < 7; i++) {
      if ((weekdayMask & (1 << i)) != 0) out.add(names[i]);
    }
    return out.join(', ');
  }

  AlarmRecord copyWith({
    int? hour,
    int? minute,
    String? label,
    int? weekdayMask,
    bool? enabled,
    String? soundAsset,
    double? volume,
    int? fadeInSeconds,
    bool? vibrate,
  }) {
    return AlarmRecord(
      id: id,
      hour: hour ?? this.hour,
      minute: minute ?? this.minute,
      label: label ?? this.label,
      weekdayMask: weekdayMask ?? this.weekdayMask,
      enabled: enabled ?? this.enabled,
      soundAsset: soundAsset ?? this.soundAsset,
      volume: volume ?? this.volume,
      fadeInSeconds: fadeInSeconds ?? this.fadeInSeconds,
      vibrate: vibrate ?? this.vibrate,
      createdAt: createdAt,
    );
  }
}

class AlarmRecordAdapter extends TypeAdapter<AlarmRecord> {
  @override
  final int typeId = 4;

  @override
  AlarmRecord read(BinaryReader reader) {
    final n = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < n; i++) reader.readByte(): reader.read(),
    };
    return AlarmRecord(
      id: fields[0] as String,
      hour: fields[1] as int,
      minute: fields[2] as int,
      label: fields[3] as String? ?? '',
      weekdayMask: fields[4] as int? ?? 0,
      enabled: fields[5] as bool? ?? true,
      soundAsset: fields[6] as String? ??
          'assets/sounds/freesound_community-birds-in-the-morning-24147.mp3',
      volume: (fields[7] as num?)?.toDouble() ?? 0.8,
      fadeInSeconds: fields[8] as int? ?? 60,
      vibrate: fields[9] as bool? ?? true,
      createdAt: fields[10] as DateTime?,
    );
  }

  @override
  void write(BinaryWriter writer, AlarmRecord obj) {
    writer
      ..writeByte(11)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.hour)
      ..writeByte(2)
      ..write(obj.minute)
      ..writeByte(3)
      ..write(obj.label)
      ..writeByte(4)
      ..write(obj.weekdayMask)
      ..writeByte(5)
      ..write(obj.enabled)
      ..writeByte(6)
      ..write(obj.soundAsset)
      ..writeByte(7)
      ..write(obj.volume)
      ..writeByte(8)
      ..write(obj.fadeInSeconds)
      ..writeByte(9)
      ..write(obj.vibrate)
      ..writeByte(10)
      ..write(obj.createdAt);
  }
}
