import 'dart:math';
import '../core/levels.dart';

const int kQuestionsPerGame = 50;
const int kStarsPerCorrect = 10;
const int kMaxStars = 500;

class AdditionQuestion {
  const AdditionQuestion({required this.a, required this.b, required this.options});
  final int a;
  final int b;
  final List<int> options;
  int get sum => a + b;
}

class AdditionSession {
  AdditionSession({required this.levelId, Random? random})
      : _random = random ?? Random() {
    _deck = levelId == 'easy' ? _buildEasyDeck() : null;
  }

  final String levelId;
  final Random _random;
  List<int>? _deck;
  final Set<String> _used = {};
  int served = 0;

  DifficultyLevel get _level => getDifficulty(levelId);

  List<int> _buildEasyDeck() {
    final level = getDifficulty('easy');
    final pairs = <int>[];
    for (var a = level.minA; a <= level.maxA; a++) {
      for (var b = level.minB; b <= level.maxB; b++) {
        if (a + b <= level.maxSum) pairs.add(a * 100 + b);
      }
    }
    pairs.shuffle(_random);
    return pairs;
  }

  bool _isValid(int a, int b) {
    final level = _level;
    return a >= level.minA && a <= level.maxA && b >= level.minB && b <= level.maxB && a + b <= level.maxSum;
  }

  AdditionQuestion _makeQuestion(int a, int b) {
    final sum = a + b;
    return AdditionQuestion(
      a: a,
      b: b,
      options: levelId == 'easy' ? _buildEasyOptions(sum) : _buildOptions(sum),
    );
  }

  /// Easy keeps every choice in the single-digit 0–9 range so young learners
  /// are never distracted by two-digit distractors.
  List<int> _buildEasyOptions(int sum) {
    final candidates = <int>{for (var i = 0; i <= 9; i++) i}..remove(sum);
    final distractors = candidates.toList()..shuffle(_random);
    return <int>[sum, ...distractors.take(3)]..shuffle(_random);
  }

  /// Next question, no repeats until the level pool is exhausted.
  AdditionQuestion nextQuestion() {
    AdditionQuestion question;
    if (_deck != null) {
      if (_deck!.isEmpty) {
        _deck = _buildEasyDeck();
        _used.clear();
      }
      final packed = _deck!.removeLast();
      final a = packed ~/ 100;
      final b = packed % 100;
      _used.add('$a+$b');
      question = _makeQuestion(a, b);
    } else {
      final level = _level;
      var attempts = 0;
      while (true) {
        attempts++;
        if (attempts > 50 || _used.length > level.poolSize) _used.clear();
        final a = level.minA + _random.nextInt(level.maxA - level.minA + 1);
        final b = level.minB + _random.nextInt(level.maxB - level.minB + 1);
        if (!_isValid(a, b)) continue;
        final key = '$a+$b';
        if (_used.contains(key)) continue;
        _used.add(key);
        question = _makeQuestion(a, b);
        break;
      }
    }
    served++;
    return question;
  }

  /// Four options, always including the sum. Near-misses first.
  List<int> _buildOptions(int sum) {
    final step = sum >= 100 ? 100 : (sum >= 10 ? 10 : 1);
    final deltas = <int>[
      -step,
      step,
      -1,
      1,
      -step - 1,
      step + 1,
      -2,
      2,
      if (step ~/ 2 != 0) -(step ~/ 2),
      if (step ~/ 2 != 0) (step ~/ 2),
    ];
    deltas.shuffle(_random);
    final candidates = <int>{sum};
    for (final delta in deltas) {
      if (candidates.length >= 4) break;
      final candidate = sum + delta;
      if (candidate != sum && candidate >= 0) candidates.add(candidate);
    }
    while (candidates.length < 4) {
      candidates.add(sum + 1 + _random.nextInt(step * 2 + 9));
    }
    final options = candidates.toList()..shuffle(_random);
    return options;
  }
}

bool isValidAddition(String levelId, int a, int b) {
  final level = getDifficulty('$levelId');
  return a >= level.minA && a <= level.maxA && b >= level.minB && b <= level.maxB && a + b <= level.maxSum;
}
