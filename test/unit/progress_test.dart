import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/core/accounts.dart';
import 'package:numora_flutter/core/catalog.dart';
import 'package:numora_flutter/core/progress.dart';
import 'package:numora_flutter/core/progression.dart';
import 'package:numora_flutter/core/sync.dart';
import 'package:numora_flutter/navigation/routes.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Accounts normaliseData repairs corruption', () {
    test('non-map input yields empty data', () {
      final data = Accounts.normaliseData('garbage');
      expect(data['totalPoints'], 0);
      expect(data['activitiesCompleted'], isEmpty);
    });

    test('NaN and Infinity are zeroed out', () {
      final data = Accounts.normaliseData({'totalPoints': double.nan, 'bestEasy': double.infinity, 'xp': 42});
      expect(data['totalPoints'], 0);
      expect(data['bestEasy'], 0);
      expect(data['xp'], 42);
    });

    test('lists keep only strings/numbers, maps keep finite numbers', () {
      final data = Accounts.normaliseData({
        'activitiesCompleted': ['addNumbers', 42, null, {'bad': true}, 'numberRace'],
        'bestByActivity': {'addNumbers': 100, 'broken': 'not-a-number', 'numberRace': 250},
        'levelsByActivity': {'addNumbers': ['easy', 1, null], 'numberRace': 'oops'},
        'lastPlayedOn': 12345,
      });
      expect(data['activitiesCompleted'], ['addNumbers', 42, 'numberRace']);
      expect(data['bestByActivity'], {'addNumbers': 100.0, 'numberRace': 250.0});
      expect(data['levelsByActivity'], {'addNumbers': ['easy', 1]});
      expect(data['lastPlayedOn'], '');
    });
  });

  group('finishActivity', () {
    Future<Map<String, dynamic>> createLocalAccount(String username) async {
      final result = await Accounts.createAccount(
        name: 'Test',
        username: username,
        avatar: '🦊',
        secretCode: '1234',
      );
      expect(result.ok, isTrue);
      return result.account!;
    }

    test('first completion awards stars, xp and a badge', () async {
      SharedPreferences.setMockInitialValues({});
      await createLocalAccount('learner1');
      final result = await finishActivity(username: 'learner1', activityId: 'addNumbers', stars: 1000, score: 100, level: 'easy', total: 100, correct: 100);
      expect(result.stars, 1000);
      expect(result.xp, 2000); // XP_PER_STAR = 2
      expect(result.firstTime, isTrue);
      expect(result.badge, 'badge-addNumbers');
      expect(result.totalPoints, 1000);
      expect(result.streak, 1);
      final data = await Accounts.getAccountData('learner1');
      expect(data['activitiesCompleted'], contains('addNumbers'));
      expect(data['levelsByActivity']['addNumbers'], contains('easy'));
      expect(data['bestByActivity']['addNumbers:easy'], 100);
    });

    test('replays never re-add to activitiesCompleted and never re-badge', () async {
      SharedPreferences.setMockInitialValues({});
      await createLocalAccount('learner2');
      await finishActivity(username: 'learner2', activityId: 'addNumbers', stars: 100, score: 10, level: 'easy', total: 100, correct: 10);
      final again = await finishActivity(username: 'learner2', activityId: 'addNumbers', stars: 50, score: 5, level: 'easy', total: 100, correct: 5);
      expect(again.firstTime, isFalse);
      expect(again.badge, isNull);
      final data = await Accounts.getAccountData('learner2');
      expect((data['activitiesCompleted'] as List).where((a) => a == 'addNumbers').length, 1);
      expect(data['totalPoints'], 150);
    });

    test('best score can only rise', () async {
      SharedPreferences.setMockInitialValues({});
      await createLocalAccount('learner3');
      await finishActivity(username: 'learner3', activityId: 'addNumbers', stars: 100, score: 100, level: 'easy', total: 100, correct: 100);
      await finishActivity(username: 'learner3', activityId: 'addNumbers', stars: 10, score: 10, level: 'easy', total: 100, correct: 10);
      final data = await Accounts.getAccountData('learner3');
      expect(data['bestByActivity']['addNumbers:easy'], 100);
    });

    test('unknown activity saves nothing and does not crash', () async {
      SharedPreferences.setMockInitialValues({});
      await createLocalAccount('learner4');
      final result = await finishActivity(username: 'learner4', activityId: 'nonsense', stars: 999, score: 99);
      expect(result.unknownActivity, isTrue);
      expect(result.stars, 0);
      expect(result.badge, isNull);
    });

    test('lives remaining is queued with the session for the dashboard', () async {
      SharedPreferences.setMockInitialValues({});
      await createLocalAccount('learnerlives');
      await finishActivity(
        username: 'learnerlives',
        activityId: 'addNumbers',
        stars: 100,
        score: 10,
        level: 'easy',
        total: 10,
        correct: 10,
        livesRemaining: 3,
      );
      final records = await allLocalRecords();
      final mine = records.where((r) => r['username'] == 'learnerlives').toList();
      expect(mine, hasLength(1));
      expect(mine.first['lives_remaining'], 3);
    });

    test('all 8 sessions are unlocked and playable with no prior progress', () async {
      SharedPreferences.setMockInitialValues({});
      await createLocalAccount('learner5');
      final sessionIds = List<String>.generate(8, (i) => 'session-${i + 1}');
      var data = await Accounts.getAccountData('learner5');
      expect(data['activitiesCompleted'], isEmpty);
      for (final id in sessionIds) {
        expect(isSessionUnlocked(data, id), isTrue, reason: '$id should be unlocked on a fresh account');
        expect(sessionLockMessage(id), isEmpty, reason: '$id should have no lock message');
      }
      for (final session in kSessions) {
        final entry = entryPointFor(session.activityId);
        expect(entry.route, isNot(NumoraRoutes.sessions), reason: '${session.title} should open a playable activity');
      }
      final ordered = ['placeValueHouse', 'buildTheNumber', 'whatsMyNumber', 'placeValueChallenge', 'addNumbers', 'regroupingFun', 'numberRace'];
      for (final activityId in ordered) {
        await finishActivity(username: 'learner5', activityId: activityId, stars: 10, score: 1, total: 1, correct: 1);
      }
      data = await Accounts.getAccountData('learner5');
      expect(data['activitiesCompleted'], ordered);
      for (final id in sessionIds) {
        expect(isSessionUnlocked(data, id), isTrue, reason: '$id should stay unlocked');
      }
    });

    test('per-activity difficulty ladder: easy opens, medium needs easy, hard needs medium', () async {
      SharedPreferences.setMockInitialValues({});
      await createLocalAccount('learner6');
      var data = await Accounts.getAccountData('learner6');
      expect(isActivityLevelUnlocked(data, 'addNumbers', 'easy'), isTrue);
      expect(isActivityLevelUnlocked(data, 'addNumbers', 'medium'), isFalse);
      expect(isActivityLevelUnlocked(data, 'addNumbers', 'hard'), isFalse);
      await finishActivity(username: 'learner6', activityId: 'addNumbers', stars: 100, score: 10, level: 'easy', total: 100, correct: 10);
      data = await Accounts.getAccountData('learner6');
      expect(isActivityLevelUnlocked(data, 'addNumbers', 'medium'), isTrue);
      expect(isActivityLevelUnlocked(data, 'addNumbers', 'hard'), isFalse);
      await finishActivity(username: 'learner6', activityId: 'addNumbers', stars: 100, score: 10, level: 'medium', total: 100, correct: 10);
      data = await Accounts.getAccountData('learner6');
      expect(isActivityLevelUnlocked(data, 'addNumbers', 'hard'), isTrue);
    });
  });

  group('streak rules (nextStreak)', () {
    // 2026-11-16 is a Monday in local time; tests use explicit dates to
    // avoid flakiness across timezones.
    test('first ever play yields 1', () {
      expect(nextStreak(null, null, '2026-11-16'), 1);
      expect(nextStreak(0, null, '2026-11-16'), 1);
    });

    test('same day keeps the streak', () {
      expect(nextStreak(3, '2026-11-16', '2026-11-16'), 3);
    });

    test('yesterday increments the streak', () {
      expect(nextStreak(3, '2026-11-15', '2026-11-16'), 4);
    });

    test('missing a day resets to 1', () {
      expect(nextStreak(9, '2026-11-10', '2026-11-16'), 1);
    });
  });
}
