import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';

/// Floating, glossy number-and-symbol decor for the NUMORA world.
///
/// Digits 0–9 and math operators (+ − × ÷) drift slowly upward and side to
/// side, bobbing and rotating slightly. Every glyph is drawn with a thick
/// white outline and a bright vertical gradient, so they read as glossy
/// 3D game pieces. Decor hugs the edges of the screen — the center band is
/// deliberately left readable for the questions, buttons and cards.
class NumberBackdrop extends StatefulWidget {
  const NumberBackdrop({super.key, this.variant = 'scene'});

  /// 'scene' (full playful decor) | 'quiet' (edges only, for gameplay) | 'celebration' (reward sky).
  final String variant;

  @override
  State<NumberBackdrop> createState() => _NumberBackdropState();
}

class _NumberBackdropState extends State<NumberBackdrop> with SingleTickerProviderStateMixin {
  late final AnimationController _drift;

  bool get _animate {
    try {
      return context.watch<AppState>().animationsEnabled;
    } catch (_) {
      return true;
    }
  }

  @override
  void initState() {
    super.initState();
    _drift = AnimationController(vsync: this, duration: const Duration(seconds: 16))..repeat();
  }

  @override
  void dispose() {
    _drift.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _drift,
        builder: (context, child) {
          return CustomPaint(
            painter: _NumberDecorPainter(_animate ? _drift.value : 0.33, variant: widget.variant),
          );
        },
      ),
    );
  }
}

class _DecorItem {
  const _DecorItem(this.char, this.fx, this.fy, this.size, this.palette, this.phase, this.amp, this.isBlock);
  final String char;
  final double fx, fy, size, phase, amp;
  final int palette;
  final bool isBlock;
}

// Palettes cycle — warm reds/oranges, sunny yellows, fresh greens, sky blues,
// deep purples, bubblegum pinks — all with white outlines for the 3D look.
const _palette = <List<Color>>[
  [Color(0xFFFFC96B), Color(0xFFE8641E)],
  [Color(0xFFB4F09C), Color(0xFF2E9E54)],
  [Color(0xFFB4E3FF), Color(0xFF2E7CC0)],
  [Color(0xFFEFB6FF), Color(0xFF8E44AD)],
  [Color(0xFFFFD1E0), Color(0xFFD63A6E)],
  [Color(0xFFFFF59D), Color(0xFFE8A800)],
  [Color(0xFFB9F6CA), Color(0xFF00A86B)],
  [Color(0xFFFFD8A8), Color(0xFFE8590C)],
];

// Layout hugs the borders; the middle of the screen stays clear for content.
const _sceneItems = <_DecorItem>[
  _DecorItem('5', 0.07, 0.10, 54, 0, 0.0, 14, false),
  _DecorItem('+', 0.88, 0.16, 46, 4, 1.1, 16, false),
  _DecorItem('3', 0.92, 0.42, 48, 2, 2.0, 12, false),
  _DecorItem('7', 0.06, 0.38, 60, 3, 0.7, 15, false),
  _DecorItem('2', 0.10, 0.60, 44, 6, 1.8, 12, false),
  _DecorItem('9', 0.90, 0.63, 44, 5, 0.4, 14, false),
  _DecorItem('×', 0.18, 0.22, 34, 7, 1.4, 11, false),
  _DecorItem('÷', 0.76, 0.09, 40, 1, 2.4, 13, false),
  _DecorItem('8', 0.50, 0.055, 40, 4, 0.9, 12, false),
  _DecorItem('1', 0.34, 0.10, 34, 2, 1.6, 10, false),
  _DecorItem('6', 0.66, 0.30, 30, 0, 2.2, 12, false),
  _DecorItem('4', 0.28, 0.52, 34, 3, 0.2, 12, false),
  _DecorItem('−', 0.74, 0.47, 34, 6, 1.2, 11, false),
  _DecorItem('0', 0.47, 0.82, 40, 1, 0.5, 10, false),
  _DecorItem('+', 0.20, 0.80, 30, 2, 2.8, 13, false),
  _DecorItem('÷', 0.84, 0.78, 34, 0, 1.9, 11, false),
  // Glossy number blocks (rounded cubes with a digit on top).
  _DecorItem('3', 0.36, 0.30, 44, 3, 0.8, 10, true),
  _DecorItem('7', 0.62, 0.22, 40, 1, 2.5, 10, true),
  _DecorItem('5', 0.08, 0.82, 48, 6, 1.5, 12, true),
  _DecorItem('8', 0.86, 0.30, 40, 7, 0.3, 11, true),
];

