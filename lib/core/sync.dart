import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'accounts.dart';
import 'api.dart';
import 'connectivity.dart';
import 'secret.dart';
import 'storage.dart';

String syncKeyFor(String username) => 'numora_sync_${username.trim().toLowerCase()}';

Map<String, dynamic> _emptyState() => {
      'syncKey': '',
      'pending': <dynamic>[],
      'records': <dynamic>[],
      'enrolled': false,
      'lastSyncedAt': null,
      'lastError': null,
      'rejected': 0,
    };

Map<String, dynamic> _normaliseState(dynamic raw) {
  final state = _emptyState();
  if (raw is! Map) return state;
  final map = raw.map((k, v) => MapEntry('$k', v));
  state['syncKey'] = map['syncKey'] is String ? map['syncKey'] : '';
  state['pending'] = map['pending'] is List ? List<dynamic>.from(map['pending'] as List) : <dynamic>[];
  state['records'] = map['records'] is List ? List<dynamic>.from(map['records'] as List) : <dynamic>[];
  state['enrolled'] = map['enrolled'] == true;
  state['lastSyncedAt'] = map['lastSyncedAt'] is String ? map['lastSyncedAt'] : null;
  state['lastError'] = map['lastError'] is String ? map['lastError'] : null;
  state['rejected'] = int.tryParse('${map['rejected'] ?? 0}') ?? 0;
  return state;
}

Future<Map<String, dynamic>> readSyncState(String username) async =>
    _normaliseState(await Store.instance.readJsonMap(syncKeyFor(username)));

Future<void> writeSyncState(String username, Map<String, dynamic> state) async {
  await Store.instance.writeJson(syncKeyFor(username), _normaliseState(state));
}

String _ensureSyncKey(Map<String, dynamic> state) {
  var key = state['syncKey'] as String? ?? '';
  if (key.length < 16) {
    key = randomHex(24);
    state['syncKey'] = key;
  }
  return key;
}

String _clientId() => '${DateTime.now().millisecondsSinceEpoch}-${randomHex(4)}';

num? _roundClamp(dynamic value) {
  if (value == null) return null;
  final n = value is num ? value : num.tryParse('$value');
  if (n == null || !n.isFinite) return null;
  final rounded = n.round();
  return rounded < 0 ? 0 : rounded;
}

/// Enqueue a finished session for upload. Deduplicates by client_id against
/// both pending and already-synced records — the same record can never be
/// queued twice, even if this screen fires twice.
Future<Map<String, dynamic>> queueSession(String username, Map<String, dynamic> session) async {
  final key = username.trim().toLowerCase();
  if (key.isEmpty) return _emptyState();
  final state = await readSyncState(key);
  final clientId = (session['client_id'] is String && (session['client_id'] as String).length <= 120 && (session['client_id'] as String).isNotEmpty)
      ? session['client_id'] as String
      : _clientId();
  final existsPending = (state['pending'] as List).any((item) => item is Map && item['client_id'] == clientId);
  final existsRecords = (state['records'] as List).any((item) => item is Map && item['client_id'] == clientId);
  if (existsPending || existsRecords) return state;

  final account = await Accounts.getAccount(key);
  final now = DateTime.now().toIso8601String();
  final completedAt = session['completed_at'] ?? session['played_at'] ?? now;
  var startedAt = session['started_at'];
  if (startedAt == null && session['duration_seconds'] != null) {
    final done = DateTime.tryParse('$completedAt') ?? DateTime.now();
    final secs = int.tryParse('${session['duration_seconds']}') ?? 0;
    startedAt = done.subtract(Duration(seconds: secs < 0 ? 0 : secs)).toIso8601String();
  }
  startedAt ??= completedAt;

  int? asInt(dynamic v) => v == null ? null : int.tryParse('${v}');
  final total = _roundClamp(session['total'])?.toInt();
  final correct = _roundClamp(session['correct'])?.toInt();
  int? duration = asInt(session['duration_seconds']);
  if (duration == null) {
    final start = DateTime.tryParse('$startedAt');
    final end = DateTime.tryParse('$completedAt');
    if (start != null && end != null) {
      final diff = end.difference(start).inSeconds;
      duration = diff < 0 ? 0 : diff;
    }
  }

  final entry = <String, dynamic>{
    'client_id': clientId,
    'student_id': session['student_id'] ?? account?['serverId'],
    'student_name': session['student_name'] ?? account?['name'] ?? key,
    'username': key,
    'avatar': session['avatar'] ?? account?['avatar'],
    'session_number': session['session_number'],
    'session_title': session['session_title'],
    'activity_id': '${session['activity_id'] ?? ''}',
    'activity_title': session['activity_title'] ?? session['activity_id'] ?? '',
    'started_at': startedAt,
    'completed_at': completedAt,
    'played_at': completedAt,
    'questions_attempted': total,
    'questions_correct': correct,
    'incorrect': (total != null && correct != null) ? (total - correct).clamp(0, 1 << 30) : null,
    'stars': _roundClamp(session['stars'])?.toInt() ?? 0,
    'score': _roundClamp(session['score'])?.toInt() ?? 0,
    'total': total,
    'correct': correct,
    'level': session['level'],
    'completed': session['completed'] != false,
    'duration_seconds': duration,
    'lives_remaining': _roundClamp(session['lives_remaining'])?.toInt(),
    'sync_status': 'pending',
    'queued_at': now,
  };

  state['pending'] = [...(state['pending'] as List), entry];
  if ((state['pending'] as List).length > 1000) {
    state['pending'] = (state['pending'] as List).sublist((state['pending'] as List).length - 1000);
  }

  // Also maintain the bounded ledger of records (upsert by client_id, cap 500).
  final records = (state['records'] as List).where((item) => item is! Map || item['client_id'] != clientId).toList();
  records.add(entry);
  if (records.length > 500) records.removeRange(0, records.length - 500);
  state['records'] = records;

  await writeSyncState(key, state);
  return state;
}

