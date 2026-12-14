import 'catalog.dart';

/// Merge logic for locally stored records with the server dashboard.
/// Mirrors services/teacherLocal.js, extended with the learner accounts that
/// live on this device so offline dashboards are never empty and every
/// registered player is listed even before their first session.
String dayOf(dynamic value) {
  final text = '${value ?? ''}';
  return text.length >= 10 ? text.substring(0, 10) : '';
}

double? accuracyOf(Map<String, dynamic> record) {
  final total = num.tryParse('${record['total'] ?? ''}') ?? 0;
  final correct = num.tryParse('${record['correct'] ?? ''}') ?? 0;
  if (total <= 0) return null;
  return (correct * 1000) / total / 10;
}

num _num(dynamic value) {
  final parsed = value is num ? value : num.tryParse('${value ?? ''}');
  if (parsed == null || !parsed.isFinite) return 0;
  return parsed;
}

String _usernameOf(dynamic record) =>
    record is Map ? '${record['username'] ?? ''}'.trim().toLowerCase() : '';

bool matches(Map<String, dynamic> record, Map<String, dynamic> filters) {
  final from = filters['from'];
  if (from != null && '$from'.trim().isNotEmpty) {
    final day = dayOf(record['completed_at'] ?? record['played_at']);
    if (day.isEmpty || day.compareTo('${from}') < 0) return false;
  }
  final to = filters['to'];
  if (to != null && '$to'.trim().isNotEmpty) {
    final day = dayOf(record['completed_at'] ?? record['played_at']);
    if (day.isEmpty || day.compareTo('${to}') > 0) return false;
  }
  final activityId = filters['activity_id'];
  if (activityId != null && '$activityId'.trim().isNotEmpty && '${record['activity_id']}' != '$activityId') return false;
  final difficulty = filters['difficulty'];
  if (difficulty != null && '$difficulty'.trim().isNotEmpty && '${record['level']}'.toLowerCase() != '$difficulty'.toLowerCase()) return false;
  final className = filters['class_name'];
  if (className != null && '$className'.trim().isNotEmpty) {
    final wanted = '$className'.trim().toLowerCase();
    if ('${record['class_name'] ?? ''}'.trim().toLowerCase() != wanted) return false;
  }
  final sessionNumber = filters['session_number'];
  if (sessionNumber != null && '$sessionNumber'.trim().isNotEmpty) {
    if ('${record['session_number'] ?? ''}' != '$sessionNumber') return false;
  }
  final completed = filters['completed'];
  if (completed != null) {
    final wanted = completed == true || '$completed'.toLowerCase() == 'true' || '$completed' == '1';
    if ((record['completed'] == true) != wanted) return false;
  }
  final status = filters['status'];
  if (status != null && '$status'.trim().isNotEmpty) {
    final wanted = const ['completed', 'complete', 'true', '1'].contains('$status'.toLowerCase());
    if ((record['completed'] == true) != wanted) return false;
  }
  final search = filters['search'];
  if (search != null && '$search'.trim().isNotEmpty) {
    final haystack =
        '${record['student_name'] ?? ''} ${record['display_name'] ?? ''} ${record['username'] ?? ''} ${record['student_id'] ?? ''} ${record['id'] ?? ''}'
            .toLowerCase();
    if (!haystack.contains('$search'.trim().toLowerCase())) return false;
  }
  return true;
}

