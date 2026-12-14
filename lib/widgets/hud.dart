import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/numora_theme.dart';
import 'game_button.dart';

/// Hearts drawn as glossy 3D candy hearts with a soft glow on full ones.
class HeartBar extends StatelessWidget {
  const HeartBar({super.key, required this.lives, this.maxLives = 5, this.size = 26});
  final int lives;
  final int maxLives;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$lives of $maxLives hearts left',
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < maxLives; i++)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: _GlossyHeart(size: size, filled: i < lives),
              ),
          ],
        ),
      ),
    );
  }
}

class _GlossyHeart extends StatelessWidget {
  const _GlossyHeart({required this.size, required this.filled});
  final double size;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(painter: _HeartPainter(filled: filled)),
    );
  }
}

class _HeartPainter extends CustomPainter {
  const _HeartPainter({required this.filled});
  final bool filled;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100;
    final path = Path()
      ..moveTo(50 * s, 88 * s)
      ..cubicTo(8 * s, 58 * s, 2 * s, 26 * s, 22 * s, 10 * s)
      ..cubicTo(36 * s, 0 * s, 50 * s, 14 * s, 50 * s, 28 * s)
      ..cubicTo(50 * s, 14 * s, 64 * s, 0 * s, 78 * s, 10 * s)
      ..cubicTo(98 * s, 26 * s, 92 * s, 58 * s, 50 * s, 88 * s)
      ..close();

    if (filled) {
      final fill = Paint()
        ..shader = LinearGradient(
          begin: const Alignment(-0.4, -0.5),
          end: const Alignment(0.5, 0.7),
          colors: [const Color(0xFFFF8FA3), const Color(0xFFE74C3C), const Color(0xFFB03A2E)],
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, size.width, size.height));
      canvas.drawPath(path, fill);
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * s
          ..color = const Color(0xFF8E2A20),
      );
      // Specular highlight.
      final highlight = Paint()..color = Colors.white.withValues(alpha: 0.7);
      canvas.drawOval(Rect.fromCenter(center: Offset(33 * s, 26 * s), width: 22 * s, height: 12 * s), highlight);
    } else {
      canvas.drawPath(path, Paint()..color = const Color(0xFFD6DEE5));
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 5 * s
          ..color = const Color(0xFFAAB8C4),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HeartPainter oldDelegate) => oldDelegate.filled != filled;
}

/// Animated glossy progress bar — fill glides smoothly with a glass stripe.
class NumoraProgressBar extends StatefulWidget {
  const NumoraProgressBar({
    super.key,
    required this.value,
    this.height = 14,
    this.background = const Color(0xFFE4F0F8),
    this.fill = const Color(0xFF4CAF50),
  });

  final double value; // 0..1
  final double height;
  final Color background;
  final Color fill;

  @override
  State<NumoraProgressBar> createState() => _NumoraProgressBarState();
}

class _NumoraProgressBarState extends State<NumoraProgressBar> {
  double _from = 0.0;

  @override
  Widget build(BuildContext context) {
    final clamped = widget.value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.height / 2),
      child: Container(
        height: widget.height,
        color: widget.background,
        child: Stack(
          children: [
            Positioned.fill(
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: _from, end: clamped),
                duration: const Duration(milliseconds: 520),
                curve: Curves.easeOutCubic,
                onEnd: () => _from = clamped,
                builder: (context, animated, child) {
                  return FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: animated.clamp(0.0, 1.0),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Color.lerp(widget.fill, Colors.white, 0.55)!,
                            widget.fill,
                            Color.lerp(widget.fill, const Color(0xFF030B16), 0.28)!,
                          ],
                          stops: const [0.0, 0.45, 1.0],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            // Glass stripe along the top of the track.
            Positioned(
              left: 0,
              right: 0,
              top: 1.5,
              height: widget.height * 0.36,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.32),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Tip/note card (yellow) used across screens — glossy pill styling.
class NoteCard extends StatelessWidget {
  const NoteCard({super.key, required this.child, this.icon = '💡'});
  final Widget child;
  final String icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFFFFBE0), NumoraUI.tipBg],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: NumoraUI.tipBorder, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x33B7950B), blurRadius: 10, offset: Offset(0, 4))],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: DefaultTextStyle(
              style: const TextStyle(color: NumoraUI.text, fontSize: NumoraType.label, height: 1.4, fontWeight: FontWeight.w600),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// Green cheer card — glossy and warm.
class CheerCard extends StatelessWidget {
  const CheerCard({super.key, required this.child, this.icon = '🎉'});
  final Widget child;
  final String icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [const Color(0xFFF1FBF1), NumoraUI.cheerBg],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: NumoraUI.cheerBorder, width: 2),
        boxShadow: const [BoxShadow(color: Color(0x334CAF50), blurRadius: 12, offset: Offset(0, 4))],
      ),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(width: 10),
          Expanded(
            child: DefaultTextStyle(
              style: const TextStyle(color: NumoraUI.cheerText, fontSize: NumoraType.label, height: 1.4, fontWeight: FontWeight.w700),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// White glossy card container — gradient face, outer shadow, top highlight.
class NumoraCard extends StatelessWidget {
  const NumoraCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(NumoraGame.pad),
    this.radius = NumoraGame.cardRadius,
    this.borderColor,
    this.color = Colors.white,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color? borderColor;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(color, Colors.white, 0.6)!,
            color,
          ],
        ),
        border: Border.all(color: borderColor ?? NumoraUI.cardBorder, width: 2),
        boxShadow: const [
          BoxShadow(color: Color(0x290F3C63), blurRadius: 18, offset: Offset(0, 9)),
          BoxShadow(color: Color(0x14123456), blurRadius: 3, offset: Offset(0, 2)),
        ],
      ),
      child: Stack(
        children: [
          // Glass highlight across the top third.
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: radius + 10,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(radius - 2)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.85), Colors.white.withValues(alpha: 0.0)],
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

/// A single 3D-looking candy stat tile (used on Progress / Teacher screens).
class NumoraStatTile extends StatelessWidget {
  const NumoraStatTile({super.key, required this.icon, required this.value, required this.label, this.tint = const Color(0xFF5AA9E6)});
  final String icon;
  final String value;
  final String label;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 108,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 14),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(tint, Colors.white, 0.5)!, tint],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: 2),
        boxShadow: const [BoxShadow(color: Color(0x33123456), blurRadius: 10, offset: Offset(0, 5))],
      ),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 30)),
          const SizedBox(height: 4),
          Text(value, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800, shadows: [Shadow(color: Colors.black38, offset: Offset(0, 1), blurRadius: 2)])),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 0.6)),
        ],
      ),
    );
  }
}