/// Serialise sync operations per user so a slow network can never interleave
/// a read-modify-write.
final Map<String, Future<dynamic>> _chains = {};
Future<T> _serial<T>(String username, Future<T> Function() work) {
  final memoryKey = username.trim().toLowerCase();
  final previous = _chains[memoryKey] ?? Future.value();
  final next = previous.catchError((_) {}).then((_) => work());
  _chains[memoryKey] = next;
  return next;
}

final Set<String> _syncing = {};

Future<Map<String, dynamic>> syncNow(String username) {
  return _serial(username, () => _syncNowInner(username));
}

Future<Map<String, dynamic>> _syncNowInner(String username) async {
  final key = username.trim().toLowerCase();
  if (key.isEmpty) return {'ok': false, 'pending': 0};
  final state = await readSyncState(key);
  final pending = List<dynamic>.from(state['pending'] as List);
  if (pending.isEmpty) {
    return {'ok': true, 'pending': 0, 'synced': 0, 'phase': 'synced'};
  }

  final baseUrl = await StudentApi.getApiUrl();
  if (baseUrl.isEmpty || !await isBackendOnline(baseUrl)) {
    return {'ok': false, 'pending': pending.length, 'offline': true, 'phase': 'offline'};
  }

  _syncing.add(key);
  try {
    final syncKey = _ensureSyncKey(state);
    final account = await Accounts.getAccount(key);
    final token = '${account?['token'] ?? ''}';
    final batch = pending.take(100).toList();

    Map<String, dynamic>? sent;
    if (token.isNotEmpty) {
      sent = await _postJson('$baseUrl/api/auth/student/sessions/sync', {'sessions': batch}, headers: {
        'Authorization': 'Bearer $token',
      });
    } else {
      final displayName = '${account?['name'] ?? key}';
      final enroll = await _postJson('$baseUrl/api/students/enroll', {
        'username': key,
        'display_name': displayName,
        if (account?['avatar'] != null) 'avatar': account?['avatar'],
        'sync_key': syncKey,
      });
      if (enroll == null || enroll['ok'] != true) {
        final error = '${enroll?['error'] ?? 'Could not enrol this learner for sync.'}';
        _markPending(state, pending, 'failed');
        state['lastError'] = error;
        await writeSyncState(key, state);
        return {'ok': false, 'pending': pending.length, 'error': error, 'phase': 'failed'};
      }
      state['enrolled'] = true;
      sent = await _postJson('$baseUrl/api/sessions/sync', {
        'username': key,
        'sessions': batch,
      }, headers: {
        'X-Numora-Sync-Key': syncKey,
      });
    }

    if (sent == null || sent['ok'] != true) {
      final status = sent?['status'];
      final error = status == 401
          ? 'Your sign-in has expired. Log in again to sync saved activity.'
          : '${sent?['error'] ?? 'Could not send saved activity.'}';
      _markPending(state, pending, 'failed');
      state['lastError'] = error;
      await writeSyncState(key, state);
      return {'ok': false, 'pending': pending.length, 'error': error, 'phase': 'failed'};
    }

    final payload = (sent['data'] is Map) ? (sent['data'] as Map).map((k, v) => MapEntry('$k', v)) : <String, dynamic>{};
    final rejected = <String>{};
    final rejectedList = payload['rejected'];
    if (rejectedList is List) {
      for (final item in rejectedList) {
        if (item is Map && item['client_id'] != null) rejected.add('${item['client_id']}');
      }
    }
    final sentIds = batch.whereType<Map>().map((item) => '${item['client_id']}').toSet();
    final acceptedIds = sentIds.where((id) => !rejected.contains(id)).toSet();

    _markRecords(state, acceptedIds, 'synced');
    _markRecords(state, rejected, 'failed');

    final refreshedPending = (state['pending'] as List).where((item) {
      if (item is! Map) return false;
      final id = '${item['client_id']}';
      if (rejected.contains(id)) return true; // keep rejected for retry
      return !sentIds.contains(id);
    }).toList();
    state['pending'] = refreshedPending;
    state['rejected'] = (state['rejected'] as int? ?? 0) + rejected.length;
    state['enrolled'] = true;
    state['lastError'] = null;
    state['lastSyncedAt'] = DateTime.now().toIso8601String();
    await writeSyncState(key, state);

    if (token.isNotEmpty) {
      // Best-effort progress re-push; failures are swallowed by design.
      try {
        final data = await Accounts.getAccountData(key);
        await StudentApi.pushStudentProgress(token, data);
      } catch (_) {}
    }

    final remaining = refreshedPending.length;
    return {
      'ok': true,
      'synced': payload['accepted'] ?? acceptedIds.length,
      'duplicates': payload['duplicates'] ?? 0,
      'pending': remaining,
      'rejected': rejected.length,
      'phase': remaining == 0 ? 'synced' : 'failed',
    };
  } finally {
    _syncing.remove(key);
  }
}

