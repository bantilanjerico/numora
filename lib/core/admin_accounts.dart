import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'accounts.dart';
import 'secret.dart';
import 'storage.dart';

const _adminsKey = 'numora_admins';
const _adminSessionKey = 'numora_admin_session';

/// PBKDF2-HMAC-SHA256 work factor for admin passwords stored on the device.
/// The server uses Werkzeug's password hasher; local admins use this so a
/// password is never written to disk in plain text.
const int adminHashIterations = 12000;

final RegExp _usernamePattern = RegExp(r'^[a-z0-9._-]{3,32}$');
final RegExp _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

String _normalise(String? value) => (value ?? '').trim().toLowerCase();

Map<String, dynamic> _asStringMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return Map<String, dynamic>.from(raw);
  if (raw is Map) return raw.map((k, v) => MapEntry('$k', v));
  return {};
}

List<int> _hexToBytes(String hex) {
  final clean = hex.length.isOdd ? '0$hex' : hex;
  final out = <int>[];
  for (var i = 0; i < clean.length; i += 2) {
    out.add(int.parse(clean.substring(i, i + 2), radix: 16));
  }
  return out;
}

String _pbkdf2Hex(String password, String saltHex, int iterations) {
  final hmac = Hmac(sha256, utf8.encode(password));
  final salt = _hexToBytes(saltHex);
  final block = <int>[...salt, 0, 0, 0, 1];
  var u = hmac.convert(block).bytes;
  final out = List<int>.from(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < out.length; j++) {
      out[j] ^= u[j];
    }
  }
  return out.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
}

String? validateAdminPassword(String? password) {
  final value = (password ?? '');
  if (value.isEmpty) return 'Please choose a password.';
  if (value.length < 8) return 'The password must be at least 8 characters.';
  if (value.length > 128) return 'The password is too long (maximum 128 characters).';
  return null;
}

/// Local administrator accounts and their persisted session.
///
/// These live in a completely separate store from learner accounts so an
/// ordinary student can never sign in to the admin dashboard with a student
/// username/secret code. When the NUMORA server is reachable, registration and
/// login go through the backend first; this store is the offline mirror.
class AdminAccounts {
  static Future<Map<String, dynamic>> getAdmins() async =>
      _asStringMap(await Store.instance.readJsonMap(_adminsKey));

  static Future<Map<String, dynamic>?> getAdmin(String username) async {
    final admins = await getAdmins();
    final direct = admins[_normalise(username)];
    if (direct is Map) return _asStringMap(direct);
    final key = _normalise(username);
    if (key.contains('@')) {
      for (final value in admins.values) {
        if (value is Map && '${value['email'] ?? ''}'.trim().toLowerCase() == key) {
          return _asStringMap(value);
        }
      }
    }
    return null;
  }

  static Future<bool> adminExists(String username) async =>
      (await getAdmin(username)) != null;

  static int _nextId(Map<String, dynamic> admins) {
    var maxId = 0;
    for (final value in admins.values) {
      final id = int.tryParse('${(value as Map)['id'] ?? 0}') ?? 0;
      if (id > maxId) maxId = id;
    }
    return maxId + 1;
  }

  /// Public/sanitised administrator record — never contains the hash or salt.
  static Map<String, dynamic> publicAdmin(Map<String, dynamic> admin) => {
        'id': admin['id'],
        'username': admin['username'],
        'name': admin['name'],
        'email': admin['email'],
        'school': admin['school'],
        'class_name': admin['class_name'],
        'role': 'teacher_admin',
        'createdAt': admin['createdAt'],
        'lastLoginAt': admin['lastLoginAt'],
        'local': true,
      };

  static Future<({bool ok, Map<String, dynamic>? account, String? error})> create({
    required String name,
    required String username,
    required String password,
    String? email,
    String? school,
    String? className,
  }) async {
    final key = _normalise(username);
    final display = name.trim();
    final emailKey = _normalise(email);
    if (key.isEmpty) {
      return (ok: false, account: null, error: 'Please choose a username.');
    }
    if (!_usernamePattern.hasMatch(key)) {
      return (ok: false, account: null, error: 'Use 3 to 32 letters, numbers, dots, dashes or underscores.');
    }
    if (display.isEmpty) {
      return (ok: false, account: null, error: 'Please enter your name.');
    }
    if (emailKey.isNotEmpty && !_emailPattern.hasMatch(emailKey)) {
      return (ok: false, account: null, error: 'That email address does not look right.');
    }
    final passwordError = validateAdminPassword(password);
    if (passwordError != null) return (ok: false, account: null, error: passwordError);

    final admins = await getAdmins();
    if (admins.containsKey(key)) {
      return (ok: false, account: null, error: 'That administrator username is already taken.');
    }
    if (emailKey.isNotEmpty) {
      for (final value in admins.values) {
        if (value is Map && '${value['email'] ?? ''}'.trim().toLowerCase() == emailKey) {
          return (ok: false, account: null, error: 'That administrator email is already registered.');
        }
      }
    }
    // Keep the two identity spaces separate: an admin username must not be an
    // existing learner account on this device.
    if (await Accounts.accountExists(key)) {
      return (ok: false, account: null, error: 'That username belongs to a learner account. Choose another.');
    }

    final salt = randomHex(16);
    final now = DateTime.now().toIso8601String();
    final record = <String, dynamic>{
      'id': _nextId(admins),
      'username': key,
      'name': display,
      'email': emailKey.isEmpty ? '' : emailKey,
      'school': (school ?? '').trim(),
      'class_name': (className ?? '').trim(),
      'role': 'teacher_admin',
      'passwordSalt': salt,
      'passwordHash': _pbkdf2Hex(password, salt, adminHashIterations),
      'iterations': adminHashIterations,
      'createdAt': now,
      'lastLoginAt': '',
      'local': true,
    };
    admins[key] = record;
    await Store.instance.writeJson(_adminsKey, admins);
    await _startSession(key);
    return (ok: true, account: publicAdmin(record), error: null);
  }

