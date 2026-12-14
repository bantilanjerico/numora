import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/numora_theme.dart';

/// Chunky, kid-friendly 3D candy button: a glossy gradient face with a
/// specular top highlight sitting on a darker shell. Pressing the button
/// closes the gap to the shell, sells it as a physical object, and springs
/// back with a slight overshoot.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.color = const Color(0xFF4CAF50),
    this.darkColor,
    this.textColor = Colors.white,
    this.icon,
    this.minHeight = NumoraGame.touch,
    this.fontSize = 21,
    this.enabled = true,
    this.expand = true,
    this.shine = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final Color color;
  final Color? darkColor;
  final Color textColor;
  final Widget? icon;
  final double minHeight;
  final double fontSize;
  final bool enabled;
  final bool expand;

  /// Slow diagonal gleam sweeping across the button face (use sparingly).
  final bool shine;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> with TickerProviderStateMixin {
  bool _pressed = false;
  late final AnimationController _shine;
  late final AnimationController _spring;

  @override
  void initState() {
    super.initState();
    _shine = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
    _spring = AnimationController(vsync: this, duration: const Duration(milliseconds: 260));
  }

  @override
  void dispose() {
    _shine.dispose();
    _spring.dispose();
    super.dispose();
  }

  void _onPressDown() {
    if (!widget.enabled || widget.onPressed == null) return;
    setState(() => _pressed = true);
  }

  void _onPressUp() {
    if (!widget.enabled || widget.onPressed == null) return;
    setState(() => _pressed = false);
    _spring.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.enabled && widget.onPressed != null;
    final base = enabled ? widget.color : const Color(0xFFB9C6CF);
    final dark = enabled
        ? (widget.darkColor ?? Color.lerp(base, const Color(0xFF030B16), 0.38)!)
        : const Color(0xFF8FA4B1);
    const faceDepth = 9.0;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.label,
      child: GestureDetector(
        onTapDown: enabled ? (_) => _onPressDown() : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTapUp: enabled ? (_) => _onPressUp() : null,
        onTap: enabled ? widget.onPressed : null,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 1.0, end: _pressed ? 0.94 : 1.0),
          duration: const Duration(milliseconds: 90),
          curve: Curves.easeOut,
          builder: (context, scale, _) {
            return TweenAnimationBuilder<double>(
              tween: Tween(begin: 0.0, end: _pressed ? faceDepth : 0.0),
              duration: const Duration(milliseconds: 90),
              curve: Curves.easeOut,
              builder: (context, sink, _) {
                return Transform.scale(
                  scale: scale,
                    child: SizedBox(
                      height: widget.minHeight + faceDepth,
                      width: widget.expand ? double.infinity : null,
                      child: Stack(
                      clipBehavior: Clip.none,
                      alignment: Alignment.topCenter,
                      children: [
                        // Outer ambient shadow — wide, soft, straight down.
                        Positioned(
                          left: 4,
                          right: 4,
                          top: faceDepth + 8,
                          bottom: -2,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(NumoraGame.buttonRadius + 4),
                              boxShadow: [
                                BoxShadow(color: Colors.black.withValues(alpha: _pressed ? 0.14 : 0.28), blurRadius: _pressed ? 4 : 14, offset: Offset(0, _pressed ? 1 : 7)),
                              ],
                            ),
                          ),
                        ),
                        // Shell — the darker molded base the face sits on.
                        Positioned(
                          left: 0,
                          right: 0,
                          top: faceDepth,
                          bottom: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(NumoraGame.buttonRadius),
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Color.lerp(dark, Colors.black, 0.35)!,
                                  dark,
                                ],
                              ),
                              border: Border.all(color: Colors.black.withValues(alpha: 0.35), width: 1.5),
                            ),
                          ),
                        ),
                        // Face — the glossy candy top.
                        Positioned(
                          left: 0,
                          right: 0,
                          top: sink,
                          height: widget.minHeight,
                          child: AnimatedBuilder(
                            animation: _shine,
                            builder: (context, child) {
                              final t = widget.shine && enabled ? _shine.value : 0.0;
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(NumoraGame.buttonRadius),
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color.lerp(base, Colors.white, 0.45)!,
                                      Color.lerp(base, Colors.white, 0.12)!,
                                      base,
                                      Color.lerp(base, const Color(0xFF030B16), 0.22)!,
                                    ],
                                    stops: const [0.0, 0.18, 0.62, 1.0],
                                  ),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.65), width: 2),
                                ),
                                child: Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    // Specular highlight band across the top.
                                    Positioned(
                                      left: 10,
                                      right: 10,
                                      top: 3,
                                      height: widget.minHeight * 0.32,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(NumoraGame.buttonRadius - 6),
                                          gradient: LinearGradient(
                                            begin: Alignment.topCenter,
                                            end: Alignment.bottomCenter,
                                            colors: [Colors.white.withValues(alpha: 0.75), Colors.white.withValues(alpha: 0.02)],
                                          ),
                                        ),
                                      ),
                                    ),
                                    // Shine sweep.
                                    if (widget.shine && enabled)
                                      Positioned.fill(
                                        child: ClipRRect(
                                          borderRadius: BorderRadius.circular(NumoraGame.buttonRadius),
                                          child: Transform.rotate(
                                            angle: -0.35,
                                            child: FractionalTranslation(
                                              translation: Offset(-1.6 + 3.4 * t, 0),
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [
                                                      Colors.white.withValues(alpha: 0.0),
                                                      Colors.white.withValues(alpha: 0.35),
                                                      Colors.white.withValues(alpha: 0.0),
                                                    ],
                                                    stops: const [0.35, 0.5, 0.65],
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    // Bottom inner shadow.
                                    Positioned(
                                      left: 8,
                                      right: 8,
                                      bottom: 2,
                                      height: 6,
                                      child: DecoratedBox(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(30),
                                          color: Colors.black.withValues(alpha: 0.18),
                                        ),
                                      ),
                                    ),
                                    // Content.
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        if (widget.icon != null) ...[widget.icon!, const SizedBox(width: 10)],
                                        Flexible(
                                          child: Text(
                                            widget.label,
                                            textAlign: TextAlign.center,
                                            style: TextStyle(
                                              color: enabled ? widget.textColor : const Color(0xFF5C7A8C),
                                              fontSize: widget.fontSize,
                                              fontWeight: FontWeight.w800,
                                              height: 1.1,
                                              shadows: [
                                                Shadow(color: Colors.black.withValues(alpha: 0.35), offset: const Offset(0, 2), blurRadius: 2),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

/// Round back button used in screen headers.
class BackButtonWidget extends StatelessWidget {
  const BackButtonWidget({super.key, required this.onPressed, this.size = 48, this.icon = Icons.arrow_back_rounded});
  final VoidCallback onPressed;
  final double size;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Go back',
      child: Material(
        color: Colors.white.withValues(alpha: 0.92),
        shape: CircleBorder(side: BorderSide(color: NumoraUI.cardBorder, width: 2)),
        elevation: 2,
        shadowColor: const Color(0x3312406F),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(icon, color: NumoraUI.blueDark, size: size * 0.5),
          ),
        ),
      ),
    );
  }
}

/// Small glossy round "candy dot" — used for lives counters and tokens.
class NumoraToken extends StatelessWidget {
  const NumoraToken({super.key, required this.color, this.size = 34, this.child});
  final Color color;
  final double size;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          center: const Alignment(-0.3, -0.35),
          colors: [Color.lerp(color, Colors.white, 0.55)!, color, Color.lerp(color, const Color(0xFF030B16), 0.3)!],
          stops: const [0.0, 0.55, 1.0],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.6), width: size * 0.06),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: size * 0.12, offset: Offset(0, size * 0.05)),
        ],
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