void _markPending(Map<String, dynamic> state, List<dynamic> pending, String status) {
  final failedIds = pending.whereType<Map>().map((item) => '${item['client_id']}').toSet();
  state['records'] = (state['records'] as List).map((item) {
    if (item is Map && failedIds.contains('${item['client_id']}')) {
      final copy = Map<String, dynamic>.from(item);
      copy['sync_status'] = status;
      return copy;
    }
    return item;
  }).toList();
}

void _markRecords(Map<String, dynamic> state, Set<String> ids, String status) {
  if (ids.isEmpty) return;
  final now = DateTime.now().toIso8601String();
  state['records'] = (state['records'] as List).map((item) {
    if (item is Map && ids.contains('${item['client_id']}')) {
      final copy = Map<String, dynamic>.from(item);
      copy['sync_status'] = status;
      if (status == 'synced') copy['synced_at'] = now;
      return copy;
    }
    return item;
  }).toList();
}

Future<Map<String, dynamic>?> _postJson(String url, Map<String, dynamic> body, {Map<String, String>? headers}) async {
  try {
    final uri = Uri.parse(url);
    final client = http.Client();
    try {
      final response = await client
          .post(
            uri,
            headers: {'Content-Type': 'application/json', ...?headers},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 9));
      dynamic data;
      try {
        data = response.body.isEmpty ? null : jsonDecode(response.body);
      } catch (_) {
        data = null;
      }
      if (response.statusCode >= 200 && response.statusCode < 300) {
        return {'ok': true, 'status': response.statusCode, 'data': data};
      }
      final error = (data is Map && data['error'] != null) ? '${data['error']}' : 'HTTP error! status: ${response.statusCode}';
      return {'ok': false, 'status': response.statusCode, 'error': error, 'data': data};
    } finally {
      client.close();
    }
  } on TimeoutException {
    return {'ok': false, 'offline': true, 'error': 'The server took too long to answer.'};
  } catch (error) {
    return {'ok': false, 'offline': true, 'error': '$error'};
  }
}

