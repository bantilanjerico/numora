import 'dart:math';
import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/games/regrouping_engine.dart';

void main() {
  group('RegroupingSession', () {
    test('constants match the shipped game', () {
      expect(kRegroupingQuestions, 50);
      expect(kRegroupingStarsPerCorrect, 10);
      expect(kRegroupingMaxStars, 500);
    });

    test('every problem regroups and has 4 options including the answer', () {
      final session = RegroupingSession(random: Random(42));
      for (final problem in session.problems) {
        expect(problem.a, inInclusiveRange(10, 99));
        expect(problem.b, inInclusiveRange(10, 99));
        expect(problem.onesA + problem.onesB, greaterThanOrEqualTo(10));
        expect(problem.sum, lessThanOrEqualTo(198));
        expect(problem.options.length, 4);
        expect(problem.options, contains(problem.sum));
        expect(problem.options.toSet().length, 4);
        // Distractors are whole tens away from the answer.
        for (final option in problem.options) {
          if (option == problem.sum) continue;
          expect((option - problem.sum) % 10, 0);
        }
      }
    });

    test('problems are unique and exactly fifty', () {
      final session = RegroupingSession(random: Random(7));
      expect(session.problems.length, 50);
      final keys = session.problems.map((p) => (p.a < p.b) ? '${p.a}+${p.b}' : '${p.b}+${p.a}');
      expect(keys.toSet().length, 50);
    });

    test('needsRegrouping only accepts two-digit regrouping sums', () {
      expect(needsRegrouping(68, 27), isTrue);
      expect(needsRegrouping(32, 40), isFalse);
      expect(needsRegrouping(100, 20), isFalse);
      expect(needsRegrouping(5, 50), isFalse);
    });
  });
}
