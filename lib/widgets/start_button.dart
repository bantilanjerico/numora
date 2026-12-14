import 'package:flutter/material.dart';
import '../theme/numora_theme.dart';

/// The original NUMORA START button — a chunky yellow shell with a
/// glossy face, white inner border and a white play circle, exactly like
/// the React Native `StartButton`.
class StartButton extends StatefulWidget {
  const StartButton({super.key, required this.onPressed, this.label = 'START', this.scale = 1.0});
  final VoidCallback? onPressed;
  final String label;
  final double scale;

  @override
  State<StartButton> createState() => _StartButtonState();
}

class _StartButtonState extends State<StartButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final s = widget.scale;
    const shell = Color(0xFFE8A800);
    const face = Color(0xFFFFD93D);
    final fontSize = 30 * s;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTap: enabled ? widget.onPressed : null,
        child: AnimatedScale(
          scale: _pressed ? 0.95 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Shell (darker base with ambient shadow) — the face sits on it.
              Container(
                decoration: BoxDecoration(
                  color: shell,
                  borderRadius: BorderRadius.circular(40 * s),
                  boxShadow: [
                    BoxShadow(color: const Color(0xE66E3F00), blurRadius: 0, spreadRadius: 0, offset: Offset(0, 6 * s)),
                    BoxShadow(color: const Color(0x520F3C63), blurRadius: 16, offset: Offset(0, 10 * s)),
                  ],
                ),
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOut,
                  transform: _pressed ? Matrix4.translationValues(0, 5 * s, 0) : Matrix4.identity(),
                  transformAlignment: Alignment.center,
                  margin: EdgeInsets.only(bottom: 5 * s),
                  padding: EdgeInsets.symmetric(vertical: 14 * s, horizontal: 30 * s),
                  decoration: BoxDecoration(
                    color: face,
                    borderRadius: BorderRadius.circular(34 * s),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 3),
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: const [Color(0xFFFFE666), face, Color(0xFFE8B800)],
                      stops: const [0.0, 0.45, 1.0],
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34 * s,
                        height: 34 * s,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white,
                          boxShadow: [BoxShadow(color: Color(0x33000000), blurRadius: 2, offset: Offset(0, 1))],
                        ),
                        alignment: Alignment.center,
                        child: Icon(Icons.play_arrow_rounded, color: shell, size: 22 * s),
                      ),
                      SizedBox(width: 12 * s),
                      Text(
                        widget.label,
                        style: TextStyle(
                          color: const Color(0xFF1E3A5F),
                          fontWeight: FontWeight.w900,
                          fontSize: fontSize,
                          letterSpacing: 2,
                          height: 1,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