Future<Map<String, dynamic>> syncProfile(String username, {String? displayName, String? avatar}) {
  return _serial(username, () async {
    final key = username.trim().toLowerCase();
    final state = await readSyncState(key);
    var name = displayName;
    var avatarValue = avatar;
    final account = await Accounts.getAccount(key);
    name ??= '${account?['name'] ?? key}';
    avatarValue ??= account?['avatar'] as String?;
    final token = '${account?['token'] ?? ''}';
    if (token.isNotEmpty && await StudentApi.isOnline()) {
      await StudentApi.updateProfile(token, {'display_name': name, if (avatarValue != null) 'avatar': avatarValue});
      final data = await Accounts.getAccountData(key);
      await StudentApi.pushStudentProgress(token, data);
    } else {
      final syncKey = _ensureSyncKey(state);
      final baseUrl = await StudentApi.getApiUrl();
      if (baseUrl.isNotEmpty && await isBackendOnline(baseUrl)) {
        await _postJson('$baseUrl/api/students/enroll', {
          'username': key,
          'display_name': name,
          if (avatarValue != null) 'avatar': avatarValue,
          'sync_key': syncKey,
          'update_profile': true,
        });
        state['enrolled'] = true;
      }
    }
    state['pending'] = (state['pending'] as List).map((item) {
      if (item is Map) {
        final copy = Map<String, dynamic>.from(item);
        copy['student_name'] = name;
        if (avatarValue != null) copy['avatar'] = avatarValue;
        return copy;
      }
      return item;
    }).toList();
    state['records'] = (state['records'] as List).map((item) {
      if (item is Map) {
        final copy = Map<String, dynamic>.from(item);
        copy['student_name'] = name;
        if (avatarValue != null) copy['avatar'] = avatarValue;
        return copy;
      }
      return item;
    }).toList();
    await writeSyncState(key, state);
    return state;
  });
}

/// Server-confirmed reset only — the local copy is never wiped unless the
/// server accepts the reset, matching resetProgress() in sync.js.
Future<({bool ok, String? error, bool serverReset})> resetProgress(String username) {
  return _serial(username, () async {
    final key = username.trim().toLowerCase();
    final account = await Accounts.getAccount(key);
    final token = '${account?['token'] ?? ''}';
    var serverReset = false;
    if (token.isNotEmpty) {
      final result = await StudentApi.resetProgress(token);
      if (!result.ok) {
        return (ok: false, error: result.error ?? 'Could not reset progress on the server. Try again.', serverReset: false);
      }
      serverReset = true;
    }
    await Accounts.setAccountData(key, Accounts.emptyData());
    final state = await readSyncState(key);
    final fresh = _emptyState();
    fresh['syncKey'] = state['syncKey'];
    fresh['enrolled'] = state['enrolled'] == true;
    await writeSyncState(key, fresh);
    return (ok: true, error: null, serverReset: serverReset);
  });
}

/// Queue the run, then sync in the background. Never throws.
Future<void> queueAndSync(String username, Map<String, dynamic> session) async {
  try {
    await queueSession(username, session);
    await syncNow(username);
  } catch (_) {}
}

Future<Map<String, dynamic>> syncStatus(String username) async {
  if (username.trim().isEmpty) {
    return {'phase': 'idle', 'pending': 0, 'failed': 0, 'synced': 0, 'records': 0, 'enrolled': false, 'lastSyncedAt': null, 'lastError': null};
  }
  final state = await readSyncState(username);
  final pending = (state['pending'] as List).length;
  final records = state['records'] as List;
  final failed = records.where((item) => item is Map && item['sync_status'] == 'failed').length;
  final synced = records.where((item) => item is Map && item['sync_status'] == 'synced').length;
  final key = username.trim().toLowerCase();
  final phase = _syncing.contains(key)
      ? 'syncing'
      : (pending > 0 && (state['lastError'] != null || failed > 0))
          ? 'failed'
          : pending > 0
              ? 'pending'
              : state['lastSyncedAt'] != null
                  ? 'synced'
                  : 'idle';
  return {
    'phase': phase,
    'pending': pending,
    'failed': failed,
    'synced': synced,
    'records': records.length,
    'enrolled': state['enrolled'] == true,
    'lastSyncedAt': state['lastSyncedAt'],
    'lastError': state['lastError'],
  };
}

String syncLabel(String phase) {
  switch (phase) {
    case 'online':
    case 'syncing':
      return phase == 'syncing' ? 'SYNCING – Uploading pending records' : 'ONLINE – Connected';
    case 'failed':
      return 'SYNC FAILED – Records are preserved and will retry';
    case 'synced':
      return 'SYNCED – All pending records have been successfully synchronized';
    case 'pending':
      return 'OFFLINE – Saved Locally';
    default:
      return 'OFFLINE – Saved Locally';
  }
}

Map<String, dynamic> _fallbackRecord(Map item) {
  final record = Map<String, dynamic>.from(item);
  record['student_name'] = record['student_name'] ?? record['username'];
  record['started_at'] = record['started_at'] ?? record['completed_at'] ?? record['played_at'];
  record['questions_attempted'] = record['questions_attempted'] ?? record['total'];
  record['questions_correct'] = record['questions_correct'] ?? record['correct'];
  record['lives_remaining'] = record['lives_remaining'] ?? null;
  record['duration_seconds'] = record['duration_seconds'] ?? null;
  record['sync_status'] = record['sync_status'] ?? 'pending';
  return record;
}

