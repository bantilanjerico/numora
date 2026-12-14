import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/core/teacher_local.dart';

Map<String, dynamic> record({
  required String username,
  String? name,
  String? clientId,
  String activity = 'addNumbers',
  int? session = 5,
  String? title = 'Add Numbers',
  int total = 10,
  int correct = 8,
  int stars = 100,
  String level = 'easy',
  bool completed = true,
  int duration = 120,
  int? lives = 5,
  String playedAt = '2026-11-16T10:00:00.000Z',
  String syncStatus = 'pending',
}) =>
    {
      'client_id': clientId ?? 'c-$username-$session-$playedAt',
      'username': username,
      'student_name': name ?? username,
      'activity_id': activity,
      'activity_title': title,
      'session_number': session,
      'total': total,
      'correct': correct,
      'stars': stars,
      'score': correct,
      'level': level,
      'completed': completed,
      'duration_seconds': duration,
      'lives_remaining': lives,
      'completed_at': playedAt,
      'played_at': playedAt,
      'sync_status': syncStatus,
    };

void main() {
  group('offline dashboard merging', () {
    test('lists registered accounts even before their first session', () {
      final records = [
        record(username: 'alice', clientId: 'a1'),
        record(username: 'alice', clientId: 'a2', completed: false, total: 5, correct: 2, stars: 10, duration: 60, lives: 3, session: 6, playedAt: '2026-11-17T10:00:00.000Z'),
      ];
      final accounts = [
        {'id': 1, 'username': 'alice', 'name': 'Alice', 'avatar': '🦊', 'className': 'Grade 2'},
        {'id': 2, 'username': 'bob', 'name': 'Bob', 'avatar': '🐼', 'className': 'Grade 2'},
      ];
      final dashboard = mergeDashboard(null, records, const {}, accounts: accounts);
      final students = dashboard['students'] as List;
      final summary = dashboard['summary'] as Map;
      expect(students.length, 2);
      expect(students.any((s) => s['username'] == 'bob'), isTrue);
      expect(summary['registered_players'], 2);
      expect(summary['session_count'], 2);
      expect(summary['questions_attempted'], 15);
      expect(summary['questions_correct'], 10);
      expect(summary['questions_incorrect'], 5);
      expect(summary['completed_sessions'], 1);
      expect(summary['unfinished_sessions'], 1);
      expect(summary['total_stars'], 110);
      expect(summary['duration_seconds'], 180);
      expect(summary['avg_accuracy'], 60.0);
      expect(summary['activities_completed'], 1);
      final alice = students.firstWhere((s) => s['username'] == 'alice');
      expect(alice['session_count'], 2);
      expect(alice['local_pending'], 2);
      expect(alice['display_name'], 'Alice');
      expect(alice['class_name'], 'Grade 2');
      expect((dashboard['classes'] as List).any((c) => (c as Map)['class_name'] == 'Grade 2'), isTrue);
    });

    test('filters narrow activity stats but keep the account roster', () {
      final records = [
        record(username: 'alice', clientId: 'd1', completed: true),
        record(username: 'alice', clientId: 'd2', completed: false, playedAt: '2026-11-17T10:00:00.000Z'),
      ];
      final accounts = [
        {'id': 1, 'username': 'alice', 'name': 'Alice'},
        {'id': 2, 'username': 'bob', 'name': 'Bob'},
      ];
      final dashboard = mergeDashboard(null, records, const {'status': 'completed'}, accounts: accounts);
      expect((dashboard['summary'] as Map)['session_count'], 1);
      expect((dashboard['students'] as List).length, 2);
    });

    test('server data and local pending sessions merge without duplicates', () {
      final local = [
        record(username: 'alice', clientId: 'shared', syncStatus: 'synced'),
        record(username: 'alice', clientId: 'pending-1', playedAt: '2026-11-18T10:00:00.000Z'),
      ];
      final server = {
        'summary': {'student_count': 1, 'total_students': 1, 'active_students': 1, 'session_count': 1},
        'students': [
          {'id': 7, 'username': 'alice', 'display_name': 'Alice', 'session_count': 1},
        ],
        'recent_sessions': [
          {'client_id': 'shared', 'username': 'alice', 'display_name': 'Alice', 'played_at': '2026-11-16T10:00:00.000Z', 'total': 10, 'correct': 8, 'completed': true},
        ],
        'classes': [],
      };
      final merged = mergeDashboard(server, local, const {});
      final sessions = merged['recent_sessions'] as List;
      expect(sessions.length, 2);
      expect(sessions.where((s) => s['client_id'] == 'shared').length, 1);
      expect((merged['summary'] as Map)['local_pending'], 1);
    });
  });

  group('student progress detail', () {
    test('computes totals, average accuracy, current session and lives', () {
      final records = [
        record(username: 'alice', clientId: 'p1', session: 1, activity: 'placeValueHouse', title: 'Place Value', total: 10, correct: 10, stars: 50, duration: 90, lives: 5, playedAt: '2026-11-15T10:00:00.000Z'),
        record(username: 'alice', clientId: 'p2', session: 2, activity: 'buildTheNumber', title: 'Build the Number', total: 10, correct: 5, stars: 20, duration: 60, lives: 2, completed: false, playedAt: '2026-11-16T10:00:00.000Z'),
      ];
      final detail = mergeStudentDetail(null, records, 'alice', const {})!;
      expect(detail['session_count'], 2);
      expect(detail['questions_attempted'], 20);
      expect(detail['questions_correct'], 15);
      expect(detail['questions_incorrect'], 5);
      expect(detail['avg_accuracy'], 75.0);
      expect(detail['total_stars'], 70);
      expect(detail['duration_seconds'], 150);
      expect(detail['completed_sessions'], 1);
      expect(detail['unfinished_sessions'], 1);
      expect(detail['sessions_completed'], 1);
      expect(detail['completed_session_numbers'], [1]);
      expect(detail['current_session_number'], 2);
      expect(detail['latest_lives'], 2);
      expect(detail['overall_progress_percent'], 13);
      final sessions = detail['sessions'] as List;
      expect((sessions.first as Map)['client_id'], 'p2');
    });

    test('returns an account-only learner with empty session list', () {
      final detail = mergeStudentDetail(null, const [], 'bob', const {}, account: {'id': 2, 'username': 'bob', 'name': 'Bob'});
      expect(detail, isNotNull);
      expect((detail!['student'] as Map)['display_name'], 'Bob');
      expect(detail['session_count'], 0);
      expect(detail['sessions'], isEmpty);
      expect(detail['current_session_number'], 1);
    });
  });
}
