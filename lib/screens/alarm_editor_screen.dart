import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/alarm_record.dart';
import '../services/alarm_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import '../widgets/neumorphic.dart';

/// Definitions of sounds shown in the picker. Paths must match a file in
/// `assets/sounds/`. The string keys are saved in [AlarmRecord.soundAsset].
const List<_SoundChoice> _sounds = [
  _SoundChoice(
    asset: 'assets/sounds/freesound_community-birds-in-the-morning-24147.mp3',
    label: 'Morning birds',
    description: 'A whole grove waking up',
  ),
  _SoundChoice(
    asset:
        'assets/sounds/audiopapkin-forest-atmosphere-localization-poland-320813.mp3',
    label: 'Forest atmosphere',
    description: 'Deep forest ambience',
  ),
  _SoundChoice(
    asset: 'assets/sounds/freesound_community-tibetan-bowl-26240.mp3',
    label: 'Tibetan bowl',
    description: 'Slow singing-bowl swells',
  ),
  _SoundChoice(
    asset:
        'assets/sounds/freesound_community-pei-ocean-north-cape-waves-ocean-09-51028.mp3',
    label: 'Ocean waves',
    description: 'Waves on the shore',
  ),
  _SoundChoice(
    asset: 'assets/sounds/storegraphic-soft-piano-keys-306074.mp3',
    label: 'Soft piano',
    description: 'Gentle piano keys',
  ),
  _SoundChoice(
    asset:
        'assets/sounds/soulfuljamtracks-classical-violin-music-478144.mp3',
    label: 'Classical violin',
    description: 'Warm violin melody',
  ),
];

class _SoundChoice {
  const _SoundChoice({
    required this.asset,
    required this.label,
    required this.description,
  });
  final String asset;
  final String label;
  final String description;
}

class AlarmEditorScreen extends StatefulWidget {
  const AlarmEditorScreen({
    super.key,
    required this.record,
    required this.isNew,
  });

  final AlarmRecord record;
  final bool isNew;

  @override
  State<AlarmEditorScreen> createState() => _AlarmEditorScreenState();
}

class _AlarmEditorScreenState extends State<AlarmEditorScreen> {
  late int _hour = widget.record.hour;
  late int _minute = widget.record.minute;
  late int _weekdayMask = widget.record.weekdayMask;
  late final String _label = widget.record.label;
  late String _soundAsset = widget.record.soundAsset;
  late double _volume = widget.record.volume;
  late int _fadeIn = widget.record.fadeInSeconds;
  late bool _vibrate = widget.record.vibrate;