/// Merge pending + synced records for one learner, most recent first.
Future<List<Map<String, dynamic>>> recordsForUsername(String username) async {
  final state = await readSyncState(username);
  final byId = <String, Map<String, dynamic>>{};
  for (final item in state['records'] as List) {
    if (item is Map && item['client_id'] != null) {
      byId['${item['client_id']}'] = _fallbackRecord(item);
    }
  }
  for (final item in state['pending'] as List) {
    if (item is Map && item['client_id'] != null) {
      byId['${item['client_id']}'] = _fallbackRecord(item);
    }
  }
  final list = byId.values.toList();
  list.sort((a, b) {
    final aDate = DateTime.tryParse('${a['completed_at'] ?? a['played_at'] ?? ''}') ?? DateTime(0);
    final bDate = DateTime.tryParse('${b['completed_at'] ?? b['played_at'] ?? ''}') ?? DateTime(0);
    return bDate.compareTo(aDate);
  });
  return list;
}

/// Aggregate sync health for every learner account stored on this device.
/// Used by the administrator dashboard so it can show Online / Offline /
/// Syncing / Pending sync without depending on a single account.
Future<Map<String, dynamic>> deviceSyncSummary() async {
  final accounts = await Accounts.getAccounts();
  var pending = 0;
  var failed = 0;
  var synced = 0;
  var records = 0;
  var syncing = false;
  String? lastSyncedAt;
  String? lastError;
  for (final key in accounts.keys) {
    if (key.trim().isEmpty) continue;
    final state = await readSyncState(key);
    pending += (state['pending'] as List).length;
    final stateRecords = state['records'] as List;
    records += stateRecords.length;
    for (final item in stateRecords) {
      if (item is! Map) continue;
      if (item['sync_status'] == 'synced') synced++;
      if (item['sync_status'] == 'failed') failed++;
    }
    if (_syncing.contains(key.trim().toLowerCase())) syncing = true;
    final stateSyncedAt = state['lastSyncedAt'] as String?;
    if (stateSyncedAt != null && (lastSyncedAt == null || stateSyncedAt.compareTo(lastSyncedAt) > 0)) {
      lastSyncedAt = stateSyncedAt;
    }
    final stateError = state['lastError'] as String?;
    if (stateError != null && stateError.isNotEmpty) lastError = stateError;
  }
  return {
    'pending': pending,
    'failed': failed,
    'synced': synced,
    'records': records,
    'syncing': syncing,
    'lastSyncedAt': lastSyncedAt,
    'lastError': lastError,
  };
}

/// Flush every learner account on this device. Returns a compact result the
/// dashboard can display. Safe to call while offline (it simply reports so).
Future<Map<String, dynamic>> syncAllAccounts() async {
  final baseUrl = await StudentApi.getApiUrl();
  if (baseUrl.isEmpty || !await isBackendOnline(baseUrl)) {
    return {'ok': false, 'offline': true, 'attempted': 0, 'synced': 0};
  }
  final accounts = await Accounts.getAccounts();
  var attempted = 0;
  var synced = 0;
  var errors = 0;
  var remaining = 0;
  for (final key in accounts.keys) {
    if (key.trim().isEmpty) continue;
    final state = await readSyncState(key);
    final pending = (state['pending'] as List).length;
    final failed = (state['records'] as List).where((item) => item is Map && item['sync_status'] == 'failed').length;
    if (pending == 0 && failed == 0) continue;
    attempted++;
    final result = await syncNow(key);
    if (result['ok'] == true) {
      synced += int.tryParse('${result['synced'] ?? 0}') ?? 0;
    } else {
      errors++;
    }
    remaining += int.tryParse('${result['pending'] ?? 0}') ?? 0;
  }
  return {
    'ok': errors == 0,
    'offline': false,
    'attempted': attempted,
    'synced': synced,
    'errors': errors,
    'pending': remaining,
  };
}

/// All locally stored records across every account on this device.
Future<List<Map<String, dynamic>>> allLocalRecords() async {
  final accounts = await Accounts.getAccounts();
  final all = <Map<String, dynamic>>[];
  for (final entry in accounts.entries) {
    final key = entry.key;
    if (key.trim().isEmpty) continue;
    all.addAll(await recordsForUsername(key));
  }
  all.sort((a, b) {
    final aDate = DateTime.tryParse('${a['completed_at'] ?? a['played_at'] ?? ''}') ?? DateTime(0);
    final bDate = DateTime.tryParse('${b['completed_at'] ?? b['played_at'] ?? ''}') ?? DateTime(0);
    return bDate.compareTo(aDate);
  });
  return all;
}
