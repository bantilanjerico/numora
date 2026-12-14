import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/progress.dart';
import '../core/sound.dart';
import '../games/falling_data.dart';
import '../games/session_attempt.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/particle_burst.dart';
import '../widgets/answer_button.dart';
import '../widgets/leave_guard.dart';
import '../widgets/modals.dart';
import '../widgets/speech_bubble.dart';

enum _Stage { learn, catch_, solve, beat, done }

const double kFallingTrackHeight = 330;
const double kFallingCardHeight = 74;
const double kFallingGroundOffset = 34;

/// Session 8 — FALLING NUMBERS. LEARN → CATCH → SOLVE → BEAT.
/// BEAT scoring: 10 base + 2 quick-catch (≤10 s) + 10 combo bonus (combo ≥ 3).
class FallingNumbersScreen extends StatefulWidget {
  const FallingNumbersScreen({super.key});

  @override
  State<FallingNumbersScreen> createState() => _FallingNumbersScreenState();
}

class _FallingNumbersScreenState extends State<FallingNumbersScreen> with SingleTickerProviderStateMixin {
  _Stage _stage = _Stage.learn;
  int _catchIndex = 0;
  int _solveIndex = 0;
  int _beatIndex = 0;
  SessionAttempt? _attempt;
  List<BeatRound> _beatRounds = const [];
  bool _loading = true;
  int _lives = 5;
  bool _gameOver = false;
  int _burst = 0;
  bool _finishing = false;

  // CATCH selection state
  final List<int> _selected = [];

  // SOLVE state
  int? _solvePicked;

  // BEAT state
  int _beatScore = 0;
  int _beatCorrect = 0;
  int _combo = 0;
  int _bestCombo = 0;
  DateTime _roundStart = DateTime.now();
  DateTime _startedAt = DateTime.now();

  late final AnimationController _fall;

