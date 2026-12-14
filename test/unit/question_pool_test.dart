import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/games/question_pool.dart';

void main() {
  const levels = ['easy', 'medium', 'hard'];

  group('SessionQuestionPool', () {
    for (final activityId in SessionQuestionPool.activityIds) {
      test('$activityId generates 100 valid, duplicate-free 50-item attempts', () {
        for (var attempt = 0; attempt < 100; attempt++) {
          final level = activityId == 'addNumbers' || activityId == 'numberRace'
              ? levels[attempt % levels.length]
              : 'default';
          final random = Random(attempt * 7919 + activityId.hashCode);
          final items = SessionQuestionPool.generate(activityId, levelId: level, random: random);

          expect(items.length, kSessionQuestionCount, reason: '$activityId attempt $attempt');
          expect(SessionQuestionPool.hasDuplicates(activityId, items), isFalse,
              reason: '$activityId attempt $attempt contains a duplicate');

          final ids = <String>{};
          for (final item in items) {
            expect(item.activityId, activityId);
            expect(ids.add(item.id), isTrue, reason: 'duplicate id ${item.id}');
            expect(() => SessionQuestionPool.validate(activityId, item), returnsNormally);
          }
        }
      });
    }

    test('generation is deterministic when the same seed is supplied', () {
      for (final activityId in SessionQuestionPool.activityIds) {
        final a = SessionQuestionPool.generate(activityId, levelId: 'easy', random: Random(42));
        final b = SessionQuestionPool.generate(activityId, levelId: 'easy', random: Random(42));
        expect(a.map((item) => item.id).toList(), b.map((item) => item.id).toList());
      }
    });

    test('unknown activities are rejected', () {
      expect(
        () => SessionQuestionPool.generate('notAnActivity'),
        throwsArgumentError,
      );
    });
  });
}
