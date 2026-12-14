import 'dart:math';

import '../core/levels.dart';
import 'choices.dart';

/// Every NUMORA session attempt is exactly this many question items.
const int kSessionQuestionCount = 50;

/// A single validated question item. [id] is stable and unique inside one
/// attempt; [data] is shaped per activity.
class SessionItem {
  const SessionItem({required this.id, required this.activityId, required this.data});

  final String id;
  final String activityId;
  final Map<String, dynamic> data;

  Map<String, dynamic> toJson() => {'id': id, 'activityId': activityId, 'data': data};

  static SessionItem? fromJson(dynamic raw) {
    if (raw is! Map) return null;
    final id = '${raw['id'] ?? ''}';
    final activityId = '${raw['activityId'] ?? ''}';
    final data = raw['data'];
    if (id.isEmpty || activityId.isEmpty || data is! Map) return null;
    return SessionItem(
      id: id,
      activityId: activityId,
      data: data.map((key, value) => MapEntry('$key', value)),
    );
  }
}

/// Builds complete, duplicate-free question sets for every NUMORA activity.
///
/// All generation is local and deterministic when a [Random] seed is given,
/// so the same engine works offline and online.
class SessionQuestionPool {
  SessionQuestionPool._();

  static const List<String> activityIds = [
    'placeValueHouse',
    'buildTheNumber',
    'whatsMyNumber',
    'placeValueChallenge',
    'addNumbers',
    'regroupingFun',
    'numberRace',
    'fallingNumbers',
  ];

  static List<SessionItem> generate(
    String activityId, {
    String levelId = 'default',
    int count = kSessionQuestionCount,
    Random? random,
  }) {
    final rnd = random ?? Random();
    if (count <= 0) return const [];
    final items = switch (activityId) {
      'addNumbers' => _addition(activityId, levelId, count, rnd),
      'numberRace' => _addition(activityId, levelId, count, rnd),
      'regroupingFun' => _regrouping(activityId, count, rnd),
      'placeValueHouse' || 'placeValueChallenge' => _placeValue(activityId, count, rnd),
      'whatsMyNumber' => _whatsMyNumber(activityId, count, rnd),
      'buildTheNumber' => _buildTheNumber(activityId, count, rnd),
      'fallingNumbers' => _falling(activityId, count, rnd),
      _ => throw ArgumentError.value(activityId, 'activityId', 'Unknown NUMORA activity'),
    };
    if (items.length != count) {
      throw StateError('$activityId generated ${items.length} items, expected $count');
    }
    return items;
  }

  // ---------------------------------------------------------------------------
  // Validation and duplicate checks
  // ---------------------------------------------------------------------------

  static void validate(String activityId, SessionItem item) {
    if (item.activityId != activityId) {
      throw StateError('${item.id} belongs to ${item.activityId}, not $activityId');
    }
    final data = item.data;
    switch (activityId) {
      case 'addNumbers':
      case 'numberRace':
        final a = _intOf(data['a']);
        final b = _intOf(data['b']);
        final answer = _intOf(data['answer']);
        final options = _intList(data['options']);
        final level = getDifficulty('${data['levelId'] ?? 'easy'}');
        if (a < level.minA || a > level.maxA || b < level.minB || b > level.maxB || a + b > level.maxSum) {
          throw StateError('${item.id}: invalid addition');
        }
        if (answer != a + b) throw StateError('${item.id}: wrong answer');
        if (options.length != 4 || options.toSet().length != 4 || !options.contains(answer)) {
          throw StateError('${item.id}: invalid options');
        }
      case 'regroupingFun':
        final a = _intOf(data['a']);
        final b = _intOf(data['b']);
        final answer = _intOf(data['answer']);
        final options = _intList(data['options']);
        if (a < 10 || a > 99 || b < 10 || b > 99 || (a % 10) + (b % 10) < 10) {
          throw StateError('${item.id}: does not need regrouping');
        }
        if (answer != a + b) throw StateError('${item.id}: wrong answer');
        if (options.length != 4 || options.toSet().length != 4 || !options.contains(answer)) {
          throw StateError('${item.id}: invalid options');
        }
      case 'placeValueHouse':
      case 'placeValueChallenge':
        final question = '${data['question'] ?? ''}'.trim();
        final answer = '${data['answer'] ?? ''}'.trim();
        final options = _stringList(data['options']);
        if (question.isEmpty || answer.isEmpty) throw StateError('${item.id}: empty question');
        if (options.length != 3 || options.toSet().length != 3 || !options.contains(answer)) {
          throw StateError('${item.id}: invalid options');
        }
      case 'whatsMyNumber':
        final answer = _intOf(data['answer']);
        final options = _intList(data['options']);
        final clue = '${data['clue'] ?? ''}'.trim();
        if (answer < 100 || answer > 999 || clue.isEmpty) throw StateError('${item.id}: invalid clue');
        if (options.length != 3 || options.toSet().length != 3 || !options.contains(answer)) {
          throw StateError('${item.id}: invalid options');
        }
      case 'buildTheNumber':
        final target = _intOf(data['target']);
        if (target < 100 || target > 999) throw StateError('${item.id}: invalid target');
      case 'fallingNumbers':
        final target = _intOf(data['target']);
        final cards = _intList(data['cards']);
        final pair = _intList(data['pair']);
        final stage = _intOf(data['stage']);
        if (stage < 1 || stage > 4) throw StateError('${item.id}: invalid stage');
        if (pair.length != 2 || pair[0] + pair[1] != target) throw StateError('${item.id}: pair mismatch');
        if (cards.length != 4 || cards.toSet().length != 4) throw StateError('${item.id}: invalid cards');
        if (!pair.every(cards.contains)) throw StateError('${item.id}: cards miss pair');
      default:
        throw StateError('Unknown activity $activityId');
    }
  }