/// Glossy number block — used for 3D-looking answer tokens and brick tiles.
class NumoraBlock extends StatelessWidget {
  const NumoraBlock({super.key, required this.color, this.size = 64, required this.child, this.borderRadius = 14});
  final Color color;
  final double size;
  final Widget child;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(color, Colors.white, 0.5)!, color, Color.lerp(color, const Color(0xFF030B16), 0.35)!],
          stops: const [0.0, 0.45, 1.0],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 2),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.3), blurRadius: 6, offset: const Offset(0, 4)),
          BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 0, spreadRadius: 1, offset: const Offset(0, 2)),
        ],
      ),
      alignment: Alignment.center,
      child: child,
    );
  }
}

/// A glossy pill tag with a soft inner highlight — used for chips/badges.
class NumoraChip extends StatelessWidget {
  const NumoraChip({super.key, required this.color, required this.label, this.icon});
  final Color color;
  final String label;
  final String? icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(30),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.4)!, color],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.55), width: 1.5),
        boxShadow: const [BoxShadow(color: Color(0x330F3C63), blurRadius: 6, offset: Offset(0, 3))],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Text(icon!, style: const TextStyle(fontSize: 15)), const SizedBox(width: 6)],
          Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13, shadows: [Shadow(color: Colors.black38, offset: Offset(0, 1), blurRadius: 2)])),
        ],
      ),
    );
  }
}

/// Two-layer panel: outer soft shadow + glossy top highlight + gradient face.
class NumoraPanel extends StatelessWidget {
  const NumoraPanel({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.borderRadius = 22});
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, const Color(0xFFF1F7FC)],
        ),
        border: Border.all(color: Colors.white, width: 2),
        boxShadow: [
          BoxShadow(color: const Color(0x290F3C63), blurRadius: 16, offset: const Offset(0, 8)),
          BoxShadow(color: const Color(0x140F3C63), blurRadius: 2, offset: const Offset(0, 2)),
        ],
      ),
      child: Stack(
        children: [
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: 24,
            child: DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.vertical(top: Radius.circular(borderRadius - 2)),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.white.withValues(alpha: 0.95), Colors.white.withValues(alpha: 0.0)],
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