  @override
  void initState() {
    super.initState();
    _startedAt = DateTime.now();
    _roundStart = DateTime.now();
    _fall = AnimationController(vsync: this, duration: const Duration(milliseconds: kCatchMs))..repeat();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  List<BeatRound> _roundsFrom(SessionAttempt attempt) => [
        for (final item in attempt.items)
          BeatRound(
            stage: (item.data['stage'] as num).toInt(),
            target: (item.data['target'] as num).toInt(),
            cards: [for (final value in item.data['cards'] as List) (value as num).toInt()],
            pair: [for (final value in item.data['pair'] as List) (value as num).toInt()],
          ),
      ];

  Future<void> _load() async {
    final username = context.read<AppState>().username;
    final resumed = await SessionAttempt.resume(
      username: username,
      activityId: 'fallingNumbers',
      levelId: 'beat',
    );
    if (!mounted) return;
    if (resumed != null) {
      setState(() {
        _attempt = resumed;
        _beatRounds = _roundsFrom(resumed);
        _stage = _Stage.beat;
        _beatIndex = resumed.index;
        _beatScore = resumed.score;
        _beatCorrect = resumed.correct;
        _lives = resumed.lives;
        _combo = (resumed.extra['combo'] as num?)?.toInt() ?? 0;
        _bestCombo = (resumed.extra['best_combo'] as num?)?.toInt() ?? 0;
        _startedAt = resumed.startedAt;
        _roundStart = DateTime.now();
        _loading = false;
      });
      _fall.duration = const Duration(milliseconds: kBeatMs);
      _fall.repeat();
      return;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _fall.dispose();
    super.dispose();
  }

  void _loseLife() {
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
        if (mounted) GameOverModal.show(context, onRetry: _handleRetry, onLeave: _handleLeave);
      });
    }
  }

  void _handleRetry() {
    Navigator.of(context).pop();
    setState(() {
      _stage = _Stage.learn;
      _lives = 5;
      _gameOver = false;
      _finishing = false;
      _catchIndex = 0;
      _solveIndex = 0;
      _beatIndex = 0;
      _beatScore = 0;
      _beatCorrect = 0;
      _combo = 0;
      _bestCombo = 0;
      _selected.clear();
      _solvePicked = null;
      _attempt = null;
      _beatRounds = const [];
      _loading = false;
      _startedAt = DateTime.now();
      _roundStart = DateTime.now();
      _burst = 0;
      _fall.duration = const Duration(milliseconds: kCatchMs);
    });
    _fall.repeat();
  }

  void _handleLeave() {
    Navigator.of(context).pop();
    Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false);
  }

  // ---------- CATCH stage ----------
  bool _pairLock = false;

  void _tapCard(int value) {
    if (_stage != _Stage.catch_ || _gameOver || _pairLock) return;
    if (_selected.contains(value)) {
      setState(() => _selected.remove(value));
      return;
    }
    if (_selected.length >= 2) _selected.removeAt(0);
    setState(() => _selected.add(value));
    if (_selected.length == 2) {
      final round = kCatchRounds[_catchIndex];
      final correctPair = isCorrectPair(_selected, round.pair);
      _pairLock = true;
      if (correctPair) {
        SoundService.instance.playCorrect(context.read<AppState>().language);
      setState(() => _burst++);
        Future<void>.delayed(const Duration(milliseconds: 1100), () {
          if (!mounted) return;
          setState(() {
            _selected.clear();
            _pairLock = false;
            if (_catchIndex < kCatchRounds.length - 1) {
              _catchIndex++;
            } else {
              _startSolve();
            }
          });
        });
      } else {
        _loseLife();
        SoundService.instance.playWrong(context.read<AppState>().language);
        Future<void>.delayed(const Duration(milliseconds: 900), () {
          if (mounted) setState(() => _selected.clear());
          _pairLock = false;
        });
      }
    }
  }

  void _startSolve() {
    setState(() {
      _stage = _Stage.solve;
      _solveIndex = 0;
      _selected.clear();
      _solvePicked = null;
      _roundStart = DateTime.now();
    });
    _fall.duration = const Duration(milliseconds: kCatchMs);
    _fall.repeat();
  }

  void _pickSolve(int choice) {
    if (_solvePicked != null) return;
    final round = kSolveRounds[_solveIndex];
    final correct = choice == round.answer;
    setState(() {
      _solvePicked = choice;
    });
    if (correct) {
      SoundService.instance.playCorrect(context.read<AppState>().language);
      setState(() => _burst++);
    } else {
      _loseLife();
      SoundService.instance.playWrong(context.read<AppState>().language);
    }
    Future<void>.delayed(const Duration(milliseconds: 1500), () {
      if (!mounted) return;
      if (!correct) {
        // Retry the same sum.
        if (_lives <= 0) return;
        setState(() {
          _solvePicked = null;
            });
        return;
      }
      if (_solveIndex < kSolveRounds.length - 1) {
        setState(() {
          _solveIndex++;
          _solvePicked = null;
                });
      } else {
        _startBeat();
      }
    });
  }

  Future<void> _startBeat() async {
    final username = context.read<AppState>().username;
    final attempt = await SessionAttempt.start(
      username: username,
      activityId: 'fallingNumbers',
      levelId: 'beat',
    );
    final rounds = _roundsFrom(attempt);
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _beatRounds = rounds;
      _stage = _Stage.beat;
      _beatIndex = 0;
      _beatScore = 0;
      _beatCorrect = 0;
      _lives = 5;
      _combo = 0;
      _bestCombo = 0;
      _selected.clear();
      _roundStart = DateTime.now();
      _startedAt = attempt.startedAt;
    });
    _fall.duration = const Duration(milliseconds: kBeatMs);
    _fall.repeat();
  }

  int get _beatTotal => _beatRounds.length;

  void _tapBeatCard(int value) {
    if (_stage != _Stage.beat || _gameOver || _pairLock || _beatRounds.isEmpty) return;
    final round = _beatRounds[_beatIndex];
    if (_selected.contains(value)) {
      setState(() => _selected.remove(value));
      return;
    }
    if (_selected.length >= 2) _selected.removeAt(0);
    setState(() => _selected.add(value));
    if (_selected.length == 2) {
      _pairLock = true;
      final correctPair = isCorrectPair(_selected, round.pair);
      if (correctPair) {
        final quick = DateTime.now().difference(_roundStart).inSeconds <= kBeatQuickCatchSeconds;
        setState(() {
          _combo++;
          if (_combo > _bestCombo) _bestCombo = _combo;
          _beatScore += beatPointsFor(quick: quick, combo: _combo);
          _beatCorrect++;
        });
        final attempt = _attempt;
        if (attempt != null) {
          attempt.advance();
          attempt
            ..score = _beatScore
            ..correct = _beatCorrect
            ..lives = _lives
            ..extra['combo'] = _combo
            ..extra['best_combo'] = _bestCombo
            ..save();
        }
        SoundService.instance.playCorrect(context.read<AppState>().language);
      setState(() => _burst++);
      } else {
        setState(() => _combo = 0);
        _loseLife();
        _attempt?.extra['combo'] = 0;
        _attempt?.save();
        SoundService.instance.playWrong(context.read<AppState>().language);
      }
      Future<void>.delayed(const Duration(milliseconds: 1000), () {
        if (!mounted || _lives <= 0) {
          _pairLock = false;
          return;
        }
        if (correctPair) {
          final attempt = _attempt;
          if (attempt != null && attempt.index < attempt.total) {
            setState(() {
              _selected.clear();
              _beatIndex = attempt.index;
              _roundStart = DateTime.now();
              _pairLock = false;
            });
          } else {
            _pairLock = false;
            _finish();
          }
        } else {
          setState(() {
            _selected.clear();
            _pairLock = false;
            _roundStart = DateTime.now();
          });
        }
      });
    }
  }

  Future<void> _finish() async {
    if (_finishing) return;
    setState(() => _finishing = true);
    final username = context.read<AppState>().username;
    final stars = beatStars(_beatCorrect) * 10;
    final result = await finishActivity(
      username: username,
      activityId: 'fallingNumbers',
      stars: stars,
      score: _beatScore,
      total: _beatTotal,
      correct: _beatCorrect,
      livesRemaining: _lives,
      startedAt: _startedAt,
      completedAt: DateTime.now(),
    );
    await _attempt?.discard();
    if (!mounted) return;
    context.read<AppState>().bumpAccountData();
    final medal = medalFor(_beatCorrect);
    Navigator.pushReplacementNamed(context, NumoraRoutes.rewards, arguments: {
      'activityId': 'fallingNumbers',
      'stars': result.stars,
      'xp': result.xp,
      'score': _beatScore,
      'total': _beatTotal,
      'correct': _beatCorrect,
      'newBest': result.newBest,
      'firstTime': result.firstTime,
      'extras': [
        {'label': 'Score', 'value': '$_beatScore'},
        {'label': 'Correct pairs', 'value': '$_beatCorrect'},
        {'label': 'Best combo', 'value': '$_bestCombo'},
        {'label': 'Medal', 'value': medal == 'gold' ? '🥇 Gold' : medal == 'silver' ? '🥈 Silver' : medal == 'bronze' ? '🥉 Bronze' : '⭐ Keep practising'},
      ],
    });
  }

  @override
  Widget build(BuildContext context) {
    final inProgress = _stage == _Stage.catch_ || _stage == _Stage.beat || _stage == _Stage.solve;
    return LeaveGuard(
      inProgress: inProgress && !_gameOver,
      child: GameScreen(
        icon: '🌧️',
        title: 'Falling Numbers',
        subtitle: switch (_stage) {
          _Stage.learn => 'Learn to catch pairs',
          _Stage.catch_ => 'Catch round ${_catchIndex + 1} of ${kCatchRounds.length}',
          _Stage.solve => 'Solve ${_solveIndex + 1} of ${kSolveRounds.length}',
          _Stage.beat => 'BEAT · Round ${_beatIndex + 1} of $_beatTotal',
          _Stage.done => 'Done!',
        },
        tint: const Color(0xFF1C7ED6),
        onBack: () async {
          if (inProgress && !_gameOver) {
            final leave = await LeaveGuard.confirm(context);
            if (leave && context.mounted) Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false);
          } else {
            Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false);
          }
        },
        headerRight: _stage == _Stage.beat
            ? Center(child: Text('⭐ $_beatScore', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label)))
            : null,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : Stack(
          alignment: Alignment.center,
          children: [
            switch (_stage) {
              _Stage.learn => _buildLearn(context),
              _Stage.catch_ => _buildCatch(context),
              _Stage.solve => _buildSolve(context),
              _Stage.beat => _buildBeat(context),
              _Stage.done => const SizedBox.shrink(),
            },
            Positioned.fill(child: ParticleBurst(fire: _burst, count: 26)),
          ],
        ),
      ),
    );
  }

  Widget _buildLearn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SpeechBubble(child: Text('Two cards that make the target sum — tap both to catch them!')),
        const SizedBox(height: 14),
        _demoCard('Make 83', '36 + 47 = 83', '🃏 36 + 🃏 47'),
        const SizedBox(height: 10),
        _demoCard('Make 524', '238 + 286 = 524', '🃏 238 + 🃏 286'),
        const SizedBox(height: 12),
        const NoteCard(icon: '🔑', child: Text('Key idea: regroup the ones and tens to reach the target sum.')),
        const SizedBox(height: 16),
        GameButton(
          label: 'Next: Catch!',
          icon: const Icon(Icons.arrow_forward, color: Colors.white),
          onPressed: () {
            setState(() {
              _stage = _Stage.catch_;
              _lives = 5;
              _selected.clear();
            });
            _fall.duration = const Duration(milliseconds: kCatchMs);
            _fall.repeat();
            SoundService.instance.playStart();
          },
          color: const Color(0xFF1C7ED6),
          darkColor: const Color(0xFF1864AB),
          fontSize: 20,
          minHeight: 58,
        ),
      ],
    );
  }

  Widget _demoCard(String title, String equation, String cards) {
    return NumoraCard(
      child: Row(
        children: [
          const Text('🎴', style: TextStyle(fontSize: 44)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800)),
                Text(equation, style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700)),
                Text(cards, style: const TextStyle(color: NumoraUI.mutedText, fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCatch(BuildContext context) {
    final round = kCatchRounds[_catchIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HeartBar(lives: _lives, size: 22),
                    const SizedBox(width: 12),
                    Text('Round ${_catchIndex + 1} of ${kCatchRounds.length}', style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildFallingStage(
          target: round.target,
          cards: round.cards,
          onTapCard: _tapCard,
          hint: round.hint,
          progressLabel: 'Round ${_catchIndex + 1} of ${kCatchRounds.length}',
          targetColor: const Color(0xFF1C7ED6),
        ),
      ],
    );
  }

  Widget _buildBeat(BuildContext context) {
    if (_beatRounds.isEmpty || _beatIndex >= _beatRounds.length) {
      return const Center(child: CircularProgressIndicator());
    }
    final round = _beatRounds[_beatIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HeartBar(lives: _lives, size: 22),
                    const SizedBox(width: 12),
                    Text('🎯 Stage ${round.stage}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 10),
                    Text('🔥 Combo $_combo', style: const TextStyle(color: NumoraUI.orange, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildFallingStage(
          target: round.target,
          cards: round.cards,
          onTapCard: _tapBeatCard,
          progressLabel: 'BEAT ${_beatIndex + 1} of $_beatTotal',
          targetColor: const Color(0xFFE8590C),
          fast: true,
        ),
      ],
    );
  }

  Widget _buildFallingStage({
    required int target,
    required List<int> cards,
    required ValueChanged<int> onTapCard,
    required String progressLabel,
    required Color targetColor,
    String? hint,
    bool fast = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Target sign
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: targetColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: const [BoxShadow(color: Color(0x2912406F), offset: Offset(0, 4), blurRadius: 8)],
          ),
          child: Column(
            children: [
              const Text('TARGET SUM', style: TextStyle(color: Colors.white70, fontWeight: FontWeight.w800, letterSpacing: 2, fontSize: 12)),
              Text('$target', style: const TextStyle(color: Colors.white, fontSize: 46, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Flexible(
              child: Text(
                progressLabel,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                'Selected: ${_selected.isEmpty ? '—' : _selected.join(' + ')}',
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        if (hint != null) ...[
          const SizedBox(height: 4),
          Text('💡 $hint', style: const TextStyle(color: NumoraUI.mutedText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w600)),
        ],
        const SizedBox(height: 8),
        // Falling cards track
        Container(
          height: kFallingTrackHeight,
          decoration: BoxDecoration(
            color: const Color(0xFF0B3C5D).withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: NumoraUI.cardBorder, width: 2),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final laneWidth = constraints.maxWidth / 4.4;
                return Stack(
                  children: [
                    for (var i = 0; i < cards.length; i++)
                      _FallingCard(
                        controller: _fall,
                        value: cards[i],
                        laneWidth: laneWidth,
                        left: ((i + 0.5) / cards.length * constraints.maxWidth - laneWidth / 2)
                            .clamp(4.0, constraints.maxWidth - laneWidth - 4.0),
                        phaseOffset: i * 0.31,
                        selected: _selected.contains(cards[i]),
                        onTap: () => onTapCard(cards[i]),
                      ),
                    const Positioned(
                      left: 0,
                      right: 0,
                      bottom: kFallingGroundOffset,
                      child: Divider(height: 3, thickness: 3, color: Color(0xFF63B4ED)),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSolve(BuildContext context) {
    final round = kSolveRounds[_solveIndex];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [HeartBar(lives: _lives), const Spacer(), Text('Solve ${_solveIndex + 1} of ${kSolveRounds.length}', style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800))]),
        const SizedBox(height: 16),
        NumoraCard(
          child: Column(
            children: [
              const Text('Solve the addition:', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, letterSpacing: 1.2)),
              const SizedBox(height: 8),
              Text('${round.a} + ${round.b} = ?', style: const TextStyle(color: NumoraUI.text, fontSize: 40, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        for (final choice in round.choices) ...[
          GlossyAnswerButton(
            label: '$choice',
            state: _solvePicked == null
                ? AnswerState.idle
                : (choice == round.answer ? AnswerState.right : (_solvePicked == choice ? AnswerState.wrong : AnswerState.idle)),
            onTap: _solvePicked == null ? () => _pickSolve(choice) : null,
          ),
          const SizedBox(height: 10),
        ],
        const SizedBox(height: 6),
        const NoteCard(icon: '✏️', child: Text('Show your work: add the ones, regroup if you need to, then add the tens.')),
      ],
    );
  }
}

class _FallingCard extends StatelessWidget {
  const _FallingCard({
    required this.controller,
    required this.value,
    required this.laneWidth,
    required this.left,
    required this.phaseOffset,
    required this.selected,
    required this.onTap,
  });

  final AnimationController controller;
  final int value;
  final double laneWidth;
  final double left;
  final double phaseOffset;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final t = (controller.value + phaseOffset) % 1.0;
        final y = -kFallingCardHeight + t * (kFallingTrackHeight + kFallingCardHeight - kFallingGroundOffset);
        return Positioned(
          left: left,
          top: y,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: Container(
              width: laneWidth,
              height: kFallingCardHeight,
              decoration: BoxDecoration(
                color: selected ? const Color(0xFFFFD93D) : Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: selected ? NumoraUI.yellowDark : NumoraUI.blueDark, width: 3),
                boxShadow: const [BoxShadow(color: Color(0x330B3C5D), blurRadius: 6, offset: Offset(0, 3))],
              ),
              alignment: Alignment.center,
              child: Semantics(
                label: 'Card $value',
                child: Text('$value', style: const TextStyle(color: NumoraUI.text, fontSize: 26, fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        );
      },
    );
  }
}

