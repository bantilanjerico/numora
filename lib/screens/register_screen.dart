import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/avatars.dart';
import '../navigation/routes.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/cards.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';
import '../widgets/modals.dart';
import '../widgets/speech_bubble.dart';
import '../widgets/pop_in.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _name = TextEditingController();
  final _username = TextEditingController();
  final _secretCode = TextEditingController();
  final _confirmCode = TextEditingController();
  String _avatar = kDefaultAvatar;
  String? _error;
  bool _busy = false;

  static final _usernamePattern = RegExp(r'^[a-z0-9._-]{3,}$', caseSensitive: false);

  @override
  void dispose() {
    _name.dispose();
    _username.dispose();
    _secretCode.dispose();
    _confirmCode.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _error = null);
    final name = _name.text.trim();
    final username = _username.text.trim().toLowerCase();
    final secret = _secretCode.text.trim();
    final confirm = _confirmCode.text.trim();
    if (name.isEmpty) {
      setState(() => _error = 'Please tell us your name.');
      return;
    }
    if (!_usernamePattern.hasMatch(username)) {
      setState(() => _error = 'Use at least 3 letters or numbers for your username.');
      return;
    }
    if (!RegExp(r'^\d{4,8}$').hasMatch(secret)) {
      setState(() => _error = 'Use 4 to 8 numbers for your secret code.');
      return;
    }
    if (secret != confirm) {
      setState(() => _error = 'The two secret codes do not match.');
      return;
    }
    setState(() => _busy = true);
    final appState = context.read<AppState>();
    final result = await appState.register(name: name, username: username, avatar: _avatar, secretCode: secret);
    if (!mounted) return;
    if (!result.ok) {
      setState(() {
        _busy = false;
        _error = result.error ?? 'Could not create the account. Please try again.';
      });
      return;
    }
    // Auto sign-in, exactly like the RN register flow.
    final login = await appState.login(username, secret);
    if (!mounted) return;
    if (!login.ok) {
      setState(() {
        _busy = false;
        _error = null;
      });
      Navigator.pushReplacementNamed(context, NumoraRoutes.login, arguments: {
        'username': username,
        'notice': result.offline
            ? 'Saved on this device. Log in with your secret code to start playing.'
            : 'Account created. Type your secret code to start playing.',
      });
      return;
    }
    // Router swap happens automatically via AppState.
    setState(() => _busy = false);
  }

  Future<void> _alreadyHaveAccount() async {
    final confirmed = await ConfirmModal.show(
      context,
      title: 'Go to Log In?',
      message: 'You already have an account? Log in with your username and secret code.',
      cancelLabel: 'Stay Here',
      confirmLabel: 'Log In',
      confirmColor: NumoraUI.green,
    );
    if (confirmed && mounted) {
      Navigator.pushReplacementNamed(context, NumoraRoutes.login, arguments: {'username': _username.text.trim()});
    }
  }

  @override
  Widget build(BuildContext context) {
    return GameScreen(
      icon: '🌟',
      title: 'Welcome to NUMORA! 🌟',
      subtitle: "Let's create your learning profile!",
      tint: NumoraUI.blue,
      onBack: () => Navigator.maybePop(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SpeechBubble(child: Text('Pick your buddy, then tell us about you!')),
          const SizedBox(height: 14),
          PopIn(
            delay: const Duration(milliseconds: 120),
            child: NumoraCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text('Choose your buddy', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label)),
                  const SizedBox(height: 10),
                  AvatarPicker(selectedId: _avatar, onSelected: (id) => setState(() => _avatar = id)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          _Field(label: 'Your name', controller: _name, hint: 'e.g. Alex'),
          const SizedBox(height: 10),
          _Field(label: 'Username', controller: _username, hint: 'e.g. alex2018'),
          const SizedBox(height: 10),
          _Field(label: 'Secret code (4–8 numbers)', controller: _secretCode, hint: '••••', keyboardType: TextInputType.number, obscure: true),
          const SizedBox(height: 10),
          _Field(label: 'Type your secret code again', controller: _confirmCode, hint: '••••', keyboardType: TextInputType.number, obscure: true),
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
            label: _busy ? 'Creating…' : 'Create My Account',
            onPressed: _busy ? null : _submit,
            color: NumoraUI.green,
            darkColor: NumoraUI.greenDark,
            fontSize: 20,
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _alreadyHaveAccount,
              child: const Text('Already have an account? Log In', style: TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800, decoration: TextDecoration.underline)),
            ),
          ),
        ],
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.controller, required this.hint, this.keyboardType, this.obscure = false});
  final String label;
  final TextEditingController controller;
  final String hint;
  final TextInputType? keyboardType;
  final bool obscure;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny)),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          obscureText: obscure,
          autocorrect: false,
          decoration: InputDecoration(
            hintText: hint,
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: NumoraUI.cardBorder, width: 2)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: const BorderSide(color: NumoraUI.blue, width: 2)),
          ),
        ),
      ],
    );
  }
}