Map<String, dynamic> asTeacherSession(Map<String, dynamic> record) {
  final total = record['total'];
  final correct = record['correct'];
  return {
    'id': 'local-${record['client_id']}',
    'client_id': record['client_id'],
    'student_id': record['student_id'] ?? 'local:${record['username']}',
    'username': record['username'],
    'display_name': record['student_name'] ?? record['username'],
    'avatar': record['avatar'],
    'class_name': record['class_name'],
    'activity_id': record['activity_id'],
    'activity_title': record['activity_title'],
    'session_number': record['session_number'],
    'session_title': record['session_title'],
    'stars': record['stars'] ?? 0,
    'score': record['score'] ?? 0,
    'total': total,
    'correct': correct,
    'incorrect': record['incorrect'] ?? ((total is num && correct is num) ? (total - correct).clamp(0, 1 << 30) : null),
    'level': record['level'],
    'completed': record['completed'] == true,
    'started_at': record['started_at'] ?? record['completed_at'],
    'completed_at': record['completed_at'] ?? record['played_at'],
    'duration_seconds': record['duration_seconds'],
    'lives_remaining': record['lives_remaining'],
    'played_at': record['completed_at'] ?? record['played_at'],
    'sync_status': record['sync_status'] ?? 'pending',
    'source': 'local',
  };
}

/// A registered learner account with no sessions yet still produces a roster
/// row, so the dashboard can show every player — not just those who played.
Map<String, dynamic> accountStudent(Map<String, dynamic> account) {
  final username = _usernameOf(account);
  final display = '${account['name'] ?? ''}'.trim();
  return {
    'id': 'local:$username',
    'student_id': account['id'],
    'username': username,
    'display_name': display.isEmpty ? username : display,
    'avatar': account['avatar'],
    'class_name': account['class_name'] ?? account['className'],
    'active': 1,
    'session_count': 0,
    'total_stars': 0,
    'avg_accuracy': null,
    'last_played': null,
    'local_only': true,
    'registered': true,
    'registered_at': account['createdAt'],
    'sync_status': 'local',
  };
}

Map<String, dynamic> _recordStats(List<Map<String, dynamic>> records) {
  final attempted = records.fold<num>(0, (sum, r) => sum + _num(r['total']));
  final correct = records.fold<num>(0, (sum, r) => sum + _num(r['correct']));
  final stars = records.fold<num>(0, (sum, r) => sum + _num(r['stars'] ?? 0));
  final duration = records.fold<num>(0, (sum, r) => sum + _num(r['duration_seconds']));
  final accuracies = records.map(accuracyOf).whereType<double>().toList();
  final dates = records
      .map((r) => '${r['completed_at'] ?? r['played_at'] ?? ''}')
      .where((d) => d.isNotEmpty)
      .toList()
    ..sort();
  return {
    'session_count': records.length,
    'total_stars': stars.toInt(),
    'avg_accuracy': accuracies.isEmpty
        ? null
        : double.parse((accuracies.reduce((a, b) => a + b) / accuracies.length).toStringAsFixed(1)),
    'last_played': dates.isEmpty ? null : dates.last,
    'completed_sessions': records.where((r) => r['completed'] == true).length,
    'unfinished_sessions': records.where((r) => r['completed'] != true).length,
    'questions_attempted': attempted.toInt(),
    'questions_correct': correct.toInt(),
    'questions_incorrect': (attempted - correct).clamp(0, 1 << 30).toInt(),
    'duration_seconds': duration.toInt(),
    'activities_completed': records
        .where((r) => r['completed'] == true && '${r['activity_id'] ?? ''}'.isNotEmpty)
        .map((r) => '${r['activity_id']}')
        .toSet()
        .toList(),
  };
}

Map<String, dynamic> localStudentFrom(List<Map<String, dynamic>> records) {
  final username = '${records.isEmpty ? '' : records.first['username'] ?? ''}';
  final stats = _recordStats(records);
  return {
    'id': 'local:$username',
    'username': username,
    'display_name': records.isEmpty ? username : '${records.first['student_name'] ?? username}',
    'avatar': records.isEmpty ? null : records.first['avatar'],
    'class_name': records.isEmpty ? null : records.first['class_name'],
    'active': 1,
    ...stats,
    'local_only': true,
    'registered': false,
    'sync_status': records.any((r) => r['sync_status'] == 'failed') ? 'failed' : 'pending',
  };
}