  late final TextEditingController _labelCtrl =
      TextEditingController(text: _label);

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final updated = widget.record.copyWith(
      hour: _hour,
      minute: _minute,
      weekdayMask: _weekdayMask,
      label: _labelCtrl.text.trim(),
      soundAsset: _soundAsset,
      volume: _volume,
      fadeInSeconds: _fadeIn,
      vibrate: _vibrate,
      enabled: true,
    );
    await AlarmService.upsert(updated);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surfaceHigh,
        title: const Text('Delete alarm?',
            style: TextStyle(color: AppColors.textPrimary)),
        content: const Text(
          'This alarm will be removed and will no longer ring.',
          style: TextStyle(color: AppColors.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Delete',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok != true) return;
    await AlarmService.delete(widget.record);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        title: Text(widget.isNew ? 'New alarm' : 'Edit alarm'),
        actions: [
          if (!widget.isNew)
            IconButton(
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline_rounded,
                  color: AppColors.danger),
              onPressed: _delete,
            ),
          TextButton(
            onPressed: _save,
            child: const Text(
              'Save',
              style: TextStyle(
                color: AppColors.warning,
                fontWeight: FontWeight.w800,
                fontSize: 15,
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        children: [
          _TimePickerCard(
            hour: _hour,
            minute: _minute,
            onChanged: (h, m) => setState(() {
              _hour = h;
              _minute = m;
            }),
          ),
          const SizedBox(height: 18),

          // Repeat days
          NeumorphicSurface(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionLabel(
                  icon: Icons.repeat_rounded,
                  label: 'Repeat',
                ),
                const SizedBox(height: 14),
                _WeekdayPicker(
                  mask: _weekdayMask,
                  onChanged: (m) => setState(() => _weekdayMask = m),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Label
          NeumorphicSurface(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionLabel(
                  icon: Icons.label_outline_rounded,
                  label: 'Label',
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _labelCtrl,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 15,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Wake up, workout, meditate…',
                    hintStyle: TextStyle(
                      color: AppColors.textMuted.withValues(alpha: 0.85),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Sound
          NeumorphicSurface(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionLabel(
                  icon: Icons.music_note_rounded,
                  label: 'Sound',
                ),
                const SizedBox(height: 8),
                ..._sounds.map(
                  (s) => _SoundRow(
                    choice: s,
                    selected: _soundAsset == s.asset,
                    onSelect: () => setState(() => _soundAsset = s.asset),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Fade-in + volume + vibrate
          NeumorphicSurface(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _SectionLabel(
                  icon: Icons.tune_rounded,
                  label: 'Ringing',
                ),
                const SizedBox(height: 14),
                _LabeledSlider(
                  label: 'Fade in',
                  value: _fadeIn.toDouble(),
                  min: 0,
                  max: 180,
                  divisions: 18,
                  valueText:
                      _fadeIn == 0 ? 'Off' : '$_fadeIn s',
                  onChanged: (v) => setState(() => _fadeIn = v.round()),
                ),
                const SizedBox(height: 6),
                _LabeledSlider(
                  label: 'Volume',
                  value: _volume,
                  min: 0.1,
                  max: 1.0,
                  divisions: 9,
                  valueText: '${(_volume * 100).round()}%',
                  onChanged: (v) => setState(() => _volume = v),
                ),
                const SizedBox(height: 6),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Vibrate',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  value: _vibrate,
                  activeThumbColor: AppColors.warning,
                  onChanged: (v) => setState(() => _vibrate = v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // Test fire
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(
                color: AppColors.warning.withValues(alpha: 0.5),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
              ),
            ),
            icon: const Icon(Icons.play_arrow_rounded,
                color: AppColors.warning),
            label: const Text(
              'Test alarm in 10 seconds',
              style: TextStyle(
                color: AppColors.warning,
                fontWeight: FontWeight.w700,
              ),
            ),
            onPressed: () => _testInTenSeconds(),
          ),
        ],
      ),
    );
  }

  Future<void> _testInTenSeconds() async {
    final testHour = DateTime.now().add(const Duration(seconds: 10));
    final draft = AlarmRecord(
      id: 'test-${DateTime.now().millisecondsSinceEpoch}',
      hour: testHour.hour,
      minute: testHour.minute,
      label: 'TEST',
      weekdayMask: 0,
      enabled: true,
      soundAsset: _soundAsset,
      volume: _volume,
      fadeInSeconds: _fadeIn,
      vibrate: _vibrate,
    );
    await AlarmService.upsert(draft);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Test alarm scheduled in ~10 seconds.'),
        duration: Duration(seconds: 3),
      ),
    );
  }
}

class _TimePickerCard extends StatelessWidget {
  const _TimePickerCard({
    required this.hour,
    required this.minute,
    required this.onChanged,
  });

  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final initial = DateTime(now.year, now.month, now.day, hour, minute);
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: AppColors.surfaceGradient,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.04),
        ),
        boxShadow: AppShadows.raised(intensity: 0.9),
      ),
      child: SizedBox(
        height: 200,
        child: CupertinoTheme(
          data: const CupertinoThemeData(
            brightness: Brightness.dark,
            textTheme: CupertinoTextThemeData(
              dateTimePickerTextStyle: TextStyle(
                color: AppColors.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          child: CupertinoDatePicker(
            mode: CupertinoDatePickerMode.time,
            initialDateTime: initial,
            use24hFormat: false,
            onDateTimeChanged: (dt) => onChanged(dt.hour, dt.minute),
          ),
        ),
      ),
    );
  }
}

class _WeekdayPicker extends StatelessWidget {
  const _WeekdayPicker({required this.mask, required this.onChanged});

  final int mask;
  final ValueChanged<int> onChanged;

  static const _labels = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final bit = 1 << i;
        final selected = (mask & bit) != 0;
        return GestureDetector(
          onTap: () => onChanged(mask ^ bit),
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: selected
                  ? AppColors.warning.withValues(alpha: 0.18)
                  : AppColors.surfaceLow,
              border: Border.all(
                color: selected
                    ? AppColors.warning
                    : Colors.white.withValues(alpha: 0.06),
                width: selected ? 1.5 : 1,
              ),
            ),
            alignment: Alignment.center,
            child: Text(
              _labels[i],
              style: TextStyle(
                color: selected ? AppColors.warning : AppColors.textSecondary,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      }),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: AppColors.textPrimary,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
      ],
    );
  }
}

class _LabeledSlider extends StatelessWidget {
  const _LabeledSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.valueText,
    required this.onChanged,
  });

  final String label;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String valueText;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              valueText,
              style: const TextStyle(
                color: AppColors.warning,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: AppColors.warning,
            inactiveTrackColor: AppColors.surfaceLow,
            thumbColor: AppColors.warning,
            overlayColor: AppColors.warning.withValues(alpha: 0.15),
            trackHeight: 4,
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}

class _SoundRow extends StatefulWidget {
  const _SoundRow({
    required this.choice,
    required this.selected,
    required this.onSelect,
  });

  final _SoundChoice choice;
  final bool selected;
  final VoidCallback onSelect;

  @override
  State<_SoundRow> createState() => _SoundRowState();
}

class _SoundRowState extends State<_SoundRow> {
  static final AudioPlayer _previewPlayer = AudioPlayer();
  static String? _currentlyPlaying;
  bool _playing = false;

  @override
  void dispose() {
    if (_currentlyPlaying == widget.choice.asset) {
      _previewPlayer.stop();
      _currentlyPlaying = null;
    }
    super.dispose();
  }

  Future<void> _togglePreview() async {
    if (_playing) {
      await _previewPlayer.stop();
      _currentlyPlaying = null;
      if (mounted) setState(() => _playing = false);
      return;
    }
    try {
      await _previewPlayer.stop();
      // assets/sounds/birdsong.mp3 → sounds/birdsong.mp3 for AssetSource
      final assetRel =
          widget.choice.asset.replaceFirst(RegExp(r'^assets/'), '');
      await _previewPlayer.play(AssetSource(assetRel));
      _currentlyPlaying = widget.choice.asset;
      if (mounted) setState(() => _playing = true);
      _previewPlayer.onPlayerComplete.first.then((_) {
        if (mounted) setState(() => _playing = false);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Sound file missing: ${widget.choice.asset}. See assets/sounds/README.md',
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: widget.onSelect,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: Row(
          children: [
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: widget.selected
                      ? AppColors.warning
                      : AppColors.textMuted.withValues(alpha: 0.6),
                  width: 2,
                ),
              ),
              alignment: Alignment.center,
              child: widget.selected
                  ? Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.warning,
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.choice.label,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.choice.description,
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.85),
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: _playing ? 'Stop preview' : 'Preview',
              onPressed: _togglePreview,
              icon: Icon(
                _playing
                    ? Icons.stop_circle_rounded
                    : Icons.play_circle_outline_rounded,
                color: AppColors.warning,
                size: 28,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
