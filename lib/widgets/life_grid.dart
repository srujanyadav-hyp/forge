import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Memento-Mori life-in-weeks grid. Each dot is one week of a life;
/// 90 years × 52 weeks = 4,680 dots by default. Inspired by Tim Urban's
/// "Your Life in Weeks" (Wait But Why, 2014).
///
/// States:
///   - Past weeks   → filled, dim violet
///   - Current week → glowing bright violet (the only thing that moves the eye)
///   - Future weeks → barely-visible outline
///
/// Painted with [CustomPainter] so we draw all 4,680 dots in a single pass.
class LifeGrid extends StatelessWidget {
  const LifeGrid({
    super.key,
    required this.weeksLived,
    required this.totalWeeks,
    this.cols = 52,
  });

  /// How many weeks the user has already lived. Used to colour cells.
  final int weeksLived;

  /// Total weeks in the configured life span.
  final int totalWeeks;

  /// Columns per row. Defaults to 52 (weeks per year).
  final int cols;

  @override
  Widget build(BuildContext context) {
    final rows = (totalWeeks / cols).ceil();
    return LayoutBuilder(
      builder: (context, c) {
        // Compute cell size so the grid fills available width with a 1px gap
        // between cells. Cells stay perfectly square.
        final cellSize = (c.maxWidth - (cols - 1)) / cols;
        final height = rows * cellSize + (rows - 1);
        return SizedBox(
          width: c.maxWidth,
          height: height,
          child: CustomPaint(
            painter: _LifeGridPainter(
              weeksLived: weeksLived,
              totalWeeks: totalWeeks,
              cols: cols,
              rows: rows,
              cellSize: cellSize,
            ),
          ),
        );
      },
    );
  }
}

class _LifeGridPainter extends CustomPainter {
  _LifeGridPainter({
    required this.weeksLived,
    required this.totalWeeks,
    required this.cols,
    required this.rows,
    required this.cellSize,
  });

  final int weeksLived;
  final int totalWeeks;
  final int cols;
  final int rows;
  final double cellSize;

  static const double _gap = 1.0;

  @override
  void paint(Canvas canvas, Size size) {
    final past = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.55)
      ..style = PaintingStyle.fill;

    final future = Paint()
      ..color = AppColors.accent.withValues(alpha: 0.10)
      ..style = PaintingStyle.fill;

    final current = Paint()
      ..color = AppColors.accentGlow
      ..style = PaintingStyle.fill;

    // Soft halo around the current-week cell so the eye lands on it.
    final currentHalo = Paint()
      ..color = AppColors.accentGlow.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    final radius = cellSize / 2;

    for (int i = 0; i < totalWeeks; i++) {
      final row = i ~/ cols;
      final col = i % cols;
      final cx = col * (cellSize + _gap) + radius;
      final cy = row * (cellSize + _gap) + radius;

      if (i < weeksLived) {
        canvas.drawCircle(Offset(cx, cy), radius, past);
      } else if (i == weeksLived) {
        // Halo first, then the bright dot on top.
        canvas.drawCircle(Offset(cx, cy), radius * 2.2, currentHalo);
        canvas.drawCircle(Offset(cx, cy), radius, current);
      } else {
        canvas.drawCircle(Offset(cx, cy), radius, future);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _LifeGridPainter old) =>
      old.weeksLived != weeksLived ||
      old.totalWeeks != totalWeeks ||
      old.cols != cols ||
      old.rows != rows ||
      old.cellSize != cellSize;
}