bool _accountMatches(Map<String, dynamic> account, Map<String, dynamic> filters) {
  if (filters['search'] != null && '${filters['search']}'.trim().isNotEmpty) {
    final term = '${filters['search']}'.trim().toLowerCase();
    final haystack = [
      '${account['name'] ?? ''}',
      '${account['display_name'] ?? ''}',
      '${account['username'] ?? ''}',
      '${account['id'] ?? ''}',
      '${account['student_id'] ?? ''}',
      '${account['class_name'] ?? account['className'] ?? ''}',
    ].join(' ').toLowerCase();
    if (!haystack.contains(term)) return false;
  }
  final className = filters['class_name'];
  if (className != null && '$className'.trim().isNotEmpty) {
    if ('${account['class_name'] ?? account['className'] ?? ''}'.trim().toLowerCase() != '$className'.trim().toLowerCase()) return false;
  }
  return true;
}

List<Map<String, dynamic>> _mergeStudents(
  List<dynamic>? server,
  List<Map<String, dynamic>> filtered,
  List<Map<String, dynamic>> accounts,
  Map<String, dynamic> filters,
) {
  final byUsername = <String, Map<String, dynamic>>{};

  for (final student in server ?? const []) {
    if (student is! Map) continue;
    final username = _usernameOf(student);
    if (username.isEmpty) continue;
    byUsername[username] = {
      ...Map<String, dynamic>.from(student),
      'server_managed': true,
      'registered': true,
    };
  }

  for (final account in accounts) {
    final username = _usernameOf(account);
    if (username.isEmpty || !_accountMatches(account, filters)) continue;
    final base = accountStudent(account);
    final existing = byUsername[username];
    if (existing == null) {
      byUsername[username] = base;
    } else {
      byUsername[username] = {
        ...base,
        ...existing,
        'display_name': '${existing['display_name'] ?? base['display_name']}',
        'avatar': existing['avatar'] ?? base['avatar'],
        'class_name': existing['class_name'] ?? base['class_name'],
        'student_id': existing['student_id'] ?? base['student_id'],
        'local_only': false,
        'registered': true,
      };
    }
  }

  final grouped = <String, List<Map<String, dynamic>>>{};
  for (final record in filtered) {
    final username = _usernameOf(record);
    if (username.isEmpty) continue;
    grouped.putIfAbsent(username, () => []).add(record);
  }

  for (final entry in grouped.entries) {
    final stats = localStudentFrom(entry.value);
    final existing = byUsername[entry.key];
    if (existing == null) {
      // A record whose learner account is not on this device (for example a
      // record restored from the server ledger).
      byUsername[entry.key] = stats;
      continue;
    }
    final localPending = entry.value.where((r) => r['sync_status'] != 'synced').length;
    byUsername[entry.key] = {
      ...existing,
      'session_count': stats['session_count'],
      'total_stars': stats['total_stars'],
      'avg_accuracy': stats['avg_accuracy'],
      'last_played': stats['last_played'],
      'completed_sessions': stats['completed_sessions'],
      'unfinished_sessions': stats['unfinished_sessions'],
      'questions_attempted': stats['questions_attempted'],
      'questions_correct': stats['questions_correct'],
      'duration_seconds': stats['duration_seconds'],
      'local_pending': localPending,
    };
  }

  final students = byUsername.values.toList();
  students.sort((a, b) {
    final nameA = '${a['display_name'] ?? a['username'] ?? ''}'.toLowerCase();
    final nameB = '${b['display_name'] ?? b['username'] ?? ''}'.toLowerCase();
    return nameA.compareTo(nameB);
  });
  return students;
}

