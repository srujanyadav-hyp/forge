import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// A small "+" tab that sticks to the right edge of the screen.
/// Half-pill shape: rounded on the left (visible side), flat on the right
/// (the side attached to the wall of the device). Subtle pulse, glow halo,
/// and a press-bounce so it feels physical.
class EdgeAddButton extends StatefulWidget {
  const EdgeAddButton({
    super.key,
    required this.onTap,
    this.color = AppColors.accent,
  });

  final VoidCallback onTap;
  final Color color;

  @override
  State<EdgeAddButton> createState() => _EdgeAddButtonState();
}

class _EdgeAddButtonState extends State<EdgeAddButton>
    with TickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 180),
    lowerBound: 0.92,
    upperBound: 1.0,
    value: 1.0,
  );

  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1800),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _press.dispose();
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _handleTap() async {
    await _press.animateTo(0.92,
        duration: const Duration(milliseconds: 90));
    await _press.animateTo(1.0,
        duration: const Duration(milliseconds: 160));
    widget.onTap();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: _press,
      child: GestureDetector(
        onTap: _handleTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedBuilder(
          animation: _pulse,
          builder: (context, child) {
            // Pulse 0..1 → glow intensity 0.45..0.85
            final t = Curves.easeInOut.transform(_pulse.value);
            final intensity = 0.45 + 0.40 * t;
            return Container(
              width: 32,
              height: 78,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(22),
                  bottomLeft: Radius.circular(22),
                ),
                gradient: LinearGradient(
                  begin: Alignment.centerRight,
                  end: Alignment.centerLeft,
                  colors: [
                    widget.color.withValues(alpha: 0.95),
                    widget.color.withValues(alpha: 0.7),
                  ],
                ),
                // Uniform border — rounded corners require all sides to use
                // the same color. Per-side alpha tricks throw at paint time.
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.18),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.55 * intensity),
                    blurRadius: 24 * intensity,
                    spreadRadius: 1,
                    offset: const Offset(-6, 0),
                  ),
                  BoxShadow(
                    color: widget.color.withValues(alpha: 0.22 * intensity),
                    blurRadius: 48 * intensity,
                    offset: const Offset(-10, 0),
                  ),
                ],
              ),
              child: child,
            );
          },
          child: const Center(
            child: Icon(
              Icons.chevron_right_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
        ),
      ),
    );
  }
}

/// Discreet grip-marks (3 dots stacked) that hint a tab is grabbable.
/// Optional, used as a child of EdgeAddButton if you want a "drawer pull" feel.
class EdgeGripMarks extends StatelessWidget {
  const EdgeGripMarks({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (i) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Container(
            width: 3,
            height: 3,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.55),
            ),
          ),
        );
      }),
    );
  }
}

/// Stack-friendly wrapper that positions the edge button at the right wall,
/// vertically anchored at `fractionFromTop` of the screen height.
class EdgeAddButtonAnchor extends StatelessWidget {
  const EdgeAddButtonAnchor({
    super.key,
    required this.onTap,
    this.color = AppColors.accent,
    this.fractionFromTop = 0.55,
    this.visible = true,
  });

  final VoidCallback onTap;
  final Color color;
  final double fractionFromTop;
  final bool visible;

  @override
  Widget build(BuildContext context) {
    if (!visible) return const SizedBox.shrink();
    final size = MediaQuery.of(context).size;
    return Positioned(
      right: 0,
      top: size.height * fractionFromTop - 39,
      child: SafeArea(
        left: false,
        top: false,
        bottom: false,
        right: false,
        child: EdgeAddButton(onTap: onTap, color: color),
      ),
    );
  }
}

