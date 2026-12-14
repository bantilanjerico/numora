import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/games/addition_engine.dart';
import 'package:numora_flutter/games/session_content.dart';

void main() {
  group('AdditionSession', () {
    test('constants match the shipped game', () {
      expect(kQuestionsPerGame, 50);
      expect(kStarsPerCorrect, 10);
      expect(kMaxStars, 500);
    });

    test('easy questions are always single-digit with a single-digit sum', () {
      final session = AdditionSession(levelId: 'easy', random: Random(42));
      for (var i = 0; i < 55; i++) {
        final q = session.nextQuestion();
        expect(q.a, inInclusiveRange(0, 9));
        expect(q.b, inInclusiveRange(0, 9));
        expect(q.sum, inInclusiveRange(0, 9));
        expect(q.options.length, 4);
        expect(q.options, contains(q.sum));
        expect(q.options.toSet().length, 4, reason: 'options must be unique');
        for (final option in q.options) {
          expect(option, inInclusiveRange(0, 9), reason: 'easy choices stay single-digit');
        }
      }
    });

    test('medium questions are 100-999 + 10-99 with sum <= 999', () {
      final session = AdditionSession(levelId: 'medium', random: Random(7));
      for (var i = 0; i < 40; i++) {
        final q = session.nextQuestion();
        expect(q.a, inInclusiveRange(100, 999));
        expect(q.b, inInclusiveRange(10, 99));
        expect(q.sum, lessThanOrEqualTo(999));
        expect(q.options, contains(q.sum));
      }
    });

    test('hard questions are 100-900 + 100-900 with sum <= 1000', () {
      final session = AdditionSession(levelId: 'hard', random: Random(99));
      for (var i = 0; i < 40; i++) {
        final q = session.nextQuestion();
        expect(q.a, inInclusiveRange(100, 900));
        expect(q.b, inInclusiveRange(100, 900));
        expect(q.sum, lessThanOrEqualTo(1000));
        expect(q.options, contains(q.sum));
      }
    });

    test('easy deck holds every allowed combination exactly once', () {
      // 0-9 + 0-9 with a + b <= 9 -> 55 questions, shuffled.
      final session = AdditionSession(levelId: 'easy', random: Random(1));
      final seen = <String>{};
      for (var i = 0; i < 55; i++) {
        final q = session.nextQuestion();
        seen.add('${q.a}+${q.b}');
      }
      expect(seen.length, 55);
    });

    test('no repeats until the easy pool is exhausted', () {
      final session = AdditionSession(levelId: 'easy', random: Random(123));
      final keys = <String>{};
      for (var i = 0; i < 55; i++) {
        final q = session.nextQuestion();
        keys.add('${q.a}+${q.b}');
      }
      expect(keys.length, 55);
    });

    test('isValidAddition enforces the level contract', () {
      expect(isValidAddition('easy', 3, 4), isTrue);
      expect(isValidAddition('easy', 6, 3), isTrue);
      expect(isValidAddition('easy', 5, 5), isFalse); // sum > 9
      expect(isValidAddition('easy', 5, 10), isFalse); // above max
      expect(isValidAddition('easy', -1, 3), isFalse); // below min
      expect(isValidAddition('medium', 234, 58), isTrue);
      expect(isValidAddition('medium', 234, 100), isFalse);
      expect(isValidAddition('hard', 468, 275), isTrue);
      expect(isValidAddition('hard', 900, 900), isFalse);
      expect(isValidAddition('hard', 900, 100), isTrue);
    });

    test('star rating tables match the shipped games', () {
      // Place Value Play: 45+ bricks = 3 stars, 30-44 = 2, else 1.
      expect(getPlaceValuePlayStars(45), 3);
      expect(getPlaceValuePlayStars(50), 3);
      expect(getPlaceValuePlayStars(30), 2);
      expect(getPlaceValuePlayStars(44), 2);
      expect(getPlaceValuePlayStars(29), 1);
      expect(getPlaceValuePlayStars(0), 1);

      // Place Value Challenge: 40+ points = 3 stars, 25-39 = 2, else 1.
      expect(placeValueChallengeRating(40), 3);
      expect(placeValueChallengeRating(50), 3);
      expect(placeValueChallengeRating(25), 2);
      expect(placeValueChallengeRating(39), 2);
      expect(placeValueChallengeRating(24), 1);
      expect(placeValueChallengeRating(0), 1);
    });
  });
}
