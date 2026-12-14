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
import '../widgets/feedback_banner.dart';

/// Session 4 — PLACE VALUE CHALLENGE. One complete attempt has 50 unique
/// questions; 1 point only for first-try-correct.
class PlaceValueChallengeScreen extends StatefulWidget {
  const PlaceValueChallengeScreen({super.key});

  @override
  State<PlaceValueChallengeScreen> createState() => _PlaceValueChallengeScreenState();
}

enum _Phase { intro, play, results }

class _PlaceValueChallengeScreenState extends State<PlaceValueChallengeScreen> {
  _Phase _phase = _Phase.intro;
  SessionAttempt? _attempt;
  bool _loading = true;
  int? _picked;
  bool _checked = false;
  bool _secondTry = false;
  int _points = 0;
  int _lives = 5;
  bool _gameOver = false;
  bool _finishing = false;
  int _burst = 0;
  String? _feedback;
  bool? _feedbackCorrect;
  DateTime _startedAt = DateTime.now();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    final username = context.read<AppState>().username;
    final resumed = await SessionAttempt.resume(
      username: username,
      activityId: 'placeValueChallenge',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (resumed != null) {
        _attempt = resumed;
        _phase = _Phase.play;
        _points = resumed.correct;
        _lives = resumed.lives;
        _startedAt = resumed.startedAt;
      }
    });
  }

  SessionItem get _item => _attempt!.current;
  List<String> get _options => [for (final value in _item.data['options'] as List) '$value'];
  String get _answer => '${_item.data['answer']}';
  int get _index => _attempt?.index ?? 0;
  int get _total => _attempt?.total ?? kSessionQuestionCount;

  Future<void> _start() async {
    final username = context.read<AppState>().username;
    final attempt = await SessionAttempt.start(
      username: username,
      activityId: 'placeValueChallenge',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _phase = _Phase.play;
      _picked = null;
      _checked = false;
      _secondTry = false;
      _points = 0;
      _lives = 5;
      _gameOver = false;
      _feedback = null;
      _feedbackCorrect = null;
      _startedAt = attempt.startedAt;
    });
    SoundService.instance.playStart();
  }

  void _check() {
    if (_checked || _picked == null || _attempt == null) return;
    final correct = _options[_picked!] == _answer;
    if (correct) {
      setState(() {
        _checked = true;
        if (!_secondTry) _points++;
        _feedbackCorrect = true;
        _feedback = 'Excellent!';
        _burst++;
      });
      _attempt
        ?..correct = _points
        ..score = _points
        ..markShown()
        ..save();
      SoundService.instance.playCorrect(context.read<AppState>().language);
    } else {
      final remaining = _lives - 1;
      setState(() {
        _lives = remaining < 0 ? 0 : remaining;
        _feedbackCorrect = false;
        if (_secondTry) {
          _checked = true;
          _feedback = 'The answer is $_answer.';
        } else {
          _secondTry = true;
          _picked = null; // must choose again before checking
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
            GameOverModal.show(context, onRetry: _handleRetry, onLeave: _handleLeave);
          }
        });
      } else if (_checked) {
        Future<void>.delayed(const Duration(milliseconds: 1500), () {
          if (mounted && _checked) _next();
        });
      }
    }
  }

  void _handleRetry() {
    Navigator.of(context).pop();
    _start();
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
      _picked = null;
      _checked = false;
      _secondTry = false;
      _feedback = null;
      _feedbackCorrect = null;
    });
    SoundService.instance.playTransition();
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final username = context.read<AppState>().username;
    final points = _points;
    final rating = placeValueChallengeRating(points);
    final result = await finishActivity(
      username: username,
      activityId: 'placeValueChallenge',
      stars: rating * 10,
      score: points,
      total: _total,
      correct: points, // first-try-correct is what is scored
      livesRemaining: _lives,
      startedAt: _startedAt,
      completedAt: DateTime.now(),
    );
    await _attempt?.discard();
    if (!mounted) return;
    context.read<AppState>().bumpAccountData();
    Navigator.pushReplacementNamed(context, NumoraRoutes.rewards, arguments: {
      'activityId': 'placeValueChallenge',
      'stars': result.stars,
      'xp': result.xp,
      'score': points,
      'total': _total,
      'correct': points,
      'newBest': result.newBest,
      'firstTime': result.firstTime,
      'extras': [
        {'label': '🔢 Points', 'value': '$points of $_total'},
        {'label': '⭐ Stars', 'value': '$rating'},
      ],
    });
  }

  @override
  Widget build(BuildContext context) {
    final inGame = _phase == _Phase.play && !_gameOver;
    return LeaveGuard(
      inProgress: inGame,
      child: GameScreen(
        icon: '🏅',
        title: 'Place Value Challenge',
        subtitle: _loading
            ? 'Preparing 50 questions…'
            : switch (_phase) {
                _Phase.intro => 'Ready?',
                _Phase.play => 'Question ${_index + 1} of $_total',
                _Phase.results => 'Results',
              },
        tint: NumoraUI.yellowDark,
        onBack: () async {
          if (_phase == _Phase.play && !_gameOver) {
            final leave = await LeaveGuard.confirm(context);
            if (leave && context.mounted) Navigator.pop(context);
          } else {
            Navigator.pop(context);
          }
        },
        headerRight: _phase == _Phase.play
            ? Center(child: Text('⭐ $_points', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label)))
            : null,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : switch (_phase) {
                _Phase.intro => _buildIntro(context),
                _ => _buildPlay(context),
              },
      ),
    );
  }

  Widget _buildIntro(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        const Text('🏅', textAlign: TextAlign.center, style: TextStyle(fontSize: 84)),
        const SizedBox(height: 8),
        const Text('Place Value Challenge', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.title, fontWeight: FontWeight.w800)),
        const SizedBox(height: 10),
        NumoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _rule('🔢', '$kSessionQuestionCount unique questions about the value of digits.'),
              _rule('💡', 'First try correct = 1 point. Second try still moves on but scores 0.'),
              _rule('❤️', 'Five hearts. A wrong answer costs one heart.'),
              _rule('⭐', '40+ points = 3 stars · 25–39 = 2 stars · otherwise 1 star.'),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GameButton(label: "LET'S GO!", onPressed: _start, color: NumoraUI.yellow, darkColor: NumoraUI.yellowDark, textColor: NumoraWorld.ink, fontSize: 22, minHeight: 60),
      ],
    );
  }

  Widget _rule(String icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 19)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: NumoraUI.softText, height: 1.35, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _buildPlay(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
        Row(children: [HeartBar(lives: _lives), const Spacer(), Text('Question ${_index + 1}/$_total', style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800))]),
        const SizedBox(height: 8),
        NumoraProgressBar(value: (_index + 1) / _total, fill: NumoraUI.yellowDark),
        const SizedBox(height: 14),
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
          FeedbackBanner(correct: _feedbackCorrect == true, text: _feedback!, compact: true),
          const SizedBox(height: 12),
        ],
        if (!_checked)
          GameButton(label: 'CHECK', onPressed: _picked == null ? null : _check, color: NumoraUI.yellow, darkColor: NumoraUI.yellowDark, textColor: NumoraWorld.ink)
        else
          GameButton(label: _index >= _total - 1 ? 'See My Results' : 'Next Question →', onPressed: _next, color: NumoraUI.green, darkColor: NumoraUI.greenDark),
          ],
        ),
        Positioned.fill(child: ParticleBurst(fire: _burst, count: 26)),
      ],
    );
  }
}
