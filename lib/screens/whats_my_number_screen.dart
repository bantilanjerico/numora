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
import '../widgets/particle_burst.dart';
import '../widgets/answer_button.dart';
import '../widgets/feedback_banner.dart';
import '../widgets/modals.dart';
import '../widgets/speech_bubble.dart';

/// Session 3 — WHAT'S MY NUMBER? Learn → Explore → Apply → Game → Results.
/// A complete game attempt has 50 unique clues, +10 points each, five hearts.
class WhatsMyNumberScreen extends StatefulWidget {
  const WhatsMyNumberScreen({super.key});

  @override
  State<WhatsMyNumberScreen> createState() => _WhatsMyNumberScreenState();
}

enum _Phase { learn, explore, apply, game, results }

class _WhatsMyNumberScreenState extends State<WhatsMyNumberScreen> {
  _Phase _phase = _Phase.learn;
  SessionAttempt? _attempt;
  bool _loading = true;
  int _applyIndex = 0;
  int _gameCorrect = 0;
  int _gameScore = 0;
  int _lives = 5;
  int? _picked;
  bool? _feedbackCorrect;
  bool _gameOver = false;
  int _burst = 0;
  bool _finishing = false;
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
      activityId: 'whatsMyNumber',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (resumed != null) {
        _attempt = resumed;
        _phase = _Phase.game;
        _gameCorrect = resumed.correct;
        _gameScore = resumed.score;
        _lives = resumed.lives;
        _startedAt = resumed.startedAt;
      }
    });
  }

  int get _gameIndex => _attempt?.index ?? 0;
  int get _gameTotal => _attempt?.total ?? kSessionQuestionCount;

  List<int> _optionsFor(WhatIsMyNumberClue clue, bool gamePhase) {
    if (gamePhase && _attempt != null) {
      return [for (final value in _attempt!.current.data['options'] as List) (value as num).toInt()];
    }
    if (!gamePhase && _phase == _Phase.apply) return whatIsMyNumberApplyOptions(clue.answer);
    return whatIsMyNumberOptions(clue.answer, gamePhase: gamePhase || _phase == _Phase.game);
  }

  WhatIsMyNumberClue get _currentClue {
    if (_phase == _Phase.game && _attempt != null) {
      final data = _attempt!.current.data;
      return WhatIsMyNumberClue(
        clue: '${data['clue']}',
        answer: (data['answer'] as num).toInt(),
        outOfOrder: data['out_of_order'] == true,
      );
    }
    switch (_phase) {
      case _Phase.apply:
        return kWhatsMyNumberPracticeClues[_applyIndex];
      case _Phase.game:
        return kWhatsMyNumberGameClues.first;
      default:
        return kWhatsMyNumberLearnClue;
    }
  }

  Future<void> _startGame() async {
    if (_finishing) return;
    final username = context.read<AppState>().username;
    final attempt = await SessionAttempt.start(
      username: username,
      activityId: 'whatsMyNumber',
      levelId: 'play',
    );
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _phase = _Phase.game;
      _gameCorrect = 0;
      _gameScore = 0;
      _lives = 5;
      _picked = null;
      _feedbackCorrect = null;
      _finishing = false;
      _gameOver = false;
      _startedAt = attempt.startedAt;
    });
    SoundService.instance.playStart();
  }

  void _answer(int choice) {
    if (_picked != null || _gameOver) return;
    final clue = _currentClue;
    final correct = choice == clue.answer;
    setState(() {
      _picked = choice;
      _feedbackCorrect = correct;
      if (correct) _burst++;
    });
    if (correct) {
      SoundService.instance.playCorrect(context.read<AppState>().language);
      if (_phase == _Phase.game) {
        setState(() {
          _gameCorrect++;
          _gameScore += 10;
        });
        _attempt
          ?..correct = _gameCorrect
          ..score = _gameScore
          ..markShown()
          ..save();
      }
    } else {
      SoundService.instance.playWrong(context.read<AppState>().language);
      if (_phase == _Phase.game) {
        final remaining = _lives - 1;
        setState(() => _lives = remaining < 0 ? 0 : remaining);
        _attempt
          ?..lives = _lives
          ..wrong += 1
          ..save();
        if (_lives <= 0) {
          setState(() => _gameOver = true);
          _attempt?.discard();
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) {
              GameOverModal.show(
                context,
                onRetry: _handleRetry,
                onLeave: _handleLeave,
                title: 'The hearts are gone!',
                message: 'All five hearts were used up. Try again to save your stars!',
              );
            }
          });
          return; // no auto-advance on a knockout
        }
      }
    }
    // Auto-advance after a beat.
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted || _gameOver) return;
      _advance();
    });
  }

  void _handleRetry() {
    Navigator.of(context).pop();
    _startGame();
  }

  void _handleLeave() {
    Navigator.of(context).pop();
    Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false);
  }

  void _advance() {
    setState(() => _picked = null);
    switch (_phase) {
      case _Phase.learn:
        setState(() => _phase = _Phase.explore);
      case _Phase.explore:
        setState(() => _phase = _Phase.apply);
      case _Phase.apply:
        if (_applyIndex < kWhatsMyNumberPracticeClues.length - 1) {
          setState(() {
            _applyIndex++;
            _feedbackCorrect = null;
          });
        } else {
          _feedbackCorrect = null;
          _startGame();
        }
      case _Phase.game:
        _advanceGame();
      case _Phase.results:
        break;
    }
  }

  Future<void> _advanceGame() async {
    final attempt = _attempt;
    if (attempt == null || _gameOver) return;
    if (attempt.index >= attempt.total - 1) {
      await _finish();
      return;
    }
    attempt.advance();
    await attempt.save();
    if (!mounted) return;
    setState(() => _feedbackCorrect = null);
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final username = context.read<AppState>().username;
    await finishActivity(
      username: username,
      activityId: 'whatsMyNumber',
      stars: _gameCorrect * 10,
      score: _gameCorrect,
      total: _gameTotal,
      correct: _gameCorrect,
      livesRemaining: _lives,
      startedAt: _startedAt,
      completedAt: DateTime.now(),
    );
    await _attempt?.discard();
    if (mounted) {
      context.read<AppState>().bumpAccountData();
      setState(() {
        _phase = _Phase.results;
        _feedbackCorrect = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final inGame = _phase == _Phase.game;
    return LeaveGuard(
      inProgress: inGame,
      child: GameScreen(
        icon: '🔍',
        title: "What's My Number?",
        subtitle: _loading
            ? 'Preparing the game…'
            : switch (_phase) {
                _Phase.learn => 'Learn the clues',
                _Phase.explore => 'Compare the choices',
                _Phase.apply => 'Practice · Clue ${_applyIndex + 1} of ${kWhatsMyNumberPracticeClues.length}',
                _Phase.game => 'Game Time · Clue ${_gameIndex + 1} of $_gameTotal',
                _Phase.results => 'Game Over',
              },
        tint: NumoraUI.blueDark,
        onBack: () async {
          if (_phase == _Phase.game) {
            final leave = await LeaveGuard.confirm(context);
            if (leave && context.mounted) Navigator.pop(context);
          } else {
            Navigator.pop(context);
          }
        },
        headerRight: _phase == _Phase.game
            ? Center(child: Text('⭐ $_gameScore', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label)))
            : null,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : switch (_phase) {
                _Phase.results => _buildResults(context),
                _ => _buildClue(context),
              },
      ),
    );
  }

  Widget _buildResults(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        const Text('🎉', textAlign: TextAlign.center, style: TextStyle(fontSize: 84)),
        const SizedBox(height: 8),
        const Text('Game Over!', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.title, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('You scored $_gameScore points', textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.body, fontWeight: FontWeight.w700)),
        const SizedBox(height: 4),
        Text('$_gameCorrect of $_gameTotal clues solved', textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.mutedText)),
        const SizedBox(height: 18),
        GameButton(
          label: 'Play Again',
          onPressed: _startGame,
          color: NumoraUI.yellow,
          darkColor: NumoraUI.yellowDark,
          textColor: NumoraWorld.ink,
        ),
        const SizedBox(height: 10),
        GameButton(
          label: 'Back to Menu',
          onPressed: () => Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false),
          color: NumoraUI.blue,
          darkColor: NumoraUI.blueDark,
        ),
      ],
    );
  }

  Widget _buildBreakdown(WhatIsMyNumberClue clue) {
    final h = clue.answer ~/ 100;
    final t = (clue.answer ~/ 10) % 10;
    final o = clue.answer % 10;
    Widget cell(String label, int digit, Color tint) {
      return Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(color: tint, borderRadius: BorderRadius.circular(14), border: Border.all(color: NumoraUI.cardBorder)),
          child: Column(
            children: [
              Text('$digit', style: const TextStyle(color: NumoraUI.text, fontSize: 28, fontWeight: FontWeight.w800)),
              Text(label, style: const TextStyle(color: NumoraUI.mutedText, fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
            ],
          ),
        ),
      );
    }

    return Row(
      children: [
        cell('HUNDREDS', h, const Color(0xFFFDE7E7)),
        const SizedBox(width: 8),
        cell('TENS', t, const Color(0xFFE1F1FC)),
        const SizedBox(width: 8),
        cell('ONES', o, const Color(0xFFEAFBF0)),
      ],
    );
  }

  String _workedAnswer(int answer) {
    final h = answer ~/ 100;
    final t = (answer ~/ 10) % 10;
    final o = answer % 10;
    return 'It is $answer! $h hundreds = ${h * 100}, $t tens = ${t * 10}, $o ones = $o. '
        '${h * 100} + ${t * 10} + $o = $answer.';
  }

  Widget _buildClue(BuildContext context) {
    final clue = _currentClue;
    final gamePhase = _phase == _Phase.game;
    final options = _optionsFor(clue, gamePhase);
    final banner = switch (_phase) {
      _Phase.learn => 'LEARN',
      _Phase.explore => 'EXPLORE',
      _Phase.apply => 'APPLY',
      _Phase.game => 'GAME TIME',
      _Phase.results => '',
    };
    return Stack(
      alignment: Alignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
        if (gamePhase) ...[
          Row(children: [HeartBar(lives: _lives), const Spacer(), Text('Clue ${_gameIndex + 1}/$_gameTotal', style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800))]),
          const SizedBox(height: 10),
        ] else ...[
          Center(child: Text(banner, style: const TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800, letterSpacing: 2))),
          const SizedBox(height: 10),
        ],
        if (clue.outOfOrder) ...[
          const CheerCard(icon: '🔀', child: Text('Out of order! The clues are shuffled — think carefully.')),
          const SizedBox(height: 10),
        ],
        SpeechBubble(child: Text(clue.clue)),
        const SizedBox(height: 10),
        _buildBreakdown(clue),
        const SizedBox(height: 14),
        for (final option in options) ...[
          GlossyAnswerButton(
            label: '$option',
            state: _picked == null
                ? AnswerState.idle
                : (option == clue.answer ? AnswerState.right : (_picked == option ? AnswerState.wrong : AnswerState.idle)),
            onTap: _picked == null ? () => _answer(option) : null,
            fontSize: 30,
          ),
          const SizedBox(height: 10),
        ],
        if (_feedbackCorrect != null) ...[
          FeedbackBanner(
            correct: _feedbackCorrect!,
            text: _feedbackCorrect!
                ? (_phase == _Phase.game ? 'Excellent! +10 points!' : 'Excellent!')
                : _workedAnswer(clue.answer),
          ),
          const SizedBox(height: 8),
        ],
        if (_phase == _Phase.apply || _phase == _Phase.game)
          TextButton(
            onPressed: () => Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false),
            child: const Text('Back to Menu', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700, decoration: TextDecoration.underline)),
          ),
        ],
        ),
        Positioned.fill(child: ParticleBurst(fire: _burst, count: 22)),
      ],
    );
  }
}