  /// True when two items represent the same normalized question.
  static bool sameQuestion(String activityId, SessionItem a, SessionItem b) {
    if (a.id == b.id) return true;
    switch (activityId) {
      case 'addNumbers':
      case 'numberRace':
        // 3+4 and 4+3 are different questions on screen; Easy only has 30
        // unordered pairs with sum <= 9, so order must be preserved to fill a
        // 50-item attempt without repeats.
        return _intOf(a.data['a']) == _intOf(b.data['a']) &&
            _intOf(a.data['b']) == _intOf(b.data['b']);
      case 'regroupingFun':
        final aNums = [_intOf(a.data['a']), _intOf(a.data['b'])]..sort();
        final bNums = [_intOf(b.data['a']), _intOf(b.data['b'])]..sort();
        return aNums[0] == bNums[0] && aNums[1] == bNums[1];
      case 'fallingNumbers':
        final aPair = _intList(a.data['pair'])..sort();
        final bPair = _intList(b.data['pair'])..sort();
        return aPair[0] == bPair[0] && aPair[1] == bPair[1];
      default:
        return '${a.data['question'] ?? a.data['clue'] ?? a.id}'.trim().toLowerCase() ==
            '${b.data['question'] ?? b.data['clue'] ?? b.id}'.trim().toLowerCase();
    }
  }

  static bool hasDuplicates(String activityId, List<SessionItem> items) {
    final ids = <String>{};
    for (var i = 0; i < items.length; i++) {
      if (!ids.add(items[i].id)) return true;
      for (var j = 0; j < i; j++) {
        if (sameQuestion(activityId, items[j], items[i])) return true;
      }
    }
    return false;
  }

  // ---------------------------------------------------------------------------
  // Generators
  // ---------------------------------------------------------------------------

  static List<SessionItem> _addition(String activityId, String levelId, int count, Random rnd) {
    final level = getDifficulty(levelId);
    final items = <SessionItem>[];
    final seen = <String>{};
    var guard = 0;
    while (items.length < count) {
      if (++guard > count * 500) throw StateError('$activityId: could not build a unique pool');
      final a = level.minA + rnd.nextInt(level.maxA - level.minA + 1);
      final b = level.minB + rnd.nextInt(level.maxB - level.minB + 1);
      if (a + b > level.maxSum) continue;
      final key = '$a+$b';
      if (!seen.add(key)) continue;
      final answer = a + b;
      final singleDigit = level.id == 'easy';
      final options = buildChoices(
        answer: answer,
        step: answer >= 100 ? 100 : (answer >= 10 ? 10 : 1),
        banned: [a, b],
        min: singleDigit ? 0 : null,
        max: singleDigit ? 9 : null,
        rand: rnd,
      );
      items.add(SessionItem(
        id: '$activityId:$level.id:$key',
        activityId: activityId,
        data: {
          'a': a,
          'b': b,
          'answer': answer,
          'options': options,
          'levelId': level.id,
        },
      ));
    }
    return items;
  }

