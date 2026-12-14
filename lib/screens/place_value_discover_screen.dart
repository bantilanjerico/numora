import 'dart:async';
import 'package:flutter/material.dart';
import '../navigation/routes.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/leave_guard.dart';
import '../widgets/speech_bubble.dart';

/// Session 1, Stage 1 — DISCOVER: meet the hundreds, tens and ones rooms.
class PlaceValueDiscoverScreen extends StatefulWidget {
  const PlaceValueDiscoverScreen({super.key});

  @override
  State<PlaceValueDiscoverScreen> createState() => _PlaceValueDiscoverScreenState();
}

class _PlaceValueDiscoverScreenState extends State<PlaceValueDiscoverScreen> {
  int _screen = 0; // 0 rooms, 1: 352 visits, 2: 222, 3: regroup

  // Screen 1 state
  final Set<int> _tappedRooms = {}; // 0=H, 1=T, 2=O

  // Screen 2 state
  final Set<int> _placed = {};
  bool _expandedShown = false;

  // Screen 3 state
  final Set<int> _revealed = {};

  // Screen 4 state (regroup animation)
  int _regroupPhase = 0; // 0..4
  Timer? _regroupTimer;

  @override
  void dispose() {
    _regroupTimer?.cancel();
    super.dispose();
  }