// Quiet: only the corners/edges — the question zone stays clean.
const _quietItems = <_DecorItem>[
  _DecorItem('5', 0.05, 0.06, 44, 0, 0.0, 9, false),
  _DecorItem('+', 0.90, 0.08, 38, 4, 1.4, 9, false),
  _DecorItem('3', 0.94, 0.52, 36, 2, 2.0, 8, false),
  _DecorItem('7', 0.04, 0.52, 40, 3, 0.6, 8, false),
  _DecorItem('2', 0.12, 0.92, 36, 6, 1.9, 8, false),
  _DecorItem('9', 0.88, 0.90, 36, 5, 0.8, 8, false),
  _DecorItem('×', 0.24, 0.16, 26, 7, 1.1, 7, false),
  _DecorItem('÷', 0.72, 0.12, 26, 1, 2.4, 7, false),
  _DecorItem('3', 0.05, 0.95, 36, 1, 0.4, 7, true),
];

// Celebration: richer, warmer — party with numbers.
const _celebrationItems = <_DecorItem>[
  _DecorItem('5', 0.08, 0.14, 48, 5, 0.0, 12, false),
  _DecorItem('+', 0.88, 0.19, 42, 3, 1.2, 12, false),
  _DecorItem('7', 0.91, 0.55, 44, 1, 2.1, 10, false),
  _DecorItem('2', 0.06, 0.55, 44, 0, 0.7, 10, false),
  _DecorItem('×', 0.20, 0.30, 32, 6, 1.5, 9, false),
  _DecorItem('÷', 0.76, 0.32, 32, 2, 2.3, 9, false),
  _DecorItem('9', 0.50, 0.075, 36, 4, 0.9, 10, false),
  _DecorItem('3', 0.33, 0.13, 28, 7, 1.7, 9, false),
  _DecorItem('0', 0.64, 0.13, 28, 3, 2.6, 9, false),
  _DecorItem('1', 0.16, 0.80, 40, 2, 0.5, 9, false),
  _DecorItem('+', 0.82, 0.79, 32, 5, 1.8, 9, false),
  _DecorItem('6', 0.42, 0.24, 26, 0, 0.3, 8, false),
  _DecorItem('4', 0.58, 0.26, 26, 6, 2.8, 8, false),
  _DecorItem('5', 0.11, 0.88, 44, 3, 1.1, 10, true),
  _DecorItem('8', 0.87, 0.88, 44, 6, 0.2, 10, true),
];

class _NumberDecorPainter extends CustomPainter {
  _NumberDecorPainter(this.t, {required this.variant});
  final double t;
  final String variant;

  static const _opacity = {'scene': 0.92, 'quiet': 0.34, 'celebration': 0.9};

