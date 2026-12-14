import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/accounts.dart';
import '../core/admin_accounts.dart';
import '../core/music.dart';
import '../core/sound.dart';
import '../core/student_auth.dart';
import '../core/storage.dart';
import '../core/teacher_api.dart';
import '../core/voice.dart';
import '../core/sync.dart';

const animationsEnabledKey = 'numora_animations_enabled';
const starsEnabledKey = 'numora_stars_enabled';
const languageKey = 'numora_language';

/// Root application state: learner session, teacher session and local
/// preferences. Mirrors AuthContext + StaffAuthContext + PrefsContext.
class AppState extends ChangeNotifier {
  Map<String, dynamic>? _account;
  Map<String, dynamic>? _teacher;
  String? _teacherToken;
  bool _localAdmin = false;
  bool _authLoading = true;
  bool _staffLoading = true;
  bool _animationsEnabled = true;
  bool _starsEnabled = true;
  String _language = 'en';
  String? _authGate; // 'Register' | 'Login' | null
  bool _freshSignIn = false;
  int _accountDataVersion = 0;
  Timer? _syncTimer;

  Map<String, dynamic>? get account => _account;
  Map<String, dynamic>? get teacher => _teacher;
  String? get teacherToken => _teacherToken;
  bool get isLocalAdmin => _localAdmin;
  bool get isAdminSignedIn => _teacher != null;
  bool get authLoading => _authLoading;
  bool get staffLoading => _staffLoading;

  bool get isLoading => _authLoading || _staffLoading;
  bool get animationsEnabled => _animationsEnabled;
  bool get starsEnabled => _starsEnabled;
  bool get soundEnabled => SoundService.instance.enabled;
  bool get musicEnabled => MusicService.instance.enabled;
  double get soundVolume => SoundService.instance.volume;
  double get musicVolume => MusicService.instance.volume;
  String get language => _language;
  String? get authGate => _authGate;
  bool get freshSignIn => _freshSignIn;

  /// Bumped whenever account progress changes so screens can re-read it.
  int get accountDataVersion => _accountDataVersion;
  void bumpAccountData() {
    _accountDataVersion++;
    notifyListeners();
  }

  String get username => '${_account?['username'] ?? ''}';

  Future<void> boot() async {
    await Store.instance.init();
    await SoundService.instance.init();
    await MusicService.instance.init();
    await loadPreferences();
    await _restoreSession();
    await _restoreStaffSession();
    notifyListeners();
  }

  Future<void> loadPreferences() async {
    try {
      final animations = await Store.instance.readString(animationsEnabledKey);
      _animationsEnabled = animations != '0';
    } catch (_) {
      _animationsEnabled = true;
    }
    try {
      final stars = await Store.instance.readString(starsEnabledKey);
      _starsEnabled = stars != '0';
    } catch (_) {
      _starsEnabled = true;
    }
    try {
      final language = await Store.instance.readString(languageKey);
      _language = (language == 'en' || language == 'fil') ? language! : 'en';
    } catch (_) {
      _language = 'en';
    }
    VoiceService.setLanguage(_language);
  }

