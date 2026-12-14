import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/progress.dart';
import '../core/sound.dart';
import '../games/question_pool.dart';
import '../games/regrouping_engine.dart';
import '../games/session_attempt.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/music_toggle.dart';
import '../widgets/leave_guard.dart';
import '../widgets/modals.dart';
import '../widgets/particle_burst.dart';
import '../widgets/answer_button.dart';

/// Session 6, Stage 2 — the block puzzle: tap ones, watch them regroup into
/// tens, then answer. 50 unique puzzles, five hearts, +10 stars each.
class RegroupingFunScreen extends StatefulWidget {
  const RegroupingFunScreen({super.key});

  @override
  State<RegroupingFunScreen> createState() => _RegroupingFunScreenState();
}

class _RegroupingFunScreenState extends State<RegroupingFunScreen> {
  SessionAttempt? _attempt;
  bool _loading = true;
  bool _answerPhase = false;
  int _tappedOnes = 0;
  int _carried = 0; // tens carried this puzzle
  int _carriedTotal = 0;
  int _correctCount = 0;
  int _bankedStars = 0;
  int _lives = 5;
  int? _picked;
  int _burst = 0;
  bool _gameOver = false;
  bool _finishing = false;
  DateTime _startedAt = DateTime.now();

  RegroupingProblem get _problem {
    final data = _attempt!.current.data;
    return RegroupingProblem(
      a: (data['a'] as num).toInt(),
      b: (data['b'] as num).toInt(),
      options: [for (final value in data['options'] as List) (value as num).toInt()],
    );
  }
  int get _index => _attempt?.index ?? 0;
  int get _total => _attempt?.total ?? kSessionQuestionCount;
  int get _totalOnes => _problem.onesA + _problem.onesB;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final username = context.read<AppState>().username;
    var attempt = await SessionAttempt.resume(
      username: username,
      activityId: 'regroupingFun',
      levelId: 'play',
    );
    attempt ??= await SessionAttempt.start(
      username: username,
      activityId: 'regroupingFun',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _correctCount = attempt!.correct;
      _bankedStars = attempt.score;
      _carriedTotal = (attempt.extra['carried_total'] as num?)?.toInt() ?? 0;
      _lives = attempt.lives;
      _startedAt = attempt.startedAt;
      _loading = false;
    });
  }

  void _tapOne() {
    if (_answerPhase || _gameOver) return;
    final before = _tappedOnes;
    final after = before + 1;
    setState(() {
      _tappedOnes = after;
      // Every 10th tapped one regroups into a ten.
      if (after % 10 == 0 && (before ~/ 10) < (after ~/ 10)) {
        _carried++;
      }
      if (after >= _totalOnes) {
        _answerPhase = true;
      }
    });
    SoundService.instance.playClick();
  }

  void _skipToAnswer() => setState(() {
        _answerPhase = true;
        // Carry any full groups not yet registered.
        _carried = _totalOnes ~/ 10;
      });

  void _pick(int option) {
    if (_finishing || _gameOver) return;
    final correct = option == _problem.sum;
    if (correct) {
      setState(() {
        _correctCount++;
        _bankedStars += kRegroupingStarsPerCorrect;
        _carriedTotal += _carried;
        _picked = option;
        _burst++;
      });
      _attempt
        ?..correct = _correctCount
        ..score = _bankedStars
        ..extra['carried_total'] = _carriedTotal
        ..markShown()
        ..save();
      SoundService.instance.playCorrect(context.read<AppState>().language);
      Future<void>.delayed(const Duration(milliseconds: 1100), () {
        if (!mounted) return;
        _advance();
      });
    } else {
      final remaining = _lives - 1;
      setState(() {
        _lives = remaining < 0 ? 0 : remaining;
        _picked = option;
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

  Future<void> _advance() async {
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
      _tappedOnes = 0;
      _carried = 0;
      _answerPhase = false;
      _picked = null;
    });
    SoundService.instance.playTransition();
  }

  void _handleRetry() {
    Navigator.of(context).pop();
    _restart();
  }

  void _handleLeave() {
    Navigator.of(context).pop();
    // Land on the sessions menu.
    Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false);
  }

  Future<void> _restart() async {
    final username = context.read<AppState>().username;
    final attempt = await SessionAttempt.start(
      username: username,
      activityId: 'regroupingFun',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _tappedOnes = 0;
      _carried = 0;
      _carriedTotal = 0;
      _correctCount = 0;
      _bankedStars = 0;
      _lives = 5;
      _gameOver = false;
      _finishing = false;
      _answerPhase = false;
      _picked = null;
      _startedAt = attempt.startedAt;
    });
    SoundService.instance.playStart();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final username = context.read<AppState>().username;
    final correct = _correctCount;
    final result = await finishActivity(
      username: username,
      activityId: 'regroupingFun',
      stars: correct * kRegroupingStarsPerCorrect,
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
      'activityId': 'regroupingFun',
      'stars': result.stars,
      'xp': result.xp,
      'score': correct,
      'total': _total,
      'correct': correct,
      'newBest': result.newBest,
      'firstTime': result.firstTime,
      'extras': [
        {'label': '🔟 Tens carried', 'value': '$_carriedTotal'},
      ],
    });
  }

  @override
  Widget build(BuildContext context) {
    return LeaveGuard(
      inProgress: !_gameOver,
      child: GameScreen(
        icon: '🔄',
        title: 'Regrouping Fun',
        subtitle: _loading ? 'Preparing 50 puzzles�' : 'Puzzle ${_index + 1} of $_total',
        tint: const Color(0xFFE8590C),
        onBack: () async {
          if (!_gameOver) {
            final leave = await LeaveGuard.confirm(context);
            if (leave && context.mounted) Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false);
          } else {
            Navigator.pop(context);
          }
        },
        headerRight: Center(child: Text('⭐ $_bankedStars', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label))),
        child: _loading ? const Center(child: CircularProgressIndicator()) : Stack(
          alignment: Alignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            Row(children: [
              const MusicToggle(track: 'challenge'),
              const SizedBox(width: 8),
              Flexible(child: HeartBar(lives: _lives, size: 22)),
              const Spacer(),
              Flexible(
                child: Text(
                  'Puzzle ${_index + 1}/$_total',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny),
                ),
              ),
            ]),
            const SizedBox(height: 10),
            // The two rows: TENS (blue) and ONES (yellow).
            _tokenRow('TENS', const Color(0xFF3498DB), [
              ...List<String>.filled(_problem.tensA + _problem.tensB, '🔵'),
              ...List<String>.filled(_carried, '💠'),
            ]),
            const SizedBox(height: 8),
            _tokenRow('ONES', const Color(0xFFF1C40F), [
              for (var i = 0; i < _totalOnes - _tappedOnes; i++) '🟡',
            ]),
            const SizedBox(height: 4),
            // The equation, flipped to the answer phase when done.
            NumoraCard(
              child: Column(
                children: [
                  Text(
                    '${_problem.a} + ${_problem.b} = ?',
                    style: const TextStyle(color: NumoraUI.text, fontSize: 34, fontWeight: FontWeight.w800),
                  ),
                  if (!_answerPhase) ...[
                    const SizedBox(height: 2),
                    Text('${_tappedOnes} of $_totalOnes ones tapped', style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700)),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (!_answerPhase) ...[
              GameButton(
                label: 'Tap the ones!',
                onPressed: _tapOne,
                color: const Color(0xFFF1C40F),
                darkColor: const Color(0xFFB7950B),
                textColor: NumoraWorld.ink,
                fontSize: 20,
                minHeight: 60,
              ),
              const SizedBox(height: 10),
              TextButton(onPressed: _skipToAnswer, child: const Text('Skip to the answer', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700, decoration: TextDecoration.underline))),
            ] else ...[
              const Text('Pick the answer:', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              const SizedBox(height: 8),
              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 10,
                crossAxisSpacing: 10,
                childAspectRatio: 1.6,
                children: [
                  for (final option in _problem.options)
                    GlossyAnswerButton(
                      label: '$option',
                      state: _picked == null ? AnswerState.idle : (option == _problem.sum ? AnswerState.right : (_picked == option ? AnswerState.wrong : AnswerState.idle)),
                      onTap: () => _pick(option),
                    ),
                ],
              ),
            ],
            ],
            ),
            Positioned.fill(child: ParticleBurst(fire: _burst, count: 22)),
          ],
        ),
      ),
    );
  }

  Widget _tokenRow(String label, Color color, List<String> tokens) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(16), border: Border.all(color: color, width: 2)),
      child: Row(
        children: [
          SizedBox(width: 52, child: Text(label, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 12))),
          Expanded(
            child: Wrap(
              spacing: 2,
              runSpacing: 2,
              children: [
                if (tokens.isEmpty) const Text('—', style: TextStyle(fontSize: 20)),
                ...tokens.map((token) => Text(token, style: const TextStyle(fontSize: 20))),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