Map<String, dynamic> _localSummary(
  List<Map<String, dynamic>> records,
  List<Map<String, dynamic>> accounts,
  List<Map<String, dynamic>> rosterRecords,
) {
  final attempted = records.fold<num>(0, (s, i) => s + _num(i['total']));
  final correct = records.fold<num>(0, (s, i) => s + _num(i['correct']));
  final duration = rosterRecords.fold<num>(0, (s, i) => s + _num(i['duration_seconds']));
  final pending = rosterRecords.where((i) => i['sync_status'] != 'synced').toList();
  final synced = rosterRecords.where((i) => i['sync_status'] == 'synced').length;
  final today = dayOf(DateTime.now().toIso8601String());
  final accuracies = records.map(accuracyOf).whereType<double>().toList();
  final players = <String>{
    ...accounts.map(_usernameOf).where((u) => u.isNotEmpty),
    ...rosterRecords.map(_usernameOf).where((u) => u.isNotEmpty),
  };
  final activePlayers = rosterRecords.map(_usernameOf).where((u) => u.isNotEmpty).toSet();
  final completedActivities = records
      .where((r) => r['completed'] == true && '${r['activity_id'] ?? ''}'.isNotEmpty)
      .map((r) => '${r['activity_id']}')
      .toSet();
  return {
    'session_count': records.length,
    'active_students': activePlayers.length,
    'total_students': players.length,
    'student_count': players.length,
    'registered_players': players.length,
    'total_registered': players.length,
    'active_players': activePlayers.length,
    'played_today': rosterRecords.where((i) => dayOf(i['completed_at'] ?? i['played_at']) == today).map(_usernameOf).toSet().length,
    'total_stars': records.fold<num>(0, (s, i) => s + _num(i['stars'] ?? 0)).toInt(),
    'questions_attempted': attempted.toInt(),
    'questions_correct': correct.toInt(),
    'questions_incorrect': (attempted - correct).clamp(0, 1 << 30).toInt(),
    'completed_sessions': records.where((i) => i['completed'] == true).length,
    'unfinished_sessions': records.where((i) => i['completed'] != true).length,
    'activities_completed': completedActivities.length,
    'duration_seconds': duration.toInt(),
    'avg_accuracy': accuracies.isEmpty ? null : double.parse((accuracies.reduce((a, b) => a + b) / accuracies.length).toStringAsFixed(1)),
    'synced_records': synced,
    'pending_records': pending.length,
    'local_pending': pending.length,
    'local_failed': pending.where((i) => i['sync_status'] == 'failed').length,
  };
}

DateTime? _parseDate(dynamic value) {
  if (value == null) return null;
  return DateTime.tryParse('$value');
}

int _compareDesc(dynamic a, dynamic b) {
  final aDate = _parseDate(a) ?? DateTime(0);
  final bDate = _parseDate(b) ?? DateTime(0);
  return bDate.compareTo(aDate);
}

