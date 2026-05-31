import 'package:hive/hive.dart';

/// A user-written life entry. May also have an optional voice note attached.
/// Stored locally in Hive; audio is a file on disk referenced by [audioPath].
class JournalEntry extends HiveObject {
  JournalEntry({
    required this.id,
    required this.title,
    required this.body,
    DateTime? createdAt,
    DateTime? updatedAt,
    this.audioPath,
    this.audioDurationMs = 0,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  String id;
  String title;
  String body;
  DateTime createdAt;
  DateTime updatedAt;

  /// Absolute path to the recorded audio file, or null if no recording.
  String? audioPath;

  /// Length of the recording in milliseconds (0 if no audio).
  int audioDurationMs;

  bool get hasAudio => audioPath != null && audioPath!.isNotEmpty;

  int get wordCount {
    if (body.trim().isEmpty) return 0;
    return body.trim().split(RegExp(r'\s+')).length;
  }
}

class JournalEntryAdapter extends TypeAdapter<JournalEntry> {
  @override
  final int typeId = 3;

  @override
  JournalEntry read(BinaryReader reader) {
    final n = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < n; i++) reader.readByte(): reader.read(),
    };
    return JournalEntry(
      id: fields[0] as String,
      title: fields[1] as String,
      body: fields[2] as String,
      createdAt: fields[3] as DateTime?,
      updatedAt: fields[4] as DateTime?,
      audioPath: fields[5] as String?,
      audioDurationMs: fields[6] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, JournalEntry obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.title)
      ..writeByte(2)
      ..write(obj.body)
      ..writeByte(3)
      ..write(obj.createdAt)
      ..writeByte(4)
      ..write(obj.updatedAt)
      ..writeByte(5)
      ..write(obj.audioPath)
      ..writeByte(6)
      ..write(obj.audioDurationMs);
  }
}
