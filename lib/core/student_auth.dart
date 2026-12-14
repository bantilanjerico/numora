import 'accounts.dart';
import 'api.dart';
import 'secret.dart';

Map<String, dynamic> mergeProgress(Map<String, dynamic> base, Map<String, dynamic> incoming) {
  num numMax(String key) {
    final a = (base[key] as num?) ?? 0;
    final b = (incoming[key] as num?) ?? 0;
    return a > b ? a : b;
  }

  List<dynamic> unionList(String key) {
    final out = <dynamic>[];
    final seen = <String>{};
    for (final list in [base[key], incoming[key]]) {
      if (list is List) {
        for (final item in list) {
          final marker = '$item';
          if (!seen.contains(marker)) {
            seen.add(marker);
            out.add(item);
          }
        }
      }
    }
    return out;
  }

  Map<String, dynamic> mergeBestBy(String key) {
    final out = <String, dynamic>{};
    final a = base[key];
    final b = incoming[key];
    if (a is Map) {
      a.forEach((k, v) {
        final n = num.tryParse('$v');
        if (n != null) out['$k'] = n.toDouble();
      });
    }
    if (b is Map) {
      b.forEach((k, v) {
        final n = num.tryParse('$v');
        if (n != null) {
          out['$k'] = ((out['$k'] as num?) ?? 0) > n ? out['$k'] : n.toDouble();
        }
      });
    }
    return out;
  }

  Map<String, dynamic> mergeLevelsBy(String key) {
    final out = <String, List<dynamic>>{};
    for (final source in [base[key], incoming[key]]) {
      if (source is! Map) continue;
      source.forEach((k, v) {
        if (v is! List) return;
        final list = out.putIfAbsent('$k', () => <dynamic>[]);
        for (final item in v) {
          if (!list.contains(item)) list.add(item);
        }
      });
    }
    return out;
  }

  String maxDate(String key) {
    final a = '${base[key] ?? ''}';
    final b = '${incoming[key] ?? ''}';
    return a.compareTo(b) >= 0 ? a : b;
  }

  return {
    ...Accounts.emptyData(),
    ...base,
    ...incoming,
    'totalPoints': numMax('totalPoints').toInt(),
    'xp': numMax('xp').toInt(),
    'streak': numMax('streak').toInt(),
    'bestEasy': numMax('bestEasy').toInt(),
    'bestMedium': numMax('bestMedium').toInt(),
    'bestHard': numMax('bestHard').toInt(),
    'bestGame': numMax('bestGame').toInt(),
    'lessonsCompleted': unionList('lessonsCompleted'),
    'achievements': unionList('achievements'),
    'activitiesCompleted': unionList('activitiesCompleted'),
    'levelsCompleted': unionList('levelsCompleted'),
    'bestByActivity': mergeBestBy('bestByActivity'),
    'levelsByActivity': mergeLevelsBy('levelsByActivity'),
    'lastPlayedOn': maxDate('lastPlayedOn'),
  };
}

String _sessionDay(dynamic session) {
  if (session is! Map) return '';
  final raw = '${session['completed_at'] ?? session['played_at'] ?? session['started_at'] ?? ''}';
  return raw.length >= 10 ? raw.substring(0, 10) : '';
}

/// Rebuild a progress snapshot from server session rows.
Map<String, dynamic> progressFromSessions(List<dynamic> sessions) {
  var totalPoints = 0;
  var bestGame = 0;
  List<dynamic> activities = [];
  List<dynamic> levels = [];
  final levelsByActivity = <String, List<dynamic>>{};
  final bestByActivity = <String, double>{};
  var bestEasy = 0, bestMedium = 0, bestHard = 0;
  final days = <String>{};

  for (final session in sessions) {
    if (session is! Map) continue;
    final activityId = session['activity_id'];
    if (activityId is! String || activityId.isEmpty) continue;
    final stars = int.tryParse('${session['stars'] ?? 0}') ?? 0;
    final score = int.tryParse('${session['score'] ?? 0}') ?? 0;
    final level = session['level'];
    totalPoints += stars < 0 ? 0 : stars;
    if (score > bestGame) bestGame = score;
    if (!activities.contains(activityId)) activities.add(activityId);
    if (level is String && level.isNotEmpty) {
      if (!levels.contains(level)) levels.add(level);
      final list = levelsByActivity.putIfAbsent(activityId, () => <dynamic>[]);
      if (!list.contains(level)) list.add(level);
      if (activityId == 'addNumbers') {
        if (level == 'easy' && score > bestEasy) bestEasy = score;
        if (level == 'medium' && score > bestMedium) bestMedium = score;
        if (level == 'hard' && score > bestHard) bestHard = score;
      }
    }
    final key = (level is String && level.isNotEmpty) ? '$activityId:$level' : activityId;
    final prev = bestByActivity[key] ?? 0;
    if (score.toDouble() > prev) bestByActivity[key] = score.toDouble();
    final day = _sessionDay(session);
    if (day.isNotEmpty) days.add(day);
  }

  // Streak: consecutive-day run ending at the last played day.
  var streak = 0;
  var lastPlayedOn = '';
  if (days.isNotEmpty) {
    final sorted = days.toList()..sort();
    lastPlayedOn = sorted.last;
    var run = 1;
    for (var i = sorted.length - 1; i > 0; i--) {
      final current = DateTime.parse(sorted[i]);
      final previous = DateTime.parse(sorted[i - 1]);
      if (current.difference(previous).inDays == 1) {
        run++;
      } else {
        break;
      }
    }
    streak = run;
  }

  return {
    ...Accounts.emptyData(),
    'totalPoints': totalPoints,
    'xp': totalPoints * 2,
    'streak': streak,
    'bestEasy': bestEasy,
    'bestMedium': bestMedium,
    'bestHard': bestHard,
    'bestGame': bestGame,
    'activitiesCompleted': activities,
    'levelsCompleted': levels,
    'levelsByActivity': levelsByActivity,
    'bestByActivity': bestByActivity,
    'lastPlayedOn': lastPlayedOn,
  };
}

