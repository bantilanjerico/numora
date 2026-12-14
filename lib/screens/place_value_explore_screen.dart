import 'dart:async';
import 'package:flutter/material.dart';
import '../games/place_value_explore_state.dart';
import '../navigation/routes.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/leave_guard.dart';
import '../widgets/speech_bubble.dart';

/// Session 1, Stage 2 — EXPLORE: free-build with guided missions.
class PlaceValueExploreScreen extends StatefulWidget {
  const PlaceValueExploreScreen({super.key});

  @override
  State<PlaceValueExploreScreen> createState() => _PlaceValueExploreScreenState();
}

class _PlaceValueExploreScreenState extends State<PlaceValueExploreScreen> {
  final PlaceValueExploreState _state = PlaceValueExploreState();
  int _mission = 1; // 1..3
  int _starCards = 0;
  bool _journalOpen = false;
  bool _lensOpen = false;
  String? _reflectionFeedback;
  bool? _reflectionCorrect;

  // Regroup animation ("10 ones make 1 ten!") + friendly explanation.
  int? _regroupFlashRoom;
  Timer? _flashTimer;
  String? _explainMsg;
  Timer? _explainTimer;

  @override
  void dispose() {
    _flashTimer?.cancel();
    _explainTimer?.cancel();
    super.dispose();
  }

  int get _hundreds => _state.hundreds;
  int get _tens => _state.tens;
  int get _ones => _state.ones;
  int get _total => _state.total;

  static const _reflectionQuestions = {
    1: (question: 'What happened to the Ones room?', correctIndex: 0, options: ['The ten ones became one ten', 'The ones disappeared', 'Nothing happened']),
    2: (question: 'How many tens make 1 hundred?', correctIndex: 1, options: ['9', '10', '100']),
    3: (question: 'In 205, why is the tens room empty?', correctIndex: 0, options: ['Zero tens — it is 2 hundreds and 5 ones', 'The tens were hidden', 'It is a mistake']),
  };

  void _change(int room, int delta) {
    final event = _state.change(room, delta);
    setState(() {
      // Rebuild on every tap: the room digits and Total move even without a regroup.
      if (event == null) return;
      _regroupFlashRoom = event.room;
      if (event.messages.isNotEmpty) _explainMsg = event.messages.join(' ');
    });
    if (event == null) return;
    _startFlashTimer();
    if (event.messages.isNotEmpty) _startExplainTimer();
  }

