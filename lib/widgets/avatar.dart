import 'dart:math';
import 'package:flutter/material.dart';
import '../core/avatars.dart';

Color _hex(String hex) {
  var value = hex.replaceFirst('#', '');
  if (value.length == 6) value = 'FF$value';
  return Color(int.parse(value, radix: 16));
}

/// Procedural avatar renderer. Animals are emoji; humans and robots are
/// drawn from their descriptor sets (skin/hair/outfit or shell/eyes/antenna).
class NumoraAvatar extends StatelessWidget {
  const NumoraAvatar({super.key, required this.avatarId, this.size = 64});

  final String avatarId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final info = getAvatar(avatarId);
    final bg = _hex(info?.bg ?? '#EAF4FF');
    Widget child;
    if (info == null || info.kind == 'animal') {
      child = Text(
        info?.emoji ?? '🦊',
        style: TextStyle(fontSize: size * 0.58, height: 1),
      );
    } else if (info.kind == 'human') {
      child = CustomPaint(size: Size(size, size), painter: _HumanPainter(info));
    } else {
      child = CustomPaint(size: Size(size, size), painter: _RobotPainter(info));
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: bg,
        border: Border.all(color: Colors.white, width: size * 0.055),
        boxShadow: const [BoxShadow(color: Color(0x330F3C63), blurRadius: 6, offset: Offset(0, 2))],
      ),
      clipBehavior: Clip.antiAlias,
      alignment: Alignment.center,
      child: child,
    );
  }
}

class _HumanPainter extends CustomPainter {
  _HumanPainter(this.info);
  final AvatarInfo info;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final skin = _hex(info.skin ?? '#F2C9A0');
    final hair = _hex(info.hair ?? '#2B2118');
    final top = _hex(info.top ?? '#3B82F6');
    final ink = const Color(0xFF1E3A5F);

    final bodyPaint = Paint()..color = top;
    final skinPaint = Paint()..color = skin;
    final hairPaint = Paint()..color = hair;

    final cx = size.width / 2;

