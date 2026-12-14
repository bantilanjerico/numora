import 'package:flutter/material.dart';
import '../games/session_content.dart';
import '../navigation/routes.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/leave_guard.dart';
import '../widgets/speech_bubble.dart';

/// Session 6, Stage 1 — the RE-GROUPING lesson: learn → explore → apply → game.
class RegroupingFunStagesScreen extends StatefulWidget {
  const RegroupingFunStagesScreen({super.key});

  @override
  State<RegroupingFunStagesScreen> createState() => _RegroupingFunStagesScreenState();
}

enum _Step { learn, explore, apply, gameTime }

class _RegroupingFunStagesScreenState extends State<RegroupingFunStagesScreen> {
  _Step _step = _Step.learn;
  int _exploreIndex = 0;
  int _applyIndex = 0;
  int? _picked;
  bool? _feedbackCorrect;

  void _choose(bool isExplore, int selected) {
    if (_picked != null) return;
    final list = isExplore ? kRegroupingExploreQuestions : kRegroupingApplyQuestions;
    final q = list[isExplore ? _exploreIndex : _applyIndex];
    final correct = selected == q.answerIndex;
    setState(() {
      _picked = selected;
      _feedbackCorrect = correct;
    });
    Future<void>.delayed(const Duration(milliseconds: 1100), () {
      if (!mounted) return;
      if (!correct) {
        // Wrong answers never advance the lesson; the child retries.
        setState(() {
          _picked = null;
          _feedbackCorrect = null;
        });
        return;
      }
      setState(() {
        if (isExplore) {
          if (_exploreIndex < kRegroupingExploreQuestions.length - 1) {
            _exploreIndex++;
          } else {
            _step = _Step.apply;
          }
        } else {
          if (_applyIndex < kRegroupingApplyQuestions.length - 1) {
            _applyIndex++;
          } else {
            _step = _Step.gameTime;
          }
        }
        _picked = null;
        _feedbackCorrect = null;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return LeaveGuard(
      inProgress: _step == _Step.apply,
      child: GameScreen(
        icon: '🔄',
        title: 'Regrouping Fun',
        subtitle: switch (_step) {
          _Step.learn => 'Learn how ten ones become one ten',
          _Step.explore => 'Explore · question ${_exploreIndex + 1} of ${kRegroupingExploreQuestions.length}',
          _Step.apply => 'Apply · question ${_applyIndex + 1} of ${kRegroupingApplyQuestions.length}',
          _Step.gameTime => 'Game Time!',
        },
        tint: const Color(0xFFE8590C),
        onBack: () async {
        if (_step == _Step.learn) {
          Navigator.pop(context);
          return;
        }
        final leave = await LeaveGuard.confirm(context, title: 'Leave the lesson?', message: 'Your lesson progress in this run will not be saved.');
        if (leave && context.mounted) Navigator.pop(context);
      },
        child: switch (_step) {
          _Step.learn => _buildLearn(),
          _Step.explore => _buildPracticeStep(kRegroupingExploreQuestions, _exploreIndex, true),
          _Step.apply => _buildPracticeStep(kRegroupingApplyQuestions, _applyIndex, false),
          _Step.gameTime => _buildGameTime(),
        },
      ),
    );
  }

  Widget _buildLearn() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SpeechBubble(child: Text('When the Ones column makes 10, we carry one ten to the Tens column!')),
        const SizedBox(height: 14),
        NumoraCard(
          child: Column(
            children: [
              const Text('68 + 27', style: TextStyle(color: NumoraUI.text, fontSize: 34, fontWeight: FontWeight.w800)),
              const SizedBox(height: 8),
              const Text('8 + 7 = 15 → write 5, carry 1 ten', style: TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700)),
              const Text('6 + 2 + 1 carried = 9 tens', style: TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              const Text('= 95', style: TextStyle(color: NumoraUI.greenDark, fontSize: 30, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const NoteCard(icon: '🔟', child: Text('Ten ones become one ten. That is regrouping!')),
        const SizedBox(height: 16),
        GameButton(label: "Got it — let's practise!", onPressed: () => setState(() => _step = _Step.explore), color: NumoraUI.orange, darkColor: const Color(0xFFE8590C)),
      ],
    );
  }

  Widget _buildPracticeStep(List<FixedMcq> questions, int index, bool isExplore) {
    final q = questions[index];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SpeechBubble(child: Text('Use regrouping to solve it!')),
        const SizedBox(height: 12),
        NumoraCard(child: Text(q.question, style: const TextStyle(color: NumoraUI.text, fontSize: 26, fontWeight: FontWeight.w800))),
        const SizedBox(height: 14),
        for (var i = 0; i < q.options.length; i++) ...[
          Material(
            color: _picked == null
                ? Colors.white
                : (i == q.answerIndex ? NumoraUI.cheerBg : (_picked == i ? NumoraUI.redSoft : Colors.white)),
            borderRadius: BorderRadius.circular(16),
            elevation: 2,
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: _picked == null ? () => _choose(isExplore, i) : null,
              child: Container(
                padding: const EdgeInsets.symmetric(vertical: 15, horizontal: 16),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), border: Border.all(color: _picked != null && i == q.answerIndex ? NumoraUI.green : NumoraUI.cardBorder, width: 2)),
                child: Text(q.options[i], style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.heading)),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        if (_feedbackCorrect != null)
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _feedbackCorrect! ? NumoraUI.cheerBg : NumoraUI.tipBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: _feedbackCorrect! ? NumoraUI.cheerBorder : NumoraUI.tipBorder),
            ),
            child: Text(
              _feedbackCorrect! ? 'Correct!' : (q.explanation ?? 'Try again!'),
              style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w700, height: 1.4),
            ),
          ),
      ],
    );
  }

  Widget _buildGameTime() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        const Text('🎮', textAlign: TextAlign.center, style: TextStyle(fontSize: 84)),
        const SizedBox(height: 8),
        const Text('Game Time!', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.title, fontWeight: FontWeight.w800)),
        const SizedBox(height: 8),
        const SpeechBubble(child: Text('10 puzzles. Five hearts. Show what you know!')),
        const SizedBox(height: 18),
        GameButton(
          label: 'Start the Game',
          onPressed: () => Navigator.pushReplacementNamed(context, NumoraRoutes.regroupingFun, arguments: {'activityId': 'regroupingFun'}),
          color: NumoraUI.orange,
          darkColor: const Color(0xFFE8590C),
          fontSize: 22,
          minHeight: 60,
        ),
      ],
    );
  }
}
