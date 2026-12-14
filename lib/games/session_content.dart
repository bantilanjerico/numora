/// Fixed, authored content for the eight-session course, carried over
/// verbatim from the React Native screens.

// ---- Session 1 · Place Value — PRACTICE_QUESTIONS (8) ----
class FixedMcq {
  const FixedMcq({
    required this.question,
    required this.options,
    required this.answerIndex,
    this.explanation,
  });
  final String question;
  final List<String> options;
  final int answerIndex;
  final String? explanation;
}

const List<FixedMcq> kPlaceValuePracticeQuestions = [
  FixedMcq(question: 'In 346, which digit is in the hundreds place?', options: ['3', '4', '6'], answerIndex: 0, explanation: 'The hundreds place is the first digit in a three-digit number.'),
  FixedMcq(question: 'In 528, which digit is in the tens place?', options: ['5', '2', '8'], answerIndex: 1, explanation: 'The tens place is the middle digit.'),
  FixedMcq(question: 'In 719, which digit is in the ones place?', options: ['7', '1', '9'], answerIndex: 2, explanation: 'The ones place is the last digit.'),
  FixedMcq(question: 'What is the value of the 4 in 427?', options: ['4', '40', '400'], answerIndex: 2, explanation: 'The 4 is in the hundreds place, so it is worth 400.'),
  FixedMcq(question: 'What is the value of the 6 in 362?', options: ['6', '60', '600'], answerIndex: 1, explanation: 'The 6 is in the tens place, so it is worth 60.'),
  FixedMcq(question: 'What is the value of the 8 in 835?', options: ['8', '80', '800'], answerIndex: 2, explanation: 'The 8 is in the hundreds place, so it is worth 800.'),
  FixedMcq(question: 'How do you write 300 + 50 + 7?', options: ['357', '375', '735'], answerIndex: 0, explanation: '300 + 50 + 7 = 357.'),
  FixedMcq(question: 'How do you write 400 + 20 + 9?', options: ['429', '492', '249'], answerIndex: 0, explanation: '400 + 20 + 9 = 429.'),
];

// ---- Session 1 · Place Value — PLAY questions (10, three levels) ----
class PlaceValuePlayQuestion {
  const PlaceValuePlayQuestion({
    required this.level,
    required this.question,
    required this.options,
    required this.answer,
    this.hint,
  });
  final int level; // 1 = find the place, 2 = find the value, 3 = regroup
  final String question;
  final List<String> options;
  final String answer;
  final String? hint;
}

const List<PlaceValuePlayQuestion> kPlaceValuePlayQuestions = [
  PlaceValuePlayQuestion(level: 1, question: 'In 352, which place is the 5 in?', options: ['Hundreds', 'Tens', 'Ones'], answer: 'Tens'),
  PlaceValuePlayQuestion(level: 1, question: 'In 814, which place is the 8 in?', options: ['Ones', 'Tens', 'Hundreds'], answer: 'Hundreds'),
  PlaceValuePlayQuestion(level: 1, question: 'In 670, which place is the 0 in?', options: ['Ones', 'Tens', 'Hundreds'], answer: 'Ones'),
  PlaceValuePlayQuestion(level: 2, question: 'In 429, what is the value of the 2?', options: ['2', '20', '200'], answer: '20'),
  PlaceValuePlayQuestion(level: 2, question: 'In 583, what is the value of the 5?', options: ['5', '50', '500'], answer: '500'),
  PlaceValuePlayQuestion(level: 2, question: 'In 761, what is the value of the 1?', options: ['1', '10', '100'], answer: '1'),
  PlaceValuePlayQuestion(level: 2, question: 'In 940, what is the value of the 4?', options: ['4', '40', '400'], answer: '40'),
  PlaceValuePlayQuestion(level: 3, question: '10 ones = ?', options: ['1 ten', '10 tens', '1 hundred'], answer: '1 ten'),
  PlaceValuePlayQuestion(level: 3, question: '10 tens = ?', options: ['1 ten', '1 hundred', '10 hundreds'], answer: '1 hundred'),
  PlaceValuePlayQuestion(level: 3, question: 'What is 300 + 40 + 6?', options: ['346', '364', '436'], answer: '346'),
];

int getPlaceValuePlayStars(int bricks) => bricks >= 45 ? 3 : (bricks >= 30 ? 2 : 1);
String placeValuePlayTitle(int bricks) => bricks >= 45 ? 'Master Builder' : (bricks >= 30 ? 'Great Builder' : 'Keep Building');

// ---- Session 2 · Build the Number — PLAY round targets (5) ----
const List<int> kBuildTheNumberPlayTargets = [125, 342, 508, 670, 294];
const List<int> kBuildTheNumberSimulateTargets = [316, 470, 508];

// ---- Session 3 · What's My Number? — clues ----
class WhatIsMyNumberClue {
  const WhatIsMyNumberClue({required this.clue, required this.answer, required this.outOfOrder});
  final String clue;
  final int answer;
  final bool outOfOrder;
}

const WhatIsMyNumberClue kWhatsMyNumberLearnClue =
    WhatIsMyNumberClue(clue: 'I have 3 hundreds, 5 tens, and 6 ones. What number am I?', answer: 356, outOfOrder: false);

