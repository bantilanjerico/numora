import 'dart:math' as math;
import 'package:flutter/material.dart';

/// A celebration burst of stars and dots that flies outward from the center
/// and fades. Trigger it by incrementing [fire].
class ParticleBurst extends StatefulWidget {
  const ParticleBurst({super.key, required this.fire, this.count = 18});

  final int fire;
  final int count;

  @override
  State<ParticleBurst> createState() => _ParticleBurstState();
}

class _ParticleBurstState extends State<ParticleBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<_Particle> _particles;

  static const _palette = <Color>[
    Color(0xFFFFD93D),
    Color(0xFF4CAF50),
    Color(0xFF5AA9E6),
    Color(0xFFFFA94D),
    Color(0xFFB77BD6),
    Color(0xFFFF8FA3),
    Color(0xFFFFF59D),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 950));
    _particles = _make(widget.fire);
    if (widget.fire > 0) _controller.forward();
  }

  @override
  void didUpdateWidget(covariant ParticleBurst oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fire != oldWidget.fire && widget.fire > 0) {
      _particles = _make(widget.fire);
      _controller.forward(from: 0);
    }
  }

  List<_Particle> _make(int seed) {
    final random = math.Random(seed * 7919 + 13);
    return [
      for (var i = 0; i < widget.count; i++)
        _Particle(
          angle: (2 * math.pi / widget.count) * i + random.nextDouble() * 0.5,
          speed: 120 + random.nextDouble() * 170,
          size: 5 + random.nextDouble() * 12,
          color: _palette[random.nextInt(_palette.length)],
          spin: random.nextDouble() * math.pi * 2,
          kind: random.nextInt(3),
        ),
    ];
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.fire == 0) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_controller.value);
          final opacity = (1 - t).clamp(0.0, 1.0);
          return CustomPaint(
            size: Size.infinite,
            painter: _BurstPainter(particles: _particles, progress: t, opacity: opacity),
          );
        },
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.angle,
    required this.speed,
    required this.size,
    required this.color,
    required this.spin,
    required this.kind,
  });

  final double angle;
  final double speed;
  final double size;
  final Color color;
  final double spin;
  final int kind; // 0 circle, 1 star, 2 rect
}

class _BurstPainter extends CustomPainter {
  _BurstPainter({required this.particles, required this.progress, required this.opacity});

  final List<_Particle> particles;
  final double progress;
  final double opacity;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    for (final p in particles) {
      final distance = p.speed * progress;
      final dx = math.cos(p.angle) * distance;
      final dy = math.sin(p.angle) * distance + 90 * progress * progress; // gravity
      final paint = Paint()..color = p.color.withValues(alpha: opacity);
      canvas.save();
      canvas.translate(center.dx + dx, center.dy + dy);
      canvas.rotate(p.spin + progress * 3);
      switch (p.kind) {
        case 0:
          canvas.drawCircle(Offset.zero, p.size / 2, paint);
        case 1:
          _star(canvas, p.size / 1.6, paint);
        default:
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: p.size * 1.4, height: p.size), const Radius.circular(2)),
            paint,
          );
      }
      canvas.restore();
    }
  }

  void _star(Canvas canvas, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -math.pi / 2 + i * math.pi / 5;
      final r = i.isEven ? radius : radius * 0.45;
      final point = Offset(math.cos(angle) * r, math.sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _BurstPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.opacity != opacity;
}