  Future<void> setAnimationsEnabled(bool value) async {
    _animationsEnabled = value;
    try {
      await Store.instance.writeString(animationsEnabledKey, value ? '1' : '0');
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setStarsEnabled(bool value) async {
    _starsEnabled = value;
    try {
      await Store.instance.writeString(starsEnabledKey, value ? '1' : '0');
    } catch (_) {}
    notifyListeners();
  }

  Future<void> setLanguage(String value) async {
    _language = (value == 'fil') ? 'fil' : 'en';
    try {
      await Store.instance.writeString(languageKey, _language);
    } catch (_) {}
    VoiceService.setLanguage(_language);
    VoiceService.forgetLastSpoken();
    notifyListeners();
  }

  Future<void> setSoundEnabled(bool value) async {
    await SoundService.instance.setSoundEnabled(value);
    notifyListeners();
  }

  Future<void> setMusicEnabled(bool value) async {
    await MusicService.instance.setMusicEnabled(value);
    if (value) await MusicService.instance.ensurePlaying('practice');
    notifyListeners();
  }

  Future<void> setSoundVolume(double value) async {
    await SoundService.instance.setSoundVolume(value);
    notifyListeners();
  }

  Future<void> setMusicVolume(double value) async {
    await MusicService.instance.setMusicVolume(value);
    notifyListeners();
  }

  Future<void> ensureTrack(String name) => MusicService.instance.ensurePlaying(name);
  Future<void> pauseAudio() => MusicService.instance.pauseMusic();
  Future<void> resumeAudio() => MusicService.instance.resumeMusic();

  Future<void> _restoreSession() async {
    _authLoading = true;
    try {
      final session = await Accounts.getSession();
      _account = session;
      if (session != null) {
        final validation = await StudentAuth.validateSession(session);
        if (!validation.ok) {
          _account = null;
          _authGate = 'Login';
        }
      }
    } catch (_) {
      _account = null;
    } finally {
      _authLoading = false;
    }
  }

  Future<void> _restoreStaffSession() async {
    _staffLoading = true;
    try {
      final stored = await TeacherApi.loadSession();
      if (stored != null && stored.teacher['role'] == 'teacher_admin') {
        // Re-verify with the server; keep the session when offline,
        // eject only on a hard 401/invalid answer.
        final verified = await TeacherApi.me(stored.token);
        if (verified['ok'] == true && verified['data'] is Map && (verified['data'] as Map)['teacher'] != null) {
          _teacher = Map<String, dynamic>.from((verified['data'] as Map)['teacher'] as Map);
          _teacherToken = stored.token;
          _localAdmin = false;
          return;
        }
        if (verified['unauthorized'] == true || verified['invalidResponse'] == true) {
          await TeacherApi.clearSession();
        } else {
          _teacher = stored.teacher;
          _teacherToken = stored.token;
          _localAdmin = false;
          return;
        }
      } else if (stored != null) {
        await TeacherApi.clearSession();
      }

      // No usable server session — fall back to a locally created admin.
      final local = await AdminAccounts.getSession();
      if (local != null) {
        _teacher = local;
        _teacherToken = null;
        _localAdmin = true;
        return;
      }
      _teacher = null;
      _teacherToken = null;
      _localAdmin = false;
    } catch (_) {
      // Even when the network layer throws, a saved local admin can still
      // open the offline dashboard.
      try {
        final local = await AdminAccounts.getSession();
        if (local != null) {
          _teacher = local;
          _teacherToken = null;
          _localAdmin = true;
          return;
        }
      } catch (_) {}
      _teacher = null;
      _teacherToken = null;
      _localAdmin = false;
    } finally {
      _staffLoading = false;
    }
  }

  /// Public so the app lifecycle observer can flush on resume.
  Future<void> syncNowNow() => _syncNow();

  Future<void> _syncNow() async {
    final username = this.username;
    if (username.isEmpty) return;
    try {
      await syncNow(username);
    } catch (_) {}
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    super.dispose();
  }

  void requestAuth(String screen) {
    _authGate = screen;
    notifyListeners();
  }

  void clearAuthGate() {
    _authGate = null;
    notifyListeners();
  }

  void clearFreshSignIn() {
    _freshSignIn = false;
  }

  Future<({bool ok, String? error, bool offline})> login(String username, String secretCode) async {
    final result = await StudentAuth.login(username, secretCode);
    if (result.ok) {
      _freshSignIn = true;
      _account = result.account;
      bumpAccountData();
      notifyListeners();
      return (ok: true, error: null, offline: result.offline);
    }
    return (ok: false, error: result.error, offline: result.offline);
  }

  Future<({bool ok, String? error, bool offline})> register({
    required String name,
    required String username,
    required String avatar,
    required String secretCode,
  }) async {
    final result = await StudentAuth.register(name: name, username: username, avatar: avatar, secretCode: secretCode);
    if (result.ok) {
      return (ok: true, error: null, offline: result.offline);
    }
    return (ok: false, error: result.error, offline: result.offline);
  }

  Future<void> logout() async {
    final account = _account;
    await StudentAuth.logout(account);
    _account = null;
    _authGate = 'Login';
    _freshSignIn = false;
    notifyListeners();
  }

  Future<void> refreshAccount() async {
    _account = await Accounts.getSession();
    bumpAccountData();
    notifyListeners();
  }

  // ---- teacher / admin ----

  /// Signs in against the server when possible, then falls back to a locally
  /// created administrator so the dashboard keeps working offline.
  Future<({bool ok, String? error, bool offline, bool invalidResponse})> staffLogin(String username, String passcode) async {
    final result = await TeacherApi.login(username: username, passcode: passcode);
    if (result['ok'] == true) {
      final server = await _staffSessionFrom(result);
      if (server.ok) return server;
      // If the server accepted but the payload was not a usable admin session,
      // try the local mirror rather than leaving the user stranded.
      if (result['offline'] == true || result['invalidResponse'] == true) {
        return _localStaffLogin(username, passcode, result);
      }
      return server;
    }
    return _localStaffLogin(username, passcode, result);
  }

  Future<({bool ok, String? error, bool offline, bool invalidResponse})> _localStaffLogin(
    String username,
    String passcode,
    Map<String, dynamic> serverResult,
  ) async {
    final local = await AdminAccounts.login(username, passcode);
    if (local.ok && local.account != null) {
      _teacher = local.account;
      _teacherToken = null;
      _localAdmin = true;
      notifyListeners();
      return (ok: true, error: null, offline: true, invalidResponse: false);
    }
    final offline = serverResult['offline'] == true;
    final invalid = serverResult['invalidResponse'] == true;
    final serverError = '${serverResult['error'] ?? ''}'.trim();
    // When the server answered with a real auth error, show that. Offline (or
    // a broken server response) is the only case where the local account's
    // message is more useful.
    final message = offline || invalid
        ? (local.error ?? (serverError.isEmpty ? 'Could not sign in while offline.' : serverError))
        : (serverError.isNotEmpty ? serverError : (local.error ?? 'Could not sign in.'));
    return (ok: false, error: message, offline: offline, invalidResponse: invalid);
  }

  /// Creates a server administrator when the backend is available. If the
  /// server cannot be reached (or registration is closed), a local
  /// administrator is created instead so NUMORA still works offline.
  Future<({bool ok, String? error, bool offline, bool invalidResponse})> staffRegister({
    required String name,
    required String username,
    required String passcode,
    String? email,
    String? school,
    String? className,
    String? setupCode,
    String? confirmPassword,
  }) async {
    final result = await TeacherApi.register(
      name: name,
      username: username,
      passcode: passcode,
      email: email,
      school: school,
      className: className,
      setupCode: setupCode,
      confirmPassword: confirmPassword,
    );
    if (result['ok'] == true) {
      final server = await _staffSessionFrom(result);
      if (server.ok) return server;
      return server;
    }

    final status = result['status'];
    final fallbackAllowed = result['offline'] == true ||
        result['invalidResponse'] == true ||
        status == 403;
    if (!fallbackAllowed) {
      return (
        ok: false,
        error: '${result['error'] ?? 'Could not create the administrator account.'}',
        offline: false,
        invalidResponse: result['invalidResponse'] == true,
      );
    }

    final local = await AdminAccounts.create(
      name: name,
      username: username,
      password: passcode,
      email: email,
      school: school,
      className: className,
    );
    if (local.ok && local.account != null) {
      _teacher = local.account;
      _teacherToken = null;
      _localAdmin = true;
      notifyListeners();
      return (ok: true, error: null, offline: true, invalidResponse: false);
    }
    return (
      ok: false,
      error: local.error ?? '${result['error'] ?? 'Could not create the administrator account.'}',
      offline: result['offline'] == true,
      invalidResponse: false,
    );
  }

  Future<({bool ok, String? error, bool offline, bool invalidResponse})> _staffSessionFrom(Map<String, dynamic> result) async {
    if (result['ok'] != true) {
      return (
        ok: false,
        error: '${result['error'] ?? 'Could not sign in.'}',
        offline: result['offline'] == true,
        invalidResponse: result['invalidResponse'] == true,
      );
    }
    final payload = result['data'];
    if (!TeacherApi.isTeacherSession(payload)) {
      await TeacherApi.clearSession();
      return (ok: false, error: _invalidMessage(), offline: false, invalidResponse: true);
    }
    final persisted = await TeacherApi.persistSession(payload);
    if (persisted == null) {
      await TeacherApi.clearSession();
      return (ok: false, error: 'Signed in, but the session could not be saved on this device. Please try again.', offline: false, invalidResponse: false);
    }
    if (persisted.teacher['role'] != 'teacher_admin') {
      await TeacherApi.clearSession();
      return (ok: false, error: 'This account is not a teacher administrator.', offline: false, invalidResponse: false);
    }
    // The server session (token + profile) is already persisted by
    // TeacherApi. Local admin records are only for administrators created
    // offline, so an expired server token can never be bypassed with a
    // password-less mirror.
    _teacher = persisted.teacher;
    _teacherToken = persisted.token;
    _localAdmin = false;
    notifyListeners();
    return (ok: true, error: null, offline: false, invalidResponse: false);
  }

  String _invalidMessage() =>
      'The server did not return a valid teacher session. Please check the server address and try again.';

  Future<void> staffLogout() async {
    final token = _teacherToken;
    if (token != null && token.isNotEmpty) {
      try {
        await TeacherApi.logout(token);
      } catch (_) {}
    }
    await TeacherApi.clearSession();
    await AdminAccounts.logout();
    _teacher = null;
    _teacherToken = null;
    _localAdmin = false;
    notifyListeners();
  }
}