  static List<SessionItem> _regrouping(String activityId, int count, Random rnd) {
    final items = <SessionItem>[];
    final seen = <String>{};
    var guard = 0;
    while (items.length < count) {
      if (++guard > count * 500) throw StateError('$activityId: could not build a unique pool');
      final a = 10 + rnd.nextInt(80);
      final b = 10 + rnd.nextInt(80);
      if ((a % 10) + (b % 10) < 10 || a + b > 198) continue;
      final key = a <= b ? '$a+$b' : '$b+$a';
      if (!seen.add(key)) continue;
      final answer = a + b;
      final options = _regroupingOptions(answer, rnd);
      items.add(SessionItem(
        id: '$activityId:$key',
        activityId: activityId,
        data: {'a': a, 'b': b, 'answer': answer, 'options': options},
      ));
    }
    return items;
  }

  static List<int> _regroupingOptions(int answer, Random rnd) {
    final options = <int>{answer};
    final candidates = [answer - 30, answer - 20, answer - 10, answer + 10, answer + 20, answer + 30, answer + 40]..shuffle(rnd);
    for (final candidate in candidates) {
      if (options.length >= 4) break;
      if (candidate >= 0 && candidate != answer) options.add(candidate);
    }
    while (options.length < 4) {
      options.add(answer + 10 * (options.length + 1));
    }
    return options.toList()..shuffle(rnd);
  }

  static List<SessionItem> _placeValue(String activityId, int count, Random rnd) {
    const places = ['Ones', 'Tens', 'Hundreds'];
    final items = <SessionItem>[];
    final seenIds = <String>{};
    final seenText = <String>{};
    var guard = 0;
    while (items.length < count) {
      if (++guard > count * 1000) throw StateError('$activityId: could not build a unique pool');
      final n = 100 + rnd.nextInt(900);
      final h = n ~/ 100;
      final t = (n ~/ 10) % 10;
      final o = n % 10;
      final digits = [o, t, h];
      final mode = items.length % 5;
      String? id;
      String? question;
      String? answer;
      List<String>? options;
      var level = 1;

      if (mode == 0) {
        final pos = rnd.nextInt(3);
        final digit = digits[pos];
        if (digit == 0) continue;
        id = 'place:$n:$pos';
        question = 'In $n, which place is the $digit in?';
        answer = places[pos];
        options = ['Ones', 'Tens', 'Hundreds'];
      } else if (mode == 1) {
        final pos = rnd.nextInt(3);
        final digit = digits[pos];
        if (digit == 0) continue;
        final value = digit * pow(10, pos).toInt();
        id = 'value:$n:$pos';
        question = 'In $n, what is the value of the $digit?';
        answer = '$value';
        options = ['$digit', '${digit * 10}', '${digit * 100}'];
        level = 2;
      } else if (mode == 2) {
        id = 'expanded:$n';
        question = 'What is ${h * 100} + ${t * 10} + $o?';
        answer = '$n';
        options = ['$n', '${h * 100 + o * 10 + t}', '${o * 100 + t * 10 + h}'];
        level = 3;
      } else if (mode == 3) {
        final pos = rnd.nextInt(3);
        final digit = 1 + rnd.nextInt(9);
        final value = digit * pow(10, pos).toInt();
        final correct = _numberWithDigitAt(n, pos, digit);
        final wrongOne = _numberWithDigitAt(n + 37, pos, (digit % 9) + 1);
        final wrongTwo = _numberWithDigitAt(n + 71, pos, ((digit + 3) % 9) + 1);
        id = 'worth:$pos:$digit:$correct';
        question = 'In which number is the $digit worth $value?';
        answer = '$correct';
        options = ['$correct', '$wrongOne', '$wrongTwo'];
        level = 2;
      } else {
        final pos = rnd.nextInt(3);
        final digit = digits[pos];
        id = 'digit:$n:$pos';
        question = 'Which digit is in the ${places[pos].toLowerCase()} place of $n?';
        answer = '$digit';
        options = _digitOptions(digit);
        level = 1;
      }

      if (!seenIds.add(id)) continue;
      final normalized = question.trim().toLowerCase();
      if (!seenText.add(normalized)) continue;
      final uniqueOptions = options.toSet().toList();
      if (uniqueOptions.length != 3 || !uniqueOptions.contains(answer)) continue;
      final item = SessionItem(
        id: '$activityId:$id',
        activityId: activityId,
        data: {
          'question': question,
          'options': uniqueOptions..shuffle(rnd),
          'answer': answer,
          'level': level,
        },
      );
      validate(activityId, item);
      items.add(item);
    }
    return items;
  }

