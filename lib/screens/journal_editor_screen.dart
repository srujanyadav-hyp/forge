import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';

import '../models/journal_entry.dart';
import '../services/audio_service.dart';
import '../services/journal_repository.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/neumorphic.dart';

class JournalEditorScreen extends StatefulWidget {
  const JournalEditorScreen({
    super.key,
    required this.repo,
    this.existing,
  });

  final JournalRepository repo;
  final JournalEntry? existing;

  @override
  State<JournalEditorScreen> createState() => _JournalEditorScreenState();
}

class _JournalEditorScreenState extends State<JournalEditorScreen> {
  late final TextEditingController _title;
  late final TextEditingController _body;
  late final String _prompt;
  JournalEntry? _entry;
  bool _dirty = false;
  bool _saving = false;

  // Audio engines — shared singletons opened once for the app lifetime.
  FlutterSoundRecorder get _recorder => AudioService.instance.recorder;
  FlutterSoundPlayer get _player => AudioService.instance.player;

  // Recording state
  bool _isRecording = false;
  Duration _recordElapsed = Duration.zero;
  StreamSubscription<RecordingDisposition>? _recordSub;

  // Playback state
  bool _isPlaying = false;
  Duration _playPosition = Duration.zero;
  Duration _playDuration = Duration.zero;
  StreamSubscription<PlaybackDisposition>? _playSub;

  bool get _editing => _entry != null;

  @override
  void initState() {
    super.initState();
    _entry = widget.existing;
    _title = TextEditingController(text: _entry?.title ?? '');
    _body = TextEditingController(text: _entry?.body ?? '');
    _title.addListener(_markDirty);
    _body.addListener(_markDirty);
    _prompt = JournalRepository.randomPrompt();

    if (_entry?.audioDurationMs != null && _entry!.audioDurationMs > 0) {
      _playDuration = Duration(milliseconds: _entry!.audioDurationMs);
    }

    // The recorder/player are already open via AudioService. Just make
    // sure nothing else is currently running.
    AudioService.instance.stopAll();
  }

  void _markDirty() {
    if (!_dirty) setState(() => _dirty = true);
  }

  @override
  void dispose() {
    _title.dispose();
    _body.dispose();
    _recordSub?.cancel();
    _playSub?.cancel();
    // Stop any in-flight recording/playback but DO NOT close the sessions —
    // they belong to the app-wide AudioService and persist between screens.
    AudioService.instance.stopAll();
    super.dispose();
  }

  Future<JournalEntry> _ensureEntry() async {
    final existing = _entry;
    if (existing != null) return existing;
    final created = await widget.repo.create(
      title: _title.text,
      body: _body.text,
    );
    setState(() => _entry = created);
    return created;
  }

  // ---------- Recording ----------

  Future<void> _startRecording() async {
    if (!AudioService.instance.isReady) {
      await AudioService.instance.init();
    }
    try {
      // Microphone permission (Android 6+ runtime permission).
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Microphone permission denied')),
        );
        return;
      }

      if (_isPlaying) {
        await _player.stopPlayer();
        if (mounted) setState(() => _isPlaying = false);
      }

      final entry = await _ensureEntry();
      final path = await widget.repo.audioPathFor(entry);

      // Make sure old file is gone so the recorder writes fresh.
      try {
        final f = File(path);
        if (await f.exists()) await f.delete();
      } catch (_) {}

      await _recorder.startRecorder(
        toFile: path,
        codec: Codec.aacMP4,
        bitRate: 96000,
        sampleRate: 44100,
      );

      _recordElapsed = Duration.zero;
      _recordSub = _recorder.onProgress!.listen((event) {
        if (!mounted) return;
        setState(() => _recordElapsed = event.duration);
      });

