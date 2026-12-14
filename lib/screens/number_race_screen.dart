import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:provider/provider.dart';
import '../core/accounts.dart';
import '../core/levels.dart';
import '../core/progress.dart';
import '../core/progression.dart';
import '../core/sound.dart';
import '../games/race_engine.dart';
import '../games/session_attempt.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/hud.dart';
import '../widgets/music_toggle.dart';
import '../widgets/leave_guard.dart';
import '../widgets/modals.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/particle_burst.dart';
import '../widgets/number_backdrop.dart';

enum _RaceState { ready, racing, paused, over, finished }

/// Session 7 — NUMBER RACE. Solve each gate to open it and reach the
/// finish line. Gate scoring: 10 first try, 5 second, 0 after that.
class NumberRaceScreen extends StatefulWidget {
  const NumberRaceScreen({super.key});

  @override
  State<NumberRaceScreen> createState() => _NumberRaceScreenState();
}

class _NumberRaceScreenState extends State<NumberRaceScreen> with SingleTickerProviderStateMixin {
  static const double _carWidth = 64;
  static const double _carHeight = 34;
  static const double _carBottom = 41;

  _RaceState _state = _RaceState.ready;
  String _levelId = 'easy';
  Map<String, dynamic> _data = Accounts.emptyData();
  late RaceSession _session;
  SessionAttempt? _attempt;
  double _carX = 0;
  int _lives = 5;
  int _score = 0;
  int _coins = 0;
  int _flags = 0; // checkpoint flags: every 3rd gate (gates 3 and 6 are CPs)
  int _wrongCount = 0;
  int _burst = 0;
  int _activeGate = -1; // index of the gate currently stopping the car
  int _timeMs = 0;
  bool _finishing = false;
  int? _picked;
  bool? _feedbackCorrect;
  DateTime _startedAt = DateTime.now();

  Ticker? _ticker;
  Duration _lastTick = Duration.zero;

  @override
  void initState() {
    super.initState();
    _session = RaceSession.fromGates(const [], levelId: 'easy');
    WidgetsBinding.instance.addPostFrameCallback((_) => _configure());
  }

