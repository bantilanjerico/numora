import 'package:flutter/material.dart';
import '../navigation/routes.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/leave_guard.dart';

/// Session 2, Stage 2 — EXPLORE: drag-and-build style construction of 243
/// (implemented with block-bank buttons, like the reference app).
class BuildTheNumberExploreScreen extends StatefulWidget {
  const BuildTheNumberExploreScreen({super.key});

  @override
  State<BuildTheNumberExploreScreen> createState() => _BuildTheNumberExploreScreenState();
}

class _BuildTheNumberExploreScreenState extends State<BuildTheNumberExploreScreen> {
  static const _target = 243;
  int _hundreds = 0;
  int _tens = 0;
  int _ones = 0;
  bool? _correct;

  int get _total => _hundreds * 100 + _tens * 10 + _ones;

  void _addBlock(int room) {
    setState(() {
      if (room == 0 && _hundreds < 2) _hundreds++;
      if (room == 1 && _tens < 4) _tens++;
      if (room == 2 && _ones < 3) _ones++;
      _correct = null;
    });
  }

  void _removeBlock(int room) {
    setState(() {
      if (room == 0 && _hundreds > 0) _hundreds--;
      if (room == 1 && _tens > 0) _tens--;
      if (room == 2 && _ones > 0) _ones--;
      _correct = null;
    });
  }

  void _reset() => setState(() {
        _hundreds = 0;
        _tens = 0;
        _ones = 0;
        _correct = null;
      });

  void _check() => setState(() => _correct = _total == _target);

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      icon: '🧱',
      title: 'Build the Number',
      subtitle: 'Drag the correct blocks to build 243',
      tint: const Color(0xFF63C356),
      onBack: () async {
        final leave = await LeaveGuard.confirm(context, title: 'Leave the lesson?', message: 'Your block placement will not be saved.');
        if (leave && context.mounted) Navigator.pop(context);
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(child: Text('$_target', style: TextStyle(color: NumoraUI.text, fontSize: 72, fontWeight: FontWeight.w800, letterSpacing: 6))),
          const SizedBox(height: 12),
          _container('HUNDREDS (needs 2)', _hundreds, 0, const Color(0xFFE74C3C)),
          const SizedBox(height: 8),
          _container('TENS (needs 4)', _tens, 1, const Color(0xFF3498DB)),
          const SizedBox(height: 8),
          _container('ONES (needs 3)', _ones, 2, const Color(0xFF2ECC71)),
          const SizedBox(height: 12),
          const Text('Block bank', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny, letterSpacing: 1.2)),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(child: GameButton(label: '+100', onPressed: () => _addBlock(0), color: const Color(0xFFE74C3C), darkColor: const Color(0xFFC0392B), fontSize: 17, minHeight: 50)),
              const SizedBox(width: 8),
              Expanded(child: GameButton(label: '+10', onPressed: () => _addBlock(1), color: const Color(0xFF3498DB), darkColor: const Color(0xFF21618C), fontSize: 17, minHeight: 50)),
              const SizedBox(width: 8),
              Expanded(child: GameButton(label: '+1', onPressed: () => _addBlock(2), color: const Color(0xFF2ECC71), darkColor: const Color(0xFF1E8449), fontSize: 17, minHeight: 50)),
            ],
          ),
          const SizedBox(height: 10),
          Text('$_hundreds hundreds · $_tens tens · $_ones ones  →  $_total', textAlign: TextAlign.center, style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          if (_correct != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: _correct! ? NumoraUI.cheerBg : NumoraUI.tipBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: _correct! ? NumoraUI.cheerBorder : NumoraUI.tipBorder, width: 2),
              ),
              child: Text(
                _correct! ? 'Excellent! 2 + 4 + 3 makes 243!' : 'Almost! Count the blocks again.',
                textAlign: TextAlign.center,
                style: TextStyle(color: _correct! ? NumoraUI.cheerText : NumoraUI.text, fontWeight: FontWeight.w800),
              ),
            ),
          const SizedBox(height: 12),
          GameButton(label: 'Check', onPressed: _check, color: NumoraUI.blue, darkColor: NumoraUI.blueDark),
          const SizedBox(height: 8),
          GameButton(label: 'Clear blocks', onPressed: _reset, color: NumoraUI.orange, darkColor: const Color(0xFFE8590C), fontSize: 16, minHeight: 46),
          const SizedBox(height: 10),
          if (_correct == true)
            GameButton(label: 'Next → Simulate', onPressed: () => Navigator.pushReplacementNamed(context, NumoraRoutes.buildSimulate), color: NumoraUI.green, darkColor: NumoraUI.greenDark)
          else if (_correct == false)
            GameButton(label: 'Try again', onPressed: _reset, color: NumoraUI.orange, darkColor: const Color(0xFFE8590C)),
        ],
      ),
    );
  }

  Widget _container(String label, int count, int room, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(color: color.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(16), border: Border.all(color: color, width: 2)),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 12))),
          IconButton(onPressed: () => _removeBlock(room), icon: const Icon(Icons.remove_circle_outline)),
          Text('$count', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: NumoraUI.text)),
          IconButton(onPressed: () => _addBlock(room), icon: const Icon(Icons.add_circle_outline)),
        ],
      ),
    );
  }
}
