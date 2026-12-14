import 'avatars.dart';
import 'secret.dart';
import 'storage.dart';

const _accountsKey = 'numora_accounts';
const _sessionKey = 'numora_session';
const _legacyTotalPoints = 'mathfun_total_points';
const _legacyBestEasy = 'mathfun_addition_best_easy';
const _legacyBestMedium = 'mathfun_addition_best_medium';
const _legacyBestHard = 'mathfun_addition_best_hard';
const _legacyBestGame = 'mathfun_best_score';
const _legacyLessons = 'mathfun_lessons_completed';

String _normalise(String? username) => (username ?? '').trim().toLowerCase();

String dataKey(String username) => 'numora_data_${_normalise(username)}';

Map<String, dynamic> _asStringMap(dynamic raw) {
  if (raw is Map<String, dynamic>) return Map<String, dynamic>.from(raw);
  if (raw is Map) {
    return raw.map((k, v) => MapEntry('$k', v));
  }
  return {};
}

Future<void> saveAccountsMap(Map<String, dynamic> accounts) =>
    Store.instance.writeJson(_accountsKey, accounts);

class Accounts {
  static const defaultAvatar = kDefaultAvatar;

  static Future<Map<String, dynamic>> getAccounts() async {
    return _asStringMap(await Store.instance.readJsonMap(_accountsKey));
  }

  static Future<Map<String, dynamic>?> getAccount(String username) async {
    final accounts = await getAccounts();
    final account = accounts[_normalise(username)];
    return account is Map ? _asStringMap(account) : null;
  }

  static int _nextAccountId(Map<String, dynamic> accounts) {
    var maxId = 0;
    for (final account in accounts.values) {
      final id = int.tryParse('${(account as Map)['id'] ?? 0}') ?? 0;
      if (id > maxId) maxId = id;
    }
    return maxId + 1;
  }

  static Future<Map<String, dynamic>?> updateAccountAuth(String username, Map<String, dynamic> changes) async {
    final key = _normalise(username);
    final accounts = await getAccounts();
    final account = accounts[key];
    if (account is! Map) return null;
    final merged = {..._asStringMap(account), ...changes};
    accounts[key] = merged;
    await saveAccountsMap(accounts);
    return merged;
  }

  static Future<void> startSession(String username) async {
    final key = _normalise(username);
    if (key.isEmpty) return;
    await Store.instance.writeJson(_sessionKey, {'username': key});
  }

  static Future<bool> clearAccountToken(String username) async {
    return (await updateAccountAuth(username, {
      'token': '',
      'tokenExpiresAt': '',
      'deviceId': '',
    })) != null;
  }

  static Future<bool> accountExists(String username) async {
    final accounts = await getAccounts();
    return accounts.containsKey(_normalise(username));
  }

  static Future<bool> updateAccountName(String username, String name) async {
    final key = _normalise(username);
    final accounts = await getAccounts();
    final account = accounts[key];
    if (account is! Map) return false;
    final merged = _asStringMap(account);
    merged['name'] = name.trim();
    accounts[key] = merged;
    await saveAccountsMap(accounts);
    return true;
  }

  static Future<bool> updateAccountAvatar(String username, String avatar) async {
    final key = _normalise(username);
    final accounts = await getAccounts();
    final account = accounts[key];
    if (account is! Map) return false;
    final merged = _asStringMap(account);
    merged['avatar'] = avatar;
    accounts[key] = merged;
    await saveAccountsMap(accounts);
    return true;
  }

  static Map<String, dynamic> emptyData() => {
        'totalPoints': 0,
        'streak': 0,
        'bestEasy': 0,
        'bestMedium': 0,
        'bestHard': 0,
        'bestGame': 0,
        'lessonsCompleted': <dynamic>[],
        'achievements': <dynamic>[],
        'xp': 0,
        'activitiesCompleted': <dynamic>[],
        'bestByActivity': <String, dynamic>{},
        'lastPlayedOn': '',
        'levelsCompleted': <dynamic>[],
        'levelsByActivity': <String, dynamic>{},
      };

