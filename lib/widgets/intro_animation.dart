import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'mascot.dart';
import 'modals.dart';

/// Short, low-cost opening celebration. One controller drives every floating
/// number, star and symbol, so it stays smooth on low-end Android devices.
class IntroAnimation extends StatefulWidget {
  const IntroAnimation({super.key, required this.onDone});

  final VoidCallback onDone;

  static const duration = Duration(milliseconds: 2600);

  @override
  State<IntroAnimation> createState() => _IntroAnimationState();
}

class _IntroAnimationState extends State<IntroAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  Timer? _timer;
  bool _done = false;

  static const _bits = <({String label, double x, double y, double delay, double size, Color color})>[
    (label: '1', x: 0.10, y: 0.16, delay: 0.00, size: 30, color: Color(0xFFFFD166)),
    (label: '2', x: 0.80, y: 0.13, delay: 0.08, size: 26, color: Color(0xFF8BE08B)),
    (label: '+', x: 0.19, y: 0.42, delay: 0.16, size: 32, color: Color(0xFFFF8FA2)),
    (label: '3', x: 0.88, y: 0.38, delay: 0.24, size: 34, color: Color(0xFF8FD3F4)),
    (label: '4', x: 0.12, y: 0.68, delay: 0.32, size: 28, color: Color(0xFFC79BE0)),
    (label: '=', x: 0.83, y: 0.66, delay: 0.40, size: 30, color: Color(0xFFFFD166)),
    (label: '5', x: 0.28, y: 0.86, delay: 0.48, size: 24, color: Color(0xFF8BE08B)),
    (label: '⭐', x: 0.72, y: 0.88, delay: 0.56, size: 26, color: Color(0xFFFFFFFF)),
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: IntroAnimation.duration)
      ..forward();
    _timer = Timer(IntroAnimation.duration, _finish);
  }

  void _finish() {
    if (_done) return;
    _done = true;
    widget.onDone();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final small = size.width < 360;
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final t = _controller.value;
        final mascotT = Curves.elasticOut.transform(t.clamp(0.0, 1.0));
        final logoOpacity = Curves.easeIn.transform(((t - 0.35) / 0.65).clamp(0.0, 1.0));

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF38B6F0), Color(0xFF1C7ED6), Color(0xFF6741A8)],
            ),
          ),
          child: Stack(
            children: [
              for (final bit in _bits)
                Positioned(
                  left: size.width * bit.x,
                  top: size.height * bit.y,
                  child: _floatingBit(bit.label, bit.delay, bit.size, bit.color, t),
                ),
              Center(
                child: Transform.scale(
                  scale: (0.2 + 0.8 * mascotT).clamp(0.0, 1.15),
                  child: Transform.translate(
                    offset: Offset(0, 60 * (1 - mascotT)),
                    child: Mascot(size: small ? 150 : 190, mood: MascotMood.cheer),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                right: 0,
                bottom: size.height * 0.10,
                child: Opacity(
                  opacity: logoOpacity,
                  child: const NumoraLogo(fontSize: 40),
                ),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: SafeArea(
                  child: TextButton(
                    onPressed: _finish,
                    child: const Text(
                      'SKIP',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, letterSpacing: 1),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _floatingBit(String label, double delay, double size, Color color, double t) {
    final local = ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
    final appear = Curves.easeOutBack.transform(local);
    final float = math.sin(t * math.pi * 3 + delay * 12) * 8;
    final spin = math.sin(t * math.pi * 2 + delay * 8) * 0.22;
    return Opacity(
      opacity: local <= 0 ? 0 : (local > 0.8 ? ((1 - local) / 0.2).clamp(0.0, 1.0) : 1.0),
      child: Transform.translate(
        offset: Offset(0, float - 26 * (1 - appear)),
        child: Transform.rotate(
          angle: spin,
          child: Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: size + 6 * appear,
              fontWeight: FontWeight.w900,
              shadows: const [Shadow(color: Color(0x440B4F6F), offset: Offset(0, 2), blurRadius: 4)],
            ),
          ),
        ),
      ),
    );
  }
}