  Future<void> _configure() async {
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map && args['level'] is String && kLevels[args['level']] != null) {
      _levelId = args['level'] as String;
    }
    final username = context.read<AppState>().username;
    var data = Accounts.emptyData();
    if (username.isNotEmpty) {
      data = await Accounts.getAccountData(username);
      if (!isActivityLevelUnlocked(data, 'numberRace', _levelId)) {
        _levelId = 'easy';
      }
    }
    final resumed = await SessionAttempt.resume(
      username: username,
      activityId: 'numberRace',
      levelId: _levelId,
    );
    if (!mounted) return;
    setState(() {
      _data = data;
      if (resumed != null) _adopt(resumed);
    });
  }

  void _adopt(SessionAttempt attempt) {
    final gates = <RaceGate>[
      for (var i = 0; i < attempt.items.length; i++)
        RaceGate(
          index: i,
          a: (attempt.items[i].data['a'] as num).toInt(),
          b: (attempt.items[i].data['b'] as num).toInt(),
          options: [for (final value in attempt.items[i].data['options'] as List) (value as num).toInt()],
        )..opened = i < attempt.index,
    ];
    _attempt = attempt;
    _levelId = attempt.levelId;
    _session = RaceSession.fromGates(gates, levelId: _levelId);
    _lives = attempt.lives;
    _score = attempt.score;
    _wrongCount = attempt.wrong;
    _coins = (attempt.extra['coins'] as num?)?.toInt() ?? 0;
    _flags = (attempt.extra['flags'] as num?)?.toInt() ?? 0;
    _timeMs = (attempt.extra['time_ms'] as num?)?.toInt() ?? 0;
    _startedAt = attempt.startedAt;
    _picked = null;
    _feedbackCorrect = null;
    _finishing = false;
    _state = _RaceState.racing;
    if (attempt.index < gates.length) {
      _activeGate = attempt.index;
      _carX = (gates[attempt.index].stopX - _carWidth / 2).clamp(0, double.infinity);
    } else {
      _activeGate = -1;
      _carX = kRaceFinishX - _carWidth / 2;
    }
    _startTicker();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    super.dispose();
  }

  Future<void> _startRace() async {
    final username = context.read<AppState>().username;
    final attempt = await SessionAttempt.start(
      username: username,
      activityId: 'numberRace',
      levelId: _levelId,
    );
    final gates = <RaceGate>[
      for (var i = 0; i < attempt.items.length; i++)
        RaceGate(
          index: i,
          a: (attempt.items[i].data['a'] as num).toInt(),
          b: (attempt.items[i].data['b'] as num).toInt(),
          options: [for (final value in attempt.items[i].data['options'] as List) (value as num).toInt()],
        ),
    ];
    if (!mounted) return;
    setState(() {
      _attempt = attempt;
      _session = RaceSession.fromGates(gates, levelId: _levelId);
      _carX = 0;
      _lives = 5;
      _score = 0;
      _coins = 0;
      _flags = 0;
      _wrongCount = 0;
      _activeGate = -1;
      _timeMs = 0;
      _picked = null;
      _feedbackCorrect = null;
      _finishing = false;
      _state = _RaceState.racing;
      _startedAt = attempt.startedAt;
    });
    SoundService.instance.playStart();
    _startTicker();
  }

  void _startTicker() {
    _ticker?.dispose();
    _lastTick = Duration.zero;
    _ticker = createTicker(_onTick)..start();
  }

  void _stopTicker() {
    _ticker?.stop();
    _ticker?.dispose();
    _ticker = null;
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero ? 0.0 : (elapsed - _lastTick).inMicroseconds / 1000000.0;
    _lastTick = elapsed;
    if (_state != _RaceState.racing) return;
    setState(() {
      _timeMs += (dt * 1000).round();
      final speed = _currentSpeed();
      // The car only drives when no gate is active AND no answer is pending.
      // A wrong or tapped answer can never move the car past its gate.
      if (_activeGate < 0 && _picked == null) {
        _carX += speed * dt;
        _checkGateStops();
        _checkFinishLine();
      }
    });
  }

  double _currentSpeed() {
    // Boost after a correct answer / slow after a wrong one, tracked via wall clock.
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now < _boostUntilMs) return 440;
    if (now < _slowUntilMs) return 110;
    return 265;
  }

  int get _boostUntilMs => _boostMs;
  int _boostMs = 0;
  int get _slowUntilMs => _slowMs;
  int _slowMs = 0;

  void _checkGateStops() {
    for (final gate in _session.gates) {
      if (gate.opened) continue;
      final stop = gate.stopX.toDouble();
      if (_carX + _carWidth / 2 >= stop) {
        _carX = stop - _carWidth / 2;
        _activeGate = gate.index;
        break;
      }
    }
  }

  void _checkFinishLine() {
    if (_session.allOpened && _carX + _carWidth / 2 >= kRaceFinishX) {
      _carX = kRaceFinishX - _carWidth / 2;
      _finishRace();
    }
  }

  void _answer(int value) {
    if (_activeGate < 0 || _picked != null) return;
    final result = _session.answer(_activeGate, value);
    if (result.correct) {
      setState(() {
        _picked = value;
        _feedbackCorrect = true;
        _score += result.points;
        _coins += 1;
        if (_activeGate > 0 && _activeGate % 10 == 0) _flags++; // checkpoint every 10 gates
        _boostMs = DateTime.now().millisecondsSinceEpoch + 2500;
        _slowMs = 0;
        _burst++;
      });
      final attempt = _attempt;
      if (attempt != null) {
        attempt.advance();
        attempt
          ..score = _score
          ..correct = _session.openedCount
          ..wrong = _wrongCount
          ..lives = _lives
          ..extra['coins'] = _coins
          ..extra['flags'] = _flags
          ..extra['time_ms'] = _timeMs
          ..save();
      }
      SoundService.instance.playCorrect(context.read<AppState>().language);
      Future<void>.delayed(const Duration(milliseconds: 650), () {
        if (!mounted) return;
        setState(() {
          _activeGate = -1;
          _picked = null;
          _feedbackCorrect = null;
        });
        _checkFinishLine();
      });
    } else {
      final remaining = _lives - 1;
      setState(() {
        _lives = remaining < 0 ? 0 : remaining;
        _wrongCount++;
        _picked = value;
        _feedbackCorrect = false;
        _slowMs = DateTime.now().millisecondsSinceEpoch + 1600;
        _boostMs = 0;
        _carX = (_carX - 46).clamp(0, double.infinity);
      });
      _attempt
        ?..lives = _lives
        ..wrong = _wrongCount
        ..save();
      SoundService.instance.playWrong(context.read<AppState>().language);
      if (_lives <= 0) {
        setState(() => _state = _RaceState.over);
        _stopTicker();
        _attempt?.discard();
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) {
            GameOverModal.show(context, onRetry: _handleRetry, onLeave: _handleLeave);
          }
        });
      }
      Future<void>.delayed(const Duration(milliseconds: 700), () {
        if (mounted && _lives > 0) {
          setState(() {
            _picked = null;
            _feedbackCorrect = null;
          });
        }
      });
    }
  }

  void _handleRetry() {
    Navigator.of(context).pop(); // close dialog
    _startRace();
  }

  void _handleLeave() {
    Navigator.of(context).pop(); // close dialog
    Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false);
  }

  Future<void> _finishRace() async {
    if (_finishing) return;
    _stopTicker();
    setState(() {
      _finishing = true;
      _state = _RaceState.finished;
    });
    final username = context.read<AppState>().username;
    final result = RaceResult(
      stars: raceStars(_score),
      score: _score,
      correct: _session.openedCount,
      wrong: _wrongCount,
      total: _session.total,
      timeSeconds: (_timeMs / 1000).round(),
      completed: _session.allOpened,
    );
    final finish = await finishActivity(
      username: username,
      activityId: 'numberRace',
      stars: result.stars,
      score: result.score,
      level: _levelId,
      total: result.total,
      correct: result.correct,
      livesRemaining: _lives,
      startedAt: _startedAt,
      completedAt: DateTime.now(),
    );
    await _attempt?.discard();
    if (!mounted) return;
    context.read<AppState>().bumpAccountData();
    final secs = (_timeMs / 1000).round();
    Navigator.pushReplacementNamed(context, NumoraRoutes.rewards, arguments: {
      'activityId': 'numberRace',
      'stars': finish.stars,
      'xp': finish.xp,
      'score': result.score,
      'newBest': finish.newBest,
      'firstTime': finish.firstTime,
      'level': _levelId,
      'extras': [
        {'label': '🎯 Score', 'value': '${result.score}'},
        {'label': '⭐ Stars', 'value': '${result.stars}'},
        {'label': '🪙 Coins', 'value': '$_coins'},
        {'label': '🏁 Race time', 'value': '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}'},
      ],
    });
  }

  void _togglePause() {
    setState(() {
      if (_state == _RaceState.racing) {
        _state = _RaceState.paused;
      } else if (_state == _RaceState.paused) {
        _state = _RaceState.racing;
      }
    });
    _attempt
      ?..extra['time_ms'] = _timeMs
      ..extra['coins'] = _coins
      ..extra['flags'] = _flags
      ..save();
  }

  @override
  Widget build(BuildContext context) {
    final racing = _state == _RaceState.racing;
    return LeaveGuard(
      inProgress: racing,
      child: Scaffold(
        body: Stack(
          children: [
            const Positioned.fill(child: _SkyBackground()),
            const Positioned.fill(child: NumberBackdrop(variant: 'quiet')),
            SafeArea(
              child: Column(
                children: [
                  _buildHud(context),
                  Expanded(child: _buildTrack(context)),
                  _buildBottomBar(context),
                ],
              ),
            ),
            if (_state == _RaceState.ready) _buildReadyOverlay(context),
            if (_state == _RaceState.paused) _buildPausedOverlay(context),
            if (_state == _RaceState.over) const SizedBox.shrink(),
            Positioned.fill(child: ParticleBurst(fire: _burst, count: 26)),
          ],
        ),
      ),
    );
  }

  Widget _buildHud(BuildContext context) {
    final secs = (_timeMs / 1000).round();
    final timeLabel = '${secs ~/ 60}:${(secs % 60).toString().padLeft(2, '0')}';
    final racingOrPaused = _state == _RaceState.racing || _state == _RaceState.paused;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          BackButtonWidget(onPressed: _leave, size: 44),
          const SizedBox(width: 6),
          const MusicToggle(track: 'challenge'),
          const SizedBox(width: 2),
          if (racingOrPaused) ...[
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    HeartBar(lives: _lives, size: 20),
                    const SizedBox(width: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Gate ${_session.openedCount}/$kRaceQuestions', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 13)),
                        SizedBox(
                          width: 64,
                          child: NumoraProgressBar(value: _session.openedCount / kRaceQuestions, height: 6, fill: const Color(0xFF1C7ED6)),
                        ),
                      ],
                    ),
                    const SizedBox(width: 6),
                    Text('⛳ $_flags/5', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 13)),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          const Spacer(),
          if (racingOrPaused) ...[
            Flexible(
              fit: FlexFit.loose,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('⭐ $_score', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    Text('🪙 $_coins', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 8),
                    Text('⏱️ $timeLabel', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800)),
                    const SizedBox(width: 4),
                    IconButton(icon: Icon(_state == _RaceState.paused ? Icons.play_arrow_rounded : Icons.pause_rounded), onPressed: _togglePause, color: NumoraUI.blueDark),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// All leave paths ask before abandoning the race (like useLeaveGuard).
  Future<void> _requestLeave() async {
    if (_state == _RaceState.racing || _state == _RaceState.paused) {
      final leave = await LeaveGuard.confirm(
        context,
        title: 'Leave the race?',
        message: 'Your race progress is not saved yet. Keep racing or leave.',
      );
      if (!leave || !mounted) return;
    }
    if (mounted) {
      Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false);
    }
  }

  void _leave() => _requestLeave();

  Widget _buildTrack(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final camera = (_carX - width * 0.35).clamp(0.0, (kRaceTrackWidth - width).clamp(0.0, double.infinity));
        return Stack(
          clipBehavior: Clip.hardEdge,
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _TrackPainter(
                  camera: camera,
                  gates: _session.gates,
                  trackWidth: kRaceTrackWidth.toDouble(),
                ),
              ),
            ),
            Positioned(
              left: _carX - camera,
              bottom: _carBottom,
              width: _carWidth,
              height: _carHeight,
              child: Semantics(
                label: 'Racing car',
                child: CustomPaint(painter: const _RacingCarPainter()),
              ),
            ),
            if (_activeGate >= 0)
              Positioned(
                left: 0,
                right: 0,
                top: 12,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                    decoration: BoxDecoration(color: const Color(0xFF1B3257).withValues(alpha: 0.85), borderRadius: BorderRadius.circular(18)),
                    child: Text(
                      'Gate ${_activeGate + 1}:  ${_session.gates[_activeGate].a} + ${_session.gates[_activeGate].b} = ?',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: NumoraType.heading),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final gate = _activeGate >= 0 ? _session.gates[_activeGate] : null;
    if (gate != null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_feedbackCorrect != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  _feedbackCorrect! ? 'Correct! Drive on!' : 'Not quite! Try again.',
                  style: TextStyle(color: _feedbackCorrect! ? NumoraUI.greenDark : NumoraUI.redDark, fontWeight: FontWeight.w800),
                ),
              ),
            Row(
              children: [
                for (final option in gate.options)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: GameButton(
                        label: '$option',
                        onPressed: _picked == null ? () => _answer(option) : null,
                        color: NumoraUI.yellow,
                        darkColor: NumoraUI.yellowDark,
                        textColor: NumoraWorld.ink,
                        fontSize: 22,
                        minHeight: 56,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }
    if (_state == _RaceState.racing) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: const Color(0xFF1C7ED6).withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(NumoraGame.buttonRadius),
            border: Border.all(color: const Color(0xFF1C7ED6), width: 2),
          ),
          alignment: Alignment.center,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🏁', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Text('DRIVING…  Gate ${_session.openedCount} of $kRaceQuestions', style: const TextStyle(color: Color(0xFF1864AB), fontWeight: FontWeight.w800, fontSize: 17)),
              ],
            ),
          ),
        ),
      );
    }
    return const SizedBox(height: 8);
  }

  Widget _buildReadyOverlay(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: NumoraGame.dim,
        alignment: Alignment.center,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: NumoraCard(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Center(child: Text('🏁', style: TextStyle(fontSize: 60))),
                const SizedBox(height: 4),
                const Text('Number Race', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.title, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const SpeechBubble(child: Text('Your car stops at each gate. Solve the sum to open it and drive on to the finish line!')),
                const SizedBox(height: 12),
                for (final levelId in kLevelOrder)
                  _LevelChoice(
                    levelId: levelId,
                    selected: _levelId == levelId,
                    unlocked: isActivityLevelUnlocked(_data, 'numberRace', levelId),
                    onTap: () {
                      // Tapping a level starts the race immediately (RN parity).
                      setState(() => _levelId = levelId);
                      _startRace();
                    },
                  ),
                const SizedBox(height: 14),
                GameButton(label: 'START RACE!', onPressed: _startRace, color: const Color(0xFF1C7ED6), darkColor: const Color(0xFF1864AB), fontSize: 22, minHeight: 60),
                const SizedBox(height: 8),
                TextButton(onPressed: _leave, child: const Text('Back to Menu', style: TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800, decoration: TextDecoration.underline))),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPausedOverlay(BuildContext context) {
    return Positioned.fill(
      child: Container(
        color: NumoraGame.dim,
        alignment: Alignment.center,
        child: NumoraCard(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text('PAUSED', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.heading, fontWeight: FontWeight.w800, letterSpacing: 2)),
              const SizedBox(height: 12),
              GameButton(label: 'Resume', onPressed: _togglePause, color: NumoraUI.green, darkColor: NumoraUI.greenDark),
              const SizedBox(height: 8),
              GameButton(label: 'Restart', onPressed: _startRace, color: NumoraUI.blue, darkColor: NumoraUI.blueDark),
              const SizedBox(height: 8),
              TextButton(onPressed: _leave, child: const Text('Back to Menu', style: TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800, decoration: TextDecoration.underline))),
            ],
          ),
        ),
      ),
    );
  }
}