Map<String, dynamic> mergeDashboard(
  Map<String, dynamic>? server,
  List<Map<String, dynamic>> records,
  Map<String, dynamic> filters, {
  List<Map<String, dynamic>> accounts = const [],
}) {
  final filtered = records.where((r) => matches(r, filters)).toList();
  // The roster is all-time: range/status/difficulty chips narrow activity
  // stats and recent play, not the list of registered learners.
  final rosterFilters = {
    if (filters['search'] != null) 'search': filters['search'],
    if (filters['class_name'] != null) 'class_name': filters['class_name'],
  };
  final rosterRecords = records.where((r) => matches(r, rosterFilters)).toList();

  if (server == null) {
    final sessions = filtered.map(asTeacherSession).toList();
    final classNames = <String>{
      ...records.map((r) => '${r['class_name'] ?? ''}'.trim()),
      ...accounts.map((a) => '${a['class_name'] ?? a['className'] ?? ''}'.trim()),
    }..removeWhere((c) => c.isEmpty);
    final classes = classNames.map((c) => {'class_name': c, 'student_count': 0}).toList()
      ..sort((a, b) => '${a['class_name']}'.toLowerCase().compareTo('${b['class_name']}'.toLowerCase()));
    final students = _mergeStudents(const [], rosterRecords, accounts, rosterFilters);
    return {
      'summary': _localSummary(filtered, accounts, rosterRecords),
      'students': students,
      'recent_sessions': sessions.take(50).toList(),
      'activities': <dynamic>[],
      'classes': classes,
      'local_only': true,
      'server_unavailable': true,
    };
  }

  final summary = Map<String, dynamic>.from(server['summary'] as Map? ?? {});
  final localPending = filtered.where((r) => r['sync_status'] != 'synced').toList();
  final serverIds = ((server['recent_sessions'] as List?) ?? const [])
      .whereType<Map>()
      .map((s) => '${s['client_id']}')
      .toSet();
  final extraSessions = localPending
      .map(asTeacherSession)
      .where((s) => !serverIds.contains('${s['client_id']}'))
      .toList();
  final mergedSessions = [...((server['recent_sessions'] as List?) ?? const []).map((s) => Map<String, dynamic>.from(s as Map)), ...extraSessions]
    ..sort((a, b) => _compareDesc(a['played_at'], b['played_at']));

  final classes = [...((server['classes'] as List?) ?? const []).map((c) => Map<String, dynamic>.from(c as Map))];
  final knownClasses = classes.map((c) => '${c['class_name'] ?? ''}'.trim().toLowerCase()).where((c) => c.isNotEmpty).toSet();
  for (final record in records) {
    final name = '${record['class_name'] ?? ''}'.trim();
    if (name.isNotEmpty && !knownClasses.contains(name.toLowerCase())) {
      knownClasses.add(name.toLowerCase());
      classes.add({'class_name': name, 'student_count': 0});
    }
  }
  for (final account in accounts) {
    final name = '${account['class_name'] ?? account['className'] ?? ''}'.trim();
    if (name.isNotEmpty && !knownClasses.contains(name.toLowerCase())) {
      knownClasses.add(name.toLowerCase());
      classes.add({'class_name': name, 'student_count': 0});
    }
  }

  final students = _mergeStudents(server['students'] as List?, rosterRecords, accounts, rosterFilters);
  final localPlayers = <String>{
    ...accounts.map(_usernameOf).where((u) => u.isNotEmpty),
    ...records.map(_usernameOf).where((u) => u.isNotEmpty),
  };
  final registered = students.length < localPlayers.length ? localPlayers.length : students.length;

  summary['local_pending'] = localPending.length;
  summary['local_failed'] = localPending.where((r) => r['sync_status'] == 'failed').length;
  summary['pending_records'] = localPending.length;
  summary['registered_players'] = registered;
  summary['total_registered'] = registered;
  summary['student_count'] = registered;
  summary['total_students'] = registered > (_num(summary['total_students']).toInt()) ? registered : _num(summary['total_students']).toInt();
  summary['active_players'] = _num(summary['active_students']).toInt();

  final pendingAttempted = localPending.fold<num>(0, (s, r) => s + _num(r['total']));
  final pendingCorrect = localPending.fold<num>(0, (s, r) => s + _num(r['correct']));
  final pendingStars = localPending.fold<num>(0, (s, r) => s + _num(r['stars'] ?? 0));
  final pendingDuration = localPending.fold<num>(0, (s, r) => s + _num(r['duration_seconds']));
  final totalAttempted = _num(summary['questions_attempted']) + pendingAttempted;
  final totalCorrect = _num(summary['questions_correct']) + pendingCorrect;
  summary['session_count'] = _num(summary['session_count']).toInt() + localPending.length;
  summary['questions_attempted'] = totalAttempted.toInt();
  summary['questions_correct'] = totalCorrect.toInt();
  summary['questions_incorrect'] = (totalAttempted - totalCorrect).clamp(0, 1 << 30).toInt();
  summary['completed_sessions'] = _num(summary['completed_sessions']).toInt() + localPending.where((r) => r['completed'] == true).length;
  summary['unfinished_sessions'] = _num(summary['unfinished_sessions']).toInt() + localPending.where((r) => r['completed'] != true).length;
  summary['total_stars'] = _num(summary['total_stars']).toInt() + pendingStars.toInt();
  summary['duration_seconds'] = _num(summary['duration_seconds']).toInt() + pendingDuration.toInt();
  summary['avg_accuracy'] = totalAttempted > 0 ? double.parse((totalCorrect * 100 / totalAttempted).toStringAsFixed(1)) : null;

  return {
    ...server,
    'summary': summary,
    'students': students,
    'recent_sessions': mergedSessions.take(50).toList(),
    'classes': classes,
  };
}

