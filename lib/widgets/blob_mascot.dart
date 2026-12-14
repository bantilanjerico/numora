import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import 'mascot.dart';

/// The classic "Number Sprout" NUMORA character — the round blue dumpling
/// mascot from the original app (see the 2026-10-15 screenshot of the RN
/// build). Blue blob body, dark graduation cap, stubby arms, big eyes and an
/// open singing mouth, with a small pencil floating beside its right side.
///
/// Recreated as a reusable widget; it is NOT wired into any screen — the
/// official mascot on screens remains the letter-N "Nuna".
class ClassicSproutMascot extends StatefulWidget {
  const ClassicSproutMascot({super.key, this.size = 170, this.mood = MascotMood.cheer, this.reactKey = 0, this.animate = true});
  final double size;
  final MascotMood mood;
  final int reactKey;
  final bool animate;

  @override
  State<ClassicSproutMascot> createState() => _ClassicSproutMascotState();
}

class _ClassicSproutMascotState extends State<ClassicSproutMascot> with TickerProviderStateMixin {
  late final AnimationController _bob;
  late final AnimationController _jump;
  late final AnimationController _blink;
  Timer? _blinkTimer;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);
    _jump = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 150));
    _scheduleBlink();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(Duration(milliseconds: 3200 + DateTime.now().microsecond % 1500), () async {
      if (!mounted || _disposed) return;
      await _blink.forward();
      if (!mounted || _disposed) return;
      await _blink.reverse();
      _scheduleBlink();
    });
  }

  @override
  void didUpdateWidget(covariant ClassicSproutMascot oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.reactKey != oldWidget.reactKey && widget.animate) {
      _jump.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _blinkTimer?.cancel();
    _bob.dispose();
    _jump.dispose();
    _blink.dispose();
    super.dispose();
  }

  bool get _animate {
    try {
      return widget.animate && context.watch<AppState>().animationsEnabled;
    } catch (_) {
      return widget.animate;
    }
  }

  @override
  Widget build(BuildContext context) {
    final animate = _animate;
    return AnimatedBuilder(
      animation: Listenable.merge([_bob, _jump, _blink]),
      builder: (context, child) {
        final bobPhase = Curves.easeInOut.transform(_bob.value);
        final bobOffset = animate ? (bobPhase - 0.5) * 6 : 0.0;
        final jumpOffset = animate ? -26 * Curves.elasticOut.transform(_jump.value) : 0.0;
        final squash = animate ? 1 + math.sin(_bob.value * math.pi * 2) * 0.04 : 1.0;
        final stretch = animate ? 1 - math.sin(_bob.value * math.pi * 2) * 0.04 : 1.0;
        final sway = animate ? math.sin(_bob.value * math.pi) * 0.03 : 0.0;
        final blinkScale = 1 - 0.85 * Curves.easeIn.transform(_blink.value.clamp(0.0, 1.0));
        return Transform.translate(
          offset: Offset(0, bobOffset + jumpOffset),
          child: Transform.rotate(
            angle: sway,
            child: Transform.scale(
              scaleX: squash,
              scaleY: stretch,
              child: SizedBox(
                width: widget.size,
                height: widget.size * 1.04,
                child: CustomPaint(painter: _SproutPainter(mood: widget.mood, eyeOpen: blinkScale)),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SproutPainter extends CustomPainter {
  _SproutPainter({required this.mood, required this.eyeOpen});

  final MascotMood mood;
  final double eyeOpen;

  static const _outline = Color(0xFF15304E);
  static const _bodyTop = Color(0xFF5DA7E0);
  static const _bodyMid = Color(0xFF3A77BE);
  static const _bodyBottom = Color(0xFF2C5E9C);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final center = Offset(size.width / 2, size.height * 0.52);

    final bodyGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_bodyTop, _bodyMid, _bodyBottom],
      stops: [0.0, 0.55, 1.0],
    ).createShader(Rect.fromCircle(center: center, radius: size.width * 0.42));

    // Ground shadow.
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width / 2, size.height - 3 * s), width: size.width * 0.62, height: size.height * 0.06),
      Paint()..color = const Color(0x5715304E),
    );

    // Stubby arms (drawn behind the body).
    final armPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (final side in [-1.0, 1.0]) {
      final shoulder = Offset(center.dx + side * 33 * s, center.dy + 4 * s);
      final hand = Offset(center.dx + side * 47 * s, center.dy + (side < 0 ? 10 : -4) * s);
      final ctrl = Offset(center.dx + side * 42 * s, center.dy + (side < 0 ? 2 : -8) * s);
      final path = Path()
        ..moveTo(shoulder.dx, shoulder.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, hand.dx, hand.dy);
      canvas.drawPath(path, armPaint
        ..color = _outline
        ..strokeWidth = 9 * s);
      canvas.drawPath(path, armPaint
        ..shader = bodyGradient
        ..strokeWidth = 6 * s);
      // Rounded hand nub.
      canvas.drawCircle(hand, 4.6 * s, Paint()..shader = bodyGradient);
      canvas.drawCircle(hand, 4.6 * s, Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * s);
    }

    // Body — rounded blue dumpling.
    final bodyRect = Rect.fromCenter(center: center, width: 78 * s, height: 66 * s);
    canvas.drawOval(bodyRect, Paint()..shader = bodyGradient);
    canvas.drawOval(bodyRect, Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * s);
    // Specular crescent along the upper-left of the body.
    final specRect = Rect.fromCenter(center: Offset(center.dx - 14 * s, center.dy - 13 * s), width: 34 * s, height: 22 * s);
    canvas.drawArc(specRect, math.pi * 0.7, math.pi * 0.8, false, Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.4 * s
      ..strokeCap = StrokeCap.round);

    // Cheeks.
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(center.dx + side * 22.5 * s, center.dy + 13 * s), width: 9.4 * s, height: 6.2 * s),
        Paint()..color = const Color(0xFFFF8FA3).withValues(alpha: 0.9),
      );
    }

    // Eyes.
    final eyeY = center.dy - 6 * s;
    final eyeDx = 12.5 * s;
    final eyeR = 6.6 * s;
    final raised = mood == MascotMood.cheer || mood == MascotMood.wow;
    for (final side in [-1.0, 1.0]) {
      final eyeCenter = Offset(center.dx + side * eyeDx, eyeY - (raised ? 1.2 * s : 0));
      if (eyeOpen < 0.18) {
        final line = Paint()
          ..color = NumoraWorld.ink
          ..strokeWidth = 2.2 * s
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(center: eyeCenter, width: eyeR * 1.6, height: eyeR),
          math.pi + 0.25,
          -(math.pi - 0.5),
          true,
          line,
        );
        continue;
      }
      final eyeRect = Rect.fromCenter(center: eyeCenter, width: eyeR * 2, height: eyeR * 2 * eyeOpen);
      canvas.drawOval(eyeRect, Paint()..color = Colors.white);
      canvas.drawOval(eyeRect, Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5 * s);
      // Pupil — slightly looking up for the singing/excited look.
      final pupil = Offset(eyeCenter.dx, eyeCenter.dy - eyeR * 0.08);
      canvas.drawCircle(pupil, eyeR * 0.55 * (eyeOpen < 1 ? eyeOpen : 1), Paint()..color = NumoraWorld.ink);
      canvas.drawCircle(pupil + Offset(-eyeR * 0.19, -eyeR * 0.2), eyeR * 0.18, Paint()..color = Colors.white);
    }

    // Mouth — big open "O" (the classic singing mouth).
    final mouthCenter = Offset(center.dx, center.dy + 12.5 * s);
    canvas.drawOval(
      Rect.fromCenter(center: mouthCenter, width: 15.5 * s, height: 13.5 * s),
      Paint()..color = NumoraWorld.ink,
    );
    canvas.drawOval(
      Rect.fromCenter(center: mouthCenter + Offset(0, 3.4 * s), width: 10 * s, height: 6.4 * s),
      Paint()..color = const Color(0xFFFF8FA3),
    );

    // Feet — two small rounded nubs.
    for (final side in [-1.0, 1.0]) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(center.dx + side * 17 * s, size.height - 5.2 * s), width: 11 * s, height: 6.4 * s),
        Paint()..color = const Color(0xFF1F3A5C),
      );
    }

    // Graduation cap.
    canvas.save();
    canvas.translate(center.dx + 2 * s, center.dy - 26.5 * s);
    canvas.rotate(-0.055);
    // Crown (the part on the head).
    final crown = Path()
      ..moveTo(-12 * s, 12 * s)
      ..quadraticBezierTo(-14 * s, 1.5 * s, -6.5 * s, 0)
      ..lineTo(11 * s, 0)
      ..quadraticBezierTo(17.5 * s, 2 * s, 15 * s, 12 * s)
      ..close();
    canvas.drawPath(
      crown,
      Paint()..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF24334F), Color(0xFF131F36)]).createShader(Rect.fromLTWH(-15 * s, 0, 33 * s, 13 * s)),
    );
    canvas.drawPath(crown, Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * s
      ..strokeJoin = StrokeJoin.round);
    // Board (mortarboard).
    final board = Path()
      ..moveTo(-27 * s, 2 * s)
      ..lineTo(0, -8.5 * s)
      ..lineTo(27 * s, 2 * s)
      ..lineTo(0, 12.5 * s)
      ..close();
    canvas.drawPath(board, Paint()..color = const Color(0xFF182A47));
    canvas.drawPath(board, Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7 * s
      ..strokeJoin = StrokeJoin.round);
    // Board sheen.
    final sheen = Path()
      ..moveTo(-15 * s, 1 * s)
      ..lineTo(0, -4.6 * s)
      ..lineTo(15 * s, 1 * s);
    canvas.drawPath(sheen, Paint()
      ..color = Colors.white.withValues(alpha: 0.28)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 * s
      ..strokeJoin = StrokeJoin.round);
    // Center button.
    canvas.drawCircle(Offset(0, 2 * s), 1.5 * s, Paint()..color = const Color(0xFF0E1B30));
    // Tassel — gold, hanging to the right.
    canvas.drawLine(Offset(24.5 * s, 1.6 * s), Offset(24.5 * s, 10 * s), Paint()
      ..color = NumoraWorld.capTassel
      ..strokeWidth = 1.8 * s
      ..strokeCap = StrokeCap.round);
    canvas.drawCircle(Offset(24.5 * s, 12 * s), 1.9 * s, Paint()..color = NumoraWorld.capTassel);
    canvas.restore();

    // Pencil — floating beside the right side, eraser up.
    canvas.save();
    canvas.translate(size.width * 0.955, center.dy + 2 * s);
    canvas.rotate(0.14);
    // Body.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 0), width: 6.4 * s, height: 26 * s), Radius.circular(1.5 * s)),
      Paint()
        ..shader = const LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0xFFD9821E), Color(0xFFF6B73C), Color(0xFFE8930C)]).createShader(Rect.fromLTWH(-3.2 * s, -13 * s, 6.4 * s, 26 * s)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: const Offset(0, 0), width: 6.4 * s, height: 26 * s), Radius.circular(1.5 * s)),
      Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s,
    );
    // Eraser + ferrule.
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, -14.6 * s), width: 6.4 * s, height: 4 * s), Radius.circular(1.2 * s)),
      Paint()..color = const Color(0xFFF48CA4),
    );
    canvas.drawRect(Rect.fromLTWH(-3.2 * s, -12.7 * s, 6.4 * s, 2 * s), Paint()..color = const Color(0xFFB9B9BE));
    canvas.drawLine(Offset(-3.2 * s, -11.7 * s), Offset(3.2 * s, -11.7 * s), Paint()..color = const Color(0xFF8E8E93)..strokeWidth = 0.7 * s);
    // Sharpened tip at the bottom.
    final cone = Path()
      ..moveTo(-3.2 * s, 11.5 * s)
      ..lineTo(3.2 * s, 11.5 * s)
      ..lineTo(0, 18.5 * s)
      ..close();
    canvas.drawPath(cone, Paint()..color = const Color(0xFFF3C48D));
    canvas.drawPath(cone, Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1 * s
      ..strokeJoin = StrokeJoin.round);
    final tip = Path()
      ..moveTo(-1.2 * s, 15.3 * s)
      ..lineTo(1.2 * s, 15.3 * s)
      ..lineTo(0, 19.6 * s)
      ..close();
    canvas.drawPath(tip, Paint()..color = _outline);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _SproutPainter oldDelegate) => oldDelegate.mood != mood || oldDelegate.eyeOpen != eyeOpen;
}