Future<void> applyRemoteProgress(String username, dynamic remoteProgress, dynamic sessions) async {
  final local = await Accounts.getAccountData(username);
  final derived = progressFromSessions(sessions is List ? sessions : const []);
  var merged = mergeProgress(local, derived);
  if (remoteProgress is Map) {
    merged = mergeProgress(merged, Accounts.normaliseData(remoteProgress));
  }
  await Accounts.setAccountData(username, merged);
}

String _normaliseUsername(String? username) => (username ?? '').trim().toLowerCase();

Future<bool> backendReachable() async {
  final url = await StudentApi.getApiUrl();
  if (url.isEmpty) return false;
  return StudentApi.isOnline();
}

Future<Map<String, dynamic>> _applySession(
  String key,
  Map<String, dynamic> payload, {
  String? secretCode,
  bool open = true,
}) async {
  final student = (payload['student'] is Map) ? Map<String, dynamic>.from(payload['student'] as Map) : <String, dynamic>{};
  final serverUsername = _normaliseUsername(student['username']?.toString() ?? key);
  final record = await Accounts.upsertServerAccount(
    username: serverUsername,
    name: student['display_name'] as String?,
    avatar: student['avatar'] as String?,
    secretCode: secretCode,
    serverId: student['id'],
    className: student['class_name'] as String?,
  );
  if (record == null) {
    throw StateError('Could not save the account on this device.');
  }
  final updated = await Accounts.updateAccountAuth(serverUsername, {
    'token': payload['token'] ?? '',
    'tokenExpiresAt': payload['expires_at'] ?? '',
    'deviceId': payload['device_id'] ?? record['deviceId'] ?? '',
    'lastLoginAt': DateTime.now().toIso8601String(),
    'offlineCreated': false,
  });
  try {
    await applyRemoteProgress(serverUsername, payload['progress'], payload['sessions']);
  } catch (_) {}
  if (open) await Accounts.startSession(serverUsername);
  return updated ?? record;
}

class StudentAuth {
  static Future<({bool ok, Map<String, dynamic>? account, String? error, bool offline})> register({
    required String name,
    required String username,
    required String avatar,
    required String secretCode,
  }) async {
    final key = _normaliseUsername(username);
    if (key.isEmpty) {
      return (ok: false, account: null, error: 'Please choose a username.', offline: false);
    }
    final secretError = validateSecret(secretCode);
    if (secretError != null) {
      return (ok: false, account: null, error: secretError, offline: false);
    }
    if (await Accounts.accountExists(key)) {
      return (ok: false, account: null, error: 'That username is already taken. Try another one.', offline: false);
    }

    if (await backendReachable()) {
      final deviceId = randomHex(16);
      final result = await StudentApi.studentRegister({
        'username': key,
        'name': name.trim(),
        'display_name': name.trim(),
        'avatar': avatar,
        'secret_code': secretCode.trim(),
        'device_id': deviceId,
        'device_name': 'NUMORA device',
      });
      if (result.ok && result.data is Map && (result.data as Map)['token'] != null) {
        try {
          final account = await _applySession(
            key,
            Map<String, dynamic>.from(result.data as Map),
            secretCode: secretCode.trim(),
            open: false,
          );
          return (ok: true, account: account, error: null, offline: false);
        } catch (_) {
          return (ok: false, account: null, error: 'Account created, but it could not be saved on this device.', offline: false);
        }
      }
      if (!result.offline) {
        return (ok: false, account: null, error: result.error ?? 'Could not create the account. Please try again.', offline: false);
      }
      // Server vanished mid-call — fall through to the offline path.
    }

    final created = await Accounts.createAccount(name: name, username: key, avatar: avatar, secretCode: secretCode);
    if (!created.ok) {
      return (ok: false, account: null, error: created.error ?? 'Could not create the account.', offline: true);
    }
    await Accounts.updateAccountAuth(key, {'offlineCreated': true});
    return (ok: true, account: created.account, error: null, offline: true);
  }