Map<String, dynamic> _progressByDay(List<Map<String, dynamic>> sessions) {
  final days = <String, Map<String, dynamic>>{};
  for (final session in sessions) {
    final day = dayOf(session['played_at'] ?? session['completed_at']);
    if (day.isEmpty) continue;
    final current = days.putIfAbsent(day, () => {'day': day, 'sessions': 0, 'attempted': 0, 'correct': 0});
    current['sessions'] = (current['sessions'] as int) + 1;
    current['attempted'] = (_num(current['attempted']) + _num(session['total'])).toInt();
    current['correct'] = (_num(current['correct']) + _num(session['correct'])).toInt();
  }
  return {
    for (final entry in days.entries)
      entry.key: {
        ...entry.value,
        'accuracy': _num(entry.value['attempted']) > 0
            ? double.parse((_num(entry.value['correct']) * 100 / _num(entry.value['attempted'])).toStringAsFixed(1))
            : null,
      }
  };
}

Map<String, dynamic> _detailStats(List<Map<String, dynamic>> sessions) {
  final attempted = sessions.fold<num>(0, (s, r) => s + _num(r['total']));
  final correct = sessions.fold<num>(0, (s, r) => s + _num(r['correct']));
  final stars = sessions.fold<num>(0, (s, r) => s + _num(r['stars'] ?? 0));
  final duration = sessions.fold<num>(0, (s, r) => s + _num(r['duration_seconds']));
  final accuracies = <double>[];
  for (final session in sessions) {
    final total = _num(session['total']);
    if (total <= 0) continue;
    accuracies.add(_num(session['correct']) * 100 / total);
  }
  final completedSessionNumbers = <int>{};
  for (final session in sessions) {
    if (session['completed'] != true) continue;
    final number = int.tryParse('${session['session_number'] ?? ''}');
    if (number != null && number >= 1 && number <= kSessions.length) completedSessionNumbers.add(number);
  }
  final completedActivityIds = sessions
      .where((s) => s['completed'] == true && '${s['activity_id'] ?? ''}'.isNotEmpty)
      .map((s) => '${s['activity_id']}')
      .toSet();
  SessionInfo? current;
  for (final session in kSessions) {
    if (!completedActivityIds.contains(session.activityId)) {
      current = session;
      break;
    }
  }
  current ??= kSessions.isEmpty ? null : kSessions.last;
  int? latestLives;
  for (final session in sessions) {
    final lives = int.tryParse('${session['lives_remaining'] ?? ''}');
    if (lives != null) {
      latestLives = lives;
      break;
    }
  }
  final dates = sessions
      .map((s) => '${s['played_at'] ?? s['completed_at'] ?? ''}')
      .where((d) => d.isNotEmpty)
      .toList()
    ..sort();
  return {
    'session_count': sessions.length,
    'completed_sessions': sessions.where((s) => s['completed'] == true).length,
    'unfinished_sessions': sessions.where((s) => s['completed'] != true).length,
    'questions_attempted': attempted.toInt(),
    'questions_correct': correct.toInt(),
    'questions_incorrect': (attempted - correct).clamp(0, 1 << 30).toInt(),
    'total_stars': stars.toInt(),
    'avg_accuracy': accuracies.isEmpty ? null : double.parse((accuracies.reduce((a, b) => a + b) / accuracies.length).toStringAsFixed(1)),
    'duration_seconds': duration.toInt(),
    'activities_completed': completedActivityIds.toList(),
    'completed_session_numbers': completedSessionNumbers.toList()..sort(),
    'sessions_completed': completedSessionNumbers.length,
    'sessions_total': kSessions.length,
    'current_session_number': current?.number,
    'current_session_title': current?.title,
    'current_session_icon': current?.icon,
    'unlocked_sessions': (completedSessionNumbers.length + 1).clamp(1, kSessions.length),
    'overall_progress_percent': kSessions.isEmpty ? 0 : (completedSessionNumbers.length * 100 / kSessions.length).round(),
    'latest_lives': latestLives,
    'last_played': dates.isEmpty ? null : dates.last,
  };
}