class _LevelChoice extends StatelessWidget {
  const _LevelChoice({required this.levelId, required this.selected, required this.unlocked, required this.onTap});
  final String levelId;
  final bool selected;
  final bool unlocked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final level = getDifficulty(levelId);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Opacity(
        opacity: unlocked ? 1 : 0.55,
        child: Material(
          color: selected ? const Color(0xFFE1F1FC) : const Color(0xFFF5F9FF),
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            onTap: unlocked ? onTap : null,
            borderRadius: BorderRadius.circular(14),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(14), border: Border.all(color: selected ? NumoraUI.blueDark : NumoraUI.cardBorder, width: 2)),
              child: Row(
                children: [
                  Text(level.icon, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 10),
                  Expanded(child: Text('${level.name} — ${level.formula}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny))),
                  Icon(unlocked ? (selected ? Icons.check_circle : Icons.radio_button_unchecked) : Icons.lock, color: unlocked ? NumoraUI.blueDark : NumoraUI.mutedText),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SkyBackground extends StatelessWidget {
  const _SkyBackground();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFF38B6F0), Color(0xFFBFEAFB), Color(0xFFE6F7E4)]),
      ),
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({required this.camera, required this.gates, required this.trackWidth});

  final double camera;
  final List<RaceGate> gates;
  final double trackWidth;

  @override
  void paint(Canvas canvas, Size size) {
    // Hills
    final hillPaint = Paint()..color = const Color(0xFF8BD97C);
    for (var x = -200.0; x < trackWidth + 400; x += 480) {
      canvas.drawCircle(Offset(x - camera, size.height - 90), 220, hillPaint);
    }

    // Road
    final roadTop = size.height - 120;
    canvas.drawRect(Rect.fromLTWH(0, roadTop, size.width, 120), Paint()..color = const Color(0xFF3D4852));
    canvas.drawRect(Rect.fromLTWH(0, roadTop, size.width, 8), Paint()..color = const Color(0xFFFFD93D));

    // Lane dashes
    final dashPaint = Paint()..color = Colors.white;
    const dashWidth = 46.0;
    for (var x = -(camera % 90); x < size.width; x += 90) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, roadTop + 58, dashWidth, 8), const Radius.circular(4)), dashPaint);
    }

    // Finish line
    final finishX = trackWidth - 30 - camera;
    for (var row = 0; row < 6; row++) {
      for (var col = 0; col < 2; col++) {
        canvas.drawRect(
          Rect.fromLTWH(finishX + col * 14, roadTop + 8 + row * 18, 14, 18),
          Paint()..color = (row + col).isEven ? Colors.white : const Color(0xFF1B3257),
        );
      }
    }

    // Gates: an arch straddling the lane so the car drives through it.
    for (final gate in gates) {
      final x = gate.stopX.toDouble() - camera;
      if (x < -80 || x > size.width + 80) continue;
      final gatePaint = Paint()..color = gate.opened ? const Color(0xFF4CAF50) : const Color(0xFFE74C3C);
      final postRadius = const Radius.circular(4);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x - 44, roadTop - 70, 8, 190), postRadius), gatePaint);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x + 36, roadTop - 70, 8, 190), postRadius), gatePaint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x - 48, roadTop - 86, 92, 18), const Radius.circular(6)),
        Paint()..color = const Color(0xFF1B3257),
      );
      if (gate.opened) {
        final check = Paint()
          ..color = Colors.white
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round;
        final path = Path()
          ..moveTo(x - 10, roadTop - 77)
          ..lineTo(x - 2, roadTop - 69)
          ..lineTo(x + 14, roadTop - 85);
        canvas.drawPath(path, check);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrackPainter oldDelegate) =>
      oldDelegate.camera != camera || oldDelegate.gates.any((g) => g.opened != gates[g.index].opened);
}

