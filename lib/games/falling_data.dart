/// Falling Numbers — deterministic, authored lesson-plan rounds.
/// CATCH and SOLVE are 3 rounds each; BEAT is 10 rounds across 4 stages.
class FallingCard {
  const FallingCard(this.value);
  final int value;
}

class CatchRound {
  const CatchRound({required this.target, required this.cards, required this.pair, required this.hint});
  final int target;
  final List<int> cards;
  final List<int> pair;
  final String hint;
}

class SolveRound {
  const SolveRound({required this.a, required this.b, required this.choices});
  final int a;
  final int b;
  final List<int> choices;
  int get answer => a + b;
}

class BeatRound {
  const BeatRound({required this.stage, required this.target, required this.cards, required this.pair});
  final int stage;
  final int target;
  final List<int> cards;
  final List<int> pair;
}

const List<CatchRound> kCatchRounds = [
  CatchRound(target: 62, cards: [38, 24, 45, 19], pair: [38, 24], hint: '8 + 4 = 12, regroup the ten!'),
  CatchRound(target: 291, cards: [234, 57, 148, 163], pair: [234, 57], hint: '234 + 57 = 291. Regroup the ones and tens!'),
  CatchRound(target: 743, cards: [468, 275, 349, 384], pair: [468, 275], hint: '468 + 275 = 743. Two regroups!'),
];

const List<SolveRound> kSolveRounds = [
  SolveRound(a: 36, b: 47, choices: [83, 73, 93]),
  SolveRound(a: 245, b: 236, choices: [481, 471, 581]),
  SolveRound(a: 358, b: 276, choices: [634, 624, 534]),
];

const List<BeatRound> kBeatRounds = [
  BeatRound(stage: 1, target: 71, cards: [28, 43, 36, 29], pair: [28, 43]),
  BeatRound(stage: 1, target: 90, cards: [47, 43, 52, 38], pair: [47, 43]),
  BeatRound(stage: 1, target: 82, cards: [35, 47, 44, 26], pair: [35, 47]),
  BeatRound(stage: 2, target: 342, cards: [185, 157, 204, 138], pair: [185, 157]),
  BeatRound(stage: 2, target: 451, cards: [275, 176, 238, 203], pair: [275, 176]),
  BeatRound(stage: 2, target: 403, cards: [218, 185, 244, 167], pair: [218, 185]),
  BeatRound(stage: 3, target: 825, cards: [487, 338, 456, 369], pair: [487, 338]),
  BeatRound(stage: 3, target: 934, cards: [567, 367, 482, 452], pair: [567, 367]),
  BeatRound(stage: 3, target: 761, cards: [485, 276, 428, 333], pair: [485, 276]),
  BeatRound(stage: 4, target: 1000, cards: [465, 535, 378, 305], pair: [465, 535]),
];

const int kBeatQuickCatchSeconds = 10;

/// base 10 + quick 2 + combo>=3 → 10 more. Max 22 per pair.
int beatPointsFor({required bool quick, required int combo}) =>
    10 + (quick ? 2 : 0) + (combo >= 3 ? 10 : 0);

/// Medals: 40+ Gold, 25+ Silver, 1+ Bronze, else none.
String medalFor(int correct) {
  if (correct >= 40) return 'gold';
  if (correct >= 25) return 'silver';
  if (correct >= 1) return 'bronze';
  return 'none';
}

/// Finish stars from BEAT performance: 40+ → 3 stars, 25+ → 2, else 1.
int beatStars(int correct) {
  if (correct >= 40) return 3;
  if (correct >= 25) return 2;
  return 1;
}

bool isCorrectPair(List<int> selected, List<int> pair) {
  if (selected.length != 2 || pair.length != 2) return false;
  return (selected[0] == pair[0] && selected[1] == pair[1]) ||
      (selected[0] == pair[1] && selected[1] == pair[0]);
}

const int kCatchMs = 3400;
const int kBeatMs = 1900;
