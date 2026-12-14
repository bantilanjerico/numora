import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/progress.dart';
import '../core/sound.dart';
import '../games/question_pool.dart';
import '../games/session_attempt.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/leave_guard.dart';
import '../widgets/modals.dart';

/// Session 2, Stage 4 — PLAY: one complete attempt builds 50 unique targets.
/// Correct round = 1 point and +10 saved stars; five hearts.
class BuildTheNumberPlayScreen extends StatefulWidget {
  const BuildTheNumberPlayScreen({super.key});

  @override
  State<BuildTheNumberPlayScreen> createState() => _BuildTheNumberPlayScreenState();
}

class _BuildTheNumberPlayScreenState extends State<BuildTheNumberPlayScreen> {
  SessionAttempt? _attempt;
  bool _loading = true;
  int _hundreds = 0;
  int _tens = 0;
  int _ones = 0;
  int _score = 0;
  int _lives = 5;
  bool _gameOver = false;
  bool _finishing = false;
  bool? _correct;
  DateTime _startedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final username = context.read<AppState>().username;
    var attempt = await SessionAttempt.resume(
      username: username,
      activityId: 'buildTheNumber',
      levelId: 'play',
    );
    attempt ??= await SessionAttempt.start(
      username: username,
      activityId: 'buildTheNumber',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _score = attempt!.correct;
      _lives = attempt.lives;
      _startedAt = attempt.startedAt;
      _loading = false;
      _hundreds = 0;
      _tens = 0;
      _ones = 0;
      _correct = null;
      _gameOver = false;
      _finishing = false;
    });
  }

  int get _target => (_attempt!.current.data['target'] as num).toInt();
  int get _total => _attempt?.total ?? kSessionQuestionCount;
  int get _round => _attempt?.index ?? 0;
  int get _totalValue => _hundreds * 100 + _tens * 10 + _ones;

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
    if (_correct == true || _attempt == null) return;
    final correct = _totalValue == _target;
    if (correct) {
      setState(() {
        _correct = true;
        _score++;
      });
      _attempt
        ?..correct = _score
        ..score = _score * 10
        ..markShown()
        ..save();
      SoundService.instance.playCorrect(context.read<AppState>().language);
    } else {
      final remaining = _lives - 1;
      setState(() {
        _lives = remaining < 0 ? 0 : remaining;
        _correct = false;
      });
      _attempt
        ?..lives = _lives
        ..wrong += 1
        ..save();
      SoundService.instance.playWrong(context.read<AppState>().language);
      if (_lives <= 0) {
        setState(() => _gameOver = true);
        _attempt?.discard();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            GameOverModal.show(context, onRetry: _handleRetry, onLeave: _handleLeave);
          }
        });
      }
    }
  }

  void _handleRetry() {
    Navigator.of(context).pop();
    _restart();
  }

  void _handleLeave() {
    Navigator.of(context).pop();
    Navigator.of(context).pop();
  }

  Future<void> _next() async {
    final attempt = _attempt;
    if (attempt == null) return;
    if (attempt.index >= attempt.total - 1) {
      await _finish();
      return;
    }
    attempt.advance();
    await attempt.save();
    if (!mounted) return;
    setState(() {
      _hundreds = 0;
      _tens = 0;
      _ones = 0;
      _correct = null;
    });
    SoundService.instance.playTransition();
  }

  Future<void> _restart() async {
    final username = context.read<AppState>().username;
    final attempt = await SessionAttempt.start(
      username: username,
      activityId: 'buildTheNumber',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _hundreds = 0;
      _tens = 0;
      _ones = 0;
      _score = 0;
      _lives = 5;
      _gameOver = false;
      _finishing = false;
      _correct = null;
      _startedAt = attempt.startedAt;
    });
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final username = context.read<AppState>().username;
    final correct = _score;
    final result = await finishActivity(
      username: username,
      activityId: 'buildTheNumber',
      stars: correct * 10,
      score: correct,
      total: _total,
      correct: correct,
      livesRemaining: _lives,
      startedAt: _startedAt,
      completedAt: DateTime.now(),
    );
    await _attempt?.discard();
    if (!mounted) return;
    context.read<AppState>().bumpAccountData();
    Navigator.pushReplacementNamed(context, NumoraRoutes.rewards, arguments: {
      'activityId': 'buildTheNumber',
      'stars': result.stars,
      'xp': result.xp,
      'score': correct,
      'total': _total,
      'correct': correct,
      'newBest': result.newBest,
      'firstTime': result.firstTime,
      'extras': [
        {'label': '⭐ Score', 'value': '$correct'},
        {'label': '🔢 Rounds', 'value': '$correct of $_total'},
      ],
    });
  }

  @override
  Widget build(BuildContext context) {
    return LeaveGuard(
      inProgress: !_gameOver,
      child: GameScreen(
        icon: '🔢',
        title: 'Build the Number',
        subtitle: _loading ? 'Preparing 50 targets…' : 'Round ${_round + 1} of $_total',
        tint: const Color(0xFF63C356),
        onBack: () async {
          if (!_gameOver) {
            final leave = await LeaveGuard.confirm(context);
            if (leave && context.mounted) Navigator.pop(context);
          } else {
            Navigator.pop(context);
          }
        },
        headerRight: Center(child: Text('⭐ $_score', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label))),
        child: _loading ? const Center(child: CircularProgressIndicator()) : Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [HeartBar(lives: _lives), const Spacer(), Text('Round ${_round + 1}/$_total', style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800))]),
            const SizedBox(height: 8),
            NumoraProgressBar(value: (_round + 1) / _total, fill: const Color(0xFF63C356)),
            const SizedBox(height: 12),
            const Text('Build this number:', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            const SizedBox(height: 4),
            Center(child: Text('$_target', style: const TextStyle(color: NumoraUI.text, fontSize: 72, fontWeight: FontWeight.w800, letterSpacing: 6))),
            const SizedBox(height: 10),
            _counter('🟥 HUNDREDS', _hundreds, 0, const Color(0xFFFDE7E7)),
            const SizedBox(height: 6),
            _counter('🟦 TENS', _tens, 1, const Color(0xFFE1F1FC)),
            const SizedBox(height: 6),
            _counter('🟨 ONES', _ones, 2, const Color(0xFFEAFBF0)),
            const SizedBox(height: 10),
            Text('Your number: $_totalValue', textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.heading)),
            const SizedBox(height: 8),
            if (_correct != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _correct! ? NumoraUI.cheerBg : NumoraUI.redSoft,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _correct! ? NumoraUI.cheerBorder : const Color(0xFFF2B8B0)),
                ),
                child: Text(
                  _correct! ? 'Excellent!' : 'Not quite — you have $_hundreds hundreds, $_tens tens, $_ones ones.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: _correct! ? NumoraUI.cheerText : NumoraUI.redDark, fontWeight: FontWeight.w800),
                ),
              ),
            const SizedBox(height: 10),
            if (_correct != true)
              GameButton(label: 'Check', onPressed: _check, color: NumoraUI.blue, darkColor: NumoraUI.blueDark)
            else
              GameButton(label: _round >= _total - 1 ? 'Finish!' : 'Next Round →', onPressed: _next, color: NumoraUI.green, darkColor: NumoraUI.greenDark),
            if (_correct == false) ...[
              const SizedBox(height: 8),
              GameButton(label: 'Reset blocks', onPressed: _reset, color: NumoraUI.orange, darkColor: const Color(0xFFE8590C), fontSize: 16, minHeight: 46),
            ],
          ],
        ),
      ),
    );
  }

  Widget _counter(String label, int value, int room, Color background) {
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(14), border: Border.all(color: NumoraUI.cardBorder, width: 2)),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 12))),
          IconButton(onPressed: () => _change(room, -1), icon: const Icon(Icons.remove_circle_outline, color: NumoraUI.red), iconSize: 30),
          SizedBox(width: 40, child: Center(child: Text('$value', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: NumoraUI.text)))),
          IconButton(onPressed: () => _change(room, 1), icon: const Icon(Icons.add_circle_outline, color: NumoraUI.green), iconSize: 30),
        ],
      ),
    );
  }
}