  @override
  void paint(Canvas canvas, Size size) {
    final items = variant == 'quiet'
        ? _quietItems
        : variant == 'celebration'
            ? _celebrationItems
            : _sceneItems;
    final opacity = _opacity[variant] ?? 0.9;

    // A few sparkles (small 4-point stars) free-floating.
    final starPaint = Paint()..color = const Color(0xFFFFF59D).withValues(alpha: 0.5 + 0.5 * (0.5 + 0.5 * math.sin(t * math.pi * 2)));
    for (final star in const [(0.15, 0.12, 7.0), (0.82, 0.38, 6.0), (0.42, 0.18, 5.0), (0.66, 0.44, 5.5)]) {
      _drawStar(canvas, Offset(size.width * star.$1, size.height * star.$2), star.$3, starPaint..color = starPaint.color.withValues(alpha: 0.35 + 0.45 * (0.5 + 0.5 * math.sin(t * math.pi * 4 + star.$3))));
    }

    for (final item in items) {
      final bob = math.sin(t * math.pi * 2 + item.phase) * item.amp;
      final wobble = math.sin(t * math.pi * 2 * 0.7 + item.phase * 1.7) * 0.1;
      final center = Offset(size.width * item.fx, size.height * item.fy + bob);

      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(wobble);

      if (item.isBlock) {
        _drawBlock(canvas, item, opacity);
      } else {
        _drawGlyph(canvas, item, opacity);
      }
      canvas.restore();
    }
  }

  void _drawGlyph(Canvas canvas, _DecorItem item, double opacity) {
    final size = item.size;
    final colors = _palette[item.palette % _palette.length];
    final gradient = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(Rect.fromLTWH(-size / 2, -size / 2, size, size));

    final strokeStyle = TextStyle(
      fontFamily: 'Baloo 2',
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: 1,
      foreground: Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.16
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: opacity),
    );
    final fillStyle = TextStyle(
      fontFamily: 'Baloo 2',
      fontSize: size,
      fontWeight: FontWeight.w800,
      height: 1,
      foreground: Paint()..shader = gradient,
    );

    _drawText(canvas, item.char, strokeStyle);
    _drawText(canvas, item.char, fillStyle);
  }

  void _drawText(Canvas canvas, String text, TextStyle style) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: TextDirection.ltr,
    )..layout();
    painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
  }

  void _drawBlock(Canvas canvas, _DecorItem item, double opacity) {
    final size = item.size;
    final colors = _palette[item.palette % _palette.length];
    final radius = Radius.circular(size * 0.22);
    final rect = Rect.fromCenter(center: Offset.zero, width: size, height: size);
    final rrect = RRect.fromRectAndRadius(rect, radius);

    // Bottom extrusion (the cube's side face).
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.shift(Offset(0, size * 0.14)), radius),
      Paint()..color = Color.lerp(colors[1], const Color(0xFF0B2440), 0.35)!.withValues(alpha: opacity),
    );
    // Top face with glossy gradient.
    canvas.drawRRect(
      rrect,
      Paint()
        ..shader = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors)
            .createShader(rect),
    );
    canvas.drawRRect(
      rrect,
      Paint()
        ..color = Colors.white.withValues(alpha: opacity * 0.9)
        ..style = PaintingStyle.stroke
        ..strokeWidth = size * 0.05,
    );
    // Specular strip on the top.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(rect.left + size * 0.12, rect.top + size * 0.09, size * 0.76, size * 0.2), Radius.circular(size * 0.11)),
      Paint()..color = Colors.white.withValues(alpha: 0.36 * opacity),
    );
    // Digit on the block.
    final style = TextStyle(
      fontFamily: 'Baloo 2',
      fontSize: size * 0.5,
      fontWeight: FontWeight.w800,
      height: 1,
      foreground: Paint()..color = Colors.white.withValues(alpha: opacity),
    );
    _drawText(canvas, item.char, style);
  }

  void _drawStar(Canvas canvas, Offset center, double r, Paint paint) {
    final path = Path();
    for (var i = 0; i < 8; i++) {
      final angle = (math.pi / 4) * i - math.pi / 2;
      final rr = i.isEven ? r : r * 0.36;
      final p = center + Offset(math.cos(angle) * rr, math.sin(angle) * rr);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _NumberDecorPainter oldDelegate) => oldDelegate.t != t || oldDelegate.variant != variant;
}
