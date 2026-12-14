import 'dart:math';

const int kChoiceCount = 4;

int randInt(int min, int max, Random rand) => min + rand.nextInt(max - min + 1);

List<T> shuffle<T>(List<T> input, Random rand) {
  final list = List<T>.from(input);
  list.shuffle(rand);
  return list;
}

T pickOne<T>(List<T> input, Random rand) => input[rand.nextInt(input.length)];

/// Four options including the answer; banned values (the numbers printed on
/// the question) are never offered. Near-misses first.
List<int> buildChoices({
  required int answer,
  required int step,
  List<int> banned = const [],
  int? min,
  int? max,
  Random? rand,
  int count = kChoiceCount,
}) {
  final random = rand ?? Random();
  final bannedSet = banned.toSet();
  final options = <int>{answer};

  final nearby = <int>[];
  for (final delta in [step, -step, 1, -1, 2, -2, step + 1, step - 1, -step - 1, -step + 1]) {
    final candidate = answer + delta;
    if (candidate == answer) continue;
    if (candidate < 0) continue;
    if (min != null && candidate < min) continue;
    if (max != null && candidate > max) continue;
    if (bannedSet.contains(candidate)) continue;
    nearby.add(candidate);
  }
  nearby.shuffle(random);
  for (final candidate in nearby) {
    if (options.length >= count) break;
    options.add(candidate);
  }

  var guard = 0;
  while (options.length < count && guard < 200) {
    guard++;
    final delta = randInt(1, step * 3, random);
    final candidate = answer + (random.nextBool() ? delta : -delta);
    if (candidate < 0 || bannedSet.contains(candidate)) continue;
    if (min != null && candidate < min) continue;
    if (max != null && candidate > max) continue;
    options.add(candidate);
  }

  // Safety net — always exactly `count` options including the answer.
  var safety = 1;
  while (options.length < count) {
    final candidate = answer + options.length + safety;
    if (!bannedSet.contains(candidate)) options.add(candidate);
    safety++;
  }

  return options.toList()..shuffle(random);
}
