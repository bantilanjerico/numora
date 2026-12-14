import 'dart:math';
import 'package:flutter/material.dart';
import 'game_button.dart';
import '../theme/numora_theme.dart';

/// Generic confirmation dialog with Stay/Leave style buttons.
class ConfirmModal extends StatelessWidget {
  const ConfirmModal({
    super.key,
    required this.title,
    required this.message,
    required this.onCancel,
    required this.onConfirm,
    this.cancelLabel = 'Stay',
    this.confirmLabel = 'Leave',
    this.confirmColor = const Color(0xFFE74C3C),
  });

  final String title;
  final String message;
  final String cancelLabel;
  final String confirmLabel;
  final Color confirmColor;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  static Future<bool> show(
    BuildContext context, {
    required String title,
    required String message,
    String cancelLabel = 'Stay',
    String confirmLabel = 'Leave',
    Color confirmColor = const Color(0xFFE74C3C),
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierColor: NumoraGame.dim,
      builder: (context) => ConfirmModal(
        title: title,
        message: message,
        cancelLabel: cancelLabel,
        confirmLabel: confirmLabel,
        confirmColor: confirmColor,
        onCancel: () => Navigator.of(context).pop(false),
        onConfirm: () => Navigator.of(context).pop(true),
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(NumoraGame.cardRadius),
          border: Border.all(color: NumoraUI.cardBorderBlue, width: 2.5),
          boxShadow: numoraCardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.text, fontSize: NumoraType.heading, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.label, height: 1.4)),
            const SizedBox(height: 18),
            GameButton(label: confirmLabel, onPressed: onConfirm, color: confirmColor, minHeight: 50, fontSize: 17),
            const SizedBox(height: 10),
            GameButton(label: cancelLabel, onPressed: onCancel, color: const Color(0xFF5AA9E6), minHeight: 50, fontSize: 17),
          ],
        ),
      ),
    );
  }
}

/// Five hearts are gone — offer Retry or Leave.
class GameOverModal extends StatelessWidget {
  const GameOverModal({
    super.key,
    required this.onRetry,
    required this.onLeave,
    this.title = 'The hearts are gone!',
    this.message = 'Five hearts were used up. Try again to keep going!',
  });

  final VoidCallback onRetry;
  final VoidCallback onLeave;
  final String title;
  final String message;

  static Future<void> show(
    BuildContext context, {
    required VoidCallback onRetry,
    required VoidCallback onLeave,
    String title = 'The hearts are gone!',
    String message = 'Five hearts were used up. Try again to keep going!',
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierColor: NumoraGame.dim,
      builder: (context) => GameOverModal(onRetry: onRetry, onLeave: onLeave, title: title, message: message),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 26),
      child: Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(NumoraGame.cardRadius),
          border: Border.all(color: const Color(0xFFF5C0B8), width: 2.5),
          boxShadow: numoraCardShadow,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('💔', style: TextStyle(fontSize: 56)),
            const SizedBox(height: 8),
            Text(title, textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.text, fontSize: NumoraType.heading, fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(message, textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.label, height: 1.4)),
            const SizedBox(height: 18),
            GameButton(label: 'Try Again', onPressed: onRetry, color: const Color(0xFF4CAF50), minHeight: 54, fontSize: 19),
            const SizedBox(height: 10),
            GameButton(label: 'Leave the Game', onPressed: onLeave, color: const Color(0xFF5AA9E6), minHeight: 50, fontSize: 17),
          ],
        ),
      ),
    );
  }
}

/// Simple star-burst confetti. Honours the "star sparkle" preference by
/// simply not being inserted.
class ConfettiBurst extends StatefulWidget {
  const ConfettiBurst({super.key, this.count = 26});
  final int count;

  @override
  State<ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiParticle {
  _ConfettiParticle(Random random)
      : angle = random.nextDouble() * 2 * pi,
        distance = 60 + random.nextDouble() * 130,
        size = 6 + random.nextDouble() * 10,
        colorIndex = random.nextInt(5),
        spin = random.nextDouble() * 2 - 1;

  final double angle;
  final double distance;
  final double size;
  final int colorIndex;
  final double spin;
}

class _ConfettiBurstState extends State<ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final List<_ConfettiParticle> _particles;

  static const _colors = [
    Color(0xFFFFD700),
    Color(0xFF4CAF50),
    Color(0xFF5AA9E6),
    Color(0xFFFFA94D),
    Color(0xFFB77BD6),
  ];

  @override
  void initState() {
    super.initState();
    final random = Random(DateTime.now().microsecond);
    _particles = [for (var i = 0; i < widget.count; i++) _ConfettiParticle(random)];
    _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final t = Curves.easeOut.transform(_controller.value);
          return CustomPaint(
            painter: _ConfettiPainter(particles: _particles, progress: t, colors: _colors),
            size: Size.infinite,
          );
        },
      ),
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter({required this.particles, required this.progress, required this.colors});
  final List<_ConfettiParticle> particles;
  final double progress;
  final List<Color> colors;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0) return;
    final center = Offset(size.width / 2, size.height * 0.38);
    for (final particle in particles) {
      final dx = cos(particle.angle) * particle.distance * progress;
      final dy = sin(particle.angle) * particle.distance * progress + 90 * progress * progress;
      final opacity = (1 - progress).clamp(0.0, 1.0);
      final paint = Paint()..color = colors[particle.colorIndex].withValues(alpha: opacity);
      canvas.save();
      canvas.translate(center.dx + dx, center.dy + dy);
      canvas.rotate(particle.spin * progress * 4);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset.zero, width: particle.size, height: particle.size * 0.62), const Radius.circular(3)),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter oldDelegate) => oldDelegate.progress != progress;
}

/// The NUMORA logo badge — same white capsule with yellow border, abacus
/// mark and sparkle as the original React Native app.
class NumoraLogo extends StatelessWidget {
  const NumoraLogo({super.key, this.fontSize = 30});

  /// Height of the badge text; the badge scales from it.
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final radius = fontSize * 0.78;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: fontSize * 0.58, vertical: fontSize * 0.18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: const Color(0xFFFFD93D), width: fontSize * 0.14),
        boxShadow: const [
          BoxShadow(color: Color(0x290F3C63), blurRadius: 8, offset: Offset(0, 4)),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Text('🧮', style: TextStyle(fontSize: fontSize * 0.72)),
          SizedBox(width: fontSize * 0.32),
          Text(
            'NUMORA',
            style: TextStyle(
              fontSize: fontSize,
              fontWeight: FontWeight.w900,
              color: const Color(0xFFE8A800),
              letterSpacing: fontSize * 0.04,
              height: 1,
            ),
          ),
          SizedBox(width: fontSize * 0.3),
          Transform.translate(
            offset: Offset(0, -fontSize * 0.34),
            child: Text('✨', style: TextStyle(fontSize: fontSize * 0.52)),
          ),
        ],
      ),
    );
  }
}