class _RacingCarPainter extends CustomPainter {
  const _RacingCarPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(2, h * 0.20, w * 0.20, h * 0.16), const Radius.circular(2)),
      Paint()..color = const Color(0xFF1864AB),
    );

    final body = Path()
      ..moveTo(3, h * 0.48)
      ..lineTo(w * 0.72, h * 0.48)
      ..lineTo(w - 2, h * 0.58)
      ..lineTo(w - 2, h * 0.76)
      ..lineTo(w * 0.70, h * 0.84)
      ..lineTo(3, h * 0.84)
      ..close();
    canvas.drawPath(body, Paint()..color = const Color(0xFFE74C3C));

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.36, h * 0.24, w * 0.32, h * 0.30),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFF1B3257),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w * 0.58, h * 0.27, w * 0.10, h * 0.20),
        const Radius.circular(2),
      ),
      Paint()..color = const Color(0xFF9ED9F7),
    );

    final tyre = Paint()..color = const Color(0xFF14243A);
    final hub = Paint()..color = const Color(0xFFB9C9D6);
    for (final cx in [w * 0.25, w * 0.75]) {
      canvas.drawCircle(Offset(cx, h * 0.82), h * 0.18, tyre);
      canvas.drawCircle(Offset(cx, h * 0.82), h * 0.07, hub);
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w - 7, h * 0.56, 5, 4), const Radius.circular(2)),
      Paint()..color = const Color(0xFFFFD93D),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(3, h * 0.58, 4, 4), const Radius.circular(2)),
      Paint()..color = const Color(0xFF8E1B12),
    );
  }

  @override
  bool shouldRepaint(covariant _RacingCarPainter oldDelegate) => false;
}
