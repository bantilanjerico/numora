import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/progress.dart';
import '../core/sound.dart';
import '../games/question_pool.dart';
import '../games/session_attempt.dart';
import '../games/session_content.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/leave_guard.dart';
import '../widgets/modals.dart';
import '../widgets/particle_burst.dart';
import '../widgets/answer_button.dart';

/// Session 1, Stage 4 — PLAY: one complete attempt has 50 unique place-value
/// questions, brick by brick, five hearts.
/// stars = bricks / 10; 45+ bricks = 3 stars, 30+ = 2, else 1.
class PlaceValuePlayScreen extends StatefulWidget {
  const PlaceValuePlayScreen({super.key});

  @override
  State<PlaceValuePlayScreen> createState() => _PlaceValuePlayScreenState();
}

class _PlaceValuePlayScreenState extends State<PlaceValuePlayScreen> {
  SessionAttempt? _attempt;
  bool _loading = true;
  int _picked = -1;
  bool _checked = false;
  bool _secondTry = false;
  int _bricks = 0;
  int _lives = 5;
  int _burst = 0;
  bool _gameOver = false;
  bool _finishing = false;
  String? _feedback;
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
      activityId: 'placeValueHouse',
      levelId: 'play',
    );
    attempt ??= await SessionAttempt.start(
      username: username,
      activityId: 'placeValueHouse',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _bricks = attempt!.correct;
      _lives = attempt.lives;
      _startedAt = attempt.startedAt;
      _loading = false;
      _picked = -1;
      _checked = false;
      _secondTry = false;
      _feedback = null;
      _gameOver = false;
      _finishing = false;
    });
  }

  SessionItem get _item => _attempt!.current;
  List<String> get _options => [for (final value in _item.data['options'] as List) '$value'];
  String get _answer => '${_item.data['answer']}';
  int get _level => (_item.data['level'] as num?)?.toInt() ?? 1;
  int get _total => _attempt?.total ?? kSessionQuestionCount;
  int get _questionNumber => (_attempt?.index ?? 0) + 1;

  void _check() {
    if (_picked < 0 || _checked || _attempt == null) return;
    final correct = _options[_picked] == _answer;
    if (correct) {
      setState(() {
        _checked = true;
        _bricks++;
        _feedback = 'Correct! Brick earned! 🧱';
        _burst++;
      });
      _attempt
        ?..correct = _bricks
        ..score = _bricks * 10
        ..markShown()
        ..save();
      SoundService.instance.playCorrect(context.read<AppState>().language);
    } else {
      final remaining = _lives - 1;
      setState(() {
        _lives = remaining < 0 ? 0 : remaining;
        if (_secondTry) {
          _checked = true;
          _feedback = 'The answer is $_answer.';
        } else {
          _secondTry = true;
          _picked = -1; // must choose again before checking
          _feedback = 'Not quite — one more try!';
        }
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
            GameOverModal.show(
              context,
              onRetry: _handleRetry,
              onLeave: _handleLeave,
            );
          }
        });
      }
    }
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
      _picked = -1;
      _checked = false;
      _secondTry = false;
      _feedback = null;
    });
    SoundService.instance.playTransition();
  }

  void _handleRetry() {
    Navigator.of(context).pop(); // close the dialog
    _restart();
  }

  void _handleLeave() {
    Navigator.of(context).pop(); // close the dialog
    Navigator.of(context).pop(); // leave the game screen
  }

  Future<void> _restart() async {
    final username = context.read<AppState>().username;
    final attempt = await SessionAttempt.start(
      username: username,
      activityId: 'placeValueHouse',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _picked = -1;
      _checked = false;
      _secondTry = false;
      _bricks = 0;
      _lives = 5;
      _gameOver = false;
      _finishing = false;
      _feedback = null;
      _startedAt = attempt.startedAt;
    });
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final username = context.read<AppState>().username;
    final bricks = _bricks;
    final rating = getPlaceValuePlayStars(bricks);
    final result = await finishActivity(
      username: username,
      activityId: 'placeValueHouse',
      stars: bricks * 10,
      score: bricks,
      level: '3',
      total: _total,
      correct: bricks,
      livesRemaining: _lives,
      startedAt: _startedAt,
      completedAt: DateTime.now(),
    );
    await _attempt?.discard();
    if (!mounted) return;
    context.read<AppState>().bumpAccountData();
    Navigator.pushReplacementNamed(context, NumoraRoutes.rewards, arguments: {
      'activityId': 'placeValueHouse',
      'stars': result.stars,
      'xp': result.xp,
      'score': bricks,
      'total': _total,
      'correct': bricks,
      'newBest': result.newBest,
      'firstTime': result.firstTime,
      'level': '3',
      'extras': [
        {'label': '🧱 Bricks', 'value': '$bricks'},
        {'label': '⭐ Stars', 'value': '$rating'},
        {'label': '🏆 Title', 'value': placeValuePlayTitle(bricks)},
      ],
    });
  }

  @override
  Widget build(BuildContext context) {
    final inGame = !_gameOver;
    return LeaveGuard(
      inProgress: inGame,
      child: GameScreen(
        icon: '🧱',
        title: 'Place Value Play',
        subtitle: _loading ? 'Preparing 50 questions…' : 'Question $_questionNumber of $_total · Level $_level',
        tint: const Color(0xFFE8A33D),
        onBack: () async {
          if (!_gameOver) {
            final leave = await LeaveGuard.confirm(context);
            if (leave && context.mounted) Navigator.pop(context);
          } else {
            Navigator.pop(context);
          }
        },
        headerRight: Center(child: Text('🧱 $_bricks', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label))),
        child: _loading ? const Center(child: CircularProgressIndicator()) : Stack(
          alignment: Alignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
            Row(children: [
              Flexible(child: HeartBar(lives: _lives, size: 22)),
              const Spacer(),
              Flexible(
                child: Text(
                  'Question $_questionNumber/$_total',
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny),
                ),
              ),
            ]),
            const SizedBox(height: 8),
            NumoraProgressBar(value: _questionNumber / _total, fill: const Color(0xFFE8A33D)),
            const SizedBox(height: 12),
            // The house grows with every brick.
            NumoraCard(
              child: Column(
                children: [
                  const Text('Your house:', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
                  const SizedBox(height: 6),
                  Text(_bricks == 0 ? '—' : '🧱' * _bricks, style: const TextStyle(fontSize: 26)),
                  if (_bricks == 0) const Text('Answer to lay your first brick!', style: TextStyle(color: NumoraUI.softText)),
                ],
              ),
            ),
            const SizedBox(height: 12),
            NumoraCard(child: Text('${_item.data['question']}', style: const TextStyle(color: NumoraUI.text, fontSize: NumoraType.heading, fontWeight: FontWeight.w800, height: 1.3))),
            const SizedBox(height: 12),
            for (var i = 0; i < _options.length; i++) ...[
              GlossyAnswerButton(
                label: _options[i],
                state: !_checked
                    ? (_picked == i ? AnswerState.selected : AnswerState.idle)
                    : (_options[i] == _answer ? AnswerState.right : (_picked == i ? AnswerState.wrong : AnswerState.idle)),
                onTap: _checked ? null : () => setState(() => _picked = i),
              ),
              const SizedBox(height: 10),
            ],
            if (_feedback != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: _checked && _feedback!.startsWith('Correct') ? NumoraUI.cheerBg : NumoraUI.tipBg,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: _checked && _feedback!.startsWith('Correct') ? NumoraUI.cheerBorder : NumoraUI.tipBorder),
                ),
                child: Text(_feedback!, textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w700)),
              ),
              const SizedBox(height: 12),
            ],
            if (!_checked)
              GameButton(label: 'CHECK', onPressed: _picked < 0 ? null : _check, color: NumoraUI.blue, darkColor: NumoraUI.blueDark)
            else
              GameButton(label: _questionNumber >= _total ? 'Finish!' : 'Next Question →', onPressed: _next, color: NumoraUI.green, darkColor: NumoraUI.greenDark),
              ],
            ),
            Positioned.fill(child: ParticleBurst(fire: _burst, count: 22)),
          ],
        ),
      ),
    );
  }
}