  static Future<({bool ok, Map<String, dynamic>? account, String? error})> login(
    String username,
    String password,
  ) async {
    final key = _normalise(username);
    if (key.isEmpty) {
      return (ok: false, account: null, error: 'Please enter your username or email.');
    }
    final admin = await getAdmin(key);
    if (admin == null) {
      return (ok: false, account: null, error: 'No administrator account matches that username or email.');
    }
    if (password.isEmpty) {
      return (ok: false, account: null, error: 'Please enter your password.');
    }
    final salt = '${admin['passwordSalt'] ?? ''}';
    final storedHash = '${admin['passwordHash'] ?? ''}';
    final iterations = int.tryParse('${admin['iterations'] ?? adminHashIterations}') ?? adminHashIterations;
    if (salt.isEmpty || storedHash.isEmpty) {
      return (ok: false, account: null, error: 'This administrator account is damaged. Create it again.');
    }
    final actual = _pbkdf2Hex(password, salt, iterations);
    if (actual != storedHash) {
      return (ok: false, account: null, error: 'Incorrect username or password.');
    }
    await updateLastLogin('${admin['username']}');
    await _startSession('${admin['username']}');
    final refreshed = await getAdmin('${admin['username']}');
    return (ok: true, account: publicAdmin(refreshed ?? admin), error: null);
  }

  static Future<void> updateLastLogin(String username) async {
    final admins = await getAdmins();
    final key = _normalise(username);
    final admin = admins[key];
    if (admin is! Map) return;
    final copy = _asStringMap(admin);
    copy['lastLoginAt'] = DateTime.now().toIso8601String();
    admins[key] = copy;
    await Store.instance.writeJson(_adminsKey, admins);
  }

  static Future<void> _startSession(String username) async {
    await Store.instance.writeJson(_adminSessionKey, {'username': _normalise(username)});
  }

  static Future<Map<String, dynamic>?> getSession() async {
    final raw = await Store.instance.readJsonMap(_adminSessionKey);
    final username = raw?['username'];
    if (username is! String || username.isEmpty) return null;
    final admin = await getAdmin(username);
    if (admin == null) return null;
    // Server-only mirrors have no local password, so they must never restore
    // an offline admin session (that would bypass server token expiry).
    if (admin['serverOnly'] == true) return null;
    return publicAdmin(admin);
  }

  static Future<void> logout() async {
    await Store.instance.remove(_adminSessionKey);
  }

  /// Creates a local mirror of a server-authenticated administrator. Used so
  /// an online admin can open the dashboard again after a restart even when
  /// the server is temporarily unreachable.
  static Future<Map<String, dynamic>?> upsertServerAdmin(Map<String, dynamic> teacher) async {
    final key = _normalise('${teacher['username'] ?? ''}');
    if (key.isEmpty) return null;
    final admins = await getAdmins();
    final existing = admins[key] is Map ? _asStringMap(admins[key]) : <String, dynamic>{};
    final now = DateTime.now().toIso8601String();
    final record = {
      ...existing,
      'id': existing['id'] ?? _nextId(admins),
      'username': key,
      'name': '${teacher['name'] ?? existing['name'] ?? key}',
      'email': '${teacher['email'] ?? existing['email'] ?? ''}'.toLowerCase(),
      'school': '${teacher['school'] ?? existing['school'] ?? ''}',
      'class_name': '${teacher['class_name'] ?? existing['class_name'] ?? ''}',
      'role': 'teacher_admin',
      'passwordSalt': existing['passwordSalt'] ?? '',
      'passwordHash': existing['passwordHash'] ?? '',
      'iterations': existing['iterations'] ?? adminHashIterations,
      'createdAt': existing['createdAt'] ?? now,
      'lastLoginAt': now,
      'local': true,
      'serverOnly': true,
    };
    admins[key] = record;
    await Store.instance.writeJson(_adminsKey, admins);
    await _startSession(key);
    return publicAdmin(record);
  }
}
