import 'package:flutter/material.dart';
import 'mascot.dart';
import '../theme/numora_theme.dart';

/// Correct/wrong feedback banner with the mascot reacting.
/// Wrong answers get a gentle horizontal shake — never red, never scary.
class FeedbackBanner extends StatefulWidget {
  const FeedbackBanner({
    super.key,
    required this.correct,
    required this.text,
    this.compact = false,
  });

  final bool correct;
  final String text;
  final bool compact;

  @override
  State<FeedbackBanner> createState() => _FeedbackBannerState();
}

class _FeedbackBannerState extends State<FeedbackBanner> with SingleTickerProviderStateMixin {
  late final AnimationController _shake;

  @override
  void initState() {
    super.initState();
    _shake = AnimationController(vsync: this, duration: const Duration(milliseconds: 360));
    if (!widget.correct) _shake.forward();
  }

  @override
  void didUpdateWidget(covariant FeedbackBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.correct && oldWidget.correct) {
      _shake.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _shake.dispose();
    super.dispose();
  }

  double _shakeOffset() {
    final t = _shake.value;
    if (t >= 1) return 0;
    final pulse = 1 - t;
    return ((t * 3).floor() % 2 == 0 ? 1 : -1) * 9 * pulse * (1 - t * 0.5);
  }

  @override
  Widget build(BuildContext context) {
    final bg = widget.correct ? NumoraUI.cheerBg : NumoraUI.yellowSoft;
    final border = widget.correct ? NumoraUI.cheerBorder : NumoraUI.tipBorder;
    final textColor = widget.correct ? NumoraUI.cheerText : NumoraUI.yellowDark;
    final banner = Container(
      padding: EdgeInsets.symmetric(horizontal: widget.compact ? 10 : 14, vertical: widget.compact ? 8 : 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Mascot(
            size: widget.compact ? 44 : 56,
            mood: widget.correct ? MascotMood.cheer : MascotMood.wrong,
            animate: widget.correct,
          ),
          SizedBox(width: widget.compact ? 8 : 12),
          Flexible(
            child: Text(
              widget.text,
              textAlign: TextAlign.center,
              style: TextStyle(color: textColor, fontWeight: FontWeight.w800, fontSize: widget.compact ? 13 : 15, height: 1.35),
            ),
          ),
        ],
      ),
    );
    if (widget.correct) return banner;
    return AnimatedBuilder(
      animation: _shake,
      builder: (context, child) => Transform.translate(offset: Offset(_shakeOffset(), 0), child: child),
      child: banner,
    );
  }
}
