import 'dart:async';
import 'package:flutter/material.dart';
import '../core/avatars.dart';
import 'package:provider/provider.dart';
import '../core/say.dart';
import '../core/accounts.dart';
import '../core/catalog.dart';
import '../core/levels.dart';
import '../core/progression.dart';
import '../core/sync.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/pop_in.dart';
import '../widgets/avatar.dart';
import '../widgets/cards.dart';
import '../widgets/game_button.dart';
import '../widgets/hud.dart';
import '../widgets/number_backdrop.dart';

/// The NUMORA main menu: the ordered eight-session course.
class SessionsScreen extends StatefulWidget {
  const SessionsScreen({super.key});

  @override
  State<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends State<SessionsScreen> {
  Map<String, dynamic>? _data = Accounts.emptyData();
  Map<String, dynamic> _syncStatus = const {'phase': 'idle', 'pending': 0};
  Timer? _syncTimer;
  int _lastAccountDataVersion = -1;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reloadAll());
    _syncTimer = Timer.periodic(const Duration(seconds: 15), (_) => _refreshSyncStatus());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final version = context.watch<AppState>().accountDataVersion;
    if (version != _lastAccountDataVersion) {
      _lastAccountDataVersion = version;
      _reloadData();
    }
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  Future<void> _reloadAll() async {
    await _reloadData();
    await _refreshSyncStatus();
  }

  Future<void> _reloadData() async {
    final username = context.read<AppState>().username;
    if (username.isEmpty) return;
    final data = await Accounts.getAccountData(username);
    if (mounted) setState(() => _data = data);
  }

  Future<void> _refreshSyncStatus() async {
    final username = context.read<AppState>().username;
    if (username.isEmpty) return;
    final status = await syncStatus(username);
    if (mounted) setState(() => _syncStatus = status);
    // When online with pending records, flush immediately.
    final phase = status['phase'];
    if (phase == 'pending' || phase == 'failed') {
      await syncNow(username);
      final updated = await syncStatus(username);
      if (mounted) setState(() => _syncStatus = updated);
    }
  }

  void _openSession(SessionInfo session) {
    final entry = entryPointFor(session.activityId);
    Navigator.pushNamed(context, entry.route, arguments: entry.params);
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final account = appState.account;
    final data = _data;
    final totalPoints = (data?['totalPoints'] as num?)?.toInt() ?? 0;
    final streak = (data?['streak'] as num?)?.toInt() ?? 0;
    final activitiesCompleted = List<dynamic>.from(data?['activitiesCompleted'] as List? ?? const []);
    final level = getStarLevel(totalPoints);
    final levelProgress = getStarLevelProgress(totalPoints);
    final completedSessions = kSessions.where((s) => activitiesCompleted.contains(s.activityId)).length;
    final pending = (_syncStatus['pending'] as int?) ?? 0;
    final syncPhase = '${_syncStatus['phase'] ?? 'idle'}';

    return Scaffold(
      backgroundColor: const Color(0xFFF0F8FF),
      body: Stack(
        children: [
          const Positioned.fill(child: NumberBackdrop(variant: 'scene')),
          SafeArea(
        child: RefreshIndicator(
          onRefresh: _reloadAll,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top bar: Home back on the left, profile chip on the right.
                Row(
                  children: [
                    BackButtonWidget(onPressed: () => Navigator.pushNamedAndRemoveUntil(context, NumoraRoutes.splash, (route) => false), size: 44),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: GestureDetector(
                          onTap: () => Navigator.pushNamed(context, NumoraRoutes.profile),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              NumoraAvatar(avatarId: '${account?['avatar'] ?? kDefaultAvatar}', size: 40),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'Hi, ${account?['name'] ?? 'Learner'}!',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                // Level card
                PopIn(
                  delay: const Duration(milliseconds: 80),
                  child: NumoraCard(
                    child: Row(
                      children: [
                        NumoraAvatar(avatarId: '${account?['avatar'] ?? kDefaultAvatar}', size: 72),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('My level', style: TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny, letterSpacing: 1.2)),
                              Text('Level ${level.level} · ${level.title}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                              const SizedBox(height: 6),
                              NumoraProgressBar(value: levelProgress),
                              const SizedBox(height: 4),
                              Text('⭐ $totalPoints stars · ${((data?['xp'] as num?)?.toInt() ?? 0)} XP', style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                // Sync status card
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: syncPhase == 'failed' ? const Color(0xFFFFF3E0) : NumoraUI.softFill,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: syncPhase == 'failed' ? const Color(0xFFFFCC80) : NumoraUI.cardBorder),
                  ),
                  child: Row(
                    children: [
                      Text(syncPhase == 'failed' ? '⚠️' : (pending > 0 ? '🔄' : '✅'), style: const TextStyle(fontSize: 18)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          syncPhase == 'failed'
                              ? 'Sync pending — $pending saved on this device. Will retry automatically.'
                              : pending > 0
                                  ? '$pending record(s) waiting to sync…'
                                  : 'All saved activity is synced.',
                          style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                PopIn(
                  delay: const Duration(milliseconds: 140),
                  child: const Text('The 8 Sessions', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.heading)),
                ),
                const SizedBox(height: 2),
                const Text('All 8 sessions are open — pick any one to play!', style: TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                for (var i = 0; i < kSessions.length; i++) ...[
                  Builder(
                    builder: (context) {
                      final session = kSessions[i];
                      return PopIn(
                        delay: Duration(milliseconds: 200 + i * 90),
                        child: SessionMenuCard(
                          number: session.number,
                          title: session.title,
                          icon: session.icon,
                          blurb: session.blurb,
                          locked: data != null && !isSessionUnlocked(data, session.id),
                          completed: activitiesCompleted.contains(session.activityId),
                          lockMessage: sessionLockMessage(session.id),
                          onTap: () => _openSession(session),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 6),
                // Side buttons: progress / settings / teacher
                PopIn(
                  delay: const Duration(milliseconds: 950),
                  child: Row(
                    children: [
                      Expanded(child: _SideButton(icon: '📊', label: 'Progress', onTap: () => Navigator.pushNamed(context, NumoraRoutes.progress))),
                      const SizedBox(width: 10),
                      Expanded(child: _SideButton(icon: '⚙️', label: 'Settings', onTap: () => Navigator.pushNamed(context, NumoraRoutes.settings))),
                      const SizedBox(width: 10),
                      Expanded(child: _SideButton(icon: '🧑‍🏫', label: 'Teacher', onTap: () => Navigator.pushNamed(context, NumoraRoutes.teacherLogin))),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                CheerCard(child: Text('🔥 $streak day streak · $completedSessions of 8 sessions finished  ${pickCheer()}')),
                const SizedBox(height: 4),
              ],
            ),
          ),
        ),
      ),
      ],
    ),
    );
  }
}

class _SideButton extends StatelessWidget {
  const _SideButton({required this.icon, required this.label, required this.onTap});
  final String icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      elevation: 2,
      shadowColor: const Color(0x2912406F),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: NumoraUI.cardBorderBlue, width: 2)),
          child: Column(
            children: [
              Text(icon, style: const TextStyle(fontSize: 26)),
              const SizedBox(height: 2),
              Text(label, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny)),
            ],
          ),
        ),
      ),
    );
  }
}
