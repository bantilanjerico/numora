import 'package:flutter/material.dart';
import '../games/session_content.dart';
import '../navigation/routes.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/answer_button.dart';
import '../widgets/leave_guard.dart';

/// Session 1, Stage 3 — PRACTICE: 8 fixed place-value questions with
/// explanations. Not scored.
class PlaceValuePracticeScreen extends StatefulWidget {
  const PlaceValuePracticeScreen({super.key});

  @override
  State<PlaceValuePracticeScreen> createState() => _PlaceValuePracticeScreenState();
}

class _PlaceValuePracticeScreenState extends State<PlaceValuePracticeScreen> {
  int _current = 0;
  int? _picked;
  bool _checked = false;
  int _correct = 0;
  bool _finished = false;

  void _check() {
    if (_picked == null) return;
    final q = kPlaceValuePracticeQuestions[_current];
    if (_picked == q.answerIndex) _correct++;
    setState(() => _checked = true);
  }

  void _next() {
    if (_current >= kPlaceValuePracticeQuestions.length - 1) {
      setState(() => _finished = true);
      return;
    }
    setState(() {
      _current++;
      _picked = null;
      _checked = false;
    });
  }

  void _restart() => setState(() {
        _current = 0;
        _picked = null;
        _checked = false;
        _correct = 0;
        _finished = false;
      });

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      icon: '✏️',
      title: 'Place Value Practice',
      subtitle: _finished ? 'Practice complete' : 'Question ${_current + 1} of ${kPlaceValuePracticeQuestions.length}',
      tint: NumoraUI.blueDark,
      onBack: () async {
        final leave = await LeaveGuard.confirm(context, title: 'Leave practice?', message: 'Your practice answers will not be saved.');
        if (leave && context.mounted) Navigator.pop(context);
      },
      child: _finished ? _buildResults(context) : _buildQuestion(context),
    );
  }

  Widget _buildResults(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 10),
        const Text('🎉', textAlign: TextAlign.center, style: TextStyle(fontSize: 84)),
        const SizedBox(height: 8),
        const Text('Practice complete!', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.title, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        Text('$_correct of ${kPlaceValuePracticeQuestions.length} correct', textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.body, fontWeight: FontWeight.w700)),
        const SizedBox(height: 18),
        GameButton(label: 'Next → Play', onPressed: () => Navigator.pushReplacementNamed(context, NumoraRoutes.placeValuePlay), color: NumoraUI.green, darkColor: NumoraUI.greenDark),
        const SizedBox(height: 10),
        GameButton(label: 'Practice Again', onPressed: _restart, color: NumoraUI.blue, darkColor: NumoraUI.blueDark),
      ],
    );
  }

  Widget _buildQuestion(BuildContext context) {
    final q = kPlaceValuePracticeQuestions[_current];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        NumoraProgressBar(value: (_current + 1) / kPlaceValuePracticeQuestions.length, fill: NumoraUI.blue),
        const SizedBox(height: 14),
        NumoraCard(child: Text(q.question, style: const TextStyle(color: NumoraUI.text, fontSize: NumoraType.heading, fontWeight: FontWeight.w800, height: 1.3))),
        const SizedBox(height: 14),
        for (var i = 0; i < q.options.length; i++) ...[
          GlossyAnswerButton(
            label: q.options[i],
            state: !_checked
                ? (_picked == i ? AnswerState.selected : AnswerState.idle)
                : (i == q.answerIndex ? AnswerState.right : (_picked == i ? AnswerState.wrong : AnswerState.idle)),
            onTap: _checked ? null : () => setState(() => _picked = i),
          ),
          const SizedBox(height: 10),
        ],
        if (_checked) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _picked == q.answerIndex ? NumoraUI.cheerBg : NumoraUI.tipBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _picked == q.answerIndex ? NumoraUI.cheerBorder : NumoraUI.tipBorder),
            ),
            child: Text(q.explanation ?? '', style: const TextStyle(color: NumoraUI.text, height: 1.4, fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 12),
        ],
        if (!_checked)
          GameButton(label: 'CHECK', onPressed: _picked == null ? null : _check, color: NumoraUI.blue, darkColor: NumoraUI.blueDark)
        else
          GameButton(label: _current >= kPlaceValuePracticeQuestions.length - 1 ? 'See My Results' : 'Next Question →', onPressed: _next, color: NumoraUI.green, darkColor: NumoraUI.greenDark),
      ],
    );
  }
}



