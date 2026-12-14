import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import 'number_backdrop.dart';

/// The NUMORA World — a faithful port of the React Native scene:
/// 4-stop blue sky, sun with halo and core, puffy drifting clouds, soft
/// "drifter" bokeh, twinkling sparkles, two rolling hills as huge arcs,
/// and a grass band with a scalloped top edge.
///
/// `quiet` dials scenery down for the pages where the questions live.
/// `celebration` swaps the sky for a deep, glowing blue for reward screens.
class SceneBackground extends StatefulWidget {
  const SceneBackground({super.key, this.child, this.variant = 'scene'});
  final Widget? child;

  /// 'scene' (full scenery) | 'quiet' (for game screens) | 'celebration' (rewards).
  final String variant;

  @override
  State<SceneBackground> createState() => _SceneBackgroundState();
}

class _SceneBackgroundState extends State<SceneBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _drift;

  bool get _animate {
    try {
      return context.watch<AppState>().animationsEnabled;
    } catch (_) {
      return true;
    }
  }

  bool get _celebration => widget.variant == 'celebration';
  bool get _quiet => widget.variant == 'quiet';

  @override
  void initState() {
    super.initState();
    _drift = AnimationController(vsync: this, duration: const Duration(seconds: 30))..repeat();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: _celebration
                  ? const [Color(0xFF0B4F9C), Color(0xFF1E6FB8), Color(0xFF2E86C8), Color(0xFF63B4ED)]
                  : const [NumoraWorld.skyTop, NumoraWorld.skyMid, NumoraWorld.skyLow, NumoraWorld.skyHorizon],
              stops: const [0.0, 0.42, 0.74, 1.0],
            ),
          ),
        ),
        // Soft translucent "drifter" bokeh — the parallax air of the world.
        if (_animate)
          AnimatedBuilder(
            animation: _drift,
            builder: (context, child) => CustomPaint(painter: _DriftersPainter(_drift.value, celebration: _celebration, quiet: _quiet)),
          )
        else
          CustomPaint(painter: _DriftersPainter(0.3, celebration: _celebration, quiet: _quiet)),
        // Sun with halo + core (quiet variant drops the core).
        if (!_celebration)
          Positioned(
            top: 24,
            right: 14,
            child: _Sun(animate: _animate, t: _drift, quiet: _quiet),
          ),
        // Floating glossy numbers & math symbols behind the world.
        Positioned.fill(
          child: NumberBackdrop(variant: _celebration ? 'celebration' : (_quiet ? 'quiet' : 'scene')),
        ),
        // Hills (full arcs that run off the edges).
        Positioned.fill(
          child: CustomPaint(painter: _HillsPainter(quiet: _quiet, celebration: _celebration)),
        ),
        // Clouds drifting slowly.
        if (_animate)
          AnimatedBuilder(
            animation: _drift,
            builder: (context, child) => CustomPaint(painter: _CloudsPainter(_drift.value, celebration: _celebration, quiet: _quiet)),
          )
        else
          CustomPaint(painter: _CloudsPainter(0.15, celebration: _celebration, quiet: _quiet)),
        if (_animate)
          AnimatedBuilder(
            animation: _drift,
            builder: (context, child) => CustomPaint(painter: _SparklesPainter(_drift.value, celebration: _celebration, quiet: _quiet)),
          ),
        if (widget.child != null) widget.child!,
      ],
    );
  }
}

class _Sun extends StatelessWidget {
  const _Sun({required this.animate, required this.t, this.quiet = false});
  final bool animate;
  final Animation<double> t;
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: t,
      builder: (context, child) {
        final pulse = animate ? (Curves.easeInOut.transform((t.value * 2) % 1.0) - 0.5) * 16 : 0.0;
        final size = 96 + pulse;
        return SizedBox(
          width: 120,
          height: 120,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Wide soft halo.
              Container(
                width: quiet ? size + 60 : size + 34,
                height: quiet ? size + 60 : size + 34,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: Color(0x2EFFEA9C),
                ),
              ),
              // Inner glow disc.
              if (quiet)
                Container(width: size + 20, height: size + 20, decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0x24FFECB3)))
              else
                SizedBox(
                  width: size,
                  height: size,
                  child: CustomPaint(painter: _SunCorePainter(animate ? t.value * 2 * math.pi : 0.4)),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _SunCorePainter extends CustomPainter {
  const _SunCorePainter(this.rotation);
  final double rotation;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    // Rotating rays (soft, warm).
    final rayPaint = Paint()
      ..color = const Color(0x66FFE082)
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    for (var i = 0; i < 12; i++) {
      final angle = rotation + (math.pi / 6) * i;
      canvas.drawLine(
        center + Offset(math.cos(angle) * size.width * 0.32, math.sin(angle) * size.height * 0.32),
        center + Offset(math.cos(angle) * size.width * 0.46, math.sin(angle) * size.height * 0.46),
        rayPaint,
      );
    }
    // Outlined yellow core (the sun of the original).
    canvas.drawCircle(center, size.width * 0.3, Paint()..color = NumoraWorld.sunCore);
    canvas.drawCircle(
      center,
      size.width * 0.3,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..color = NumoraWorld.sun,
    );
  }

  @override
  bool shouldRepaint(covariant _SunCorePainter oldDelegate) => oldDelegate.rotation != rotation;
}

