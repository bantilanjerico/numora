import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Sparkles: a small four-pointed star that twinkles in place.
/// Cheap CustomPaint, safe on low-end devices.
class SparkleStar extends StatefulWidget {
  const SparkleStar({super.key, this.size = 14, this.delay = 0, this.color = const Color(0xFFFFF59D)});

  final double size;
  final int delay; // ms before the twinkle loop starts
  final Color color;

  @override
  State<SparkleStar> createState() => _SparkleStarState();
}

class _SparkleStarState extends State<SparkleStar> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1100))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        final twinkle = 0.35 + 0.65 * math.sin(t * math.pi);
        final scale = 0.6 + 0.55 * math.sin(t * math.pi);
        return Opacity(
          opacity: twinkle.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            child: CustomPaint(
              size: Size.square(widget.size),
              painter: _StarPainter(color: widget.color),
            ),
          ),
        );
      },
    );
  }
}

class _StarPainter extends CustomPainter {
  const _StarPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final outer = size.width / 2;
    final inner = outer * 0.38;
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = (math.pi / 4) * i - math.pi / 2;
      final radius = i.isEven ? outer : inner;
      final dx = cx + math.cos(angle) * radius;
      final dy = cy + math.sin(angle) * radius;
      if (i == 0) {
        path.moveTo(dx, dy);
      } else {
        path.lineTo(dx, dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _StarPainter oldDelegate) => oldDelegate.color != color;
}
