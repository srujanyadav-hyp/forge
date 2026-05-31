import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../models/journal_entry.dart';
import 'hive_service.dart';

class JournalRepository extends ChangeNotifier {
  static const _uuid = Uuid();

  List<JournalEntry> get entries {
    final list = HiveService.journals.values.toList();
    list.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return list;
  }

  Future<JournalEntry> create({String title = '', String body = ''}) async {
    final entry = JournalEntry(
      id: _uuid.v4(),
      title: title,
      body: body,
    );
    await HiveService.journals.put(entry.id, entry);
    notifyListeners();
    return entry;
  }

  Future<void> save(JournalEntry entry) async {
    entry.updatedAt = DateTime.now();
    await HiveService.journals.put(entry.id, entry);
    notifyListeners();
  }

  Future<void> delete(String id) async {
    final entry = HiveService.journals.get(id);
    if (entry != null && entry.hasAudio) {
      try {
        final f = File(entry.audioPath!);
        if (await f.exists()) await f.delete();
      } catch (e) {
        if (kDebugMode) debugPrint('audio cleanup failed: $e');
      }
    }
    await HiveService.journals.delete(id);
    notifyListeners();
  }

  /// Removes the audio file from disk and clears the entry's reference.
  Future<void> clearAudio(JournalEntry entry) async {
    if (entry.hasAudio) {
      try {
        final f = File(entry.audioPath!);
        if (await f.exists()) await f.delete();
      } catch (e) {
        if (kDebugMode) debugPrint('clearAudio failed: $e');
      }
    }
    entry.audioPath = null;
    entry.audioDurationMs = 0;
    await save(entry);
  }

  /// Returns the absolute path where a new recording for [entry] should be
  /// written. Caller is responsible for actually creating the file there.
  Future<String> audioPathFor(JournalEntry entry) async {
    final dir = await _audioDir();
    return '${dir.path}/${entry.id}.m4a';
  }

  Future<Directory> _audioDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/journal_audio');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Daily-life prompts. Asked once per blank entry so the user has
  /// something to push against when they don't know what to write.
  static const List<String> prompts = [
    'What excited you today?',
    'What was the best moment of today?',
    'What did you do today that you are proud of?',
    'What did you learn today, even small?',
    'Who made you smile today?',
    'What surprised you?',
    'What did you eat, and was it good?',
    'Where were you happiest today?',
    'What is on your mind right now?',
    'What did today teach you about yourself?',
    'Did you keep a promise to yourself today?',
    'What would you tell yesterday-you about today?',
    'What is one thing you want to remember about today?',
  ];

  static String randomPrompt() {
    final i = DateTime.now().millisecondsSinceEpoch % prompts.length;
    return prompts[i];
  }
}
