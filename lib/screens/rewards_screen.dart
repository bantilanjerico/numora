import 'package:flutter/material.dart';
import '../core/avatars.dart';
import '../core/accounts.dart';
import 'package:provider/provider.dart';
import '../core/catalog.dart';
import '../core/sound.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/game_button.dart';
import '../widgets/hud.dart';
import '../widgets/mascot.dart';
import '../widgets/scene_background.dart';
import '../widgets/modals.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/pop_in.dart';
import '../widgets/sparkle_star.dart';
import '../core/say.dart';

/// The end-of-activity celebration screen shared by every scored activity.
class RewardsScreen extends StatefulWidget {
  const RewardsScreen({super.key});

  @override
  State<RewardsScreen> createState() => _RewardsScreenState();
}

class _RewardsScreenState extends State<RewardsScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _countUp;
  int _shownStars = 0;
  int _streak = 0;
  bool _playedSound = false;

  @override
  void initState() {
    super.initState();
    _countUp = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))..addListener(_tick);
    WidgetsBinding.instance.addPostFrameCallback((_) => _start());
  }

  void _tick() {
    if (!mounted) return;
    final args = _args;
    final target = (args['stars'] as num?)?.toInt() ?? 0;
    setState(() => _shownStars = (target * Curves.easeOut.transform(_countUp.value)).round());
  }

  Map<String, dynamic> get _args {
    final raw = ModalRoute.of(context)?.settings.arguments;
    if (raw is Map) return raw.map((k, v) => MapEntry('$k', v));
    return const {};
  }

  Future<void> _start() async {
    final args = _args;
    final target = (args['stars'] as num?)?.toInt() ?? 0;
    await _countUp.forward(from: 0);
    final username = context.read<AppState>().username;
    if (username.isNotEmpty) {
      try {
        final fresh = await Accounts.getAccountData(username);
        if (mounted) setState(() => _streak = (fresh['streak'] as num?)?.toInt() ?? 0);
      } catch (_) {}
    }
    final stars = context.read<AppState>().starsEnabled;
    if (!_playedSound) {
      _playedSound = true;
      if (stars) SoundService.instance.celebrateFinish();
    }
    if (mounted) setState(() => _shownStars = target);
  }

  @override
  void dispose() {
    _countUp.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final account = appState.account;
    final username = appState.username;
    final args = _args;
    final activityId = '${args['activityId'] ?? ''}';
    final xp = (args['xp'] as num?)?.toInt() ?? 0;
    final total = (args['total'] as num?)?.toInt() ?? 0;
    final correct = (args['correct'] as num?)?.toInt() ?? 0;
    final newBest = args['newBest'] == true;
    final firstTime = args['firstTime'] == true;
    final level = args['level'] as String?;
    final extras = (args['extras'] as List?)?.whereType<Map>().toList() ?? const [];

    final activity = getActivity(activityId);
    if (activity == null) {
      return _FallbackRewards();
    }

    final accuracy = total > 0 ? ((correct * 1000) / total / 10).round() : 0;
    final perfect = total > 0 && correct == total;
    final filledStars = total > 0 ? ((correct / total) * 5).round().clamp(1, 5) : 1;
    final replay = playRouteFor(activityId, level);
    final replayRouteName = replay?.route;

    return Scaffold(
      body: Stack(
        children: [
          const Positioned.fill(child: SceneBackground(variant: 'celebration')),
          if (appState.starsEnabled) const Positioned.fill(child: ConfettiBurst()),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 26),
              child: Column(
                children: [
                  Row(
                    children: [
                      BackButtonWidget(onPressed: () => _toSessions(context), size: 44),
                      const Spacer(),
                      NumoraAvatar(avatarId: '${account?['avatar'] ?? kDefaultAvatar}', size: 48),
                    ],
                  ),
                  const SizedBox(height: 6),
                  PopIn(
                    delay: const Duration(milliseconds: 100),
                    fromScale: 0.3,
                    child: Text(activity.icon, style: const TextStyle(fontSize: 84)),
                  ),
                  const SizedBox(height: 2),
                  Text(perfect ? 'Perfect!' : 'Well done!', textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: NumoraType.title, fontWeight: FontWeight.w800, shadows: [Shadow(color: Color(0x660B4F6F), offset: Offset(0, 2), blurRadius: 3)])),
                  const SizedBox(height: 2),
                  Text(
                    total > 0 ? 'You finished ${activity.title}' : 'Well played!',
                    style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700, shadows: [Shadow(color: Color(0x550B4F6F), offset: Offset(0, 1), blurRadius: 2)]),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      NumoraAvatar(avatarId: '${account?['avatar'] ?? kDefaultAvatar}', size: 34),
                      const SizedBox(width: 8),
                      Text('${account?['name'] ?? 'Math Explorer'}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: NumoraType.label, shadows: [Shadow(color: Color(0x660B4F6F), offset: Offset(0, 1), blurRadius: 2)])),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (total > 0)
                    Text('$correct of $total correct · $accuracy%', style: const TextStyle(color: Colors.white60, fontSize: NumoraType.tiny, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  const Center(child: Mascot(size: 90, mood: MascotMood.cheer)),
                  const SizedBox(height: 4),
                  SpeechBubble(child: Text(pickCheer())),
                  const SizedBox(height: 12),
                  // Star row (stars pop in one by one)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 5; i++)
                        PopIn(
                          delay: Duration(milliseconds: 350 + i * 160),
                          fromScale: 0.2,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Icon(
                              i < filledStars ? Icons.star_rounded : Icons.star_outline_rounded,
                              color: i < filledStars ? const Color(0xFFFFD700) : const Color(0xFFC8D2DB),
                              size: 42,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text('$_shownStars stars', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: NumoraType.body, shadows: [Shadow(color: Color(0x660B4F6F), offset: Offset(0, 1), blurRadius: 2)])),
                  const SizedBox(height: 10),
                  // Stars + XP + streak card
                  NumoraCard(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _Stat(label: 'STARS', value: '$_shownStars'),
                        _Stat(label: 'XP', value: xp > 0 ? '+$xp' : '—'),
                        _Stat(label: 'STREAK', value: '$_streak'),
                        if (newBest) _Stat(label: 'BEST', value: 'NEW!'),
                      ],
                    ),
                  ),
                  if (extras.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final extra in extras)
                          Chip(
                            backgroundColor: Colors.white,
                            side: const BorderSide(color: NumoraUI.cardBorderBlue, width: 1.6),
                            label: Text('${extra['label']}: ${extra['value']}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny)),
                          ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 12),
                  // Badge reveal — a big badge card like the RN original.
                  PopIn(
                    delay: const Duration(milliseconds: 1100),
                    child: _BadgeCard(
                      activityIcon: activity.icon,
                      activityTitle: activity.title,
                      firstTime: firstTime,
                    ),
                  ),
                  if (newBest) ...[
                    const SizedBox(height: 10),
                    CheerCard(icon: '🏆', child: const Text('NEW BEST SCORE!')),
                  ],
                  const SizedBox(height: 10),
                  // Total stars in total — like the RN footer points row.
                  FutureBuilder<Map<String, dynamic>>(
                    future: Accounts.getAccountData(username),
                    builder: (context, snapshot) {
                      final totalPoints = (snapshot.data?['totalPoints'] as num?)?.toInt();
                      if (totalPoints == null) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Text('⭐ $totalPoints stars in total', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                  GameButton(
                    label: 'Back to Sessions',
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => _toSessions(context),
                    color: NumoraUI.green,
                    darkColor: NumoraUI.greenDark,
                    fontSize: 20,
                  ),
                  const SizedBox(height: 12),
                  if (replayRouteName != null)
                    GameButton(
                      label: 'Play Again',
                      icon: const Icon(Icons.refresh, color: Colors.white),
                      onPressed: () => Navigator.pushNamedAndRemoveUntil(
                        context,
                        replayRouteName,
                        (route) => route.isFirst || route.settings.name == NumoraRoutes.sessions,
                        arguments: replay?.params,
                      ),
                      color: NumoraUI.yellow,
                      darkColor: NumoraUI.yellowDark,
                      textColor: NumoraWorld.ink,
                    )
                  else ...[
                    const NoteCard(icon: '🎮', child: Text('Play Again is not available for this activity yet.')),
                  ],
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.splash, (route) => false),
                    child: const Text('Home', style: TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800, decoration: TextDecoration.underline)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _toSessions(BuildContext context) {
    Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.sessions, (route) => false);
  }
}

class _BadgeCard extends StatelessWidget {
  const _BadgeCard({required this.activityIcon, required this.activityTitle, required this.firstTime});

  final String activityIcon;
  final String activityTitle;
  final bool firstTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: NumoraUI.yellow, width: 3),
        boxShadow: numoraCardShadow,
      ),
      child: Row(
        children: [
          Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              const SparkleStar(size: 26),
              Positioned(left: -14, top: -14, child: SparkleStar(size: 16, delay: 200)),
              Positioned(right: -14, bottom: -12, child: SparkleStar(size: 16, delay: 400)),
              Text(activityIcon, style: const TextStyle(fontSize: 64)),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(firstTime ? '✨ NEW BADGE!' : '🏅 YOUR BADGE', style: const TextStyle(color: NumoraUI.yellowDark, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny, letterSpacing: 1.2)),
                const SizedBox(height: 2),
                Text(activityTitle, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 2),
                Text(firstTime ? 'You finished this activity for the very first time!' : 'Collected again — keep it up!', style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(value, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: 30)),
        Text(label, style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, fontSize: 12, letterSpacing: 1.4)),
      ],
    );
  }
}

class _FallbackRewards extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Mascot(size: 130, mood: MascotMood.cheer),
                const SizedBox(height: 12),
                const Text('Well done anyway!', style: TextStyle(color: NumoraUI.text, fontSize: NumoraType.title, fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                GameButton(label: 'Home', onPressed: () => Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.splash, (route) => false), color: NumoraUI.green),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