      if (!mounted) return;
      setState(() => _isRecording = true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not start recording: $e')),
      );
    }
  }

  Future<void> _stopRecording() async {
    try {
      await _recordSub?.cancel();
      _recordSub = null;
      final path = await _recorder.stopRecorder();
      final ms = _recordElapsed.inMilliseconds;
      if (!mounted) return;
      setState(() => _isRecording = false);

      if (path != null && path.isNotEmpty && _entry != null) {
        _entry!.audioPath = path;
        _entry!.audioDurationMs = ms;
        _playDuration = Duration(milliseconds: ms);
        await widget.repo.save(_entry!);
        if (!mounted) return;
        setState(() {});
      }
    } catch (e) {
      if (kDebugMode) debugPrint('stop recording failed: $e');
    }
  }

  Future<void> _deleteAudio() async {
    if (_entry == null) return;
    if (_isPlaying) await _player.stopPlayer();
    await widget.repo.clearAudio(_entry!);
    if (!mounted) return;
    setState(() {
      _isPlaying = false;
      _playPosition = Duration.zero;
      _playDuration = Duration.zero;
    });
  }

  // ---------- Playback ----------

  Future<void> _togglePlay() async {
    final entry = _entry;
    if (entry == null || !entry.hasAudio) return;
    if (!AudioService.instance.isReady) {
      await AudioService.instance.init();
    }
    if (_isPlaying) {
      await _player.pausePlayer();
      if (mounted) setState(() => _isPlaying = false);
      return;
    }
    if (_player.isPaused) {
      await _player.resumePlayer();
      if (mounted) setState(() => _isPlaying = true);
      return;
    }
    await _player.startPlayer(
      fromURI: entry.audioPath,
      codec: Codec.aacMP4,
      whenFinished: () {
        if (!mounted) return;
        setState(() {
          _isPlaying = false;
          _playPosition = Duration.zero;
        });
      },
    );
    _playSub = _player.onProgress!.listen((event) {
      if (!mounted) return;
      setState(() {
        _playPosition = event.position;
        if (event.duration.inMilliseconds > 0) {
          _playDuration = event.duration;
        }
      });
    });
    if (mounted) setState(() => _isPlaying = true);
  }

  Future<void> _seekTo(Duration d) async {
    if (_entry == null || !_entry!.hasAudio) return;
    try {
      await _player.seekToPlayer(d);
    } catch (_) {}
  }

  // ---------- Save / Delete entry ----------

  Future<void> _save({bool pop = false}) async {
    if (_saving) return;
    final title = _title.text;
    final body = _body.text;
    final hasAudio = _entry?.hasAudio == true;
    if (title.trim().isEmpty && body.trim().isEmpty && !hasAudio) {
      if (pop && mounted) Navigator.of(context).pop();
      return;
    }
    setState(() => _saving = true);
    if (_entry == null) {
      _entry = await widget.repo.create(title: title, body: body);
    } else {
      _entry!.title = title;
      _entry!.body = body;
      await widget.repo.save(_entry!);
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _dirty = false;
    });
    if (pop) Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final e = _entry;
    if (e == null) {
      Navigator.of(context).pop();
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: const Text('Delete this entry?'),
        content: const Text('Text and audio will be gone for good.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    if (_isPlaying) await _player.stopPlayer();
    await widget.repo.delete(e.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        await _save(pop: true);
      },
      child: Scaffold(
        backgroundColor: AppColors.bg,
        appBar: AppBar(
          title: Text(_editing ? 'Entry' : 'New entry'),
          actions: [
            if (_editing)
              IconButton(
                icon: const Icon(Icons.delete_outline_rounded,
                    color: AppColors.danger),
                onPressed: _delete,
              ),
            IconButton(
              icon: const Icon(Icons.check_rounded, color: AppColors.success),
              onPressed: _saving ? null : () => _save(pop: true),
            ),
          ],
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 24),
            children: [
              NeumorphicInset(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: TextField(
                  controller: _title,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'Title (optional)',
                    hintStyle: TextStyle(color: AppColors.textMuted),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(height: 14),

              _VoiceSection(
                isRecording: _isRecording,
                recordElapsed: _recordElapsed,
                hasAudio: _entry?.hasAudio == true,
                isPlaying: _isPlaying,
                position: _playPosition,
                duration: _playDuration.inMilliseconds > 0
                    ? _playDuration
                    : Duration(milliseconds: _entry?.audioDurationMs ?? 0),
                onStartRecord: _startRecording,
                onStopRecord: _stopRecording,
                onTogglePlay: _togglePlay,
                onSeek: _seekTo,
                onDeleteAudio: _deleteAudio,
              ),
              const SizedBox(height: 16),

              if (!_editing && _body.text.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.auto_awesome_rounded,
                          size: 14,
                          color: AppColors.accent.withValues(alpha: 0.8)),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          _prompt,
                          style: TextStyle(
                            color: AppColors.textSecondary
                                .withValues(alpha: 0.9),
                            fontSize: 12.5,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              NeumorphicInset(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: TextField(
                  controller: _body,
                  maxLines: null,
                  minLines: 10,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15.5,
                    height: 1.55,
                    fontWeight: FontWeight.w500,
                  ),
                  decoration: const InputDecoration(
                    hintText: 'What happened today?',
                    hintStyle: TextStyle(color: AppColors.textMuted),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(
                    '${_body.text.trim().isEmpty ? 0 : _body.text.trim().split(RegExp(r'\s+')).length} words',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  if (_dirty)
                    Text(
                      'Unsaved',
                      style: TextStyle(
                        color: AppColors.warning,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// Voice section — record button, recording timer, player
// =====================================================================

class _VoiceSection extends StatelessWidget {
  const _VoiceSection({
    required this.isRecording,
    required this.recordElapsed,
    required this.hasAudio,
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.onStartRecord,
    required this.onStopRecord,
    required this.onTogglePlay,
    required this.onSeek,
    required this.onDeleteAudio,
  });

  final bool isRecording;
  final Duration recordElapsed;
  final bool hasAudio;
  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final VoidCallback onStartRecord;
  final VoidCallback onStopRecord;
  final VoidCallback onTogglePlay;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onDeleteAudio;

  @override
  Widget build(BuildContext context) {
    if (isRecording) {
      return _RecordingActive(
        elapsed: recordElapsed,
        onStop: onStopRecord,
      );
    }
    if (hasAudio) {
      return _AudioPlayerCard(
        isPlaying: isPlaying,
        position: position,
        duration: duration,
        onTogglePlay: onTogglePlay,
        onSeek: onSeek,
        onDelete: onDeleteAudio,
        onReRecord: onStartRecord,
      );
    }
    return _RecordPrompt(onStart: onStartRecord);
  }
}

class _RecordPrompt extends StatelessWidget {
  const _RecordPrompt({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onStart,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: AppColors.surface,
            border: Border.all(
              color: AppColors.warning.withValues(alpha: 0.35),
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.glowGradient(AppColors.warning),
                  boxShadow: AppShadows.glow(AppColors.warning,
                      intensity: 0.45),
                ),
                child: const Icon(Icons.mic_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Record a voice note',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Talk it through — saves on this device.',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}

class _RecordingActive extends StatelessWidget {
  const _RecordingActive({required this.elapsed, required this.onStop});

  final Duration elapsed;
  final VoidCallback onStop;

  String _fmt(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: AppColors.glowGradient(AppColors.danger),
        boxShadow: AppShadows.glow(AppColors.danger, intensity: 0.5),
      ),
      child: Row(
        children: [
          Container(
            width: 12,
            height: 12,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Recording…',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  _fmt(elapsed),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: onStop,
            child: Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                color: Colors.white,
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.stop_rounded,
                      color: AppColors.danger, size: 18),
                  SizedBox(width: 6),
                  Text(
                    'Stop',
                    style: TextStyle(
                      color: AppColors.danger,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AudioPlayerCard extends StatelessWidget {
  const _AudioPlayerCard({
    required this.isPlaying,
    required this.position,
    required this.duration,
    required this.onTogglePlay,
    required this.onSeek,
    required this.onDelete,
    required this.onReRecord,
  });

  final bool isPlaying;
  final Duration position;
  final Duration duration;
  final VoidCallback onTogglePlay;
  final ValueChanged<Duration> onSeek;
  final VoidCallback onDelete;
  final VoidCallback onReRecord;

  String _fmt(Duration d) {
    final mm = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final ss = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$mm:$ss';
  }

  @override
  Widget build(BuildContext context) {
    final totalMs = duration.inMilliseconds.toDouble();
    final posMs = position.inMilliseconds.toDouble().clamp(0.0, totalMs);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        color: AppColors.surface,
        border: Border.all(
          color: AppColors.warning.withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: onTogglePlay,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppColors.glowGradient(AppColors.warning),
                    boxShadow: AppShadows.glow(AppColors.warning,
                        intensity: 0.4),
                  ),
                  child: Icon(
                    isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        trackHeight: 3,
                        thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6,
                        ),
                        overlayShape: const RoundSliderOverlayShape(
                          overlayRadius: 14,
                        ),
                        activeTrackColor: AppColors.warning,
                        inactiveTrackColor:
                            AppColors.textMuted.withValues(alpha: 0.35),
                        thumbColor: Colors.white,
                        overlayColor:
                            AppColors.warning.withValues(alpha: 0.25),
                      ),
                      child: Slider(
                        value: posMs,
                        min: 0,
                        max: totalMs > 0 ? totalMs : 1,
                        onChanged: (v) =>
                            onSeek(Duration(milliseconds: v.round())),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: Row(
                        children: [
                          Text(
                            _fmt(position),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            _fmt(duration),
                            style: const TextStyle(
                              color: AppColors.textSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              TextButton.icon(
                onPressed: onReRecord,
                icon: const Icon(Icons.mic_rounded,
                    size: 16, color: AppColors.warning),
                label: const Text(
                  'Re-record',
                  style: TextStyle(
                    color: AppColors.warning,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 16, color: AppColors.danger),
                label: const Text(
                  'Delete audio',
                  style: TextStyle(
                    color: AppColors.danger,
                    fontWeight: FontWeight.w800,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
