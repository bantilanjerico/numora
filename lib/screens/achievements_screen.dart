import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/accounts.dart';
import '../core/api.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/cards.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/pop_in.dart';

/// Badge shelf. Prefers the server list; falls back to the built-in set.
class AchievementsScreen extends StatefulWidget {
  const AchievementsScreen({super.key});

  @override
  State<AchievementsScreen> createState() => _AchievementsScreenState();
}

class _Badge {
  const _Badge({required this.id, required this.title, required this.description, required this.icon, this.requirementType, this.requirementValue});
  final String id;
  final String title;
  final String description;
  final String icon;
  final String? requirementType;
  final num? requirementValue;
}

const _fallbackBadges = [
  _Badge(id: '1', title: 'Place Value Explorer', description: 'Complete your first Place Value lesson', icon: '⭐', requirementType: 'lessons', requirementValue: 1),
  _Badge(id: '2', title: 'Number Builder', description: 'Score 50 points total', icon: '🔢', requirementType: 'points', requirementValue: 50),
  _Badge(id: '3', title: 'Practice Star', description: 'Score 100 points total', icon: '🌟', requirementType: 'points', requirementValue: 100),
  _Badge(id: '4', title: 'Challenge Master', description: 'Get a perfect challenge score', icon: '🏆', requirementType: 'challenge', requirementValue: 10),
  _Badge(id: '5', title: 'Math Champion', description: 'Score 200 points total', icon: '👑', requirementType: 'points', requirementValue: 200),
  _Badge(id: '6', title: 'Practice Streak', description: 'Maintain a 3-day streak', icon: '🔥', requirementType: 'streak', requirementValue: 3),
  _Badge(id: '7', title: 'Dedicated Learner', description: 'Complete 3 lessons', icon: '📖', requirementType: 'lessons', requirementValue: 3),
  _Badge(id: '8', title: 'Point Collector', description: 'Score 500 points total', icon: '💎', requirementType: 'points', requirementValue: 500),
  _Badge(id: '9', title: 'Addition Easy Champ', description: 'Score 500 on Easy', icon: '🟢'),
  _Badge(id: '10', title: 'Addition Medium Champ', description: 'Score 500 on Medium', icon: '🔵'),
  _Badge(id: '11', title: 'Addition Hard Champ', description: 'Score 500 on Hard', icon: '🟣'),
];

class _AchievementsScreenState extends State<AchievementsScreen> {
  Map<String, dynamic> _data = Accounts.emptyData();
  List<_Badge>? _serverBadges;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  Future<void> _reload() async {
    final username = context.read<AppState>().username;
    final data = username.isNotEmpty ? await Accounts.getAccountData(username) : Accounts.emptyData();
    try {
      final result = await StudentApi.getAchievements();
      if (result.ok && result.data is Map) {
        final list = (result.data as Map)['achievements'];
        if (list is List && list.isNotEmpty) {
          _serverBadges = [
            for (final item in list)
              if (item is Map)
                _Badge(
                  id: '${item['id']}',
                  title: '${item['title'] ?? ''}',
                  description: '${item['description'] ?? ''}',
                  icon: '${item['icon'] ?? '🏅'}',
                  requirementType: item['requirement_type'] as String?,
                  requirementValue: num.tryParse('${item['requirement_value'] ?? ''}'),
                ),
          ];
        }
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _data = data;
        _loading = false;
      });
    }
  }

  bool _isEarned(_Badge badge) {
    final earned = List<dynamic>.from(_data['achievements'] as List? ?? const []);
    if (earned.contains(badge.id)) return true;
    // Local derivation for the three addition championships.
    final bestEasy = (_data['bestEasy'] as num?) ?? 0;
    final bestMedium = (_data['bestMedium'] as num?) ?? 0;
    final bestHard = (_data['bestHard'] as num?) ?? 0;
    if (badge.id == '9') return bestEasy >= 500;
    if (badge.id == '10') return bestMedium >= 500;
    if (badge.id == '11') return bestHard >= 500;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final badges = _serverBadges ?? _fallbackBadges;
    final earnedCount = badges.where(_isEarned).length;
    return GameScreen(
      icon: '🏅',
      title: 'My Badges',
      subtitle: '$earnedCount of ${badges.length} collected',
      tint: NumoraUI.yellowDark,
      onBack: () => Navigator.maybePop(context),
      child: _loading
          ? const Center(child: Padding(padding: EdgeInsets.all(40), child: CircularProgressIndicator()))
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                NumoraProgressBar(value: badges.isEmpty ? 0 : earnedCount / badges.length, fill: NumoraUI.yellow),
                const SizedBox(height: 14),
                SpeechBubble(
                  child: Text(earnedCount >= badges.length && badges.isNotEmpty ? 'You collected them all! Amazing work!' : 'Finish activities to collect badges!'),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 0.82,
                  children: [
                    for (var i = 0; i < badges.length; i++)
                      PopIn(
                        delay: Duration(milliseconds: 120 + i * 90),
                        fromScale: 0.5,
                        child: AchievementCard(
                          icon: badges[i].icon,
                          title: badges[i].title,
                          description: badges[i].description,
                          earned: _isEarned(badges[i]),
                          compact: true,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                const CheerCard(child: Text('Finish activities to collect every badge!')),
              ],
            ),
    );
  }
}