class _HillsPainter extends CustomPainter {
  const _HillsPainter({required this.quiet, required this.celebration});
  final bool quiet;
  final bool celebration;

  @override
  void paint(Canvas canvas, Size size) {
    // Two huge off-screen circles make the gentle horizon arcs of the original.
    final hillFar = Paint()..color = celebration ? const Color(0xFF125FA8) : NumoraWorld.hillFar;
    final hillNear = Paint()..color = celebration ? const Color(0xFF0F4E92) : NumoraWorld.hillNear;
    final grass = Paint()..color = celebration ? const Color(0xFF1E6FB8) : NumoraWorld.grass;
    final grassShade = celebration ? const Color(0xFF1B5FBE) : NumoraWorld.grassDark;

    // Shallow-arc hills — huge circles, only the tops visible.
    final farRadius = size.width * 2.1;
    final nearRadius = size.width * 1.7;
    final farTop = size.height * 0.72;
    final nearTop = size.height * 0.80;
    canvas.drawCircle(Offset(size.width * 0.46, farTop + farRadius), farRadius, hillFar);
    canvas.drawCircle(Offset(size.width * 0.52, nearTop + nearRadius), nearRadius, hillNear);

    // Grass band: flat fill + scalloped row of bumps along the top edge.
    final grassTop = size.height * (quiet ? 0.93 : 0.885);
    canvas.drawRect(Rect.fromLTWH(0, grassTop + 8, size.width, size.height - grassTop), grass);

    final bumps = quiet ? 10 : 14;
    final bumpW = size.width / bumps;
    final bumpH = quiet ? 10.0 : 15.0;
    for (var i = 0; i < bumps; i++) {
      final cx = bumpW * i + bumpW / 2;
      canvas.drawArc(
        Rect.fromLTWH(cx - bumpW / 2, grassTop - bumpH / 2, bumpW, bumpH * 2),
        math.pi,
        math.pi,
        true,
        grass,
      );
    }
    // Top rim highlight on the grass — sells thickness.
    canvas.drawRect(Rect.fromLTWH(0, grassTop + 8, size.width, 3), Paint()..color = grassShade.withValues(alpha: 0.22));
  }

  @override
  bool shouldRepaint(covariant _HillsPainter oldDelegate) => oldDelegate.quiet != quiet || oldDelegate.celebration != celebration;
}

class _DriftersPainter extends CustomPainter {
  const _DriftersPainter(this.t, {this.celebration = false, this.quiet = false});
  final double t;
  final bool celebration;
  final bool quiet;

  static const _drifters = <(double, double, double, double, double)>[
    (0.62, 0.16, 140, 32, 0.18),
    (0.1, 0.38, 110, 38, 0.15),
    (0.74, 0.52, 170, 44, 0.12),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    for (final (fx, fy, d, duration, opacity) in _drifters) {
      if (quiet && d != 140) continue;
      final travel = (t + fx) % 1.0;
      final y = size.height * (fy + (quiet ? 0.02 : 0.055) * math.sin(travel * math.pi));
      final x = size.width * fx + size.width * 0.03 * math.sin(travel * math.pi * 2);
      final color = celebration ? const Color(0xFF9FD8FF) : Colors.white;
      canvas.drawCircle(Offset(x, y), d / 2, Paint()..color = color.withValues(alpha: opacity));
    }
  }

  @override
  bool shouldRepaint(covariant _DriftersPainter oldDelegate) => oldDelegate.t != t || oldDelegate.celebration != celebration || oldDelegate.quiet != quiet;
}

class _CloudsPainter extends CustomPainter {
  const _CloudsPainter(this.t, {this.celebration = false, this.quiet = false});
  final double t;
  final bool celebration;
  final bool quiet;

