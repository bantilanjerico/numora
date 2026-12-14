/// Grade-2 display copy, carried over from constants/say.js.
/// Kept deliberately short; every line is read by a 7-year-old.
class Say {
  static const List<String> correct = [
    'Excellent!',
    'Great job!',
    'Amazing!',
    'Super!',
    'Wonderful!',
    'Brilliant!',
  ];

  static const List<String> tryAgain = [
    'Good try!',
    'Almost!',
    'Keep going!',
    'You can do it!',
    'Give it another go!',
  ];

  static const List<String> hints = [
    'Count them one by one.',
    'Start with the bigger number.',
    'Count on from there.',
    'Use your fingers if you need to.',
  ];

  static const List<String> hello = [
    'Welcome to NUMORA!',
    'Hi there, math star!',
    'Ready to learn today?',
  ];

  static const List<String> cheer = [
    'You are doing great!',
    'Keep it up!',
    'Amazing work!',
    'What a star!',
    'Fantastic!',
  ];

  static const List<String> loading = [
    'Getting everything ready...',
    'Just a moment...',
  ];

  static const String registerFirst = 'Create an account to save your stars!';
}

String _pick(List<String> list, {int offset = 0}) {
  if (list.isEmpty) return '';
  final index = offset.abs() % list.length;
  return list[index];
}

String pickSay(List<String> list) => _pick(list, offset: DateTime.now().microsecond);

String pickCheer({int step = 0}) => _pick(Say.cheer, offset: step);