  /// Repairs a possibly-corrupt stored blob into a sane shape. Never throws.
  static Map<String, dynamic> normaliseData(dynamic raw) {
    if (raw is! Map) return emptyData();
    final source = _asStringMap(raw);
    num numOr(String key) {
      final value = source[key];
      if (value is num && value.isFinite) return value;
      final parsed = num.tryParse('$value');
      return (parsed != null && parsed.isFinite) ? parsed : 0;
    }

    List<dynamic> listOf(String key) {
      final value = source[key];
      if (value is! List) return <dynamic>[];
      return value.where((v) => v is String || v is num).toList();
    }

    Map<String, dynamic> bestByActivity() {
      final value = source['bestByActivity'];
      if (value is! Map) return <String, dynamic>{};
      final out = <String, dynamic>{};
      value.forEach((k, v) {
        final n = v is num ? v : num.tryParse('$v');
        if (n != null && n.isFinite) out['$k'] = n.toDouble();
      });
      return out;
    }

    Map<String, dynamic> levelsByActivity() {
      final value = source['levelsByActivity'];
      if (value is! Map) return <String, dynamic>{};
      final out = <String, dynamic>{};
      value.forEach((k, v) {
        if (v is List) {
          out['$k'] = v.where((item) => item is String || item is num).toList();
        }
      });
      return out;
    }

    return {
      'totalPoints': numOr('totalPoints').toInt(),
      'streak': numOr('streak').toInt(),
      'bestEasy': numOr('bestEasy').toInt(),
      'bestMedium': numOr('bestMedium').toInt(),
      'bestHard': numOr('bestHard').toInt(),
      'bestGame': numOr('bestGame').toInt(),
      'lessonsCompleted': listOf('lessonsCompleted'),
      'achievements': listOf('achievements'),
      'xp': numOr('xp').toInt(),
      'activitiesCompleted': listOf('activitiesCompleted'),
      'bestByActivity': bestByActivity(),
      'lastPlayedOn': source['lastPlayedOn'] is String ? source['lastPlayedOn'] : '',
      'levelsCompleted': listOf('levelsCompleted'),
      'levelsByActivity': levelsByActivity(),
    };
  }

  static Future<Map<String, dynamic>> getAccountData(String username) async {
    final raw = await Store.instance.readJsonMap(dataKey(username));
    return normaliseData(raw);
  }

  static Future<void> setAccountData(String username, Map<String, dynamic> data) async {
    await Store.instance.writeJson(dataKey(username), normaliseData(data));
  }

  static Future<Map<String, dynamic>> updateAccountData(
    String username,
    Map<String, dynamic> Function(Map<String, dynamic> current) update,
  ) async {
    final current = await getAccountData(username);
    final next = normaliseData(update(current));
    await setAccountData(username, next);
    return next;
  }

  static Future<Map<String, dynamic>> _readLegacyData() async {
    final out = <String, dynamic>{
      'totalPoints': 0,
      'bestEasy': 0,
      'bestMedium': 0,
      'bestHard': 0,
      'bestGame': 0,
      'lessons': <dynamic>[],
    };
    int numAt(String? raw) => int.tryParse('${raw ?? ''}') ?? 0;
    try {
      final points = await Store.instance.readString(_legacyTotalPoints);
      final easy = await Store.instance.readString(_legacyBestEasy);
      final medium = await Store.instance.readString(_legacyBestMedium);
      final hard = await Store.instance.readString(_legacyBestHard);
      final best = await Store.instance.readString(_legacyBestGame);
      final lessonsRaw = await Store.instance.readString(_legacyLessons);
      out['totalPoints'] = numAt(points);
      out['bestEasy'] = numAt(easy);
      out['bestMedium'] = numAt(medium);
      out['bestHard'] = numAt(hard);
      out['bestGame'] = numAt(best);
      if (lessonsRaw != null) {
        try {
          final decoded = await Store.instance.readJsonList(_legacyLessons);
          out['lessons'] = decoded ?? <dynamic>[];
        } catch (_) {}
      }
    } catch (_) {
      // Nothing to migrate.
    }
    return out;
  }

