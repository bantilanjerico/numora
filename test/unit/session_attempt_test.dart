import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/core/storage.dart';
import 'package:numora_flutter/games/question_pool.dart';
import 'package:numora_flutter/games/session_attempt.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SessionAttempt', () {
    test('starts with a persisted, unique 50-item deck', () async {
      final attempt = await SessionAttempt.start(
        username: 'learner',
        activityId: 'addNumbers',
        levelId: 'easy',
      );

      expect(attempt.items.length, kSessionQuestionCount);
      expect(attempt.index, 0);
      expect(attempt.usedIds, isEmpty);
      expect(SessionQuestionPool.hasDuplicates('addNumbers', attempt.items), isFalse);

      final resumed = await SessionAttempt.resume(
        username: 'learner',
        activityId: 'addNumbers',
        levelId: 'easy',
      );
      expect(resumed, isNotNull);
      expect(resumed!.attemptId, attempt.attemptId);
      expect(resumed.items.map((item) => item.id), attempt.items.map((item) => item.id));
    });

    test('resume preserves the deck, index, used ids and counters', () async {
      final attempt = await SessionAttempt.start(
        username: 'learner',
        activityId: 'numberRace',
        levelId: 'medium',
      );
      attempt.advance();
      attempt.advance();
      attempt
        ..score = 30
        ..correct = 2
        ..wrong = 1
        ..lives = 4
        ..extra['coins'] = 7
        ..save();

      final resumed = await SessionAttempt.resume(
        username: 'learner',
        activityId: 'numberRace',
        levelId: 'medium',
      );

      expect(resumed, isNotNull);
      expect(resumed!.index, 2);
      expect(resumed.score, 30);
      expect(resumed.correct, 2);
      expect(resumed.wrong, 1);
      expect(resumed.lives, 4);
      expect(resumed.extra['coins'], 7);
      expect(resumed.usedIds, containsAll(attempt.items.take(2).map((item) => item.id)));
      expect(resumed.current.id, attempt.items[2].id);
    });

    test('an answered current item is never shown again after resume', () async {
      final attempt = await SessionAttempt.start(
        username: 'learner',
        activityId: 'placeValueHouse',
        levelId: 'play',
      );
      attempt.markShown();
      await attempt.save();

      final resumed = await SessionAttempt.resume(
        username: 'learner',
        activityId: attempt.activityId,
        levelId: attempt.levelId,
      );
      expect(resumed, isNotNull);
      expect(resumed!.index, 1);
      expect(resumed.usedIds, contains(attempt.items.first.id));
      expect(resumed.usedIds, isNot(contains(resumed.current.id)));
    });

    test('only an explicit new start replaces the unfinished deck', () async {
      final first = await SessionAttempt.start(
        username: 'learner',
        activityId: 'placeValueHouse',
      );
      first.advance();
      await first.save();

      final resumed = await SessionAttempt.resume(
        username: 'learner',
        activityId: 'placeValueHouse',
      );
      expect(resumed!.attemptId, first.attemptId);
      expect(resumed.index, 1);

      final second = await SessionAttempt.start(
        username: 'learner',
        activityId: 'placeValueHouse',
      );
      expect(second.attemptId, isNot(first.attemptId));
      expect(second.index, 0);

      final afterRestart = await SessionAttempt.resume(
        username: 'learner',
        activityId: 'placeValueHouse',
      );
      expect(afterRestart!.attemptId, second.attemptId);
    });

    test('corrupt or complete attempts are discarded instead of resumed', () async {
      final attempt = await SessionAttempt.start(
        username: 'learner',
        activityId: 'fallingNumbers',
      );
      final key = SessionAttempt.storageKey('learner', 'fallingNumbers', 'default');
      final json = attempt.toJson();
      json['items'] = (json['items'] as List).take(10).toList();
      await Store.instance.writeJson(key, json);

      expect(
        await SessionAttempt.resume(
          username: 'learner',
          activityId: 'fallingNumbers',
        ),
        isNull,
      );
      expect(await Store.instance.readJsonMap(key), isNull);

      final complete = await SessionAttempt.start(
        username: 'learner',
        activityId: 'buildTheNumber',
      );
      complete.index = complete.items.length;
      await complete.save();
      expect(
        await SessionAttempt.resume(
          username: 'learner',
          activityId: 'buildTheNumber',
        ),
        isNull,
      );
    });

    test('discard removes only that learner and activity attempt', () async {
      final keep = await SessionAttempt.start(
        username: 'learner',
        activityId: 'whatsMyNumber',
      );
      final discard = await SessionAttempt.start(
        username: 'learner',
        activityId: 'regroupingFun',
      );
      await discard.discard();

      expect(
        await SessionAttempt.resume(
          username: 'learner',
          activityId: 'regroupingFun',
        ),
        isNull,
      );
      expect(
        (await SessionAttempt.resume(
          username: 'learner',
          activityId: 'whatsMyNumber',
        ))!
            .attemptId,
        keep.attemptId,
      );
    });
  });
}
