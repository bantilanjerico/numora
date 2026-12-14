import 'package:flutter/material.dart';
import '../core/avatars.dart';
import 'package:provider/provider.dart';
import '../core/accounts.dart';
import '../core/levels.dart';
import '../core/sync.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/avatar.dart';
import '../widgets/cards.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/modals.dart';

/// "My Profile" — avatar, name, stars, stats, log out.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic> _data = Accounts.emptyData();
  final _name = TextEditingController();
  bool _editingName = false;
  bool _savingName = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _reload());
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final appState = context.read<AppState>();
    final username = appState.username;
    if (username.isEmpty) return;
    final data = await Accounts.getAccountData(username);
    _name.text = '${appState.account?['name'] ?? ''}';
    if (mounted) setState(() => _data = data);
  }

  Future<void> _saveName() async {
    final clean = _name.text.trim();
    if (clean.isEmpty || _savingName) return;
    setState(() => _savingName = true);
    final appState = context.read<AppState>();
    final username = appState.username;
    await Accounts.updateAccountName(username, clean);
    // Best-effort server sync of the new display name.
    try {
      await syncProfile(username, displayName: clean);
    } catch (_) {}
    await appState.refreshAccount();
    if (mounted) {
      setState(() {
        _savingName = false;
        _editingName = false;
      });
    }
  }

  Future<void> _selectAvatar(String avatarId) async {
    final appState = context.read<AppState>();
    final username = appState.username;
    await Accounts.updateAccountAvatar(username, avatarId);
    try {
      await syncProfile(username, avatar: avatarId);
    } catch (_) {}
    await appState.refreshAccount();
  }

  Future<void> _logout() async {
    final confirmed = await ConfirmModal.show(
      context,
      title: 'Leave NUMORA?',
      message: 'Your stars are saved on this device. See you soon!',
      cancelLabel: 'Stay',
      confirmLabel: 'Log Out',
      confirmColor: NumoraUI.red,
    );
    if (!confirmed) return;
    await context.read<AppState>().logout();
    // Router swaps to the auth navigator via AppState.
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final account = appState.account;
    final totalPoints = (_data['totalPoints'] as num?)?.toInt() ?? 0;
    final streak = (_data['streak'] as num?)?.toInt() ?? 0;
    final badges = (_data['achievements'] as List?)?.length ?? 0;
    final level = getStarLevel(totalPoints);
    final progress = getStarLevelProgress(totalPoints);
    final nextLevel = level.level < 6 ? level.level + 1 : 6;

    return GameScreen(
      icon: '🧑‍🎓',
      title: 'My Profile',
      subtitle: 'Your learning buddy',
      tint: NumoraUI.blueDark,
      onBack: () => Navigator.maybePop(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Identity card
          NumoraCard(
            child: Column(
              children: [
                NumoraAvatar(avatarId: '${account?['avatar'] ?? kDefaultAvatar}', size: 120),
                const SizedBox(height: 10),
                if (!_editingName)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('${account?['name'] ?? 'Learner'}', style: const TextStyle(color: NumoraUI.text, fontSize: NumoraType.heading, fontWeight: FontWeight.w800)),
                      IconButton(icon: const Icon(Icons.edit_rounded, size: 20, color: NumoraUI.mutedText), onPressed: () => setState(() => _editingName = true)),
                    ],
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _name,
                          maxLength: 18,
                          textCapitalization: TextCapitalization.words,
                          autofocus: true,
                          decoration: const InputDecoration(counterText: '', border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10)),
                        ),
                      ),
                      IconButton(onPressed: _savingName ? null : _saveName, icon: const Icon(Icons.check_circle_rounded, color: NumoraUI.green)),
                    ],
                  ),
                const SizedBox(height: 2),
                Text('@${account?['username'] ?? ''}', style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700)),
                if ('${account?['className'] ?? ''}'.trim().isNotEmpty)
                  Text('Class: ${account?['className']}', style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w600)),
                const SizedBox(height: 12),
                Align(
                  alignment: Alignment.centerLeft,
                  child: NumoraProgressBar(value: progress, fill: NumoraUI.yellow),
                ),
                const SizedBox(height: 4),
                Text('⭐ $totalPoints stars · ${level.max - totalPoints} to Level $nextLevel', style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Stats
          Row(
            children: [
              Expanded(child: _miniStat('🔥', '$streak', 'Day streak')),
              const SizedBox(width: 8),
              Expanded(child: _miniStat('📚', '${(_data['lessonsCompleted'] as List?)?.length ?? 0}', 'Lessons')),
              const SizedBox(width: 8),
              Expanded(child: _miniStat('🏅', '$badges', 'Badges')),
            ],
          ),
          const SizedBox(height: 12),
          // Avatar picker
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Change your buddy', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 10),
                AvatarPicker(selectedId: '${account?['avatar'] ?? kDefaultAvatar}', onSelected: _selectAvatar),
              ],
            ),
          ),
          const SizedBox(height: 18),
          GameButton(label: 'Log Out', onPressed: _logout, color: NumoraUI.red, darkColor: NumoraUI.redDark, icon: const Icon(Icons.logout, color: Colors.white)),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Widget _miniStat(String icon, String value, String label) {
    return NumoraCard(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
      child: Column(
        children: [
          Text(icon, style: const TextStyle(fontSize: 22)),
          Text(value, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
          Text(label, style: const TextStyle(color: NumoraUI.mutedText, fontWeight: FontWeight.w700, fontSize: 10)),
        ],
      ),
    );
  }
}
