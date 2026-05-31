import 'dart:async';

import 'package:alarm/alarm.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';

import '../services/alarm_service.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';

/// Full-screen UI shown when an alarm rings. Slide-to-stop, snooze button,
/// live clock. Mirrors a calm sunrise palette so waking up isn't jarring.
class AlarmRingingScreen extends StatefulWidget {
  const AlarmRingingScreen({super.key, required this.settings});

  final AlarmSettings settings;

  @override
  State<AlarmRingingScreen> createState() => _AlarmRingingScreenState();
}

class _AlarmRingingScreenState extends State<AlarmRingingScreen>
    with SingleTickerProviderStateMixin {
  late Timer _clockTimer;
  DateTime _now = DateTime.now();

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2400),
  )..repeat(reverse: true);

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _clockTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _clockTimer.cancel();
    _pulse.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  Future<void> _stop() async {
    await Alarm.stop(widget.settings.id);
    await AlarmService.handleRang(widget.settings.id);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _snooze() async {
    await Alarm.stop(widget.settings.id);
    final snoozeTime = DateTime.now().add(const Duration(minutes: 9));
    final snoozed = widget.settings.copyWith(
      dateTime: snoozeTime,
    );
    await Alarm.set(alarmSettings: snoozed);
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final timeText = DateFormat('h:mm').format(_now);
    final amPm = DateFormat('a').format(_now);
    final dateText = DateFormat('EEEE, MMMM d').format(_now);
    final label = widget.settings.notificationSettings.title;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: AppColors.bg,
        body: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            final t = Curves.easeInOut.transform(_pulse.value);
            return Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0, -0.5),
                  radius: 1.2,
                  colors: [
                    Color.lerp(
                      const Color(0xFF2A1F0E),
                      const Color(0xFF3A2A0E),
                      t,
                    )!,
                    AppColors.bg,
                  ],
                ),
              ),
              child: child,
            );
          },
          child: SafeArea(
            child: Column(
              children: [
                const Spacer(),
                AnimatedBuilder(
                  animation: _pulse,
                  builder: (context, _) {
                    final t = Curves.easeInOut.transform(_pulse.value);
                    final intensity = 0.5 + 0.4 * t;
                    return Container(
                      width: 96,
                      height: 96,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient:
                            AppColors.glowGradient(AppColors.warning),
                        boxShadow: AppShadows.glow(
                          AppColors.warning,
                          intensity: intensity,
                        ),
                      ),
                      child: const Icon(
                        Icons.wb_sunny_rounded,
                        color: Colors.white,
                        size: 52,
                      ),
                    );
                  },
                ),
                const SizedBox(height: 28),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      timeText,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 96,
                        fontWeight: FontWeight.w800,
                        height: 1,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Text(
                        amPm,
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  dateText,
                  style: TextStyle(
                    color: AppColors.textSecondary.withValues(alpha: 0.85),
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 16),
                if (label.isNotEmpty) ...[
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.warning,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
                const Spacer(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 28),
                  child: _SlideToStop(onStop: _stop),
                ),
                const SizedBox(height: 18),
                TextButton.icon(
                  onPressed: _snooze,
                  icon: const Icon(Icons.snooze_rounded,
                      color: AppColors.textSecondary),
                  label: Text(
                    'Snooze 9 min',
                    style: TextStyle(
                      color: AppColors.textSecondary.withValues(alpha: 0.9),
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A horizontal drag-to-confirm slider. Calls [onStop] once the thumb
/// passes the right end.
class _SlideToStop extends StatefulWidget {
  const _SlideToStop({required this.onStop});

  final VoidCallback onStop;

  @override
  State<_SlideToStop> createState() => _SlideToStopState();
}

class _SlideToStopState extends State<_SlideToStop> {
  double _drag = 0;
  bool _fired = false;

  static const double _height = 68;
  static const double _thumb = 60;

  /// Snap thumb so its centre sits under the finger. Pre-fix this widget
  /// tracked drag *delta* which felt disconnected — the thumb would lag
  /// behind wherever you actually touched.
  void _trackFinger(double fingerX, double maxDrag) {
    final raw = fingerX - _thumb / 2 - 2;
    setState(() => _drag = raw.clamp(0.0, maxDrag));
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        final maxDrag = c.maxWidth - _thumb - 4;
        final clamped = _drag.clamp(0.0, maxDrag);
        final progress = maxDrag <= 0 ? 0.0 : clamped / maxDrag;
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onHorizontalDragStart: (d) {
            if (_fired) return;
            _trackFinger(d.localPosition.dx, maxDrag);
          },
          onHorizontalDragUpdate: (d) {
            if (_fired) return;
            _trackFinger(d.localPosition.dx, maxDrag);
          },
          onHorizontalDragEnd: (_) {
            if (_fired) return;
            if (progress >= 0.85) {
              _fired = true;
              widget.onStop();
            } else {
              setState(() => _drag = 0);
            }
          },
          onHorizontalDragCancel: () {
            if (_fired) return;
            setState(() => _drag = 0);
          },
          child: Container(
            height: _height,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_height / 2),
              color: AppColors.surfaceLow,
              border: Border.all(
                color: AppColors.warning.withValues(alpha: 0.35),
              ),
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Opacity(
                  opacity: 1 - progress,
                  child: const Text(
                    'Slide to stop',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
                Positioned(
                  left: 2 + clamped,
                  child: Container(
                    width: _thumb,
                    height: _thumb,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient:
                          AppColors.glowGradient(AppColors.warning),
                      boxShadow: AppShadows.glow(
                        AppColors.warning,
                        intensity: 0.7,
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
