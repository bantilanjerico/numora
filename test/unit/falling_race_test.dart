import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/games/falling_data.dart';
import 'package:numora_flutter/games/race_engine.dart';

void main() {
  group('Falling Numbers', () {
    test('beatPointsFor rewards quick catches and combos', () {
      expect(beatPointsFor(quick: false, combo: 0), 10);
      expect(beatPointsFor(quick: true, combo: 0), 12);
      expect(beatPointsFor(quick: false, combo: 3), 20);
      expect(beatPointsFor(quick: true, combo: 3), 22);
      expect(beatPointsFor(quick: false, combo: 5), 20);
    });

    test('beatStars: 40+ pairs = 3 stars, 25+ = 2, else 1', () {
      expect(beatStars(50), 3);
      expect(beatStars(40), 3);
      expect(beatStars(39), 2);
      expect(beatStars(25), 2);
      expect(beatStars(24), 1);
      expect(beatStars(0), 1);
    });

    test('medals follow the shipped thresholds', () {
      expect(medalFor(50), 'gold');
      expect(medalFor(40), 'gold');
      expect(medalFor(25), 'silver');
      expect(medalFor(1), 'bronze');
      expect(medalFor(0), 'none');
    });

    test('isCorrectPair accepts either order of the authored pair', () {
      expect(isCorrectPair([38, 24], [38, 24]), isTrue);
      expect(isCorrectPair([24, 38], [38, 24]), isTrue);
      expect(isCorrectPair([38, 45], [38, 24]), isFalse);
      expect(isCorrectPair([38], [38, 24]), isFalse);
    });

    test('BEAT rounds are authored and the finale hits 1000', () {
      expect(kCatchRounds.length, 3);
      expect(kSolveRounds.length, 3);
      expect(kBeatRounds.length, 10);
      expect(kBeatRounds.last.target, 1000);
      for (final round in kBeatRounds) {
        expect(round.pair.reduce((a, b) => a + b), round.target);
        expect(round.cards, containsAll(round.pair));
      }
      for (final round in kSolveRounds) {
        expect(round.choices, contains(round.answer));
      }
      for (final round in kCatchRounds) {
        expect(round.pair.reduce((a, b) => a + b), round.target);
        expect(round.cards, containsAll(round.pair));
      }
    });
  });

  group('Number Race', () {
    test('raceStars: 400+ = 3 stars, 250+ = 2, else 1', () {
      expect(raceStars(500), 3);
      expect(raceStars(400), 3);
      expect(raceStars(399), 2);
      expect(raceStars(250), 2);
      expect(raceStars(249), 1);
      expect(raceStars(0), 1);
    });

    test('gates award 10 on first try, 5 on second, 0 after', () {
      final session = RaceSession(levelId: 'easy');
      final gate = session.gates.first;
      final first = session.answer(gate.index, gate.answer);
      expect(first.correct, isTrue);
      expect(first.points, 10);

      final secondGate = session.gates[1];
      final wrongAttempt = session.answer(secondGate.index, -1);
      expect(wrongAttempt.correct, isFalse);
      final second = session.answer(secondGate.index, secondGate.answer);
      expect(second.points, 5);

      final thirdGate = session.gates[2];
      session.answer(thirdGate.index, -1);
      session.answer(thirdGate.index, -1);
      final third = session.answer(thirdGate.index, thirdGate.answer);
      expect(third.points, 0);
    });

    test('race session has 50 gates and a solvable track', () {
      final session = RaceSession(levelId: 'medium');
      expect(session.gates.length, kRaceQuestions);
      expect(kRaceTrackWidth, greaterThan(kRaceFinishX));
      for (final gate in session.gates) {
        expect(gate.answer, gate.a + gate.b);
        expect(gate.options, contains(gate.answer));
      }
    });
  });
}
