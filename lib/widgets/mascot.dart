import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';

/// How the mascot feels. Mirrors MOODS in Mascot.js.
enum MascotMood { happy, cheer, wow, wave, think, wrong }

class _MoodStyle {
  const _MoodStyle({required this.eyeScale, required this.mouth, required this.armRaise, required this.brow});
  final double eyeScale;
  final String mouth; // smile | open | o | flat | smallO | frown

  /// 0 rest → 1 both arms fully raised (cheer).
  final double armRaise;
  final String? brow; // happy | worried | null
}

const _moods = <MascotMood, _MoodStyle>{
  MascotMood.happy: _MoodStyle(eyeScale: 1.0, mouth: 'smile', armRaise: 0.0, brow: null),
  MascotMood.cheer: _MoodStyle(eyeScale: 0.6, mouth: 'open', armRaise: 1.0, brow: 'happy'),
  MascotMood.wow: _MoodStyle(eyeScale: 1.3, mouth: 'o', armRaise: 0.0, brow: null),
  MascotMood.wave: _MoodStyle(eyeScale: 1.0, mouth: 'smile', armRaise: 0.55, brow: 'happy'),
  MascotMood.think: _MoodStyle(eyeScale: 1.0, mouth: 'flat', armRaise: 0.0, brow: null),
  MascotMood.wrong: _MoodStyle(eyeScale: 0.72, mouth: 'frown', armRaise: -0.15, brow: 'worried'),
};

/// The official NUMORA mascot — a glossy dark-blue letter N character with big
/// round eyes, a black graduation cap with a purple tassel, a yellow pencil in
/// its left hand and blue arms, legs and shoes. Drawn entirely from shapes so
/// it stays crisp at every size and costs the same on low-end devices.
class Mascot extends StatefulWidget {
  const Mascot({super.key, this.size = 170, this.mood = MascotMood.happy, this.reactKey = 0, this.animate = true});
  final double size;
  final MascotMood mood;
  final int reactKey;
  final bool animate;

  @override
  State<Mascot> createState() => _MascotState();
}

class _MascotState extends State<Mascot> with TickerProviderStateMixin {
  late final AnimationController _bob;
  late final AnimationController _jump;
  late final AnimationController _blink;
  late final AnimationController _wave;
  Timer? _blinkTimer;
  bool _disposed = false;

  @override
  void initState() {
    super.initState();
    _bob = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    _jump = AnimationController(vsync: this, duration: const Duration(milliseconds: 520));
    _blink = AnimationController(vsync: this, duration: const Duration(milliseconds: 150));
    _wave = AnimationController(vsync: this, duration: const Duration(milliseconds: 850))..repeat(reverse: true);
    _scheduleBlink();
  }

  void _scheduleBlink() {
    _blinkTimer?.cancel();
    _blinkTimer = Timer(Duration(milliseconds: 3000 + DateTime.now().microsecond % 1500), () async {
      if (!mounted || _disposed) return;
      await _blink.forward();
      if (!mounted || _disposed) return;
      await _blink.reverse();
      _scheduleBlink();
    });
  }

