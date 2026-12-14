import 'dart:math';
import '../core/levels.dart';
import 'choices.dart';

const int kRaceQuestions = 50; // one complete race = 50 unique gates
const int kRaceFirstTryPoints = 10;
const int kRaceSecondTryPoints = 5;
const int kRaceMaxScore = 500;
const int kRaceStartLead = 320;
const int kRaceSegmentWidth = 250;
const int kRaceTrackWidth = kRaceStartLead + kRaceQuestions * kRaceSegmentWidth;
const int kRaceFinishX = kRaceTrackWidth - 30;

/// Gate scoring stars: 400+ → 3 stars, 250+ → 2, else 1.
int raceStars(int answerScore) {
  if (answerScore >= 400) return 3;
  if (answerScore >= 250) return 2;
  return 1;
}

class RaceGate {
  RaceGate({required this.index, required this.a, required this.b, required this.options});
  final int index;
  final int a;
  final int b;
  final List<int> options;
  int attempts = 0;
  int pointsEarned = 0;
  bool opened = false;

  int get answer => a + b;
  int get stopX => kRaceStartLead + (index + 1) * kRaceSegmentWidth - 70;
}

class RaceResult {
  const RaceResult({
    required this.stars,
    required this.score,
    required this.correct,
    required this.wrong,
    required this.total,
    required this.timeSeconds,
    required this.completed,
  });
  final int stars;
  final int score;
  final int correct;
  final int wrong;
  final int total;
  final int timeSeconds;
  final bool completed;
}

/// Creates the five gates for a race. Difficulty bands:
/// EASY 0–9 + 0–9 (single-digit, ≤9 sum)
/// MEDIUM 100–999 + 10–99
/// HARD 100–900 + 100–900 (sum ≤ 1000 band, race stays addition-only)
class RaceSession {
  RaceSession({required this.levelId, Random? random}) : _random = random ?? Random() {
    _gates = _buildGates();
  }

  RaceSession.fromGates(List<RaceGate> gates, {required this.levelId})
      : _random = Random(),
        _gates = List<RaceGate>.unmodifiable(gates);

  final String levelId;
  final Random _random;
  late final List<RaceGate> _gates;
  final Set<String> _used = {};

  List<RaceGate> get gates => List.unmodifiable(_gates);
  int get total => _gates.length;
  int get openedCount => _gates.where((g) => g.opened).length;
  RaceGate? get nextGate => _gates.where((g) => !g.opened).isEmpty ? null : _gates.firstWhere((g) => !g.opened);
  bool get allOpened => _gates.every((g) => g.opened);
  int get score => _gates.fold(0, (sum, gate) => sum + gate.pointsEarned);

  List<RaceGate> _buildGates() {
    final level = getDifficulty(levelId);
    final gates = <RaceGate>[];
    var guard = 0;
    while (gates.length < kRaceQuestions && guard < 500) {
      guard++;
      final a = level.minA + _random.nextInt(level.maxA - level.minA + 1);
      final b = level.minB + _random.nextInt(level.maxB - level.minB + 1);
      if (a + b > level.maxSum) continue;
      final key = '$a+$b';
      if (_used.contains(key)) continue;
      _used.add(key);
      gates.add(RaceGate(
        index: gates.length,
        a: a,
        b: b,
        options: buildChoices(
          answer: a + b,
          step: a + b >= 100 ? 100 : (a + b >= 10 ? 10 : 1),
          banned: [a, b],
          min: level.id == 'easy' ? 0 : null,
          max: level.id == 'easy' ? 9 : null,
          rand: _random,
        ),
      ));
    }
    // Safety net: enumerate every valid ordered pair for this level. This
    // guarantees termination even for small pools such as Easy (55 pairs).
    if (gates.length < kRaceQuestions) {
      for (var a = level.minA; a <= level.maxA && gates.length < kRaceQuestions; a++) {
        for (var b = level.minB; b <= level.maxB && gates.length < kRaceQuestions; b++) {
          if (a + b > level.maxSum) continue;
          final key = '$a+$b';
          if (_used.contains(key)) continue;
          _used.add(key);
          gates.add(RaceGate(
            index: gates.length,
            a: a,
            b: b,
            options: buildChoices(
              answer: a + b,
              step: a + b >= 100 ? 100 : (a + b >= 10 ? 10 : 1),
              banned: [a, b],
              min: level.id == 'easy' ? 0 : null,
              max: level.id == 'easy' ? 9 : null,
              rand: _random,
            ),
          ));
        }
      }
    }
    return gates;
  }

  /// Answer the gate. Returns the points earned (10/5/0) and whether the
  /// gate opened.
  ({int points, bool correct}) answer(int gateIndex, int value) {
    final gate = _gates[gateIndex];
    if (gate.opened) return (points: 0, correct: true);
    if (value == gate.answer) {
      final points = gate.attempts == 0 ? kRaceFirstTryPoints : (gate.attempts == 1 ? kRaceSecondTryPoints : 0);
      gate.pointsEarned = points;
      gate.opened = true;
      return (points: points, correct: true);
    }
    gate.attempts++;
    return (points: 0, correct: false);
  }

  RaceResult finish({required int timeSeconds, required int wrongCount}) {
    final correct = _gates.where((g) => g.opened).length;
    final answerScore = score;
    return RaceResult(
      stars: raceStars(answerScore),
      score: answerScore,
      correct: correct,
      wrong: wrongCount,
      total: _gates.length,
      timeSeconds: timeSeconds,
      completed: correct >= _gates.length,
    );
  }
}
