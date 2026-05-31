import 'package:flutter/foundation.dart';
import 'package:flutter_sound/flutter_sound.dart';

/// App-wide singleton holding ONE [FlutterSoundRecorder] and ONE
/// [FlutterSoundPlayer]. They are opened once at app start and never closed,
/// which avoids the `findSession(...) == -1` assertion fired by flutter_sound
/// when sessions are recreated across navigations / hot restarts.
class AudioService {
  AudioService._();
  static final AudioService instance = AudioService._();

  final FlutterSoundRecorder recorder = FlutterSoundRecorder();
  final FlutterSoundPlayer player = FlutterSoundPlayer();

  bool _ready = false;
  bool get isReady => _ready;

  Future<void> init() async {
    if (_ready) return;
    try {
      await recorder.openRecorder();
      await recorder.setSubscriptionDuration(
        const Duration(milliseconds: 200),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('AudioService recorder init: $e');
    }
    try {
      await player.openPlayer();
      await player.setSubscriptionDuration(
        const Duration(milliseconds: 200),
      );
    } catch (e) {
      if (kDebugMode) debugPrint('AudioService player init: $e');
    }
    _ready = true;
  }

  /// Stops any in-flight recording or playback. Safe to call any time.
  Future<void> stopAll() async {
    try {
      if (recorder.isRecording || recorder.isPaused) {
        await recorder.stopRecorder();
      }
    } catch (_) {}
    try {
      if (player.isPlaying || player.isPaused) {
        await player.stopPlayer();
      }
    } catch (_) {}
  }
}
