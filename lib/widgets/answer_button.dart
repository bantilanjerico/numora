import 'package:flutter/material.dart';
import '../theme/numora_theme.dart';

enum AnswerState { idle, selected, right, wrong }

/// Candy-style glossy multiple-choice answer tile — the heart of every
/// NUMORA question screen. 3D beveled face, top highlight, press pop.
class GlossyAnswerButton extends StatefulWidget {
  const GlossyAnswerButton({
    super.key,
    required this.label,
    required this.state,
    required this.onTap,
    this.fontSize = 24,
    this.expandLabel = false,
    this.minHeight = 64,
  });

  final String label;
  final AnswerState state;
  final VoidCallback? onTap;
  final double fontSize;

  /// When true the label fills the whole tile (used on big 1-choice rows).
  final bool expandLabel;
  final double minHeight;

  @override
  State<GlossyAnswerButton> createState() => _GlossyAnswerButtonState();
}

class _GlossyAnswerButtonState extends State<GlossyAnswerButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final Color face1;
    final Color face2;
    final Color rim;
    final Color textColor = Colors.white;
    switch (state) {
      case AnswerState.right:
        face1 = const Color(0xFF8BE08B);
        face2 = const Color(0xFF3E9142);
        rim = const Color(0xFF2F6B33);
      case AnswerState.wrong:
        face1 = const Color(0xFFFF9B8A);
        face2 = const Color(0xFFE74C3C);
        rim = const Color(0xFFB03A2E);
      case AnswerState.selected:
        face1 = const Color(0xFF8FD3F4);
        face2 = const Color(0xFF2E7CC0);
        rim = const Color(0xFF1B5A8C);
      case AnswerState.idle:
        face1 = const Color(0xFFFFFFFF);
        face2 = const Color(0xFFE4EDF5);
        rim = NumoraUI.cardBorder;
    }

    final isIdle = state == AnswerState.idle;
    final textCol = isIdle ? NumoraUI.text : textColor;
    final shadowColor = isIdle ? const Color(0x33123456) : face2.withValues(alpha: 0.55);

    return Semantics(
      button: true,
      selected: state == AnswerState.selected || state == AnswerState.right,
      child: GestureDetector(
        onTapDown: widget.onTap == null ? null : (_) => setState(() => _pressed = true),
        onTapCancel: widget.onTap == null ? null : () => setState(() => _pressed = false),
        onTapUp: widget.onTap == null ? null : (_) => setState(() => _pressed = false),
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _pressed ? 0.94 : 1.0,
          duration: const Duration(milliseconds: 80),
          child: Container(
            constraints: BoxConstraints(minHeight: widget.minHeight),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [face1, face2],
              ),
              border: Border.all(color: rim, width: 2),
              boxShadow: [
                BoxShadow(color: shadowColor, blurRadius: 10, offset: const Offset(0, 5)),
                BoxShadow(color: rim.withValues(alpha: 0.6), blurRadius: 0, spreadRadius: 0, offset: const Offset(0, 2)),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                // Glossy top strip.
                Positioned(
                  left: 12,
                  right: 12,
                  top: 3,
                  height: widget.minHeight * 0.32,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.white.withValues(alpha: isIdle ? 0.85 : 0.55), Colors.white.withValues(alpha: 0.02)],
                      ),
                    ),
                  ),
                ),
                // Bottom inner shadow.
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 3,
                  height: 5,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(30),
                      color: Colors.black.withValues(alpha: 0.15),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  child: Text(
                    widget.label,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: textCol,
                      fontSize: widget.fontSize,
                      fontWeight: FontWeight.w800,
                      height: 1.1,
                      shadows: isIdle
                          ? null
                          : const [Shadow(color: Color(0x66000000), offset: Offset(0, 2), blurRadius: 2)],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
