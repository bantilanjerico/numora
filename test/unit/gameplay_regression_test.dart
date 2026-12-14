import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/core/music.dart';
import 'package:numora_flutter/core/music_observer.dart';
import 'package:numora_flutter/core/sound.dart';
import 'package:numora_flutter/core/storage.dart';
import 'package:numora_flutter/games/addition_engine.dart';
import 'package:numora_flutter/games/question_pool.dart';
import 'package:numora_flutter/games/race_engine.dart';
import 'package:numora_flutter/games/session_attempt.dart';

void main() {
  group('checkpoint save / resume', () {
    for (final activityId in SessionQuestionPool.activityIds) {
      testWidgets('$activityId resumes at the saved checkpoint after a restart', (tester) async {
        SharedPreferences.setMockInitialValues({});
        await Store.instance.init();

        final first = await SessionAttempt.start(
          username: 'kid_$activityId',
          activityId: activityId,
          levelId: 'easy',
          random: Random(7),
        );
        await first.advance();
        await first.advance();
        first
          ..score = 42
          ..lives = 3
          ..correct = 2
          ..wrong = 1
          ..extra['stage'] = 2;
        await first.save();

        final resumed = await SessionAttempt.resume(
          username: 'kid_$activityId',
          activityId: activityId,
          levelId: 'easy',
        );
        expect(resumed, isNotNull, reason: '$activityId checkpoint must survive');
        expect(resumed!.index, 2);
        expect(resumed.score, 42);
        expect(resumed.lives, 3);
        expect(resumed.correct, 2);
        expect(resumed.wrong, 1);
        expect(resumed.extra['stage'], 2);
        expect(resumed.current.id, first.items[2].id);

        // An explicit restart is the only thing that clears the checkpoint.
        final restarted = await SessionAttempt.start(
          username: 'kid_$activityId',
          activityId: activityId,
          levelId: 'easy',
          random: Random(9),
        );
        expect(restarted.index, 0);
        expect(restarted.score, 0);
      });
    }

    testWidgets('checkpoints are kept separate per student', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      final a = await SessionAttempt.start(username: 'ana', activityId: 'addNumbers', levelId: 'easy');
      await a.advance();
      await a.save();
      final b = await SessionAttempt.resume(username: 'ben', activityId: 'addNumbers', levelId: 'easy');
      expect(b, isNull);
    });
  });

  group('easy addition', () {
    test('every generated question is single-digit with a valid answer', () {
      final session = AdditionSession(levelId: 'easy', random: Random(2026));
      for (var i = 0; i < 200; i++) {
        final q = session.nextQuestion();
        expect(q.a, inInclusiveRange(0, 9));
        expect(q.b, inInclusiveRange(0, 9));
        expect(q.sum, inInclusiveRange(0, 9));
        expect(q.sum, q.a + q.b);
        expect(q.options.where((o) => o < 0 || o > 9), isEmpty);
      }
    });
  });

  group('racing requires a correct answer', () {
    test('a wrong value never opens the gate or advances the race', () {
      final session = RaceSession(levelId: 'easy', random: Random(3));
      final gate = session.nextGate!;
      final openedBefore = session.openedCount;
      final result = session.answer(gate.index, gate.answer + 1);
      expect(result.correct, isFalse);
      expect(result.points, 0);
      expect(session.openedCount, openedBefore);
      expect(session.nextGate!.index, gate.index);
      expect(session.allOpened, isFalse);
    });

    test('only the correct value opens the gate', () {
      final session = RaceSession(levelId: 'easy', random: Random(4));
      final gate = session.nextGate!;
      expect(session.answer(gate.index, gate.answer).correct, isTrue);
      expect(session.nextGate!.index, gate.index + 1);
    });
  });

  group('session music themes', () {
    test('all 8 sessions have a distinct theme and route mapping', () {
      expect(sessionMusic('placeValueHouse'), 'placeValue');
      expect(sessionMusic('buildTheNumber'), 'buildNumber');
      expect(sessionMusic('whatsMyNumber'), 'whatsMyNumber');
      expect(sessionMusic('placeValueChallenge'), 'placeValueChallenge');
      expect(sessionMusic('addNumbers'), 'addNumbers');
      expect(sessionMusic('regroupingFun'), 'regroupingFun');
      expect(sessionMusic('numberRace'), 'numberRace');
      expect(sessionMusic('fallingNumbers'), 'fallingNumbers');
      expect(kSessionMusic.values.toSet().length, 8);

      for (final route in [
        'PlaceValuePlay',
        'BuildTheNumberPlay',
        'WhatsMyNumber',
        'PlaceValueChallenge',
        'AdditionGame',
        'RegroupingFun',
        'NumberRace',
        'FallingNumbers',
      ]) {
        expect(kRouteMusic[route], isNotNull, reason: '$route must switch music');
      }
      expect(kRouteMusic.values.toSet().length, 8);
    });
  });

  group('audio preferences', () {
    testWidgets('music and effects volume persist across a restart', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await Store.instance.init();
      await MusicService.instance.init();
      await SoundService.instance.init();

      await MusicService.instance.setMusicVolume(0.35);
      await SoundService.instance.setSoundVolume(0.6);

      final freshMusic = MusicService.instance;
      final freshSound = SoundService.instance;
      expect(freshMusic.volume, closeTo(0.35, 0.001));
      expect(freshSound.volume, closeTo(0.6, 0.001));
      expect(await Store.instance.readString(musicVolumeKey), isNotNull);
      expect(await Store.instance.readString(soundVolumeKey), isNotNull);
    });
  });
}
