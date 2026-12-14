import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/accounts.dart';
import '../core/api.dart';
import '../widgets/music_toggle.dart';
import '../widgets/answer_button.dart';
import '../core/progress.dart';
import '../core/sound.dart';
import '../games/addition_engine.dart';
import '../games/question_pool.dart';
import '../games/session_attempt.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../core/levels.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/leave_guard.dart';
import '../widgets/hud.dart';
import '../widgets/modals.dart';
import '../widgets/particle_burst.dart';
import '../widgets/feedback_banner.dart';

class AdditionGameScreen extends StatefulWidget {
  const AdditionGameScreen({super.key});

  @override
  State<AdditionGameScreen> createState() => _AdditionGameScreenState();
}

class _AdditionGameScreenState extends State<AdditionGameScreen> {
  _AdditionGamePhase _phase = _AdditionGamePhase.ready;
  SessionAttempt? _attempt;
  DifficultyLevel _level = getDifficulty('easy');
  String _levelId = 'easy';
  String _activityId = 'addNumbers';
  AdditionQuestion? _question;
  int? _picked;
  bool _answeredCorrectly = false;
  bool _checked = false;
  int _burst = 0;
  int _lives = 5;
  int _score = 0;
  int _correctCount = 0;
  int _questionNumber = 1;
  bool _gameOver = false;
  bool _finishing = false;
  String? _feedback;
  bool? _feedbackCorrect;
  DateTime _startedAt = DateTime.now();
  Timer? _cheerTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _configure());
  }

  Future<void> _configure() async {
    final args = ModalRoute.of(context)?.settings.arguments;
    final levelId = args is Map ? '${args['levelId'] ?? 'easy'}' : 'easy';
    final activityId = args is Map ? '${args['activityId'] ?? 'addNumbers'}' : 'addNumbers';
    final safeLevel = (kLevels[levelId] != null) ? levelId : 'easy';
    final username = context.read<AppState>().username;
    final resumed = await SessionAttempt.resume(
      username: username,
      activityId: activityId,
      levelId: safeLevel,
    );
    if (!mounted) return;
    setState(() {
      _levelId = safeLevel;
      _activityId = activityId;
      _level = getDifficulty(_levelId);
      if (resumed != null) _adopt(resumed);
    });
  }

  void _adopt(SessionAttempt attempt) {
    _attempt = attempt;
    _levelId = attempt.levelId;
    _level = getDifficulty(_levelId);
    _question = _fromItem(attempt.current);
    _lives = attempt.lives;
    _score = attempt.score;
    _correctCount = attempt.correct;
    _questionNumber = attempt.index + 1;
    _startedAt = attempt.startedAt;
    _phase = _AdditionGamePhase.playing;
    _gameOver = false;
    _finishing = false;
    _picked = null;
    _checked = false;
    _answeredCorrectly = false;
    _feedback = null;
    _feedbackCorrect = null;
  }

  AdditionQuestion _fromItem(SessionItem item) {
    final data = item.data;
    return AdditionQuestion(
      a: (data['a'] as num).toInt(),
      b: (data['b'] as num).toInt(),
      options: [for (final value in data['options'] as List) (value as num).toInt()],
    );
  }

  int get _sessionTotal => _attempt?.total ?? kQuestionsPerGame;

  void _start() {
    _startNew();
  }

  Future<void> _startNew() async {
    final username = context.read<AppState>().username;
    final attempt = await SessionAttempt.start(
      username: username,
      activityId: _activityId,
      levelId: _levelId,
    );
    if (!mounted) return;
    setState(() => _adopt(attempt));
    SoundService.instance.playStart();
  }

  Future<void> _check() async {
    final question = _question;
    if (question == null || _picked == null || _checked) return;
    final correct = _picked == question.sum;
    setState(() => _checked = true);
    if (correct) {
      setState(() {
        _answeredCorrectly = true;
        _score += kStarsPerCorrect;
        _correctCount++;
        _feedbackCorrect = true;
        _feedback = 'Excellent!';
        _burst++;
      });
      _attempt
        ?..score = _score
        ..correct = _correctCount
        ..markShown()
        ..save();
      await SoundService.instance.playCorrect(context.read<AppState>().language);
      if (_questionNumber % 25 == 0) _cheer();
    } else {
      final remaining = _lives - 1;
      setState(() {
        _lives = remaining < 0 ? 0 : remaining;
        _feedbackCorrect = false;
        _feedback = 'The answer is ${question.sum}. Try again!';
      });
      _attempt
        ?..lives = _lives
        ..wrong += 1
        ..save();
      await SoundService.instance.playWrong(context.read<AppState>().language);
      if (_lives <= 0) {
        setState(() => _gameOver = true);
        await _attempt?.discard();
        if (mounted) {
          await GameOverModal.show(context, onRetry: _start, onLeave: () => Navigator.pop(context));
        }
      }
    }
  }

  void _cheer() {
    _cheerTimer?.cancel();
    setState(() {
      _feedback = ['Great pace!', 'Halfway there!', 'You are flying!', 'Almost done!'][(_questionNumber ~/ 25 - 1).clamp(0, 3)];
      _feedbackCorrect = true;
    });
  }

  Future<void> _next() async {
    if (!_answeredCorrectly || _finishing) return;
    final attempt = _attempt;
    if (attempt == null) return;
    if (_questionNumber >= attempt.total) {
      await _finishGame();
      return;
    }
    if (!attempt.advance()) {
      await _finishGame();
      return;
    }
    await attempt.save();
    setState(() {
      _questionNumber = attempt.index + 1;
      _question = _fromItem(attempt.current);
      _picked = null;
      _checked = false;
      _answeredCorrectly = false;
      _feedback = null;
      _feedbackCorrect = null;
    });
    SoundService.instance.playTransition();
  }

  Future<void> _tryAgain() async {
    // Same question, fresh attempt after a wrong answer.
    setState(() {
      _picked = null;
      _checked = false;
      _answeredCorrectly = false;
      _feedback = null;
      _feedbackCorrect = null;
    });
    await SoundService.instance.playClick();
  }

  Future<void> _finishGame() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final username = context.read<AppState>().username;
    final finalScore = _score;
    // Legacy dual-write kept from the RN app: per-level best + /api/score.
    try {
      final data = await Accounts.getAccountData(username);
      final bestKey = _levelId == 'easy' ? 'bestEasy' : (_levelId == 'medium' ? 'bestMedium' : 'bestHard');
      if (finalScore > ((data[bestKey] as num?)?.toInt() ?? 0)) {
        data[bestKey] = finalScore;
        await Accounts.setAccountData(username, data);
      }
    } catch (_) {}
    try {
      await StudentApi.addScore(1, finalScore);
    } catch (_) {}
    final result = await finishActivity(
      username: username,
      activityId: _activityId,
      stars: finalScore,
      score: _correctCount,
      level: _levelId,
      total: _sessionTotal,
      correct: _correctCount,
      livesRemaining: _lives,
      startedAt: _startedAt,
      completedAt: DateTime.now(),
    );
    await _attempt?.discard();
    if (mounted) {
      context.read<AppState>().bumpAccountData();
      Navigator.pushReplacementNamed(context, NumoraRoutes.rewards, arguments: {
        'activityId': _activityId,
        'stars': result.stars,
        'xp': result.xp,
        'score': _correctCount,
        'total': _sessionTotal,
        'correct': _correctCount,
        'newBest': result.newBest,
        'firstTime': result.firstTime,
        'level': _levelId,
      });
    }
  }

  @override
  void dispose() {
    _cheerTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inGame = _phase == _AdditionGamePhase.playing && !_gameOver;
    return LeaveGuard(
      inProgress: inGame,
      child: GameScreen(
        icon: '➕',
        title: 'Add Numbers',
        subtitle: _phase == _AdditionGamePhase.ready ? '$kQuestionsPerGame questions · ${_level.name}' : 'Question $_questionNumber of $_sessionTotal',
        tint: NumoraUI.blueDark,
        onBack: () async {
          if (_phase == _AdditionGamePhase.playing && !_gameOver) {
            final leave = await LeaveGuard.confirm(context);
            if (leave && context.mounted) Navigator.pop(context);
          } else {
            Navigator.pop(context);
          }
        },
        headerRight: _phase == _AdditionGamePhase.playing
            ? Padding(
                padding: const EdgeInsets.only(right: 2),
                child: Center(child: Text('⭐ $_score', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label))),
              )
            : null,
        child: _phase == _AdditionGamePhase.ready ? _buildReady(context) : _buildGame(context),
      ),
    );
  }

  Widget _buildReady(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        Center(child: Text('➕', style: const TextStyle(fontSize: 88))),
        const SizedBox(height: 6),
        const Center(child: Text('Add Numbers!', style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.title, fontWeight: FontWeight.w800))),
        const SizedBox(height: 8),
        NumoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _rule('📝', '$kQuestionsPerGame questions. No skipping — just try!'),
              _rule('⭐', '$kStarsPerCorrect stars for every correct answer (max $kMaxStars).'),
              _rule('❤️', 'Five hearts. A wrong answer costs one heart.'),
              _rule('🧮', '${_level.formula}'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GameButton(
          label: "LET'S GO!",
          icon: const Icon(Icons.play_arrow_rounded, color: Colors.white),
          onPressed: _start,
          color: NumoraUI.green,
          darkColor: NumoraUI.greenDark,
          fontSize: 24,
          minHeight: 62,
        ),
      ],
    );
  }

  Widget _rule(String icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(icon, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(color: NumoraUI.softText, height: 1.35, fontWeight: FontWeight.w600))),
        ],
      ),
    );
  }

  Widget _buildGame(BuildContext context) {
    final question = _question!;
    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
        Row(
          children: [
            const MusicToggle(track: 'practice'),
            const SizedBox(width: 8),
            HeartBar(lives: _lives),
            const Spacer(),
            Text('Q $_questionNumber/$_sessionTotal', style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800)),
          ],
        ),
        const SizedBox(height: 8),
        NumoraProgressBar(value: _questionNumber / _sessionTotal, fill: NumoraUI.blue),
        const SizedBox(height: 16),
        // The sum card
        NumoraCard(
          child: Center(
            child: Column(
              children: [
                const Text('What is', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                const SizedBox(height: 6),
                Text('${question.a} + ${question.b}', style: const TextStyle(color: NumoraUI.text, fontSize: 46, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.7,
          children: [
            for (final option in question.options)
              GlossyAnswerButton(
                label: '$option',
                state: !_checked
                    ? (_picked == option ? AnswerState.selected : AnswerState.idle)
                    : (_answeredCorrectly && option == question.sum)
                        ? AnswerState.right
                        : (_picked == option ? AnswerState.wrong : AnswerState.idle),
                onTap: (_checked) ? null : () => setState(() => _picked = option),
                fontSize: 30,
              ),
          ],
        ),
        const SizedBox(height: 14),
        if (_feedback != null)
          FeedbackBanner(correct: _feedbackCorrect == true, text: _feedback!, compact: true),
        const SizedBox(height: 14),
        if (!_checked)
          GameButton(
            label: 'CHECK',
            onPressed: _picked == null ? null : _check,
            color: NumoraUI.blue,
            darkColor: NumoraUI.blueDark,
            fontSize: 20,
          )
        else if (_answeredCorrectly)
          GameButton(
            label: _questionNumber >= _sessionTotal ? 'Finish!' : 'Next →',
            onPressed: _next,
            color: NumoraUI.green,
            darkColor: NumoraUI.greenDark,
            fontSize: 20,
          )
        else
          GameButton(
            label: 'Try again',
            onPressed: _tryAgain,
            color: NumoraUI.orange,
            darkColor: const Color(0xFFE8590C),
            fontSize: 20,
          ),
          ],
        ),
        Positioned.fill(child: ParticleBurst(fire: _burst, count: 22)),
      ],
    );
  }
}

enum _AdditionGamePhase { ready, playing }

