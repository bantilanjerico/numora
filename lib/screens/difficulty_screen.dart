import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/accounts.dart';
import '../core/levels.dart';
import '../core/progression.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/pop_in.dart';

/// Add Numbers level picker (EASY / MEDIUM / HARD), honouring the
/// per-activity unlock ladder.
class DifficultyScreen extends StatefulWidget {
  const DifficultyScreen({super.key});

  @override
  State<DifficultyScreen> createState() => _DifficultyScreenState();
}

class _DifficultyScreenState extends State<DifficultyScreen> {
  Map<String, dynamic> _data = Accounts.emptyData();
  String _activityId = 'addNumbers';

  static const _bestKeys = {'easy': 'bestEasy', 'medium': 'bestMedium', 'hard': 'bestHard'};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map && args['activityId'] is String) _activityId = args['activityId'] as String;
      final username = context.read<AppState>().username;
      if (username.isNotEmpty) {
        final data = await Accounts.getAccountData(username);
        if (mounted) setState(() => _data = data);
      }
    });
  }

  void _startLevel(String levelId) {
    Navigator.pushNamed(context, NumoraRoutes.additionGame, arguments: {'levelId': levelId, 'activityId': _activityId});
  }

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      icon: '➕',
      title: 'Add Numbers',
      subtitle: 'Choose your level',
      tint: NumoraUI.greenDark,
      onBack: () => Navigator.maybePop(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SpeechBubble(child: Text('Pick a level. Easy warms up first!')),
          const SizedBox(height: 14),
          for (var i = 0; i < kLevelOrder.length; i++) ...[
            PopIn(
              delay: Duration(milliseconds: 100 + i * 130),
              child: _LevelCard(
                level: getDifficulty(kLevelOrder[i]),
                best: (_data[_bestKeys[kLevelOrder[i]]] as num?)?.toInt() ?? 0,
                unlocked: isActivityLevelUnlocked(_data, _activityId, kLevelOrder[i]),
                completed: hasCompletedActivityLevel(_data, _activityId, kLevelOrder[i]),
                lockMessage: activityLevelLockMessage(kLevelOrder[i]),
                onTap: () => _startLevel(kLevelOrder[i]),
              ),
            ),
            const SizedBox(height: 12),
          ],
          const NoteCard(icon: '🛡️', child: Text('Hard numbers never go above 1000!')),
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({
    required this.level,
    required this.best,
    required this.unlocked,
    required this.completed,
    required this.lockMessage,
    required this.onTap,
  });

  final DifficultyLevel level;
  final int best;
  final bool unlocked;
  final bool completed;
  final String lockMessage;
  final VoidCallback onTap;

  Color _hex(String hex) {
    var value = hex.replaceFirst('#', '');
    if (value.length == 6) value = 'FF$value';
    return Color(int.parse(value, radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final c1 = _hex(level.colors[0]);
    final c2 = _hex(level.colors[1]);
    return Opacity(
      opacity: unlocked ? 1 : 0.72,
      child: Material(
        borderRadius: BorderRadius.circular(NumoraGame.cardRadius),
        elevation: unlocked ? 5 : 0,
        shadowColor: const Color(0x2912406F),
        child: InkWell(
          onTap: unlocked ? onTap : null,
          borderRadius: BorderRadius.circular(NumoraGame.cardRadius),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [c1, c2], begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(NumoraGame.cardRadius),
              border: Border.all(color: _hex(level.border), width: 3),
            ),
            child: Stack(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(level.icon, style: const TextStyle(fontSize: 26)),
                        const SizedBox(width: 8),
                        Text(level.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: NumoraType.heading, letterSpacing: 1)),
                        const Spacer(),
                        if (completed)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.9), borderRadius: BorderRadius.circular(20)),
                            child: const Text('✓ Completed', style: TextStyle(color: NumoraUI.greenDark, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny - 1)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(level.subtitle, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: NumoraType.label)),
                    const SizedBox(height: 2),
                    Text(level.formula, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                    if (level.extra != null) Text(level.extra!, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: NumoraType.tiny)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final example in level.examples)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.28), borderRadius: BorderRadius.circular(12)),
                            child: Text(example, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny)),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text('${level.poolSize} question combinations', style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w600, fontSize: 12)),
                    if (best > 0) ...[
                      const SizedBox(height: 4),
                      Text('⭐ Best: $best', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: NumoraType.label)),
                    ],
                  ],
                ),
                if (!unlocked)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(color: const Color(0x66000000), borderRadius: BorderRadius.circular(NumoraGame.cardRadius)),
                      alignment: Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('🔒', style: TextStyle(fontSize: 38)),
                          const SizedBox(height: 4),
                          Text(lockMessage, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
