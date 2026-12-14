import 'package:flutter/material.dart';
import '../core/avatars.dart';
import 'package:provider/provider.dart';
import '../core/accounts.dart';
import '../core/catalog.dart';
import '../core/levels.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/cards.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/pop_in.dart';

/// "Your Progress" — stars, level, streak, bests, badges and sessions.
class ProgressScreen extends StatefulWidget {
  const ProgressScreen({super.key});

  @override
  State<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends State<ProgressScreen> {
  Map<String, dynamic> _data = Accounts.emptyData();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    final username = context.read<AppState>().username;
    if (username.isEmpty) return;
    final data = await Accounts.getAccountData(username);
    if (mounted) setState(() => _data = data);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final account = appState.account;
    final totalPoints = (_data['totalPoints'] as num?)?.toInt() ?? 0;
    final xp = (_data['xp'] as num?)?.toInt() ?? 0;
    final streak = (_data['streak'] as num?)?.toInt() ?? 0;
    final badges = (_data['achievements'] as List?)?.length ?? 0;
    final activitiesCompleted = List<dynamic>.from(_data['activitiesCompleted'] as List? ?? const []);
    final level = getStarLevel(totalPoints);
    final levelProgress = getStarLevelProgress(totalPoints);
    final bestEasy = (_data['bestEasy'] as num?)?.toInt() ?? 0;
    final bestMedium = (_data['bestMedium'] as num?)?.toInt() ?? 0;
    final bestHard = (_data['bestHard'] as num?)?.toInt() ?? 0;
    final bestGame = [(_data['bestGame'] as num?)?.toInt() ?? 0, bestEasy, bestMedium, bestHard].reduce((a, b) => a > b ? a : b);
    final doneSessions = kSessions.where((s) => activitiesCompleted.contains(s.activityId)).length;

    return GameScreen(
      icon: '📊',
      title: 'Your Progress',
      subtitle: 'Every star counts!',
      tint: NumoraUI.blueDark,
      onBack: () => Navigator.pushReplacementNamed(context, NumoraRoutes.sessions),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Level card
          NumoraCard(
            child: Row(
              children: [
                NumoraAvatar(avatarId: '${account?['avatar'] ?? kDefaultAvatar}', size: 76),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Level ${level.level} · ${level.title}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                      const SizedBox(height: 4),
                      NumoraProgressBar(value: levelProgress, fill: NumoraUI.yellow),
                      const SizedBox(height: 4),
                      Text('$totalPoints of ${level.max} stars · 🎯 $xp XP', style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Stat row
          PopIn(delay: const Duration(milliseconds: 150), child: Row(
            children: [
              Expanded(child: _StatTile(icon: '⭐', value: '$totalPoints', label: 'Stars')),
              const SizedBox(width: 8),
              Expanded(child: _StatTile(icon: '🏅', value: '$badges', label: 'Badges')),
              const SizedBox(width: 8),
              Expanded(child: _StatTile(icon: '🔥', value: '$streak', label: 'Streak')),
            ],
          )),
          const SizedBox(height: 8),
          PopIn(delay: const Duration(milliseconds: 250), child: Row(
            children: [
              Expanded(child: _StatTile(icon: '🏆', value: '$bestGame', label: 'Best game')),
              const SizedBox(width: 8),
              Expanded(child: _StatTile(icon: '📚', value: '$doneSessions/8', label: 'Sessions')),
              const SizedBox(width: 8),
              Expanded(child: _StatTile(icon: '🎯', value: '$xp', label: 'XP')),
            ],
          )),
          const SizedBox(height: 14),
          // Completed activities
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Completed Activities', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 8),
                for (final session in kSessions)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Row(
                      children: [
                        Text(activitiesCompleted.contains(session.activityId) ? '✅' : '⬜', style: const TextStyle(fontSize: 18)),
                        const SizedBox(width: 8),
                        Expanded(child: Text('Session ${session.number} · ${session.title}', style: TextStyle(color: activitiesCompleted.contains(session.activityId) ? NumoraUI.cheerText : NumoraUI.mutedText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny))),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Best scores
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Best Scores', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 8),
                _bestRow('🟢 Add Numbers Easy', bestEasy),
                _bestRow('🔵 Add Numbers Medium', bestMedium),
                _bestRow('🟣 Add Numbers Hard', bestHard),
                for (final entry in _perActivityBests().entries) _bestRow(entry.key, entry.value),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Badges preview
          Row(
            children: [
              Expanded(child: Text('My Badges ($badges)', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body))),
              Flexible(
                child: TextButton(
                  onPressed: () => Navigator.pushNamed(context, NumoraRoutes.achievements),
                  child: const Text(
                    'See all my Badges →',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 0.86,
            children: [
              for (final badge in kAllBadges.take(6))
                AchievementCard(
                  icon: badge.icon,
                  title: badge.title,
                  description: badge.description,
                  tint: badge.tint,
                  compact: true,
                  earned: activitiesCompleted.contains(badge.activityId) || (_data['achievements'] as List?)?.contains(badge.id) == true,
                ),
            ],
          ),
        ],
      ),
    );
  }

  Map<String, int> _perActivityBests() {
    final best = _data['bestByActivity'];
    if (best is! Map) return {};
    final out = <String, int>{};
    best.forEach((key, value) {
      final n = num.tryParse('$value')?.toInt() ?? 0;
      if (n <= 0) return;
      final id = '$key'.split(':').first;
      final activity = getActivity(id);
      if (activity == null) return;
      final label = '${activity.icon} ${activity.title}';
      out[label] = (out[label] ?? 0) > n ? out[label]! : n;
    });
    return out;
  }

  Widget _bestRow(String label, int value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny))),
          Text('$value', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.icon, required this.value, required this.label});
  final String icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return NumoraCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 2),
          Text(value, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
          Text(label, style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700, fontSize: 11)),
        ],
      ),
    );
  }
}
