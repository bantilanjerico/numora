import 'dart:math';

const int kRegroupingQuestions = 50;
const int kRegroupingStarsPerCorrect = 10;
const int kRegroupingMaxStars = 500;
const int kCarryMs = 520;

class RegroupingProblem {
  const RegroupingProblem({required this.a, required this.b, required this.options});
  final int a;
  final int b;
  final List<int> options;
  int get sum => a + b;
  int get onesA => a % 10;
  int get onesB => b % 10;
  int get carry => (onesA + onesB) >= 10 ? 1 : 0;
  int get onesSum => (onesA + onesB) % 10;
  int get tensA => a ~/ 10;
  int get tensB => b ~/ 10;
  int get tensSum => tensA + tensB + carry;
}

bool needsRegrouping(int a, int b) {
  if (a < 10 || a > 99 || b < 10 || b > 99) return false;
  return (a % 10) + (b % 10) >= 10;
}

/// Rebuilds the session used by Regrouping Fun: 10 two-digit sums that
/// regroup, distractors always whole tens away.
class RegroupingSession {
  RegroupingSession({Random? random}) : _random = random ?? Random() {
    _problems = _drawTen();
  }

  final Random _random;
  late final List<RegroupingProblem> _problems;
  int index = 0;
  int carriedTotal = 0;

  List<RegroupingProblem> get problems => List.unmodifiable(_problems);
  int get total => _problems.length;
  RegroupingProblem get current => _problems[index.clamp(0, _problems.length - 1)];
  bool get isDone => index >= _problems.length;

  RegroupingProblem next() {
    final problem = current;
    index++;
    return problem;
  }

  List<RegroupingProblem> _drawTen() {
    final seen = <String>{};
    final out = <RegroupingProblem>[];
    var guard = 0;
    while (out.length < kRegroupingQuestions && guard < 2000) {
      guard++;
      final tensA = 1 + _random.nextInt(7);
      final onesA = 1 + _random.nextInt(9);
      final onesB = 1 + _random.nextInt(9);
      final tensB = 1 + _random.nextInt(7);
      final a = tensA * 10 + onesA;
      final b = tensB * 10 + onesB;
      if (!needsRegrouping(a, b)) continue;
      if (a + b > 198) continue;
      final key = a < b ? '$a+$b' : '$b+$a';
      if (seen.contains(key)) continue;
      seen.add(key);
      out.add(RegroupingProblem(a: a, b: b, options: _stepChoices(a + b)));
    }
    return out;
  }

  /// Four options, all distractors exactly whole tens from the answer.
  List<int> _stepChoices(int answer) {
    final options = <int>{answer};
    final candidates = [answer - 20, answer - 10, answer + 10, answer + 20, answer - 30, answer + 30, answer - 40, answer + 40];
    candidates.shuffle(_random);
    for (final candidate in candidates) {
      if (options.length >= 4) break;
      if (candidate >= 0 && candidate != answer) options.add(candidate);
    }
    while (options.length < 4) {
      options.add(answer + 10 * (options.length + 1));
    }
    final list = options.toList()..shuffle(_random);
    return list;
  }
}
