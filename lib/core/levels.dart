/// NUMORA difficulty levels (ADDITION ONLY game).
/// EASY   0–9 + 0–9       (single-digit + single-digit, sum ≤ 9)
/// MEDIUM 100–999 + 10–99 (three-digit + two-digit, sum ≤ 999)
/// HARD   100–900 + 100–900 (sum ≤ 1000)
class DifficultyLevel {
  const DifficultyLevel({
    required this.id,
    required this.name,
    required this.icon,
    required this.subtitle,
    required this.formula,
    required this.colors,
    required this.tint,
    required this.border,
    required this.minA,
    required this.maxA,
    required this.minB,
    required this.maxB,
    required this.maxSum,
    required this.poolSize,
    required this.examples,
    this.extra,
  });

  final String id;
  final String name;
  final String icon;
  final String subtitle;
  final String formula;
  final String? extra;
  final List<String> colors;
  final String tint;
  final String border;
  final int minA;
  final int maxA;
  final int minB;
  final int maxB;
  final int maxSum;
  final int poolSize;
  final List<String> examples;
}

const Map<String, DifficultyLevel> kLevels = {
  'easy': DifficultyLevel(
    id: 'easy',
    name: 'EASY',
    icon: '🟢',
    subtitle: 'Single-Digit Addition',
    formula: '0–9 + 0–9',
    colors: ['#8BE08B', '#3E9142'],
    tint: '#3E9142',
    border: '#BFE8BF',
    minA: 0,
    maxA: 9,
    minB: 0,
    maxB: 9,
    maxSum: 9,
    poolSize: 55,
    examples: ['1 + 2', '3 + 4', '5 + 2'],
  ),
  'medium': DifficultyLevel(
    id: 'medium',
    name: 'MEDIUM',
    icon: '🔵',
    subtitle: 'Three-Digit Plus Two-Digit',
    formula: '100–999 + 10–99',
    colors: ['#8FD3F4', '#2E7CC0'],
    tint: '#2E7CC0',
    border: '#BBD9F0',
    minA: 100,
    maxA: 999,
    minB: 10,
    maxB: 99,
    maxSum: 999,
    poolSize: 81000,
    examples: ['234 + 58', '318 + 264', '407 + 168'],
  ),
  'hard': DifficultyLevel(
    id: 'hard',
    name: 'HARD',
    icon: '🟣',
    subtitle: 'Three-Digit Plus Three-Digit',
    formula: '100–900 + 100–900',
    extra: 'Maximum result: 1000',
    colors: ['#C79BE0', '#7D3C98'],
    tint: '#7D3C98',
    border: '#E3D0F0',
    minA: 100,
    maxA: 900,
    minB: 100,
    maxB: 900,
    maxSum: 1000,
    poolSize: 321201,
    examples: ['468 + 275', '349 + 478', '539 + 368'],
  ),
};

const List<String> kLevelOrder = ['easy', 'medium', 'hard'];

DifficultyLevel getDifficulty(String? id) => kLevels[id] ?? kLevels['easy']!;

/// Global star-level table (utils/helpers.js getLevel).
class StarLevel {
  const StarLevel(this.level, this.title, this.min, this.max);
  final int level;
  final String title;
  final int min;
  final int max;
}

const List<StarLevel> kStarLevels = [
  StarLevel(1, 'Math Learner', 0, 50),
  StarLevel(2, 'Math Explorer', 50, 100),
  StarLevel(3, 'Number Builder', 100, 200),
  StarLevel(4, 'Math Star', 200, 300),
  StarLevel(5, 'Math Champion', 300, 500),
  StarLevel(6, 'Math Wizard', 500, 700),
];

StarLevel getStarLevel(num points) {
  var current = kStarLevels.first;
  for (final level in kStarLevels) {
    if (points >= level.min) current = level;
  }
  return current;
}

double getStarLevelProgress(num points) {
  final level = getStarLevel(points);
  final span = (level.max - level.min).toDouble();
  if (span <= 0) return 1;
  final done = (points - level.min) / span;
  return done.clamp(0.0, 1.0);
}