  /// Pulse the room that just received a regroup, so the transition is visible.
  void _startFlashTimer() {
    _flashTimer?.cancel();
    _flashTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _regroupFlashRoom = null);
    });
  }

  /// Show a friendly explanation of the regroup, e.g. "10 ones make 1 ten!".
  void _startExplainTimer() {
    _explainTimer?.cancel();
    _explainTimer = Timer(const Duration(milliseconds: 2600), () {
      if (!mounted) return;
      setState(() => _explainMsg = null);
    });
  }

  void _reset() {
    _flashTimer?.cancel();
    _explainTimer?.cancel();
    setState(() {
      _state.reset();
      _regroupFlashRoom = null;
      _explainMsg = null;
    });
  }

  void _checkMission() {
    final missionDone = switch (_mission) {
      1 => _state.regrouped && _state.ones == 0 && _state.tens >= 1,
      2 => _state.regrouped && _state.hundreds >= 1 && _state.tens == 0,
      _ => _state.total == 205,
    };
    if (!missionDone) {
      setState(() {
        _reflectionFeedback = 'Not yet — keep trying!';
        _reflectionCorrect = false;
      });
      return;
    }
    // Reflection question.
    final reflection = _reflectionQuestions[_mission]!;
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(reflection.question),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < reflection.options.length; i++)
              ListTile(
                title: Text(reflection.options[i]),
                onTap: () {
                  Navigator.of(context).pop();
                  _answerReflection(i == reflection.correctIndex);
                },
              ),
          ],
        ),
      ),
    );
  }

  void _answerReflection(bool correct) {
    setState(() {
      _reflectionCorrect = correct;
      _reflectionFeedback = correct ? 'Correct! Star card earned! ⭐' : 'Good try. Keep exploring!';
      if (correct) {
        _starCards = (_starCards + 1).clamp(0, 3);
        if (_mission < 3) _mission++;
        _state.regrouped = false;
        if (_starCards >= 3) _journalOpen = true;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      icon: '🔍',
      title: 'Place Value Explore',
      subtitle: 'Build with blocks · Mission $_mission of 3',
      tint: NumoraUI.blueDark,
      onBack: () async {
        final leave = await LeaveGuard.confirm(context, title: 'Leave the Playground?', message: 'Your blocks and star cards in this run will not be saved.');
        if (leave && context.mounted) Navigator.pop(context);
      },
      headerRight: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Magic Lens',
            icon: const Icon(Icons.zoom_in_rounded, color: NumoraUI.blueDark),
            onPressed: () => setState(() => _lensOpen = true),
          ),
          IconButton(
            tooltip: 'Reset',
            icon: const Icon(Icons.refresh_rounded, color: NumoraUI.blueDark),
            onPressed: _reset,
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  for (var i = 0; i < 3; i++) _starCard(i < _starCards),
                  Expanded(
                    child: Text(
                      'Total: $_total',
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.heading),
                    ),
                  ),
                ],
              ),
              if (_explainMsg != null) ...[
                Container(
                  margin: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: NumoraUI.cheerBg, borderRadius: BorderRadius.circular(12), border: Border.all(color: NumoraUI.cheerBorder, width: 2)),
                  child: Text(_explainMsg!, textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.cheerText, fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 10),
              SpeechBubble(
                child: Text(switch (_mission) {
                  1 => 'Fill the Ones room to 9… then tap + one more time!',
                  2 => 'Now fill the Tens room to 9… then tap + one more time!',
                  _ => 'Build the number 205.',
                }),
              ),
              const SizedBox(height: 14),
              _roomRow('HUNDREDS', _hundreds, const Color(0xFFE74C3C), 0),
              const SizedBox(height: 8),
              _roomRow('TENS', _tens, const Color(0xFF3498DB), 1),
              const SizedBox(height: 8),
              _roomRow('ONES', _ones, const Color(0xFF2ECC71), 2),
              const SizedBox(height: 12),
              // Expanded form
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: NumoraUI.cardBorderBlue)),
                  child: Text(
                    '${_hundreds * 100} + ${_tens * 10} + $_ones = $_total',
                    textAlign: TextAlign.center,
                    maxLines: 4,
                    style: const TextStyle(color: NumoraUI.text, fontSize: 20, fontWeight: FontWeight.w800),
                  ),
              ),
              const SizedBox(height: 12),
              GameButton(label: 'Check my work', onPressed: _checkMission, color: NumoraUI.blue, darkColor: NumoraUI.blueDark),
              if (_reflectionFeedback != null) ...[
                const SizedBox(height: 10),
                CheerCard(icon: _reflectionCorrect == true ? '⭐' : '💡', child: Text(_reflectionFeedback!)),
              ],
            ],
          ),
          if (_lensOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: () => setState(() => _lensOpen = false),
                child: Container(
                  color: NumoraGame.dim,
                  alignment: Alignment.center,
                  child: Container(
                    margin: const EdgeInsets.all(28),
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(NumoraGame.cardRadius)),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text('🔍 Magic Lens', style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.heading, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 12),
                        _lensRow('Hundreds', _hundreds, _hundreds * 100, const Color(0xFFE74C3C)),
                        const SizedBox(height: 8),
                        _lensRow('Tens', _tens, _tens * 10, const Color(0xFF3498DB)),
                        const SizedBox(height: 8),
                        _lensRow('Ones', _ones, _ones, const Color(0xFF2ECC71)),
                        const SizedBox(height: 12),
                        Text('${_hundreds * 100} + ${_tens * 10} + $_ones = $_total', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                        const SizedBox(height: 10),
                        const Text('Tap anywhere to close', style: TextStyle(color: NumoraUI.mutedText, fontSize: NumoraType.tiny)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (_journalOpen)
            Positioned.fill(
              child: Container(
                color: NumoraGame.dim,
                alignment: Alignment.center,
                child: Container(
                  margin: const EdgeInsets.all(28),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(NumoraGame.cardRadius)),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('📓', style: TextStyle(fontSize: 54)),
                      const Text('Discovery Journal', style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.title, fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      const Text('Three star cards collected!\nYou understand hundreds, tens and ones.', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.softText, height: 1.4)),
                      const SizedBox(height: 14),
                      GameButton(
                        label: 'Next → Practice',
                        onPressed: () => Navigator.pushReplacementNamed(context, NumoraRoutes.placeValuePractice),
                        color: NumoraUI.green,
                        darkColor: NumoraUI.greenDark,
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _lensRow(String label, int digit, int value, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14), border: Border.all(color: color, width: 2)),
      child: Row(
        children: [
          SizedBox(width: 80, child: Text(label.toUpperCase(), style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 12))),
          Text('$digit', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 26)),
          const Spacer(),
          Text('= $value', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
        ],
      ),
    );
  }

  Widget _starCard(bool filled) => Container(
        margin: const EdgeInsets.only(right: 6),
        width: 40,
        height: 52,
        decoration: BoxDecoration(
          color: filled ? const Color(0xFFFFD93D) : const Color(0xFFEDF1F5),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: filled ? NumoraUI.yellowDark : NumoraUI.cardBorder, width: 2),
        ),
        alignment: Alignment.center,
        child: Text(filled ? '⭐' : '?', style: TextStyle(fontSize: 22, color: filled ? null : NumoraUI.faintText)),
      );

  Widget _roomRow(String name, int count, Color color, int room) {
    final pulsing = _regroupFlashRoom == room;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      padding: EdgeInsets.all(pulsing ? 14 : 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: pulsing ? 0.34 : 0.12),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: pulsing ? 5 : 2),
      ),
      child: Row(
        children: [
          SizedBox(width: 86, child: Text(name, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 12))),
          Row(
            children: [
              IconButton(onPressed: () => _change(room, -1), icon: const Icon(Icons.remove_circle_outline, color: NumoraUI.red), iconSize: 32),
              SizedBox(width: 40, child: Center(child: Text('$count', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: NumoraUI.text)))),
              IconButton(onPressed: () => _change(room, 1), icon: const Icon(Icons.add_circle_outline, color: NumoraUI.green), iconSize: 32),
            ],
          ),
          Expanded(
            child: Text(
              '🧱' * count,
              style: const TextStyle(fontSize: 12, color: NumoraUI.text),
              maxLines: 2,
              softWrap: true,
            ),
          ),
        ],
      ),
    );
  }
}