  static const _clouds = <(double, double, double, double, double, double)>[
    (0.02, 0.1, 120, 34, 0.0, 1.0),
    (0.58, 0.19, 88, 40, 0.4, 0.95),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (celebration) return;
    for (final (fx, fy, w, duration, delay, opacity) in _clouds) {
      final effectiveOpacity = quiet ? opacity * 0.6 : opacity;
      final travel = (t + fx) % 1.6;
      final x = size.width * (travel - 0.3);
      final y = size.height * (fy + 0.012 * math.sin(t * math.pi * 2 + delay * 10));
      _cloud(canvas, Offset(x, y), w / 4, effectiveOpacity);
    }
  }

  void _cloud(Canvas canvas, Offset o, double u, double opacity) {
    final fill = Paint()..color = NumoraWorld.cloud.withValues(alpha: opacity);
    final shade = Paint()..color = NumoraWorld.cloudShade.withValues(alpha: opacity * 0.55);
    // Puffs.
    canvas.drawCircle(o + Offset(u * 0.85, 0), u * 0.75, fill);
    canvas.drawCircle(o + Offset(u * 1.95, -u * 0.35), u * 1.05, fill);
    canvas.drawCircle(o + Offset(u * 3.0, 0), u * 0.85, fill);
    // Flat base.
    final base = Path()
      ..moveTo(o.dx + u * 0.5, o.dy + u * 0.72)
      ..lineTo(o.dx + u * 3.5, o.dy + u * 0.72)
      ..lineTo(o.dx + u * 3.35, o.dy + u * 1.05)
      ..lineTo(o.dx + u * 0.65, o.dy + u * 1.05)
      ..close();
    canvas.drawPath(base, fill);
    // Soft underside.
    final under = Path()
      ..moveTo(o.dx + u * 0.62, o.dy + u * 0.86)
      ..lineTo(o.dx + u * 3.4, o.dy + u * 0.86)
      ..lineTo(o.dx + u * 3.25, o.dy + u * 1.08)
      ..lineTo(o.dx + u * 0.78, o.dy + u * 1.08)
      ..close();
    canvas.drawPath(under, shade);
  }

  @override
  bool shouldRepaint(covariant _CloudsPainter oldDelegate) => oldDelegate.t != t || oldDelegate.quiet != quiet || oldDelegate.celebration != celebration;
}

class _SparklesPainter extends CustomPainter {
  const _SparklesPainter(this.t, {this.celebration = false, this.quiet = false});
  final double t;
  final bool celebration;
  final bool quiet;

  static const _stars = <(double, double, double, double)>[
    (0.06, 0.05, 1.0, 0.0),
    (0.18, 0.17, 0.7, 0.7),
    (0.05, 0.26, 0.85, 1.4),
    (0.88, 0.36, 0.9, 0.3),
    (0.38, 0.07, 0.65, 2.0),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (celebration) {
      const big = <(double, double, double, double)>[
        (0.08, 0.04, 1.2, 0.0),
        (0.78, 0.12, 1.0, 0.3),
        (0.16, 0.22, 0.85, 0.7),
        (0.88, 0.3, 1.1, 1.1),
        (0.05, 0.38, 0.75, 1.5),
      ];
      for (final (fx, fy, scale, phase) in big) {
        _star(canvas, Offset(size.width * fx, size.height * fy), 12 * scale, twinkle(t, phase));
      }
      return;
    }
    if (quiet) {
      _star(canvas, Offset(size.width * 0.07, size.height * 0.06), 6, twinkle(t, 0));
      _star(canvas, Offset(size.width * 0.86, size.height * 0.24), 5, twinkle(t, 0.9));
      return;
    }
    for (final (fx, fy, scale, phase) in _stars) {
      _star(canvas, Offset(size.width * fx, size.height * fy), 9 * scale, twinkle(t, phase));
    }
  }

  double twinkle(double t, double phase) => 0.35 + 0.65 * (0.5 + 0.5 * math.sin((t * 3.5 + phase) * math.pi));

  void _star(Canvas canvas, Offset center, double r, double alpha) {
    final paint = Paint()..color = const Color(0xFFFFF59D).withValues(alpha: alpha);
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = (math.pi / 4) * i - math.pi / 2;
      final rr = i.isEven ? r : r * 0.36;
      final point = center + Offset(math.cos(angle) * rr, math.sin(angle) * rr);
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
  bool shouldRepaint(covariant _SparklesPainter oldDelegate) => true;
}