  static Future<({bool ok, Map<String, dynamic>? account, String? error, bool offline, bool online, bool restored})> login(
    String username,
    String secretCode,
  ) async {
    final key = _normaliseUsername(username);
    final local = await Accounts.getAccount(key);
    final secret = secretCode.trim();

    // Legacy username-only accounts (created before secret codes existed).
    if (local != null && (local['codeHash'] ?? '') == '' && secret.isEmpty) {
      final legacy = await Accounts.login(key);
      final online = await backendReachable();
      return (ok: legacy.ok, account: legacy.account, error: legacy.error, offline: !online, online: online, restored: false);
    }

    if (await backendReachable()) {
      if (secret.isEmpty) {
        return (ok: false, account: null, error: 'Please type your secret code.', offline: false, online: true, restored: false);
      }
      final storedDeviceId = local?['deviceId'];
      final deviceId = (storedDeviceId is String && storedDeviceId.isNotEmpty) ? storedDeviceId : randomHex(16);
      final result = await StudentApi.studentLogin({
        'username': key,
        'secret_code': secret,
        'device_id': deviceId,
        'device_name': 'NUMORA device',
      });
      if (result.ok && result.data is Map && (result.data as Map)['token'] != null) {
        try {
          final account = await _applySession(
            key,
            Map<String, dynamic>.from(result.data as Map),
            secretCode: secret,
          );
          return (ok: true, account: account, error: null, offline: false, online: true, restored: true);
        } catch (_) {
          return (ok: false, account: null, error: 'Signed in, but the profile could not be saved on this device.', offline: false, online: true, restored: false);
        }
      }
      if (result.offline) {
        return _offlineLogin(key, secret, online: false);
      }
      if (result.status == 401) {
        // The account was created offline and the server does not know it yet —
        // re-register it on the fly so the child is not locked out.
        if (local != null && local['offlineCreated'] == true) {
          final registered = await StudentApi.studentRegister({
            'username': key,
            'name': local['name'],
            'display_name': local['name'],
            'avatar': local['avatar'],
            'secret_code': secret,
            'device_id': deviceId,
            'device_name': 'NUMORA device',
          });
          if (registered.ok && registered.data is Map && (registered.data as Map)['token'] != null) {
            try {
              final account = await _applySession(
                key,
                Map<String, dynamic>.from(registered.data as Map),
                secretCode: secret,
              );
              return (ok: true, account: account, error: null, offline: false, online: true, restored: true);
            } catch (_) {
              return (ok: false, account: null, error: 'Could not finish signing in.', offline: false, online: true, restored: false);
            }
          }
          if (registered.status == 409) {
            return (ok: false, account: null, error: 'This username is already registered with another secret code.', offline: false, online: true, restored: false);
          }
          if (registered.offline) {
            return _offlineLogin(key, secret, online: false);
          }
          return (ok: false, account: null, error: registered.error ?? 'Could not finish signing in.', offline: false, online: true, restored: false);
        }
        return (ok: false, account: null, error: 'Incorrect username or secret code.', offline: false, online: true, restored: false);
      }
      return (ok: false, account: null, error: result.error ?? 'Could not sign in. Please try again.', offline: false, online: true, restored: false);
    }

    return _offlineLogin(key, secret, online: false);
  }

  static Future<({bool ok, Map<String, dynamic>? account, String? error, bool offline, bool online, bool restored})> _offlineLogin(
    String key,
    String secret, {
    required bool online,
  }) async {
    final local = await Accounts.login(key, secret);
    return (ok: local.ok, account: local.account, error: local.error, offline: true, online: online, restored: false);
  }

  static Future<({bool ok, bool expired})> validateSession(Map<String, dynamic>? account) async {
    final token = '${account?['token'] ?? ''}';
    if (token.isEmpty) return (ok: true, expired: false);
    if (!await backendReachable()) return (ok: true, expired: false);
    final result = await StudentApi.studentMe(token);
    if (result.ok && result.data is Map && (result.data as Map)['student'] != null) {
      final student = Map<String, dynamic>.from((result.data as Map)['student'] as Map);
      await Accounts.upsertServerAccount(
        username: '${student['username'] ?? account?['username']}',
        name: student['display_name'] as String?,
        avatar: student['avatar'] as String?,
        serverId: student['id'],
        className: student['class_name'] as String?,
      );
      return (ok: true, expired: false);
    }
    if (result.status == 401) {
      await Accounts.clearAccountToken('${account?['username'] ?? ''}');
      return (ok: false, expired: true);
    }
    return (ok: true, expired: false);
  }

  static Future<void> logout(Map<String, dynamic>? account) async {
    final token = '${account?['token'] ?? ''}';
    if (token.isNotEmpty) {
      try {
        await StudentApi.studentLogout(token);
      } catch (_) {}
    }
    final username = '${account?['username'] ?? ''}';
    if (username.trim().isNotEmpty) {
      await Accounts.clearAccountToken(username);
    }
    await Accounts.logout();
  }
}