  /// Creates a learner account on this device. The secret code is stored
  /// only as a salted hash.
  static Future<({bool ok, Map<String, dynamic>? account, String? error})> createAccount({
    required String name,
    required String username,
    required String avatar,
    required String secretCode,
  }) async {
    final key = _normalise(username);
    if (key.isEmpty) return (ok: false, account: null, error: 'Please choose a username.');
    if (key.length < 3) return (ok: false, account: null, error: 'Username needs at least 3 letters.');
    if (!RegExp(r'^[a-z0-9._-]+$', caseSensitive: false).hasMatch(key)) {
      return (ok: false, account: null, error: 'Use letters and numbers only for your username.');
    }
    if (name.trim().isEmpty) return (ok: false, account: null, error: 'Please tell us your name.');
    final secretError = validateSecret(secretCode);
    if (secretError != null) return (ok: false, account: null, error: secretError);

    final accounts = await getAccounts();
    if (accounts.containsKey(key)) {
      return (ok: false, account: null, error: 'That username is already taken. Try another one.');
    }

    final id = _nextAccountId(accounts);
    final secret = makeSecretRecord(secretCode.trim());
    final record = {
      'id': id,
      'username': key,
      'name': name.trim(),
      'avatar': avatar.isEmpty ? kDefaultAvatar : avatar,
      'className': '',
      'serverId': null,
      'createdAt': DateTime.now().toIso8601String(),
      'codeSalt': secret.codeSalt,
      'codeHash': secret.codeHash,
      'token': '',
      'tokenExpiresAt': '',
      'deviceId': '',
      'lastLoginAt': '',
      'offlineCreated': false,
    };
    accounts[key] = record;
    await saveAccountsMap(accounts);

    // First ever account adopts any progress saved under the old name.
    if (id == 1) {
      final legacy = await _readLegacyData();
      final fresh = await getAccountData(key);
      final legacyLessons = legacy['lessons'];
      fresh['totalPoints'] = (fresh['totalPoints'] as int) > (legacy['totalPoints'] as int) ? fresh['totalPoints'] : legacy['totalPoints'];
      fresh['bestEasy'] = (fresh['bestEasy'] as int) > (legacy['bestEasy'] as int) ? fresh['bestEasy'] : legacy['bestEasy'];
      fresh['bestMedium'] = (fresh['bestMedium'] as int) > (legacy['bestMedium'] as int) ? fresh['bestMedium'] : legacy['bestMedium'];
      fresh['bestHard'] = (fresh['bestHard'] as int) > (legacy['bestHard'] as int) ? fresh['bestHard'] : legacy['bestHard'];
      fresh['bestGame'] = (fresh['bestGame'] as int) > (legacy['bestGame'] as int) ? fresh['bestGame'] : legacy['bestGame'];
      if ((fresh['lessonsCompleted'] as List).isEmpty && legacyLessons is List) {
        fresh['lessonsCompleted'] = legacyLessons;
      }
      await setAccountData(key, fresh);
    }

    return (ok: true, account: record, error: null);
  }

  /// Creates or updates the local mirror of a server-authenticated account.
  static Future<Map<String, dynamic>?> upsertServerAccount({
    required String username,
    String? name,
    String? avatar,
    String? secretCode,
    Object? serverId,
    String? className,
  }) async {
    final key = _normalise(username);
    if (key.isEmpty) return null;
    final accounts = await getAccounts();
    final existing = accounts[key] is Map ? _asStringMap(accounts[key]) : null;
    final record = existing ??
        {
          'id': _nextAccountId(accounts),
          'username': key,
          'createdAt': DateTime.now().toIso8601String(),
          'codeSalt': '',
          'codeHash': '',
          'token': '',
          'tokenExpiresAt': '',
          'deviceId': '',
          'lastLoginAt': '',
          'offlineCreated': false,
        };
    final next = Map<String, dynamic>.from(record);
    if (name != null && name.trim().isNotEmpty) next['name'] = name.trim();
    if (avatar != null && avatar.isNotEmpty) next['avatar'] = avatar;
    if (className != null) next['className'] = className;
    if (serverId != null) next['serverId'] = serverId;
    if (secretCode != null && secretCode.isNotEmpty) {
      final secret = makeSecretRecord(secretCode);
      next['codeSalt'] = secret.codeSalt;
      next['codeHash'] = secret.codeHash;
    }
    next['name'] = (next['name'] is String && (next['name'] as String).isNotEmpty) ? next['name'] : key;
    next['avatar'] = (next['avatar'] is String && (next['avatar'] as String).isNotEmpty) ? next['avatar'] : kDefaultAvatar;
    accounts[key] = next;
    await saveAccountsMap(accounts);
    return next;
  }

  /// Local sign-in (offline path). Verifies the salted secret-code hash.
  static Future<({bool ok, Map<String, dynamic>? account, String? error})> login(String username, [String? secretCode]) async {
    final key = _normalise(username);
    if (key.isEmpty) return (ok: false, account: null, error: 'Please choose a username.');
    final accounts = await getAccounts();
    final raw = accounts[key];
    if (raw is! Map) {
      return (ok: false, account: null, error: 'I cannot find that username. Check it, or make a new account.');
    }
    final account = _asStringMap(raw);
    final codeHash = '${account['codeHash'] ?? ''}';
    if (codeHash.isNotEmpty) {
      final secret = (secretCode ?? '').trim();
      if (secret.isEmpty) {
        return (ok: false, account: null, error: 'Please type your secret code.');
      }
      final salt = '${account['codeSalt'] ?? ''}';
      if (sha256Hex('$salt:$secret') != codeHash) {
        return (ok: false, account: null, error: 'That secret code is not right. Try again.');
      }
    }
    await startSession(key);
    return (ok: true, account: account, error: null);
  }

  static Future<void> logout() async {
    await Store.instance.remove(_sessionKey);
  }

  static Future<Map<String, dynamic>?> getSession() async {
    final raw = await Store.instance.readJsonMap(_sessionKey);
    final username = raw?['username'];
    if (username is! String || username.isEmpty) return null;
    return getAccount(username);
  }
}
