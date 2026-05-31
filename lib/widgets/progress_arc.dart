import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A 3D-feeling circular progress arc with an inner glow and an icon centre.
class ProgressArc extends StatelessWidget {
  const ProgressArc({
    super.key,
    required this.value,
    required this.color,
    this.size = 64,
    this.stroke = 7,
    this.center,
    this.trackOpacity = 0.10,
  });

  /// 0..1
  final double value;
  final Color color;
  final double size;
  final double stroke;
  final Widget? center;
  final double trackOpacity;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ArcPainter(
          value: value.clamp(0.0, 1.0),
          color: color,
          stroke: stroke,
          trackOpacity: trackOpacity,
        ),
        child: Center(child: center),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  _ArcPainter({
    required this.value,
    required this.color,
    required this.stroke,
    required this.trackOpacity,
  });

  final double value;
  final Color color;
  final double stroke;
  final double trackOpacity;

  @override
  void paint(Canvas canvas, Size size) {
    final centre = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - stroke;

    // Outer glow ring (very soft)
    final glow = Paint()
      ..color = color.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke + 4
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    final sweep = 2 * math.pi * value;
    if (value > 0) {
      canvas.drawArc(
        Rect.fromCircle(center: centre, radius: radius),
        -math.pi / 2,
        sweep,
        false,
        glow,
      );
    }

    // Track
    final track = Paint()
      ..color = AppColors.shadowDark.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(centre, radius, track);

    final trackInner = Paint()
      ..color = Colors.white.withValues(alpha: trackOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke - 2;
    canvas.drawCircle(centre, radius, trackInner);

    // Foreground arc with gradient
    if (value > 0) {
      final rect = Rect.fromCircle(center: centre, radius: radius);
      final shader = SweepGradient(
        startAngle: -math.pi / 2,
        endAngle: 3 * math.pi / 2,
        colors: [color.withValues(alpha: 0.6), color, Colors.white],
        stops: const [0.0, 0.85, 1.0],
      ).createShader(rect);

      final fg = Paint()
        ..shader = shader
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(rect, -math.pi / 2, sweep, false, fg);

      // Bright cap dot at the end of the arc.
      final endAngle = -math.pi / 2 + sweep;
      final endP = Offset(
        centre.dx + radius * math.cos(endAngle),
        centre.dy + radius * math.sin(endAngle),
      );
      final cap = Paint()..color = Colors.white.withValues(alpha: 0.9);
      canvas.drawCircle(endP, stroke / 2.4, cap);
    }
  }

  @override
  bool shouldRepaint(covariant _ArcPainter old) =>
      old.value != value ||
      old.color != color ||
      old.stroke != stroke ||
      old.trackOpacity != trackOpacity;
}