  static int _numberWithDigitAt(int seed, int pos, int digit) {
    final base = 100 + (seed.abs() % 900);
    final h = base ~/ 100;
    final t = (base ~/ 10) % 10;
    final o = base % 10;
    if (pos == 2) return digit * 100 + t * 10 + o;
    if (pos == 1) return h * 100 + digit * 10 + o;
    return h * 100 + t * 10 + digit;
  }

  static List<String> _digitOptions(int digit) {
    final options = <String>{'$digit'};
    var delta = 1;
    while (options.length < 3) {
      options.add('${(digit + delta) % 10}');
      delta++;
    }
    return options.toList();
  }

  static List<SessionItem> _whatsMyNumber(String activityId, int count, Random rnd) {
    final items = <SessionItem>[];
    final seen = <int>{};
    var guard = 0;
    while (items.length < count) {
      if (++guard > count * 500) throw StateError('$activityId: could not build a unique pool');
      final h = 1 + rnd.nextInt(9);
      final t = rnd.nextInt(10);
      final o = rnd.nextInt(10);
      final answer = h * 100 + t * 10 + o;
      if (!seen.add(answer)) continue;
      final outOfOrder = items.length % 4 == 0;
      final clue = outOfOrder
          ? '$o ones, $t tens, and $h hundreds. What number am I?'
          : 'I have $h hundreds, $t tens, and $o ones. What number am I?';
      final options = buildChoices(
        answer: answer,
        step: 100,
        min: 100,
        max: 999,
        rand: rnd,
        count: 3,
      );
      final item = SessionItem(
        id: '$activityId:$answer',
        activityId: activityId,
        data: {
          'clue': clue,
          'answer': answer,
          'options': options,
          'out_of_order': outOfOrder,
        },
      );
      validate(activityId, item);
      items.add(item);
    }
    return items;
  }

  static List<SessionItem> _buildTheNumber(String activityId, int count, Random rnd) {
    final targets = <int>{};
    while (targets.length < count) {
      targets.add(100 + rnd.nextInt(900));
    }
    return [
      for (final target in targets)
        SessionItem(
          id: '$activityId:$target',
          activityId: activityId,
          data: {'target': target},
        ),
    ];
  }

  static List<SessionItem> _falling(String activityId, int count, Random rnd) {
    final items = <SessionItem>[];
    final seen = <String>{};
    var guard = 0;
    while (items.length < count) {
      if (++guard > count * 500) throw StateError('$activityId: could not build a unique pool');
      final stage = items.length < 13 ? 1 : items.length < 26 ? 2 : items.length < 38 ? 3 : 4;
      final (minValue, maxValue) = switch (stage) {
        1 => (10, 49),
        2 => (100, 299),
        3 => (300, 499),
        _ => (450, 650),
      };
      final a = minValue + rnd.nextInt(maxValue - minValue + 1);
      final b = minValue + rnd.nextInt(maxValue - minValue + 1);
      final key = a <= b ? '$a+$b' : '$b+$a';
      if (!seen.add(key)) continue;
      final target = a + b;
      final cards = <int>{a, b};
      var cardsGuard = 0;
      while (cards.length < 4 && cardsGuard++ < 100) {
        cards.add(10 + rnd.nextInt(990));
      }
      if (cards.length != 4) continue;
      final item = SessionItem(
        id: '$activityId:$key',
        activityId: activityId,
        data: {
          'stage': stage,
          'target': target,
          'cards': cards.toList()..shuffle(rnd),
          'pair': [a, b],
        },
      );
      validate(activityId, item);
      items.add(item);
    }
    return items;
  }

  static int _intOf(dynamic value) {
    if (value is num && value.isFinite) return value.toInt();
    final parsed = int.tryParse('$value');
    if (parsed == null) throw StateError('Expected an integer, got $value');
    return parsed;
  }

  static List<int> _intList(dynamic value) {
    if (value is! List) throw StateError('Expected a list, got $value');
    return [for (final item in value) _intOf(item)];
  }

  static List<String> _stringList(dynamic value) {
    if (value is! List) throw StateError('Expected a list, got $value');
    return [for (final item in value) '$item'];
  }
}