  void _startRegroup() {
    _regroupTimer?.cancel();
    setState(() => _regroupPhase = 1);
    _regroupTimer = Timer.periodic(const Duration(milliseconds: 750), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _regroupPhase++);
      if (_regroupPhase >= 5) timer.cancel();
    });
  }

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      icon: '🏠',
      title: 'Place Value House',
      subtitle: 'Discover the three rooms',
      tint: const Color(0xFFE8A33D),
      onBack: () async {
        final leave = await LeaveGuard.confirm(context, title: 'Leave Place Value House?', message: 'Your lesson progress in this run will not be saved.');
        if (leave && context.mounted) Navigator.pop(context);
      },
      child: Padding(
        padding: const EdgeInsets.only(top: 8),
        child: switch (_screen) {
          0 => _buildRooms(context),
          1 => _build352(context),
          2 => _build222(context),
          _ => _buildRegroup(context),
        },
      ),
    );
  }

  Widget _room({required int index, required String name, required String color, required int blocks, required bool tappable, required VoidCallback? onTap}) {
    const roomColors = [Color(0xFFE74C3C), Color(0xFF3498DB), Color(0xFF2ECC71)];
    final filled = _tappedRooms.contains(index) || !tappable;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: filled ? roomColors[index].withValues(alpha: 0.16) : const Color(0xFFF5F9FF),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: filled ? roomColors[index] : NumoraUI.cardBorder, width: 3),
        ),
        child: Column(
          children: [
            Text(name, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
            const SizedBox(height: 6),
            Wrap(
              spacing: 2,
              children: [for (var i = 0; i < blocks; i++) const Text('🧱', style: TextStyle(fontSize: 18))],
            ),
            const SizedBox(height: 4),
            Text(filled ? 'Open!' : 'Tap to fill', style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700, fontSize: 12)),
          ],
        ),
      ),
    );
  }

  Widget _buildRooms(BuildContext context) {
    final allTapped = _tappedRooms.length >= 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Row(
          children: [NumoraOwlAvatar(), SizedBox(width: 10), Expanded(child: SpeechBubble(child: Text('Hi! I am Tala the Owl. Every number lives in a house with three rooms!')))],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _room(index: 0, name: 'HUNDREDS', color: '#E74C3C', blocks: 4, tappable: true, onTap: () => setState(() => _tappedRooms.add(0)))),
            const SizedBox(width: 8),
            Expanded(child: _room(index: 1, name: 'TENS', color: '#3498DB', blocks: 4, tappable: true, onTap: () => setState(() => _tappedRooms.add(1)))),
            const SizedBox(width: 8),
            Expanded(child: _room(index: 2, name: 'ONES', color: '#2ECC71', blocks: 4, tappable: true, onTap: () => setState(() => _tappedRooms.add(2)))),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14), border: Border.all(color: NumoraUI.cardBorderBlue)),
          child: const Text('300 + 40 + 6 = 346', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.text, fontSize: 22, fontWeight: FontWeight.w800)),
        ),
        const SizedBox(height: 14),
        GameButton(label: "Next →", onPressed: allTapped ? () => setState(() => _screen = 1) : null, color: NumoraUI.green, darkColor: NumoraUI.greenDark),
      ],
    );
  }

  Widget _build352(BuildContext context) {
    final allPlaced = _placed.length == 3;
    if (allPlaced && !_expandedShown) {
      Timer(const Duration(milliseconds: 600), () {
        if (mounted) setState(() => _expandedShown = true);
      });
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SpeechBubble(child: Text('Now the number 352 visits the house. Tap the right room for each digit!')),
        const SizedBox(height: 12),
        const Center(child: Text('352', style: TextStyle(color: NumoraUI.text, fontSize: 84, fontWeight: FontWeight.w800, letterSpacing: 8))),
        const SizedBox(height: 12),
        _placeButton('3 → Hundreds', 0),
        const SizedBox(height: 8),
        _placeButton('5 → Tens', 1),
        const SizedBox(height: 8),
        _placeButton('2 → Ones', 2),
        const SizedBox(height: 12),
        if (_expandedShown)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(color: NumoraUI.cheerBg, borderRadius: BorderRadius.circular(14), border: Border.all(color: NumoraUI.cheerBorder, width: 2)),
            child: const Text('300 + 50 + 2 = 352\nEach digit has a home!', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.cheerText, fontWeight: FontWeight.w800, fontSize: NumoraType.body, height: 1.4)),
          ),
        const SizedBox(height: 12),
        GameButton(label: 'Next →', onPressed: _expandedShown ? () => setState(() => _screen = 2) : null, color: NumoraUI.green, darkColor: NumoraUI.greenDark),
      ],
    );
  }

  Widget _placeButton(String label, int index) {
    final placed = _placed.contains(index);
    return GameButton(
      label: placed ? '✓ $label' : label,
      onPressed: placed ? null : () => setState(() => _placed.add(index)),
      color: placed ? NumoraUI.cheerBg : Colors.white,
      darkColor: NumoraUI.cardBorder,
      textColor: placed ? NumoraUI.cheerText : NumoraUI.text,
      fontSize: 18,
      minHeight: 52,
    );
  }

  Widget _build222(BuildContext context) {
    final cards = [
      (index: 0, title: '2 hundreds = 200', tint: const Color(0xFFFDE7E7)),
      (index: 1, title: '2 tens = 20', tint: const Color(0xFFE1F1FC)),
      (index: 2, title: '2 ones = 2', tint: const Color(0xFFEAFBF0)),
    ];
    final allRevealed = _revealed.length == 3;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SpeechBubble(child: Text('Look at 222! Same digit, three different homes. Tap each card.')),
        const SizedBox(height: 12),
        for (final card in cards) ...[
          GestureDetector(
            onTap: () => setState(() => _revealed.add(card.index)),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: _revealed.contains(card.index) ? card.tint : const Color(0xFFEDF1F5),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _revealed.contains(card.index) ? NumoraUI.blueDark : NumoraUI.cardBorder, width: 2),
              ),
              child: Text(
                _revealed.contains(card.index) ? card.title : '❓ Tap me!',
                textAlign: TextAlign.center,
                style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.heading),
              ),
            ),
          ),
          const SizedBox(height: 10),
        ],
        const NoteCard(icon: '🔑', child: Text('Key idea: The place of a digit tells its value.')),
        const SizedBox(height: 12),
        GameButton(label: 'Next →', onPressed: allRevealed ? () {
          setState(() => _screen = 3);
          _startRegroup();
        } : null, color: NumoraUI.green, darkColor: NumoraUI.greenDark),
      ],
    );
  }

  Widget _buildRegroup(BuildContext context) {
    final ready = _regroupPhase >= 5;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SpeechBubble(child: Text('Ones room is full at 9! Watch what happens when one more one arrives…')),
        const SizedBox(height: 14),
        // Ones: overfilled at 10
        NumoraCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Step 1 · Ones room fills up', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800)),
              const SizedBox(height: 6),
              Wrap(spacing: 3, children: [for (var i = 0; i < 10; i++) const Text('🟢', style: TextStyle(fontSize: 20))]),
              if (_regroupPhase >= 2) const Text('10 ones join together!', style: TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800)),
            ],
          ),
        ),
        const SizedBox(height: 10),
        if (_regroupPhase >= 3)
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Step 2 · They become ONE ten', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('🔵', style: TextStyle(fontSize: 40)),
                Text('1 ten! And the Ones room starts again from 0.', style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        const SizedBox(height: 10),
        if (_regroupPhase >= 4)
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Step 3 · Ten rods make ONE hundred', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                const Text('🔴', style: TextStyle(fontSize: 40)),
                const Text('10 tens join together and become 1 hundred!', style: TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        const SizedBox(height: 16),
        if (ready)
          GameButton(
            label: "I'm ready to explore!",
            onPressed: () => Navigator.pushReplacementNamed(context, NumoraRoutes.placeValueExplore),
            color: NumoraUI.green,
            darkColor: NumoraUI.greenDark,
            fontSize: 20,
          )
        else
          const Center(child: Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator())),
      ],
    );
  }
}

/// Tala the Owl — a simple owl face widget for the discover screens.
class NumoraOwlAvatar extends StatelessWidget {
  const NumoraOwlAvatar({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 58,
      height: 58,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: Color(0xFF8B5A2B)),
      alignment: Alignment.center,
      child: const Text('🦉', style: TextStyle(fontSize: 34)),
    );
  }
}
