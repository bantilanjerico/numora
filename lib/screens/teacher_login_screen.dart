import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/admin_accounts.dart';
import '../core/api.dart';
import '../core/teacher_api.dart';
import '../state/app_state.dart';
import '../theme/numora_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/game_screen.dart';
import '../widgets/hud.dart';

/// Teacher / Admin sign-in and account creation. Works online against the
/// NUMORA backend and offline with a locally stored administrator account.
class TeacherLoginScreen extends StatefulWidget {
  const TeacherLoginScreen({super.key});

  @override
  State<TeacherLoginScreen> createState() => _TeacherLoginScreenState();
}

class _TeacherLoginScreenState extends State<TeacherLoginScreen> {
  final _server = TextEditingController(text: 'http://192.168.1.50:5000');
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _school = TextEditingController();
  final _className = TextEditingController();
  final _username = TextEditingController();
  final _passcode = TextEditingController();
  final _confirmPasscode = TextEditingController();
  final _setupCode = TextEditingController();

  bool _checking = false;
  bool _serverChecked = false;
  bool _needsSetup = false;
  bool _registerMode = false;
  String? _serverNotice;
  bool _busy = false;
  String? _error;
  bool _obscure = true;

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
  static final _usernamePattern = RegExp(r'^[a-z0-9._-]{3,32}$');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStoredServer());
  }

  Future<void> _loadStoredServer() async {
    final stored = await StudentApi.getApiUrl();
    if (stored.isNotEmpty && mounted) {
      _server.text = stored;
      await _checkServer(silently: true);
    }
  }

  @override
  void dispose() {
    _server.dispose();
    _name.dispose();
    _email.dispose();
    _school.dispose();
    _className.dispose();
    _username.dispose();
    _passcode.dispose();
    _confirmPasscode.dispose();
    _setupCode.dispose();
    super.dispose();
  }

  String _normaliseServer(String raw) {
    var url = raw.trim();
    if (url.isEmpty) return url;
    if (!url.startsWith('http://') && !url.startsWith('https://')) {
      url = 'http://$url';
    }
    final uri = Uri.tryParse(url);
    if (uri != null && const [8081, 19000, 19001, 19002, 19006].contains(uri.port)) {
      url = uri.replace(port: 5000).toString();
    }
    return url.replaceAll(RegExp(r'/+$'), '');
  }

  Future<void> _checkServer({bool silently = false}) async {
    final url = _normaliseServer(_server.text);
    if (url.isEmpty) {
      if (!silently) setState(() => _error = 'Type the server address first.');
      return;
    }
    setState(() {
      _checking = true;
      _error = null;
      if (!silently) _serverNotice = null;
    });
    await StudentApi.setApiUrl(url);
    final health = await TeacherApi.health();
    if (!mounted) return;
    if (health['ok'] != true) {
      setState(() {
        _checking = false;
        _serverChecked = false;
        _serverNotice = '${health['error'] ?? 'Cannot reach the NUMORA server.'} You can still sign in or create an administrator account on this device.';
      });
      return;
    }
    final setup = await TeacherApi.setupStatus();
    if (!mounted) return;
    if (setup['ok'] != true) {
      setState(() {
        _checking = false;
        _serverChecked = false;
        _serverNotice = '${setup['error'] ?? 'The server answered, but it is not the NUMORA backend.'} Offline administrator accounts still work.';
      });
      return;
    }
    final data = Map<String, dynamic>.from(setup['data'] as Map);
    setState(() {
      _checking = false;
      _serverChecked = true;
      _needsSetup = data['needs_setup'] == true;
      if (_needsSetup) _registerMode = true;
      _serverNotice = _needsSetup
          ? 'No teacher account yet — create the first administrator.'
          : 'Server OK. Sign in with your teacher account, or create an offline administrator.';
    });
  }

  void _setMode(bool register) {
    setState(() {
      _registerMode = register;
      _error = null;
    });
  }

  Future<void> _submit() async {
    if (_busy) return;
    final appState = context.read<AppState>();
    final name = _name.text.trim();
    final email = _email.text.trim().toLowerCase();
    final username = _username.text.trim().toLowerCase();
    final passcode = _passcode.text.trim();

    if (_registerMode) {
      if (name.isEmpty) {
        setState(() => _error = 'Tell us your name to create the administrator account.');
        return;
      }
      if (username.isEmpty) {
        setState(() => _error = 'Choose a username.');
        return;
      }
      if (!_usernamePattern.hasMatch(username)) {
        setState(() => _error = 'Use 3 to 32 letters, numbers, dots, dashes or underscores for the username.');
        return;
      }
      if (email.isNotEmpty && !_emailPattern.hasMatch(email)) {
        setState(() => _error = 'That email address does not look right.');
        return;
      }
      final passwordError = validateAdminPassword(passcode);
      if (passwordError != null) {
        setState(() => _error = passwordError);
        return;
      }
      if (passcode != _confirmPasscode.text.trim()) {
        setState(() => _error = 'The two passwords do not match.');
        return;
      }
    } else {
      if (username.isEmpty) {
        setState(() => _error = 'Type your username or email.');
        return;
      }
      if (passcode.isEmpty) {
        setState(() => _error = 'Type your password.');
        return;
      }
    }

    setState(() {
      _error = null;
      _busy = true;
    });

    // Best effort: remember the server address even when it is offline, so
    // the dashboard can reconnect later without re-typing it.
    final url = _normaliseServer(_server.text);
    if (url.isNotEmpty) await StudentApi.setApiUrl(url);

    ({bool ok, String? error, bool offline, bool invalidResponse}) result;
    if (_registerMode) {
      result = await appState.staffRegister(
        name: name,
        username: username,
        passcode: passcode,
        email: email,
        school: _school.text.trim(),
        className: _className.text.trim(),
        setupCode: _setupCode.text.trim(),
        confirmPassword: _confirmPasscode.text.trim(),
      );
    } else {
      result = await appState.staffLogin(username, passcode);
    }
    if (!mounted) return;
    setState(() => _busy = false);
    if (!result.ok) {
      setState(() => _error = result.error ?? (_registerMode ? 'Could not create the administrator account.' : 'Could not sign in.'));
    }
    // Router swaps to the teacher dashboard automatically via AppState.
  }

  @override
  Widget build(BuildContext context) {
    final compact = MediaQuery.sizeOf(context).width < 360;
    final labelStyle = const TextStyle(color: NumoraUI.softText, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny);
    InputDecoration field(String hint) => InputDecoration(
          hintText: hint,
          filled: true,
          fillColor: const Color(0xFFF8FBFE),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: NumoraUI.cardBorder, width: 2)),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: NumoraUI.blue, width: 2)),
        );

    return GameScreen(
      icon: '🧑‍🏫',
      title: 'Teacher / Admin',
      subtitle: 'Works online and offline',
      onBack: () => Navigator.maybePop(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('NUMORA server address', style: TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.label)),
                const SizedBox(height: 6),
                const Text(
                  'Online: use the computer running the NUMORA backend (port 5000) on the same Wi-Fi. Offline: leave this as is and use an administrator account created on this device.',
                  style: TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, height: 1.35),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _server,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: field('http://192.168.1.50:5000'),
                ),
                const SizedBox(height: 10),
                GameButton(
                  label: _checking ? 'Checking…' : 'Check server',
                  onPressed: _checking ? null : () => _checkServer(),
                  color: NumoraUI.blue,
                  darkColor: NumoraUI.blueDark,
                  fontSize: compact ? 16 : 18,
                  minHeight: 50,
                ),
                if (_serverNotice != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: _serverChecked ? NumoraUI.cheerBg : NumoraUI.redSoft,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: _serverChecked ? NumoraUI.cheerBorder : const Color(0xFFF2B8B0)),
                    ),
                    child: Text(_serverNotice!, style: TextStyle(color: _serverChecked ? NumoraUI.cheerText : NumoraUI.redDark, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny)),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          NumoraCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: _modeButton(
                        label: 'Sign In',
                        selected: !_registerMode,
                        onTap: () => _setMode(false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _modeButton(
                        label: 'Create Admin Account',
                        selected: _registerMode,
                        onTap: () => _setMode(true),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  _registerMode ? 'Create an administrator account' : 'Administrator sign in',
                  style: const TextStyle(color: NumoraUI.text, fontWeight: FontWeight.w800, fontSize: NumoraType.body),
                ),
                const SizedBox(height: 2),
                Text(
                  _registerMode
                      ? (_serverChecked ? 'The server will be used when available; otherwise the account is saved on this device.' : 'Saved securely on this device and usable offline.')
                      : 'Use your username or email and password.',
                  style: const TextStyle(color: NumoraUI.softText, fontSize: NumoraType.tiny, height: 1.35),
                ),
                if (_registerMode) ...[
                  const SizedBox(height: 10),
                  Text('Name', style: labelStyle),
                  const SizedBox(height: 4),
                  TextField(controller: _name, decoration: field('e.g. Ms. Reyes')),
                  const SizedBox(height: 8),
                  Text('Email (optional)', style: labelStyle),
                  const SizedBox(height: 4),
                  TextField(controller: _email, keyboardType: TextInputType.emailAddress, autocorrect: false, decoration: field('you@example.com')),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(child: _twoOrOne(compact, _school, 'School (optional)', 'e.g. Sunrise Elementary', labelStyle, field)),
                      if (!compact) const SizedBox(width: 8),
                      if (!compact) Expanded(child: _twoOrOne(false, _className, 'Class (optional)', 'e.g. Grade 2 - Sampaguita', labelStyle, field)),
                    ],
                  ),
                  if (compact) ...[
                    const SizedBox(height: 8),
                    _twoOrOne(false, _className, 'Class (optional)', 'e.g. Grade 2 - Sampaguita', labelStyle, field),
                  ],
                  const SizedBox(height: 8),
                ],
                Text(_registerMode ? 'Username' : 'Username or email', style: labelStyle),
                const SizedBox(height: 4),
                TextField(controller: _username, autocorrect: false, textCapitalization: TextCapitalization.none, decoration: field(_registerMode ? 'e.g. mreyes' : 'e.g. mreyes or you@example.com')),
                const SizedBox(height: 8),
                Text(_registerMode ? 'Password (8+ characters)' : 'Password', style: labelStyle),
                const SizedBox(height: 4),
                TextField(
                  controller: _passcode,
                  obscureText: _obscure,
                  decoration: field(_registerMode ? '8+ characters' : 'Your password').copyWith(
                    suffixIcon: IconButton(
                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                if (_registerMode) ...[
                  const SizedBox(height: 8),
                  Text('Password again', style: labelStyle),
                  const SizedBox(height: 4),
                  TextField(controller: _confirmPasscode, obscureText: true, decoration: field('Type the password again')),
                  const SizedBox(height: 8),
                  Text('Setup code (if the school set one)', style: labelStyle),
                  const SizedBox(height: 4),
                  TextField(controller: _setupCode, autocorrect: false, decoration: field('Only if required')),
                ],
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(color: NumoraUI.redSoft, borderRadius: BorderRadius.circular(12), border: Border.all(color: const Color(0xFFF2B8B0))),
                    child: Text(_error!, style: const TextStyle(color: NumoraUI.redDark, fontWeight: FontWeight.w700, fontSize: NumoraType.tiny)),
                  ),
                ],
                const SizedBox(height: 6),
                const Text('Only administrators can view learner records.', textAlign: TextAlign.center, style: TextStyle(color: NumoraUI.mutedText, fontSize: NumoraType.tiny, fontWeight: FontWeight.w600)),
                const SizedBox(height: 14),
                GameButton(
                  label: _busy ? 'Please wait…' : (_registerMode ? 'Create administrator' : 'Sign in'),
                  onPressed: _busy ? null : _submit,
                  color: NumoraUI.green,
                  darkColor: NumoraUI.greenDark,
                  fontSize: compact ? 17 : 19,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Back to learner app', style: TextStyle(color: NumoraUI.blueDark, fontWeight: FontWeight.w800, decoration: TextDecoration.underline)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeButton({required String label, required bool selected, required VoidCallback onTap}) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? NumoraUI.softFill : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: selected ? NumoraUI.blue : NumoraUI.cardBorder, width: 2),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            color: selected ? NumoraUI.blueDark : NumoraUI.softText,
            fontWeight: FontWeight.w800,
            fontSize: NumoraType.tiny,
          ),
        ),
      ),
    );
  }

  Widget _twoOrOne(bool compact, TextEditingController controller, String label, String hint, TextStyle labelStyle, InputDecoration Function(String) field) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: labelStyle),
        const SizedBox(height: 4),
        TextField(controller: controller, decoration: field(hint)),
      ],
    );
  }
}
