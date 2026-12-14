import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/core/sync.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('sync queue', () {
    test('records are queued and counted as pending', () async {
      await queueSession('queuer', {
        'activity_id': 'addNumbers',
        'stars': 100,
        'score': 10,
        'total': 100,
        'correct': 10,
        'level': 'easy',
      });
      final status = await syncStatus('queuer');
      expect(status['pending'], 1);
      expect(status['phase'], 'pending');
    });

    test('the same client_id is never queued twice (duplicate protection)', () async {
      await queueSession('dupe', {'client_id': 'fixed-id-1', 'activity_id': 'addNumbers', 'stars': 100, 'score': 1});
      await queueSession('dupe', {'client_id': 'fixed-id-1', 'activity_id': 'addNumbers', 'stars': 100, 'score': 1});
      final status = await syncStatus('dupe');
      expect(status['pending'], 1);
    });

    test('queue survives an app restart (state is persisted)', () async {
      await queueSession('restarter', {'activity_id': 'numberRace', 'stars': 30, 'score': 40, 'level': 'hard'});
      // Simulate a restart by reading the raw persisted key.
      final raw = await SharedPreferences.getInstance().then((p) => p.getString('numora_sync_restarter'));
      expect(raw, isNotNull);
      final decoded = jsonDecode(raw!) as Map<String, dynamic>;
      expect(decoded['pending'], isA<List>());
      expect((decoded['pending'] as List).length, 1);
      expect((decoded['pending'] as List).first['activity_id'], 'numberRace');
    });

    test('records ledger is bounded at 500 entries', () async {
      for (var i = 0; i < 505; i++) {
        await queueSession('bound', {'client_id': 'bound-$i', 'activity_id': 'addNumbers', 'stars': 1, 'score': 1});
      }
      final state = await readSyncState('bound');
      expect((state['records'] as List).length, 500);
      // Oldest dropped.
      final firstId = (state['records'] as List).first['client_id'];
      expect(firstId, 'bound-5');
    });

    test('queue is capped at 1000 pending records', () async {
      for (var i = 0; i < 1002; i++) {
        await queueSession('cap', {'client_id': 'cap-$i', 'activity_id': 'addNumbers', 'stars': 1, 'score': 1});
      }
      final status = await syncStatus('cap');
      expect(status['pending'], 1000);
    });

    test('corrupted sync state heals to a clean empty state', () async {
      await SharedPreferences.getInstance().then((p) => p.setString('numora_sync_broken', '{{{not json'));
      final state = await readSyncState('broken');
      expect(state['pending'], isEmpty);
      expect(state['records'], isEmpty);
      expect(state['enrolled'], isFalse);
    });

    test('syncNow with zero pending records reports synced', () async {
      final result = await syncNow('nobody-pending');
      expect(result['ok'], isTrue);
      expect(result['pending'], 0);
      expect(result['phase'], 'synced');
    });

    test('syncNow without a server address reports offline', () async {
      await queueSession('offlineuser', {'activity_id': 'addNumbers', 'stars': 10, 'score': 1});
      final result = await syncNow('offlineuser');
      expect(result['ok'], isFalse);
      expect(result['offline'], isTrue);
      expect(result['pending'], 1);
    });
  });
}