const List<WhatIsMyNumberClue> kWhatsMyNumberPracticeClues = [
  WhatIsMyNumberClue(clue: 'I have 2 hundreds, 4 tens, and 7 ones. What number am I?', answer: 247, outOfOrder: false),
  WhatIsMyNumberClue(clue: 'I have 5 hundreds, 3 tens, and 8 ones. What number am I?', answer: 538, outOfOrder: false),
  WhatIsMyNumberClue(clue: 'I have 6 hundreds, 1 ten, and 4 ones. What number am I?', answer: 614, outOfOrder: false),
  WhatIsMyNumberClue(clue: 'I have 8 hundreds, 0 tens, and 5 ones. What number am I?', answer: 805, outOfOrder: false),
  WhatIsMyNumberClue(clue: 'I have 1 hundred, 9 tens, and 2 ones. What number am I?', answer: 192, outOfOrder: false),
];

const List<WhatIsMyNumberClue> kWhatsMyNumberGameClues = [
  WhatIsMyNumberClue(clue: 'I have 4 hundreds, 0 tens, and 9 ones. What number am I?', answer: 409, outOfOrder: false),
  WhatIsMyNumberClue(clue: 'I have 7 hundreds, 2 tens, and 3 ones. What number am I?', answer: 723, outOfOrder: false),
  WhatIsMyNumberClue(clue: 'I have 3 hundreds, 0 tens, and 0 ones. What number am I?', answer: 300, outOfOrder: false),
  WhatIsMyNumberClue(clue: 'I have 8 hundreds, 1 ten, and 0 ones. What number am I?', answer: 810, outOfOrder: false),
  WhatIsMyNumberClue(clue: '6 ones, 4 tens, and 1 hundred. What number am I?', answer: 146, outOfOrder: true),
  WhatIsMyNumberClue(clue: '5 ones, 9 tens, and 2 hundreds. What number am I?', answer: 295, outOfOrder: true),
];

List<int> whatIsMyNumberOptions(int answer, {required bool gamePhase}) {
  if (!gamePhase) {
    final options = <int>{356, 365, 536};
    return options.toList();
  }
  final options = <int>{answer, answer + 41, answer - 41};
  final list = options.where((v) => v >= 0).toList();
  var pad = 43;
  while (list.length < 3) {
    final candidate = answer + pad;
    if (!list.contains(candidate)) list.add(candidate);
    pad += 2;
  }
  list.shuffle();
  return list.take(3).toList();
}

List<int> whatIsMyNumberApplyOptions(int answer) {
  final options = <int>{answer, answer + 9, answer - 9}.where((v) => v >= 0).toList();
  var pad = 11;
  while (options.length < 3) {
    options.add(answer + pad);
    pad += 2;
  }
  options.shuffle();
  return options;
}

// ---- Session 4 · Place Value Challenge — 9 fixed questions ----
const List<FixedMcq> kPlaceValueChallengeQuestions = [
  FixedMcq(question: 'In 284, what is the value of the 8?', options: ['8', '80', '800'], answerIndex: 1, explanation: 'The 8 is in the tens place, so it is worth 80.'),
  FixedMcq(question: 'In 653, what is the value of the 6?', options: ['6', '60', '600'], answerIndex: 2, explanation: 'The 6 is in the hundreds place, so it is worth 600.'),
  FixedMcq(question: 'In 479, what is the value of the 9?', options: ['9', '90', '900'], answerIndex: 0, explanation: 'The 9 is in the ones place, so it is worth 9.'),
  FixedMcq(question: 'In 757, what is the value of the 7 in the tens place?', options: ['7', '70', '700'], answerIndex: 1, explanation: 'The tens 7 is worth 70.'),
  FixedMcq(question: 'In 830, what is the value of the 3?', options: ['3', '30', '300'], answerIndex: 1, explanation: 'The 3 is in the tens place, so it is worth 30.'),
  FixedMcq(question: 'In 604, what is the value of the 0?', options: ['0', '10', '100'], answerIndex: 0, explanation: 'Zero in any place is worth 0.'),
  FixedMcq(question: 'In 847, which digit is worth 40?', options: ['8', '4', '7'], answerIndex: 1, explanation: 'The 4 in the tens place is worth 40.'),
  FixedMcq(question: 'In which number is the 2 worth 200?', options: ['328', '232', '782'], answerIndex: 1, explanation: 'In 232 the 2 in the hundreds place is worth 200.'),
  FixedMcq(question: '400 + 70 + 3 = ?', options: ['473', '437', '734'], answerIndex: 0, explanation: '400 + 70 + 3 = 473.'),
];

int placeValueChallengeRating(int points) => points >= 40 ? 3 : (points >= 25 ? 2 : 1);

// ---- Session 6 · Regrouping Fun — lesson stages ----
const List<FixedMcq> kRegroupingExploreQuestions = [
  FixedMcq(question: '68 + 27 = ?', options: ['85', '95', '105'], answerIndex: 1, explanation: '8 + 7 = 15, carry the ten: 60 + 20 + 15 = 95.'),
  FixedMcq(question: '57 + 36 = ?', options: ['83', '93', '103'], answerIndex: 1, explanation: '7 + 6 = 13, carry the ten: 50 + 30 + 13 = 93.'),
];

const List<FixedMcq> kRegroupingApplyQuestions = [
  FixedMcq(question: '46 + 38 = ?', options: ['74', '84', '94'], answerIndex: 1, explanation: '6 + 8 = 14, carry the ten: 40 + 30 + 14 = 84.'),
  FixedMcq(question: '59 + 27 = ?', options: ['76', '86', '96'], answerIndex: 1, explanation: '9 + 7 = 16, carry the ten: 50 + 20 + 16 = 86.'),
  FixedMcq(question: '76 + 18 = ?', options: ['84', '94', '104'], answerIndex: 1, explanation: '6 + 8 = 14, carry the ten: 70 + 10 + 14 = 94.'),
];
