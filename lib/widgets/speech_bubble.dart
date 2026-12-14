import 'package:flutter/material.dart';
import '../theme/numora_theme.dart';

/// White rounded speech bubble with a little tail. Used everywhere the
/// mascot or a header "speaks". Pops in with a gentle elastic entrance.
class SpeechBubble extends StatefulWidget {
  const SpeechBubble({
    super.key,
    required this.child,
    this.maxWidth = 320,
    this.padding = const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
    this.background = Colors.white,
    this.border,
    this.tailAlignment = 0.5,
    this.tailDown = true,
  });

  final Widget child;
  final double maxWidth;
  final EdgeInsetsGeometry padding;
  final Color background;
  final Color? border;
  final double tailAlignment; // 0..1 along the bubble width
  final bool tailDown;

  @override
  State<SpeechBubble> createState() => _SpeechBubbleState();
}

class _SpeechBubbleState extends State<SpeechBubble> with SingleTickerProviderStateMixin {
  late final AnimationController _pop;

  @override
  void initState() {
    super.initState();
    _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 480))..forward();
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _pop,
      builder: (context, child) {
        final progress = Curves.easeOutBack.transform(_pop.value).clamp(0.0, 1.0);
        return Opacity(
          opacity: progress.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: 0.6 + 0.4 * progress,
            alignment: widget.tailDown ? Alignment.bottomCenter : Alignment.topCenter,
            child: CustomPaint(
              painter: _BubblePainter(
                background: widget.background,
                border: widget.border ?? NumoraUI.cardBorder,
                tailAlignment: widget.tailAlignment,
                tailDown: widget.tailDown,
              ),
              child: Container(
                constraints: BoxConstraints(maxWidth: widget.maxWidth),
                padding: widget.padding,
                child: DefaultTextStyle(
                  style: const TextStyle(color: NumoraUI.text, fontSize: NumoraType.label, height: 1.35, fontWeight: FontWeight.w600),
                  child: widget.child,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BubblePainter extends CustomPainter {
  _BubblePainter({
    required this.background,
    required this.border,
    required this.tailAlignment,
    required this.tailDown,
  });

  final Color background;
  final Color border;
  final double tailAlignment;
  final bool tailDown;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = 20.0;
    const tailW = 18.0;
    const tailH = 14.0;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, 0, size.width, size.height),
      const Radius.circular(radius),
    );
    final shadow = Paint()
      ..color = const Color(0x2912406F)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(rrect.shift(const Offset(0, 3)), shadow);
    canvas.drawRRect(rrect, Paint()..color = background);

    // Tail.
    final tailX = (size.width * tailAlignment).clamp(tailW, size.width - tailW);
    final path = Path();
    if (tailDown) {
      path
        ..moveTo(tailX - tailW / 2, size.height - 1)
        ..lineTo(tailX, size.height + tailH)
        ..lineTo(tailX + tailW / 2, size.height - 1)
        ..close();
    } else {
      path
        ..moveTo(tailX - tailW / 2, 1)
        ..lineTo(tailX, -tailH)
        ..lineTo(tailX + tailW / 2, 1)
        ..close();
    }
    canvas.drawPath(path, Paint()..color = background);

    // Border strokes (skip the tail join so it reads as one shape).
    final stroke = Paint()
      ..color = border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRRect(rrect, stroke);
    canvas.drawPath(path, stroke);
    // Cover the border line where tail meets bubble.
    final cover = Paint()..color = background;
    canvas.drawRect(
      Rect.fromLTWH(tailX - tailW / 2 + 1, tailDown ? size.height - 2.4 : 0, tailW - 2, 3.4),
      cover,
    );
  }

  @override
  bool shouldRepaint(covariant _BubblePainter oldDelegate) =>
      oldDelegate.background != background || oldDelegate.border != border || oldDelegate.tailDown != tailDown;
}