    // Torso.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(cx - 26 * s, 58 * s, 52 * s, 42 * s), Radius.circular(14 * s)),
      bodyPaint,
    );
    if (info.topStyle == 'collar') {
      final collar = Path()
        ..moveTo(cx - 8 * s, 58 * s)
        ..lineTo(cx, 68 * s)
        ..lineTo(cx + 8 * s, 58 * s);
      canvas.drawPath(collar, Paint()..color = Colors.white);
    } else if (info.topStyle == 'hoodie') {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(cx - 20 * s, 54 * s, 40 * s, 10 * s), Radius.circular(5 * s)),
        Paint()..color = top.withValues(alpha: 0.75),
      );
    }

    // Head.
    canvas.drawCircle(Offset(cx, 34 * s), 22 * s, skinPaint);

    // Hair by style.
    final hairStyle = info.hairStyle ?? 'short';
    final headTop = Rect.fromLTWH(cx - 22 * s, 12 * s, 44 * s, 24 * s);
    switch (hairStyle) {
      case 'spiky':
        final path = Path()..moveTo(headTop.left, headTop.bottom);
        for (var i = 0; i < 6; i++) {
          final x = headTop.left + (i + 0.5) * headTop.width / 6;
          path
            ..lineTo(x - 4 * s, headTop.top + 6 * s)
            ..lineTo(x, headTop.top - 4 * s)
            ..lineTo(x + 4 * s, headTop.top + 6 * s);
        }
        path.lineTo(headTop.right, headTop.bottom);
        path.close();
        canvas.drawPath(path, hairPaint);
      case 'curly':
        for (var i = 0; i < 7; i++) {
          final x = headTop.left + (i + 0.5) * headTop.width / 7;
          canvas.drawCircle(Offset(x, headTop.top + 8 * s), 6.4 * s, hairPaint);
        }
        canvas.drawRect(Rect.fromLTWH(headTop.left, headTop.top + 6 * s, headTop.width, 8 * s), hairPaint);
      case 'sidePart':
        canvas.drawArc(headTop, 3.14159, 3.14159, false, hairPaint..style = PaintingStyle.fill);
        canvas.drawCircle(Offset(cx - 12 * s, headTop.top + 13 * s), 6 * s, hairPaint);
        hairPaint.style = PaintingStyle.fill;
      case 'pigtails':
        canvas.drawArc(headTop, 3.14159, 3.14159, false, hairPaint);
        canvas.drawCircle(Offset(cx - 23 * s, 34 * s), 6.4 * s, hairPaint);
        canvas.drawCircle(Offset(cx + 23 * s, 34 * s), 6.4 * s, hairPaint);
      case 'bob':
        canvas.drawArc(headTop, 3.14159, 3.14159, false, hairPaint);
        canvas.drawRect(Rect.fromLTWH(headTop.left, headTop.top + 6 * s, 8 * s, 18 * s), hairPaint);
        canvas.drawRect(Rect.fromLTWH(headTop.right - 8 * s, headTop.top + 6 * s, 8 * s, 18 * s), hairPaint);
      case 'long':
        canvas.drawArc(headTop, 3.14159, 3.14159, false, hairPaint);
        canvas.drawRect(Rect.fromLTWH(headTop.left - 2 * s, headTop.top + 6 * s, 9 * s, 30 * s), hairPaint);
        canvas.drawRect(Rect.fromLTWH(headTop.right - 7 * s, headTop.top + 6 * s, 9 * s, 30 * s), hairPaint);
      case 'afroPuffs':
        canvas.drawCircle(Offset(cx - 15 * s, headTop.top + 2 * s), 9 * s, hairPaint);
        canvas.drawCircle(Offset(cx + 15 * s, headTop.top + 2 * s), 9 * s, hairPaint);
        canvas.drawArc(Rect.fromLTWH(headTop.left + 4 * s, headTop.top + 4 * s, headTop.width - 8 * s, 16 * s), 3.14159, 3.14159, false, hairPaint);
      case 'bun':
        canvas.drawArc(headTop, 3.14159, 3.14159, false, hairPaint);
        canvas.drawCircle(Offset(cx, headTop.top - 2 * s), 7 * s, hairPaint);
      case 'ponytail':
        canvas.drawArc(headTop, 3.14159, 3.14159, false, hairPaint);
        canvas.drawCircle(Offset(cx + 21 * s, headTop.top + 10 * s), 6 * s, hairPaint);
        canvas.drawOval(Rect.fromLTWH(cx + 19 * s, headTop.top + 12 * s, 9 * s, 22 * s), hairPaint);
      case 'braids':
        canvas.drawArc(headTop, 3.14159, 3.14159, false, hairPaint);
        canvas.drawRect(Rect.fromLTWH(headTop.left + 1 * s, headTop.top + 8 * s, 6 * s, 24 * s), hairPaint);
        canvas.drawRect(Rect.fromLTWH(headTop.right - 7 * s, headTop.top + 8 * s, 6 * s, 24 * s), hairPaint);
      case 'fade':
        canvas.drawArc(Rect.fromLTWH(headTop.left + 4 * s, headTop.top + 4 * s, headTop.width - 8 * s, 14 * s), 3.14159, 3.14159, false, hairPaint);
      case 'short':
      default:
        canvas.drawArc(headTop, 3.14159, 3.14159, false, hairPaint);
    }

    // Eyes.
    final eyeY = 33 * s;
    final eyeDx = 8.5 * s;
    final expression = info.expression ?? 'smile';
    final eyePaint = Paint()..color = ink;
    if (expression == 'wink') {
      canvas.drawCircle(Offset(cx - eyeDx, eyeY), 1.9 * s, eyePaint);
      final wink = Paint()
        ..color = ink
        ..strokeWidth = 1.6 * s
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(cx + eyeDx - 2.4 * s, eyeY), Offset(cx + eyeDx + 2.4 * s, eyeY), wink);
    } else {
      canvas.drawCircle(Offset(cx - eyeDx, eyeY), 1.9 * s, eyePaint);
      canvas.drawCircle(Offset(cx + eyeDx, eyeY), 1.9 * s, eyePaint);
    }

    // Mouth.
    final mouth = Paint()
      ..color = ink
      ..strokeWidth = 1.6 * s
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final my = 43 * s;
    switch (expression) {
      case 'grin':
        canvas.drawArc(Rect.fromLTWH(cx - 6 * s, my - 4 * s, 12 * s, 9 * s), 0.15, 2.84, false, Paint()..color = ink);
        canvas.drawRect(Rect.fromLTWH(cx - 6 * s, my - 4 * s, 12 * s, 2.4 * s), Paint()..color = Colors.white);
      case 'surprised':
        canvas.drawCircle(Offset(cx, my), 2.1 * s, Paint()..color = ink);
      case 'wink':
      case 'smile':
      default:
        canvas.drawArc(Rect.fromLTWH(cx - 5 * s, my - 3.5 * s, 10 * s, 8 * s), 0.2, 2.74, false, mouth);
    }

    // Accessory.
    switch (info.accessory) {
      case 'glasses':
        final glass = Paint()
          ..color = ink
          ..strokeWidth = 1.5 * s
          ..style = PaintingStyle.stroke;
        canvas.drawCircle(Offset(cx - eyeDx, eyeY), 4.4 * s, glass);
        canvas.drawCircle(Offset(cx + eyeDx, eyeY), 4.4 * s, glass);
        canvas.drawLine(Offset(cx - eyeDx + 4.4 * s, eyeY), Offset(cx + eyeDx - 4.4 * s, eyeY), glass);
      case 'cap':
        canvas.drawArc(Rect.fromLTWH(cx - 20 * s, 10 * s, 40 * s, 16 * s), 3.14159, 3.14159, false, Paint()..color = _hex('#EF4444'));
        canvas.drawRect(Rect.fromLTWH(cx + 4 * s, 17 * s, 18 * s, 3.4 * s), Paint()..color = _hex('#EF4444'));
      case 'headphones':
        final band = Paint()
          ..color = ink
          ..strokeWidth = 2.4 * s
          ..style = PaintingStyle.stroke;
        canvas.drawArc(Rect.fromLTWH(cx - 24 * s, 8 * s, 48 * s, 34 * s), 3.4, 2.6, false, band);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 27 * s, 30 * s, 6 * s, 10 * s), Radius.circular(2 * s)), Paint()..color = ink);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 21 * s, 30 * s, 6 * s, 10 * s), Radius.circular(2 * s)), Paint()..color = ink);
      case 'bow':
        final bow = Paint()..color = _hex('#EC4899');
        canvas.drawCircle(Offset(cx + 12 * s, 12 * s), 3.4 * s, bow);
        canvas.drawCircle(Offset(cx + 20 * s, 12 * s), 3.4 * s, bow);
        canvas.drawCircle(Offset(cx + 16 * s, 12 * s), 1.8 * s, bow);
      case 'flower':
        final petal = Paint()..color = _hex('#F472B6');
        for (var i = 0; i < 5; i++) {
          final angle = i * 2 * pi / 5;
          canvas.drawCircle(Offset(cx - 14 * s + cos(angle) * 3.4 * s, 16 * s + sin(angle) * 3.4 * s), 2.1 * s, petal);
        }
        canvas.drawCircle(Offset(cx - 14 * s, 16 * s), 1.6 * s, Paint()..color = _hex('#FDE047'));
      case 'starClip':
        _drawStar(canvas, Offset(cx + 14 * s, 15 * s), 5 * s, Paint()..color = const Color(0xFFFFD700));
      case 'headband':
        canvas.drawArc(Rect.fromLTWH(cx - 22 * s, 12 * s, 44 * s, 18 * s), 3.14159, 3.14159, false, Paint()..color = _hex('#10B981')..strokeWidth = 3 * s..style = PaintingStyle.stroke);
      case 'freckles':
        final freckle = Paint()..color = ink.withValues(alpha: 0.55);
        for (final dx in [-9.0, -5.5, 5.5, 9.0]) {
          canvas.drawCircle(Offset(cx + dx * s, 38.5 * s), 0.75 * s, freckle);
        }
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -pi / 2 + i * pi / 5;
      final r = i.isEven ? radius : radius * 0.45;
      final point = center + Offset(cos(angle) * r, sin(angle) * r);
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
  bool shouldRepaint(covariant _HumanPainter oldDelegate) => oldDelegate.info.id != info.id;
}

