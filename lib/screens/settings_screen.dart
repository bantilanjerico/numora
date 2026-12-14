import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/accounts.dart';
import '../core/api.dart';
import '../core/connectivity.dart';
import '../core/sync.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/modals.dart';
import '../widgets/pop_in.dart';
import 'teacher_access_button.dart';

/// Settings — sound, music, animations, star sparkle, language, server and
/// reset progress. Every preference persists locally and survives restart.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Map<String, dynamic> _data = Accounts.emptyData();
  String? _serverStatus;
  bool _checkingServer = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reload();
      _checkServer();
    });
  }

  Future<void> _reload() async {
    final username = context.read<AppState>().username;
    if (username.isEmpty) return;
    final data = await Accounts.getAccountData(username);
    if (mounted) setState(() => _data = data);
  }

  Future<void> _checkServer() async {
    setState(() {
      _checkingServer = true;
      _serverStatus = null;
    });
    try {
      final deviceOnline = await isDeviceOnline();
      final url = await StudentApi.getApiUrl();
      final backendOnline = url.isNotEmpty && await StudentApi.isOnline();
      if (!mounted) return;
      setState(() {
        _serverStatus = url.isEmpty
            ? 'Not connected — no server address saved.'
            : backendOnline
                ? 'Online — $url'
                : (deviceOnline ? 'Offline — server not reached.' : 'Offline — device is offline.');
        _checkingServer = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _serverStatus = 'Could not check.';
          _checkingServer = false;
        });
      }
    }
  }

  Future<void> _resetProgress() async {
    final confirmed = await ConfirmModal.show(
      context,
      title: 'Start from zero?',
      message: 'This erases your stars, badges and best scores on the server and this device. It cannot be undone.',
      cancelLabel: 'Keep My Stars',
      confirmLabel: 'Reset Progress',
      confirmColor: NumoraUI.red,
    );
    if (!confirmed || !mounted) return;
    final appState = context.read<AppState>();
    final username = appState.username;
    if (username.isEmpty) return;
    final result = await resetProgress(username);
    if (!mounted) return;
    if (!result.ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(result.error ?? 'Could not reset progress.')));
      return;
    }
    await _reload();
    appState.bumpAccountData();
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Stars reset to zero.')));
    }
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
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final account = appState.account;
    return GameScreen(
      icon: '⚙️',
      title: 'Settings',
      subtitle: 'Make NUMORA yours',
      tint: NumoraUI.blueDark,
      onBack: () => Navigator.pushReplacementNamed(context, NumoraRoutes.sessions),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Account card
          PopIn(
            delay: const Duration(milliseconds: 60),
            child: NumoraCard(
            child: Row(
              children: [
                const Text('👤', style: TextStyle(fontSize: 34)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${account?['name'] ?? 'Learner'}', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                      Text('@${account?['username'] ?? ''}', style: const TextStyle(color: NumoraUI.mutedText, fontSize: NumoraType.tiny)),
                      if ('${account?['className'] ?? ''}'.trim().isNotEmpty)
                        Text('Class: ${account?['className']}', style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                TextButton(onPressed: () => Navigator.pushNamed(context, NumoraRoutes.profile), child: const Text('My profile')),
              ],
            ),
          )),
          const SizedBox(height: 12),
          // Teacher access card
          PopIn(
            delay: const Duration(milliseconds: 140),
            child: TeacherAccessButton(onTap: () => Navigator.pushNamed(context, NumoraRoutes.teacherLogin)),
          ),
          const SizedBox(height: 12),
          // Sound & music
          PopIn(
            delay: const Duration(milliseconds: 220),
            child: NumoraCard(
            child: Column(
              children: [
                _toggle(
                  icon: '🔊',
                  label: 'Sound effects',
                  value: appState.soundEnabled,
                  onChanged: appState.setSoundEnabled,
                ),
                const Divider(),
                _toggle(
                  icon: '🎵',
                  label: 'Music',
                  value: appState.musicEnabled,
                  onChanged: appState.setMusicEnabled,
                ),
                _volumeRow(
                  icon: '🔈',
                  label: 'Music volume',
                  value: appState.musicVolume,
                  onChanged: appState.setMusicVolume,
                ),
                _volumeRow(
                  icon: '🔉',
                  label: 'Effects volume',
                  value: appState.soundVolume,
                  onChanged: appState.setSoundVolume,
                ),
                const Divider(),
                _toggle(
                  icon: '🎬',
                  label: 'Animations',
                  value: appState.animationsEnabled,
                  onChanged: appState.setAnimationsEnabled,
                ),
                const Divider(),
                _toggle(
                  icon: '✨',
                  label: 'Star sparkles',
                  value: appState.starsEnabled,
                  onChanged: appState.setStarsEnabled,
                ),
              ],
            ),
          )),
          const SizedBox(height: 12),
          // Language
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Language', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _languageChip('🇬🇧', 'English', 'en', appState)),
                      const SizedBox(width: 8),
                      Expanded(child: _languageChip('🇵🇭', 'Filipino', 'fil', appState)),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // My stars
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('My stars', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 6),
                _starRow('Total', (_data['totalPoints'] as num?)?.toInt() ?? 0),
                _starRow('🟢 Easy', (_data['bestEasy'] as num?)?.toInt() ?? 0),
                _starRow('🔵 Medium', (_data['bestMedium'] as num?)?.toInt() ?? 0),
                _starRow('🟣 Hard', (_data['bestHard'] as num?)?.toInt() ?? 0),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Server status
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('NUMORA server', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(child: Text(_checkingServer ? 'Checking…' : (_serverStatus ?? 'Not checked yet.'), style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w600, fontSize: NumoraType.tiny))),
                    IconButton(icon: const Icon(Icons.refresh), onPressed: _checkingServer ? null : _checkServer),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Reset progress
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Reset progress', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body)),
                const SizedBox(height: 4),
                const Text('Start all your stars from zero. Your account stays.', style: TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny)),
                const SizedBox(height: 8),
                GameButton(label: 'Start my stars from zero', onPressed: _resetProgress, color: NumoraUI.red, darkColor: NumoraUI.redDark, fontSize: 16, minHeight: 48),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GameButton(label: 'Log Out', icon: const Icon(Icons.logout, color: Colors.white), onPressed: _logout, color: NumoraUI.red, darkColor: NumoraUI.redDark),
          const SizedBox(height: 14),
          const Text('NUMORA · Place Value Adventure\n© Numora Learning. All rights reserved.', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.mutedText, fontSize: 11, height: 1.5)),
        ],
      ),
    );
  }

  Widget _toggle({required String icon, required String label, required bool value, required ValueChanged<bool> onChanged}) {
    return Row(
      children: [
        Text(icon, style: const TextStyle(fontSize: 22)),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w700, fontSize: NumoraType.body))),
        Switch(value: value, onChanged: onChanged, activeThumbColor: NumoraUI.green, activeTrackColor: const Color(0xFFBFE8BF)),
      ],
    );
  }

  Widget _volumeRow({
    required String icon,
    required String label,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 12),
          Text(label, style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny)),
          const SizedBox(width: 8),
          Expanded(
            child: Slider(
              value: value.clamp(0.0, 1.0),
              onChanged: onChanged,
              activeColor: NumoraUI.green,
              inactiveColor: NumoraUI.cardBorder,
            ),
          ),
        ],
      ),
    );
  }

  Widget _languageChip(String flag, String label, String id, AppState appState) {
    final selected = appState.language == id;
    return GestureDetector(
      onTap: () => appState.setLanguage(id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? NumoraUI.blueDark : const Color(0xFFF5F9FF),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: selected ? NumoraUI.blueDark : NumoraUI.cardBorder, width: 2),
        ),
        child: Row(
          children: [
            Text(flag, style: const TextStyle(fontSize: 20)),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: selected ? Colors.white : NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.tiny),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _starRow(String label, int value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny))),
          Text('⭐ $value', style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