Map<String, dynamic>? mergeStudentDetail(
  Map<String, dynamic>? server,
  List<Map<String, dynamic>> records,
  String username,
  Map<String, dynamic> filters, {
  Map<String, dynamic>? account,
}) {
  final key = username.trim().toLowerCase();
  final mine = records.where((r) => _usernameOf(r) == key).toList();
  final filtered = mine.where((r) => matches(r, {...filters, 'student_id': null})).toList();

  final baseStudent = account == null ? null : accountStudent(account);
  final localStudent = filtered.isEmpty
      ? (account == null ? null : baseStudent)
      : {
          ...?baseStudent,
          ...localStudentFrom(filtered),
          'display_name': baseStudent?['display_name'] ?? '${filtered.first['student_name'] ?? key}',
          'avatar': baseStudent?['avatar'] ?? filtered.first['avatar'],
          'class_name': baseStudent?['class_name'] ?? filtered.first['class_name'],
          'student_id': baseStudent?['student_id'],
        };

  if (server == null) {
    if (localStudent == null && filtered.isEmpty) return null;
    final sessions = filtered.map(asTeacherSession).toList()
      ..sort((a, b) => _compareDesc(a['played_at'], b['played_at']));
    final progress = _progressByDay(sessions.map((s) => Map<String, dynamic>.from(s)).toList()).values.toList()
      ..sort((a, b) => '${a['day']}'.compareTo('${b['day']}'));
    final stats = _detailStats(sessions.map((s) => Map<String, dynamic>.from(s)).toList());
    return {
      'student': localStudent ?? {'username': key, 'display_name': key},
      ...stats,
      'sessions': sessions,
      'session_count': sessions.length,
      'progress': progress,
      'local_only': true,
      'server_unavailable': true,
      'local_pending': sessions.where((s) => s['sync_status'] != 'synced').length,
    };
  }

  final serverIds = ((server['sessions'] as List?) ?? const [])
      .whereType<Map>()
      .map((s) => '${s['client_id']}')
      .toSet();
  final extra = filtered
      .where((r) => r['sync_status'] != 'synced' && !serverIds.contains('${r['client_id']}'))
      .map(asTeacherSession)
      .toList();
  final sessions = [...((server['sessions'] as List?) ?? const []).map((s) => Map<String, dynamic>.from(s as Map)), ...extra]
    ..sort((a, b) => _compareDesc(a['played_at'], b['played_at']));
  final stats = _detailStats(sessions);
  final student = <String, dynamic>{
    ...?baseStudent,
    ...Map<String, dynamic>.from(server['student'] as Map? ?? const {}),
  };
  final progress = (server['progress'] as List?) ?? _progressByDay(sessions).values.toList();

  return {
    ...server,
    'student': student,
    ...stats,
    'sessions': sessions,
    'session_count': sessions.length,
    'progress': progress,
    'local_pending': sessions.where((s) => s['source'] == 'local').length,
  };
}