class _RobotPainter extends CustomPainter {
  _RobotPainter(this.info);
  final AvatarInfo info;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final face = _hex(info.face ?? '#153A5B');
    final shell = _hex(info.shell ?? '#4DA3FF');
    final accent = _hex(info.accent ?? '#FFD166');
    final shellPaint = Paint()..color = shell;
    final facePaint = Paint()..color = face;
    final accentPaint = Paint()..color = accent;
    final cx = size.width / 2;

    // Antenna behind the head.
    switch (info.antenna) {
      case 'ball':
        canvas.drawLine(Offset(cx, 6 * s), Offset(cx, 14 * s), Paint()..color = shell..strokeWidth = 2 * s..style = PaintingStyle.stroke);
        canvas.drawCircle(Offset(cx, 5 * s), 3.2 * s, accentPaint);
      case 'double':
        for (final side in [-1.0, 1.0]) {
          canvas.drawLine(Offset(cx + side * 9 * s, 6 * s), Offset(cx + side * 6 * s, 14 * s), Paint()..color = shell..strokeWidth = 2 * s..style = PaintingStyle.stroke);
          canvas.drawCircle(Offset(cx + side * 9 * s, 5 * s), 2.2 * s, accentPaint);
        }
      case 'star':
        canvas.drawLine(Offset(cx, 8 * s), Offset(cx, 14 * s), Paint()..color = shell..strokeWidth = 2 * s..style = PaintingStyle.stroke);
        _drawStar(canvas, Offset(cx, 6 * s), 4.6 * s, accentPaint);
      case 'bolt':
        final bolt = Path()
          ..moveTo(cx + 2 * s, 2 * s)
          ..lineTo(cx - 3 * s, 9 * s)
          ..lineTo(cx, 9 * s)
          ..lineTo(cx - 2 * s, 15 * s)
          ..lineTo(cx + 4 * s, 8 * s)
          ..lineTo(cx + 1 * s, 8 * s)
          ..close();
        canvas.drawPath(bolt, accentPaint);
      case 'spring':
        for (var i = 0; i < 3; i++) {
          canvas.drawLine(Offset(cx - 4 * s, (13 - i * 4) * s), Offset(cx + 4 * s, (11 - i * 4) * s), Paint()..color = shell..strokeWidth = 1.6 * s..style = PaintingStyle.stroke);
        }
        canvas.drawCircle(Offset(cx, 2 * s), 2 * s, accentPaint);
      case 'dish':
        canvas.drawLine(Offset(cx, 8 * s), Offset(cx, 14 * s), Paint()..color = shell..strokeWidth = 2 * s..style = PaintingStyle.stroke);
        canvas.drawArc(Rect.fromLTWH(cx - 6 * s, 0, 12 * s, 9 * s), 3.3, 3.2, false, Paint()..color = accent..strokeWidth = 2.4 * s..style = PaintingStyle.stroke);
      case 'none':
      default:
        break;
    }