  @override
  void didUpdateWidget(covariant Mascot oldWidget) {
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
    _wave.dispose();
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
    final style = _moods[widget.mood]!;
    final animate = _animate;
    return AnimatedBuilder(
      animation: Listenable.merge([_bob, _jump, _blink, _wave]),
      builder: (context, child) {
        final wavePhase = (widget.mood == MascotMood.wave && animate) ? (Curves.easeInOut.transform(_wave.value) - 0.5) * 0.8 : 0.0;
        final pencilWiggle = animate ? math.sin(_wave.value * math.pi * 2) * 0.055 : 0.0;
        final cheerBounce = (widget.mood == MascotMood.cheer && animate) ? Curves.elasticOut.transform((_bob.value % 1.0)) * 0.08 : 0.0;
        final bobPhase = Curves.easeInOut.transform(_bob.value);
        final bobOffset = (animate ? (bobPhase - 0.5) * (widget.mood == MascotMood.cheer ? 6 : 4.5) : 0.0) - cheerBounce * widget.size * 0.5;
        final jumpOffset = animate ? -40 * Curves.elasticOut.transform(_jump.value) : 0.0;
        final squash = animate ? 1 + math.sin(_bob.value * math.pi * 2) * 0.04 : 1.0;
        final stretch = animate ? 1 - math.sin(_bob.value * math.pi * 2) * 0.04 : 1.0;
        final sway = animate ? math.sin(_bob.value * math.pi) * 0.03 : 0.0;
        final blinkScale = 1 - 0.88 * Curves.easeIn.transform(_blink.value.clamp(0.0, 1.0));
        return Transform.translate(
          offset: Offset(0, bobOffset + jumpOffset),
          child: Transform.rotate(
            angle: sway,
            child: Transform.scale(
              scaleX: squash,
              scaleY: stretch,
              child: SizedBox(
                width: widget.size,
                height: widget.size * 1.32,
                child: CustomPaint(
                  painter: _MascotPainter(
                    mood: style,
                    eyeOpen: blinkScale,
                    armRaiseWave: widget.mood == MascotMood.wave ? wavePhase : 0.0,
                    pencilWiggle: pencilWiggle,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MascotPainter extends CustomPainter {
  _MascotPainter({
    required this.mood,
    required this.eyeOpen,
    this.armRaiseWave = 0.0,
    this.pencilWiggle = 0.0,
  });

  final _MoodStyle mood;
  final double eyeOpen;

  /// Oscillation added to the raised (waving) left arm.
  final double armRaiseWave;

  /// Small constant pencil rotation so it feels held, not rigid.
  final double pencilWiggle;

  static const _outline = Color(0xFF0E2E54);
  static const _deepOutline = Color(0xFF0B2440);
  static const _bodyTop = Color(0xFF3B78E8);
  static const _bodyMid = Color(0xFF1F53BD);
  static const _bodyBottom = Color(0xFF123A86);
  static const _limb = Color(0xFF16418F);
  static const _limbLight = Color(0xFF2E5EB3);
  static const _capDark = Color(0xFF1C1C1E);
  static const _capMid = Color(0xFF2E2E31);
  static const _capLight = Color(0xFF4A4A4E);
  static const _capOutline = Color(0xFF0D0D0F);
  static const _tassel = Color(0xFF9B59B6);
  static const _tasselDark = Color(0xFF6C3483);
  static const _tasselLight = Color(0xFFC084D8);

  Offset _rotate(Offset v, double a) {
    final cosA = math.cos(a), sinA = math.sin(a);
    return Offset(v.dx * cosA - v.dy * sinA, v.dx * sinA + v.dy * cosA);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final cx = size.width / 2;

    final bodyGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_bodyTop, _bodyMid, _bodyBottom],
      stops: [0.0, 0.48, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height * 0.62));

    final limbGradient = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [_limbLight, _limb],
    ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));

    // === Ground shadow ======================================================
    canvas.drawOval(
      Rect.fromCenter(center: Offset(size.width / 2, size.height - 3.4 * s), width: size.width * 0.62, height: size.height * 0.055),
      Paint()..color = const Color(0x590E2E54),
    );

    // === LEGS + SHOES (behind the body) =====================================
    for (final side in [-1.0, 1.0]) {
      final hip = Offset(cx + side * 26 * s, 76 * s);
      final ankle = Offset(cx + side * 27 * s, size.height - 14 * s);
      final legPath = Path()
        ..moveTo(hip.dx, hip.dy)
        ..lineTo(ankle.dx, ankle.dy);
      canvas.drawPath(
        legPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 6.6 * s
          ..strokeCap = StrokeCap.round
          ..color = _outline,
      );
      canvas.drawPath(
        legPath,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.2 * s
          ..strokeCap = StrokeCap.round
          ..shader = limbGradient,
      );
      // Shoe — rounded blue sneaker with toe cap and white sole strip.
      final shoe = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(ankle.dx + side * 1.5 * s, size.height - 8 * s), width: 14.5 * s, height: 8.6 * s),
        Radius.circular(4.4 * s),
      );
      canvas.drawRRect(shoe, Paint()..shader = limbGradient);
      canvas.drawRRect(shoe, Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.7 * s);
      // Sole stripe.
      canvas.drawLine(
        Offset(ankle.dx - 4.6 * s + side * 1.5 * s, size.height - 5.4 * s),
        Offset(ankle.dx + 4.6 * s + side * 1.5 * s, size.height - 5.4 * s),
        Paint()
          ..color = Colors.white.withValues(alpha: 0.85)
          ..strokeWidth = 1.5 * s
          ..strokeCap = StrokeCap.round,
      );
      // Toe cap dot.
      canvas.drawCircle(
        Offset(ankle.dx + side * 6.4 * s, size.height - 8.6 * s),
        1.5 * s,
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
    }

    // === THE N BODY (the face of the character) ==============================
    final stroke = Path()
      ..moveTo(22 * s, 80 * s)
      ..lineTo(22 * s, 25 * s)
      ..lineTo(78 * s, 80 * s)
      ..lineTo(78 * s, 25 * s);

    void strokePass(double width, Paint paint) {
      canvas.drawPath(
        stroke,
        Paint()
          ..color = paint.color
          ..shader = paint.shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * s
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round,
      );
    }

    strokePass(30, Paint()..color = _outline);
    strokePass(22.5, Paint()..shader = bodyGradient);
    strokePass(9, Paint()..color = Colors.white.withValues(alpha: 0.16));

    // Specular highlights down the two vertical tubes (offset to the left of
    // each tube so it reads as light from the upper-left).
    final specPaint = Paint()
      ..color = Colors.white
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(17.4 * s, 32 * s), Offset(17.4 * s, 66 * s), specPaint..strokeWidth = 4.6 * s..color = Colors.white.withValues(alpha: 0.4));
    canvas.drawLine(Offset(28.5 * s, 30 * s), Offset(28.5 * s, 38 * s), specPaint..strokeWidth = 2.2 * s..color = Colors.white.withValues(alpha: 0.5));
    canvas.drawLine(Offset(73.4 * s, 32 * s), Offset(73.4 * s, 60 * s), specPaint..strokeWidth = 4.6 * s..color = Colors.white.withValues(alpha: 0.4));
    canvas.drawLine(Offset(84.5 * s, 30 * s), Offset(84.5 * s, 38 * s), specPaint..strokeWidth = 2.2 * s..color = Colors.white.withValues(alpha: 0.5));

    // === ARMS + BLUE MITTS ====================================================
    final raise = mood.armRaise.clamp(-0.3, 1.0);
    final leftRest = Offset(-13 * s, -9 * s);
    final rightRest = Offset(13.5 * s, 7 * s);
    final shoulderL = Offset(21.5 * s, 55 * s);
    final shoulderR = Offset(78.5 * s, 55 * s);

    // Wave raises the LEFT arm; cheer raises both.
    final leftAngle = armRaiseWave - (raise * 1.9);
    final rightAngle = -(raise * 1.9);
    final leftEnd = shoulderL + _rotate(leftRest, leftAngle);
    final rightEnd = shoulderR + _rotate(rightRest, rightAngle);
    final leftCtrl = shoulderL + _rotate(leftRest * 0.55 + const Offset(-4, -6), leftAngle * 0.5);
    final rightCtrl = shoulderR + _rotate(rightRest * 0.55 + const Offset(4, -4), rightAngle * 0.5);

    void arm(Offset shoulder, Offset ctrl, Offset end) {
      final path = Path()
        ..moveTo(shoulder.dx, shoulder.dy)
        ..quadraticBezierTo(ctrl.dx, ctrl.dy, end.dx, end.dy);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 7.0 * s
          ..strokeCap = StrokeCap.round
          ..color = _outline,
      );
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.4 * s
          ..strokeCap = StrokeCap.round
          ..shader = limbGradient,
      );
      _mitt(canvas, end, ctrl, s: s);
    }

    arm(shoulderL, leftCtrl, leftEnd);
    arm(shoulderR, rightCtrl, rightEnd);

    // === PENCIL (in the LEFT hand, tip down) =================================
    canvas.save();
    canvas.translate(leftEnd.dx, leftEnd.dy + 1 * s);
    canvas.rotate(-0.12 + pencilWiggle);
    final pencilTop = -51.0 * s; // eraser end
    // Eraser (pink).
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, pencilTop + 2.75 * s), width: 8.2 * s, height: 5.5 * s), Radius.circular(1.6 * s)),
      Paint()..color = const Color(0xFFF48CA4),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, pencilTop + 2.75 * s), width: 8.2 * s, height: 5.5 * s), Radius.circular(1.6 * s)),
      Paint()
        ..color = _deepOutline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2 * s,
    );
    // Ferrule (silver with ridges).
    canvas.drawRect(Rect.fromLTWH(-4.1 * s, pencilTop + 5.5 * s, 8.2 * s, 7.5 * s), Paint()..color = const Color(0xFFB9B9BE));
    canvas.drawLine(Offset(-4.1 * s, pencilTop + 8.6 * s), Offset(4.1 * s, pencilTop + 8.6 * s), Paint()..color = const Color(0xFF8E8E93)..strokeWidth = 0.9 * s);
    canvas.drawLine(Offset(-4.1 * s, pencilTop + 11.3 * s), Offset(4.1 * s, pencilTop + 11.3 * s), Paint()..color = const Color(0xFF8E8E93)..strokeWidth = 0.9 * s);
    // Body (yellow-orange with a warm center highlight).
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, pencilTop + 28 * s), width: 8.2 * s, height: 30 * s), Radius.circular(1.6 * s)),
      Paint()
        ..shader = const LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight, colors: [Color(0xFFD9821E), Color(0xFFF6B73C), Color(0xFFE8930C)]).createShader(Rect.fromLTWH(-4.1 * s, pencilTop + 13 * s, 8.2 * s, 30 * s)),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(0, pencilTop + 28 * s), width: 8.2 * s, height: 30 * s), Radius.circular(1.6 * s)),
      Paint()
        ..color = _deepOutline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3 * s,
    );
    // Center highlight strip.
    canvas.drawLine(Offset(-1.4 * s, pencilTop + 15 * s), Offset(-1.4 * s, pencilTop + 41 * s), Paint()..color = Colors.white.withValues(alpha: 0.35)..strokeWidth = 1.6 * s..strokeCap = StrokeCap.round);
    // Sharpened wood cone + graphite tip.
    final cone = Path()
      ..moveTo(-4.1 * s, pencilTop + 43 * s)
      ..lineTo(4.1 * s, pencilTop + 43 * s)
      ..lineTo(0, pencilTop + 53 * s)
      ..close();
    canvas.drawPath(cone, Paint()..color = const Color(0xFFF3C48D));
    canvas.drawPath(cone, Paint()
      ..color = _deepOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.3 * s
      ..strokeJoin = StrokeJoin.round);
    final tip = Path()
      ..moveTo(-1.5 * s, pencilTop + 49.5 * s)
      ..lineTo(1.5 * s, pencilTop + 49.5 * s)
      ..lineTo(0, pencilTop + 56.5 * s)
      ..close();
    canvas.drawPath(tip, Paint()..color = _deepOutline);
    canvas.restore();
    // Re-draw the LEFT mitt on top of the pencil — it reads as gripping it.
    _mitt(canvas, leftEnd, leftCtrl, s: s, onTop: true);

    // === FACE ================================================================
    final eyeY = 45.5 * s;
    final eyeDx = 12.2 * s;
    final eyeR = 8.8 * s * mood.eyeScale;

    for (final side in [-1.0, 1.0]) {
      final eyeCenter = Offset(cx + side * eyeDx, eyeY);
      if (eyeOpen < 0.18) {
        final line = Paint()
          ..color = NumoraWorld.ink
          ..strokeWidth = 2.4 * s
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        canvas.drawArc(
          Rect.fromCenter(center: eyeCenter + Offset(0, -0.5 * s), width: eyeR * 1.65, height: eyeR * 1.05),
          0.2,
          math.pi - 0.4,
          false,
          line,
        );
        continue;
      }
      // Eye white + navy outline + subtle lid shadow.
      final eyeRect = Rect.fromCenter(center: eyeCenter, width: eyeR * 2, height: eyeR * 2 * eyeOpen);
      canvas.drawOval(eyeRect, Paint()..color = Colors.white);
      canvas.drawOval(eyeRect, Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8 * s);
      if (eyeOpen > 0.6) {
        canvas.drawOval(
          Rect.fromCenter(center: eyeCenter + Offset(0, -eyeR * 0.52), width: eyeR * 1.5, height: eyeR * 0.6),
          Paint()..color = _outline.withValues(alpha: 0.16),
        );
      }
      // Pupil with two glints.
      final pupilR = eyeR * 0.54 * (eyeOpen < 1 ? eyeOpen : 1);
      canvas.drawCircle(eyeCenter, pupilR, Paint()..color = NumoraWorld.ink);
      canvas.drawCircle(eyeCenter + Offset(-pupilR * 0.34, -pupilR * 0.38), pupilR * 0.34, Paint()..color = Colors.white);
      canvas.drawCircle(eyeCenter + Offset(pupilR * 0.3, pupilR * 0.28), pupilR * 0.13, Paint()..color = Colors.white);
    }

    // Brows.
    final browPaint = Paint()
      ..color = NumoraWorld.ink
      ..strokeWidth = 2.2 * s
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    if (mood.brow == 'happy') {
      for (final side in [-1.0, 1.0]) {
        final path = Path()
          ..moveTo(cx + side * (eyeDx - 6.2 * s), eyeY - 11.2 * s)
          ..quadraticBezierTo(cx + side * eyeDx, eyeY - 14.6 * s, cx + side * (eyeDx + 6.2 * s), eyeY - 11.2 * s);
        canvas.drawPath(path, browPaint);
      }
    } else if (mood.brow == 'worried') {
      for (final side in [-1.0, 1.0]) {
        final path = Path()
          ..moveTo(cx + side * (eyeDx - 6.2 * s), eyeY - 13 * s)
          ..quadraticBezierTo(cx + side * eyeDx, eyeY - 9.8 * s, cx + side * (eyeDx + 6.2 * s), eyeY - 13 * s);
        canvas.drawPath(path, browPaint);
      }
    } else {
      // Default: small arched brows like the reference.
      for (final side in [-1.0, 1.0]) {
        final path = Path()
          ..moveTo(cx + side * (eyeDx - 5.4 * s), eyeY - 11.6 * s)
          ..quadraticBezierTo(cx + side * eyeDx, eyeY - 14 * s, cx + side * (eyeDx + 5.4 * s), eyeY - 11.6 * s);
        canvas.drawPath(path, browPaint);
      }
    }

    // Blush — soft pink radial discs.
    for (final side in [-1.0, 1.0]) {
      final blushCenter = Offset(cx + side * 15.6 * s, eyeY + 10.5 * s);
      final blushPaint = Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xE6FF8FA3), Color(0x00FF8FA3)],
          stops: [0.0, 1.0],
        ).createShader(Rect.fromCircle(center: blushCenter, radius: 5.2 * s));
      canvas.drawCircle(blushCenter, 5.2 * s, blushPaint);
    }

    // Mouth.
    final mouthCenter = Offset(cx, eyeY + 12.4 * s);
    final mouthPaint = Paint()
      ..color = NumoraWorld.ink
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6 * s
      ..strokeCap = StrokeCap.round;
    switch (mood.mouth) {
      case 'smile':
        final path = Path()
          ..moveTo(mouthCenter.dx - 9.5 * s, mouthCenter.dy - 1 * s)
          ..quadraticBezierTo(mouthCenter.dx, mouthCenter.dy + 8.6 * s, mouthCenter.dx + 9.5 * s, mouthCenter.dy - 1 * s);
        canvas.drawPath(path, mouthPaint);
      case 'open':
        final openOval = Rect.fromCenter(center: mouthCenter + Offset(0, 1.8 * s), width: 15 * s, height: 12 * s);
        canvas.drawOval(openOval, Paint()..color = NumoraWorld.ink);
        canvas.drawOval(Rect.fromCenter(center: mouthCenter + Offset(0, 4.4 * s), width: 9 * s, height: 5.4 * s), Paint()..color = const Color(0xFFFF8FA3));
        canvas.drawRect(Rect.fromLTWH(mouthCenter.dx - 7 * s, mouthCenter.dy - 3.6 * s, 14 * s, 2.3 * s), Paint()..color = Colors.white);
      case 'o':
        canvas.drawCircle(mouthCenter + Offset(0, 2 * s), 4.8 * s, Paint()..color = NumoraWorld.ink);
        canvas.drawCircle(mouthCenter + Offset(0, 3.4 * s), 2.1 * s, Paint()..color = const Color(0xFFFF8FA3));
      case 'flat':
        canvas.drawLine(mouthCenter + Offset(-5.6 * s, 2.2 * s), mouthCenter + Offset(5.6 * s, 2.2 * s), mouthPaint);
      case 'smallO':
        canvas.drawCircle(mouthCenter + Offset(0, 2.6 * s), 2.6 * s, Paint()..color = NumoraWorld.ink);
      case 'frown':
        final path = Path()
          ..moveTo(mouthCenter.dx - 7.2 * s, mouthCenter.dy + 3.4 * s)
          ..quadraticBezierTo(mouthCenter.dx, mouthCenter.dy - 4.2 * s, mouthCenter.dx + 7.2 * s, mouthCenter.dy + 3.4 * s);
        canvas.drawPath(path, mouthPaint);
    }

    // === BLACK GRADUATION CAP + PURPLE TASSEL ================================
    // The cap sits tilted on the RIGHT stem of the N, like the reference.
    canvas.save();
    canvas.translate(66 * s, 9.5 * s);
    canvas.rotate(-0.12);

    // Crown (the skull cap part).
    final crown = Path()
      ..moveTo(-13 * s, 14 * s)
      ..quadraticBezierTo(-16 * s, 2 * s, -7 * s, 0.5 * s)
      ..lineTo(13 * s, 0.5 * s)
      ..quadraticBezierTo(20 * s, 2 * s, 17 * s, 14 * s)
      ..close();
    canvas.drawPath(
      crown,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_capMid, _capDark]).createShader(Rect.fromLTWH(-17 * s, 0, 38 * s, 15 * s)),
    );
    // Crown outline + soft top-left highlight.
    canvas.drawPath(crown, Paint()
      ..color = _capOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * s
      ..strokeJoin = StrokeJoin.round);
    canvas.drawLine(Offset(-11.5 * s, 4.5 * s), Offset(10.5 * s, 4.5 * s), Paint()
      ..color = _capLight.withValues(alpha: 0.8)
      ..strokeWidth = 1.4 * s
      ..strokeCap = StrokeCap.round);

    // The mortarboard — near-black diamond with a bright specular strip.
    final board = Path()
      ..moveTo(-34 * s, 2.5 * s)
      ..lineTo(0, -7.5 * s)
      ..lineTo(34 * s, 2.5 * s)
      ..lineTo(0, 12 * s)
      ..close();
    canvas.drawPath(
      board,
      Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_capLight, _capDark, _capOutline]).createShader(Rect.fromLTWH(-35 * s, -8 * s, 70 * s, 21 * s)),
    );
    canvas.drawPath(board, Paint()
      ..color = _capOutline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8 * s
      ..strokeJoin = StrokeJoin.round);
    // Specular wedge across the board (top face catching the light).
    final sheen = Path()
      ..moveTo(-21 * s, 1.4 * s)
      ..lineTo(0, -4.6 * s)
      ..lineTo(21 * s, 1.4 * s)
      ..lineTo(0, 7.2 * s)
      ..close();
    canvas.drawPath(sheen, Paint()..color = Colors.white.withValues(alpha: 0.22));
    final sheenLine = Path()
      ..moveTo(-13 * s, 0.6 * s)
      ..lineTo(0, -2.9 * s)
      ..lineTo(13 * s, 0.6 * s);
    canvas.drawPath(sheenLine, Paint()
      ..color = Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s
      ..strokeJoin = StrokeJoin.round);

    // Purple tassel cord from the right board tip, hanging down.
    final tasselAnchor = Offset(31.5 * s, 3.4 * s);
    canvas.drawLine(tasselAnchor, tasselAnchor + Offset(0, 13 * s), Paint()
      ..color = _tasselDark
      ..strokeWidth = 2.2 * s
      ..strokeCap = StrokeCap.round);
    canvas.drawLine(tasselAnchor, tasselAnchor + Offset(0, 13 * s), Paint()
      ..color = _tassel
      ..strokeWidth = 1.2 * s
      ..strokeCap = StrokeCap.round);
    // Knot.
    canvas.drawCircle(tasselAnchor + Offset(0, 14.5 * s), 2.3 * s, Paint()..color = _tassel);
    canvas.drawCircle(tasselAnchor + Offset(0, 14.5 * s), 2.3 * s, Paint()
      ..color = _tasselDark
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2 * s);
    // Fringe — several thin purple strands below the knot.
    for (var i = -2; i <= 2; i++) {
      canvas.drawLine(
        tasselAnchor + Offset(i * 1.25 * s, 16.6 * s),
        tasselAnchor + Offset(i * 1.7 * s, 24.5 * s),
        Paint()
          ..color = i.isEven ? _tasselLight : _tassel
          ..strokeWidth = 1 * s
          ..strokeCap = StrokeCap.round,
      );
    }

    canvas.restore();
  }

  void _mitt(Canvas canvas, Offset end, Offset ctrl, {double s = 1.0, bool onTop = false}) {
    // Blue three-finger mitt.
    canvas.drawCircle(end, 4.6 * s, Paint()
      ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_limbLight, _limb]).createShader(Rect.fromCircle(center: end, radius: 5 * s)));
    canvas.drawCircle(end, 4.6 * s, Paint()
      ..color = _outline
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6 * s);
    // Spread the three finger bumps perpendicular to the arm direction.
    final dir = end - ctrl;
    final len = dir.distance == 0 ? 1.0 : dir.distance;
    final out = Offset(dir.dx / len, dir.dy / len);
    for (var i = -1; i <= 1; i++) {
      final base = end + out * 2.2 * s;
      final perp = Offset(-out.dy, out.dx);
      canvas.drawCircle(base + perp * (i * 2.3 * s), 1.75 * s, Paint()
        ..shader = const LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [_limbLight, _limb]).createShader(Rect.fromCircle(center: base, radius: 2 * s)));
      canvas.drawCircle(base + perp * (i * 2.3 * s), 1.75 * s, Paint()
        ..color = _outline
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1 * s);
    }
  }

  @override
  bool shouldRepaint(covariant _MascotPainter oldDelegate) =>
      oldDelegate.mood != mood || oldDelegate.eyeOpen != eyeOpen || oldDelegate.armRaiseWave != armRaiseWave || oldDelegate.pencilWiggle != pencilWiggle;
}
