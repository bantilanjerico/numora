import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/modals.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/hud.dart';
import 'teacher_access_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _username = TextEditingController();
  final _secretCode = TextEditingController();
  String? _error;
  bool _busy = false;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _prefill());
  }

  void _prefill() {
    if (_prefilled) return;
    _prefilled = true;
    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map) {
      if (args['username'] is String && (args['username'] as String).isNotEmpty) {
        _username.text = args['username'] as String;
      }
      final notice = args['notice'];
      if (notice is String) setState(() => _notice = notice);
    }
  }

  String? _notice;

  @override
  void dispose() {
    _username.dispose();
    _secretCode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() {
      _error = null;
      _busy = true;
    });
    final appState = context.read<AppState>();
    final result = await appState.login(_username.text.trim(), _secretCode.text.trim());
    if (!mounted) return;
    setState(() {
      _busy = false;
      if (!result.ok) _error = result.error ?? 'Could not sign in. Please try again.';
    });
  }

  Future<void> _createAccount() async {
    final confirmed = await ConfirmModal.show(
      context,
      title: 'Make a new account?',
      message: 'Create a new learner account on this device.',
      cancelLabel: 'Stay Here',
      confirmLabel: 'Create Account',
      confirmColor: NumoraUI.green,
    );
    if (confirmed && mounted) {
      Navigator.pushReplacementNamed(context, NumoraRoutes.register);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      icon: '⭐',
      title: 'Welcome Back! ⭐',
      subtitle: 'Log in with your secret code.',
      tint: NumoraUI.greenDark,
      onBack: () => Navigator.maybePop(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SpeechBubble(child: Text('Great to see you again!')),
          const SizedBox(height: 14),
          if (_notice != null) ...[
            NoteCard(icon: '🔒', child: Text(_notice!)),
            const SizedBox(height: 12),
          ],
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Username', style: TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny)),
                const SizedBox(height: 4),
                TextField(
                  controller: _username,
                  autocorrect: false,
                  textCapitalization: TextCapitalization.none,
                  decoration: InputDecoration(
                    hintText: 'Your username',
                    filled: true,
                    fillColor: const Color(0xFFF8FBFE),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: NumoraUI.cardBorder, width: 2)),
                  ),
                ),
                const SizedBox(height: 12),
                Text('Secret code', style: TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny)),
                const SizedBox(height: 4),
                TextField(
                  controller: _secretCode,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  onSubmitted: (_) => _submit(),
                  decoration: InputDecoration(
                    hintText: '4 to 8 numbers',
                    filled: true,
                    fillColor: const Color(0xFFF8FBFE),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: NumoraUI.cardBorder, width: 2)),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: NumoraUI.redSoft, borderRadius: BorderRadius.circular(14), border: Border.all(color: const Color(0xFFF2B8B0))),
                    child: Text(_error!, style: const TextStyle(color: NumoraUI.redDark, fontWeight: FontWeight.w700)),
                  ),
                ],
                const SizedBox(height: 16),
                GameButton(
                  label: _busy ? 'Signing in…' : 'Log In',
                  onPressed: _busy ? null : _submit,
                  color: NumoraUI.green,
                  darkColor: NumoraUI.greenDark,
                  fontSize: 20,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Center(
            child: TextButton(
              onPressed: _createAccount,
              child: const Text('New to NUMORA? Create an Account', style: TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800, decoration: TextDecoration.underline)),
            ),
          ),
          const SizedBox(height: 4),
          Center(child: TeacherAccessButton(onTap: () => Navigator.pushNamed(context, NumoraRoutes.teacherLogin))),
        ],
      ),
    );
  }
}
