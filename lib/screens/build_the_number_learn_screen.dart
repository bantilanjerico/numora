import 'package:flutter/material.dart';
import '../games/session_content.dart';
import '../navigation/routes.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/leave_guard.dart';
import '../widgets/speech_bubble.dart';

/// Session 2, Stage 1/3 — LEARN and SIMULATE in one reusable builder.
/// Learn: build 125 with guidance. Simulate: build 316, 470, 508 solo.
class _Builder extends StatefulWidget {
  const _Builder.learn()
      : targets = const [125],
        title = 'Build the Number',
        subtitle = 'Learn with 125',
        tint = const Color(0xFF63C356),
        nextRoute = NumoraRoutes.buildExplore,
        actionLabel = 'Next → Explore',
        isLearn = true;

  const _Builder.simulate()
      : targets = kBuildTheNumberSimulateTargets,
        title = 'Build the Number',
        subtitle = 'Build them yourself',
        tint = const Color(0xFF63C356),
        nextRoute = NumoraRoutes.buildPlay,
        actionLabel = 'Next → Game',
        isLearn = false;

  final List<int> targets;
  final String title;
  final String subtitle;
  final Color tint;
  final String nextRoute;
  final String actionLabel;
  final bool isLearn;

  @override
  State<_Builder> createState() => _BuilderState();
}

class _BuilderState extends State<_Builder> {
  int _targetIndex = 0;
  int _hundreds = 0;
  int _tens = 0;
  int _ones = 0;
  bool? _correct;

  int get _target => widget.targets[_targetIndex];
  int get _total => _hundreds * 100 + _tens * 10 + _ones;
  int get _targetH => _target ~/ 100;
  int get _targetT => (_target ~/ 10) % 10;
  int get _targetO => _target % 10;

  void _change(int room, int delta) {
    setState(() {
      if (room == 0) {
        _hundreds = (_hundreds + delta).clamp(0, 9);
      } else if (room == 1) {
        _tens = (_tens + delta).clamp(0, 9);
      } else {
        _ones = (_ones + delta).clamp(0, 9);
      }
      _correct = null;
    });
  }

  void _reset() => setState(() {
        _hundreds = 0;
        _tens = 0;
        _ones = 0;
        _correct = null;
      });

  void _check() {
    final correct = _total == _target;
    setState(() {
      _correct = correct;
    });
  }

  void _next() {
    if (_targetIndex < widget.targets.length - 1) {
      setState(() {
        _targetIndex++;
        _hundreds = 0;
        _tens = 0;
        _ones = 0;
        _correct = null;
      });
    } else {
      Navigator.pushReplacementNamed(context, widget.nextRoute);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      icon: '🧱',
      title: widget.title,
      subtitle: widget.subtitle,
      tint: widget.tint,
      onBack: () async {
        final leave = await LeaveGuard.confirm(context, title: 'Leave the lesson?', message: 'Your block placement will not be saved.');
        if (leave && context.mounted) Navigator.pop(context);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.isLearn) ...[
            const SpeechBubble(child: Text('125 = 1 hundred + 2 tens + 5 ones. Build it!')),
            const SizedBox(height: 12),
          ],
          Center(child: Text('$_target', style: const TextStyle(color: NumoraUI.text, fontSize: 72, fontWeight: FontWeight.w800, letterSpacing: 6))),
          const SizedBox(height: 12),
          _counter('🔴 HUNDREDS', _hundreds, 0, const Color(0xFFFDE7E7)),
          const SizedBox(height: 8),
          _counter('🔵 TENS', _tens, 1, const Color(0xFFE1F1FC)),
          const SizedBox(height: 8),
          _counter('🟢 ONES', _ones, 2, const Color(0xFFEAFBF0)),
          const SizedBox(height: 12),
          Text('Your number: $_total', textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.heading)),
          const SizedBox(height: 10),
          if (_correct != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _correct! ? NumoraUI.cheerBg : NumoraUI.tipBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _correct! ? NumoraUI.cheerBorder : NumoraUI.tipBorder, width: 2),
              ),
              child: Text(
                _correct!
                    ? 'Excellent! You built $_target!'
                    : 'Almost! You have $_hundreds hundreds, $_tens tens, $_ones ones.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _correct! ? NumoraUI.cheerText : NumoraUI.text, fontWeight: FontWeight.w800, height: 1.4),
              ),
            ),
          const SizedBox(height: 12),
          GameButton(label: 'Check Answer', onPressed: _check, color: NumoraUI.blue, darkColor: NumoraUI.blueDark),
          const SizedBox(height: 8),
          GameButton(label: 'Clear blocks', onPressed: _reset, color: NumoraUI.orange, darkColor: const Color(0xFFE8590C), fontSize: 16, minHeight: 46),
          const SizedBox(height: 10),
          if (_correct == true)
            GameButton(label: widget.actionLabel, onPressed: _next, color: NumoraUI.green, darkColor: NumoraUI.greenDark)
          else if (_correct == false)
            GameButton(label: 'Try again', onPressed: _reset, color: NumoraUI.orange, darkColor: const Color(0xFFE8590C)),
        ],
      ),
    );
  }

  Widget _counter(String label, int value, int room, Color background) {
    final target = room == 0 ? _targetH : (room == 1 ? _targetT : _targetO);
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(16), border: Border.all(color: NumoraUI.cardBorder, width: 2)),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 12))),
          IconButton(onPressed: () => _change(room, -1), icon: const Icon(Icons.remove_circle_outline, color: NumoraUI.red, size: 32)),
          SizedBox(width: 44, child: Center(child: Text('$value', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: NumoraUI.text)))),
          IconButton(onPressed: () => _change(room, 1), icon: const Icon(Icons.add_circle_outline, color: NumoraUI.green, size: 32)),
          if (!widget.isLearn)
            SizedBox(
              width: 40,
              child: Text('/ $target', textAlign: TextAlign.right, style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800)),
            ),
        ],
      ),
    );
  }
}

class BuildTheNumberLearnScreen extends StatelessWidget {
  const BuildTheNumberLearnScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Builder.learn();
}

class BuildTheNumberSimulateScreen extends StatelessWidget {
  const BuildTheNumberSimulateScreen({super.key});

  @override
  Widget build(BuildContext context) => const _Builder.simulate();
}