    // Body.
    final bodyShape = info.body ?? 'round';
    switch (bodyShape) {
      case 'square':
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 20 * s, 56 * s, 40 * s, 34 * s), Radius.circular(6 * s)), shellPaint);
      case 'capsule':
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 17 * s, 54 * s, 34 * s, 40 * s), Radius.circular(17 * s)), shellPaint);
      case 'trapezoid':
        final body = Path()
          ..moveTo(cx - 16 * s, 56 * s)
          ..lineTo(cx + 16 * s, 56 * s)
          ..lineTo(cx + 22 * s, 92 * s)
          ..lineTo(cx - 22 * s, 92 * s)
          ..close();
        canvas.drawPath(body, shellPaint);
      case 'round':
      default:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 21 * s, 54 * s, 42 * s, 36 * s), Radius.circular(15 * s)), shellPaint);
    }
    canvas.drawCircle(Offset(cx, 72 * s), 5.6 * s, accentPaint);

    // Head.
    final headShape = info.head ?? 'round';
    switch (headShape) {
      case 'square':
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 24 * s, 12 * s, 48 * s, 40 * s), Radius.circular(7 * s)), shellPaint);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 16 * s, 19 * s, 32 * s, 26 * s), Radius.circular(4 * s)), facePaint);
      case 'wide':
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 30 * s, 14 * s, 60 * s, 36 * s), Radius.circular(16 * s)), shellPaint);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 22 * s, 20 * s, 44 * s, 22 * s), Radius.circular(11 * s)), facePaint);
      case 'dome':
        canvas.drawArc(Rect.fromLTWH(cx - 24 * s, 6 * s, 48 * s, 46 * s), 3.14159, 3.14159, false, shellPaint..style = PaintingStyle.fill);
        canvas.drawRect(Rect.fromLTWH(cx - 24 * s, 28 * s, 48 * s, 20 * s), shellPaint);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 15 * s, 22 * s, 30 * s, 18 * s), Radius.circular(9 * s)), facePaint);
      case 'capsule':
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 17 * s, 6 * s, 34 * s, 48 * s), Radius.circular(17 * s)), shellPaint);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 10 * s, 15 * s, 20 * s, 30 * s), Radius.circular(10 * s)), facePaint);
      case 'rectangle':
        canvas.drawRect(Rect.fromLTWH(cx - 18 * s, 12 * s, 36 * s, 40 * s), shellPaint);
        canvas.drawRect(Rect.fromLTWH(cx - 11 * s, 19 * s, 22 * s, 26 * s), facePaint);
      case 'round':
      default:
        canvas.drawCircle(Offset(cx, 32 * s), 23 * s, shellPaint);
        canvas.drawCircle(Offset(cx, 34 * s), 15 * s, facePaint);
    }

    // Eyes.
    final eyePaint = Paint()..color = accent;
    final ey = 31 * s;
    switch (info.eye) {
      case 'pixel':
        for (final side in [-1.0, 1.0]) {
          canvas.drawRect(Rect.fromCenter(center: Offset(cx + side * 7 * s, ey), width: 4.6 * s, height: 4.6 * s), eyePaint);
        }
      case 'visor':
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - 13 * s, ey - 3.4 * s, 26 * s, 7 * s), Radius.circular(3.5 * s)), eyePaint);
      case 'three':
        for (final side in [-1.0, 0.0, 1.0]) {
          canvas.drawCircle(Offset(cx + side * 8.4 * s, ey), 2 * s, eyePaint);
        }
      case 'heart':
        for (final side in [-1.0, 1.0]) {
          _drawHeart(canvas, Offset(cx + side * 7.4 * s, ey), 3.6 * s, eyePaint);
        }
      case 'cross':
        final cross = Paint()
          ..color = accent
          ..strokeWidth = 1.8 * s
          ..strokeCap = StrokeCap.round
          ..style = PaintingStyle.stroke;
        for (final side in [-1.0, 1.0]) {
          final c = Offset(cx + side * 7.4 * s, ey);
          canvas.drawLine(c + Offset(-2.6 * s, -2.6 * s), c + Offset(2.6 * s, 2.6 * s), cross);
          canvas.drawLine(c + Offset(-2.6 * s, 2.6 * s), c + Offset(2.6 * s, -2.6 * s), cross);
        }
      case 'single':
        canvas.drawCircle(Offset(cx, ey), 4.6 * s, eyePaint);
        canvas.drawCircle(Offset(cx, ey), 1.8 * s, facePaint);
      case 'mixed':
        canvas.drawCircle(Offset(cx - 7.4 * s, ey), 2.6 * s, eyePaint);
        _drawHeart(canvas, Offset(cx + 7.4 * s, ey), 3.4 * s, eyePaint);
      case 'round':
      default:
        canvas.drawCircle(Offset(cx - 7.4 * s, ey), 2.8 * s, eyePaint);
        canvas.drawCircle(Offset(cx + 7.4 * s, ey), 2.8 * s, eyePaint);
    }

    // Mouth.
    final mouthY = 42 * s;
    final mouthPaint = Paint()
      ..color = accent
      ..strokeWidth = 1.8 * s
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    switch (info.mouth) {
      case 'smile':
        canvas.drawArc(Rect.fromLTWH(cx - 6 * s, mouthY - 3 * s, 12 * s, 7 * s), 0.2, 2.74, false, mouthPaint);
      case 'grid':
        canvas.drawRect(Rect.fromLTWH(cx - 7 * s, mouthY - 2.4 * s, 14 * s, 5.4 * s), Paint()..color = accent);
        for (var i = -1; i <= 1; i++) {
          canvas.drawLine(Offset(cx + i * 4.6 * s, mouthY - 2.4 * s), Offset(cx + i * 4.6 * s, mouthY + 3 * s), Paint()..color = face..strokeWidth = 1.2 * s..style = PaintingStyle.stroke);
        }
      case 'line':
        canvas.drawLine(Offset(cx - 6 * s, mouthY), Offset(cx + 6 * s, mouthY), mouthPaint);
      case 'speaker':
        for (var i = 0; i < 3; i++) {
          canvas.drawCircle(Offset(cx + (i - 1) * 5.6 * s, mouthY), 1.5 * s, eyePaint);
        }
      default:
        canvas.drawArc(Rect.fromLTWH(cx - 6 * s, mouthY - 3 * s, 12 * s, 7 * s), 0.2, 2.74, false, mouthPaint);
    }
  }

  void _drawStar(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final angle = -pi / 2 + i * pi / 5;
      final r = i.isEven ? radius : radius * 0.45;
      final point = center + Offset(cos(angle) * r, sin(angle) * r);
      if (i == 0) {
        path.moveTo(point.dx, point.dy);
      } else {
        path.lineTo(point.dx, point.dy);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  void _drawHeart(Canvas canvas, Offset center, double radius, Paint paint) {
    final path = Path();
    final r = radius;
    path.moveTo(center.dx, center.dy + r * 0.9);
    path.cubicTo(center.dx - r * 1.4, center.dy, center.dx - r * 0.9, center.dy - r, center.dx, center.dy - r * 0.35);
    path.cubicTo(center.dx + r * 0.9, center.dy - r, center.dx + r * 1.4, center.dy, center.dx, center.dy + r * 0.9);
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _RobotPainter oldDelegate) => oldDelegate.info.id != info.id;
}
