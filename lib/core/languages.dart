/// NUMORA languages — English and Filipino.
class NumoraLanguage {
  const NumoraLanguage({
    required this.id,
    required this.label,
    required this.flag,
    required this.locale,
    required this.correct,
    required this.wrong,
  });
  final String id;
  final String label;
  final String flag;
  final String locale;
  final String correct;
  final String wrong;
}

const List<NumoraLanguage> kLanguages = [
  NumoraLanguage(id: 'en', label: 'English', flag: '🇬🇧', locale: 'en-US', correct: 'Excellent!', wrong: 'Good try!'),
  NumoraLanguage(id: 'fil', label: 'Filipino', flag: '🇵🇭', locale: 'fil-PH', correct: 'Magaling!', wrong: 'Maganda ang pagsubok!'),
];

const String kDefaultLanguage = 'en';
const List<String> kLanguageIds = ['en', 'fil'];

NumoraLanguage getLanguage(String? id) {
  for (final language in kLanguages) {
    if (language.id == id) return language;
  }
  return kLanguages.first;
}

class VoiceLines {
  const VoiceLines(this.correct, this.wrong, this.locale);
  final String correct;
  final String wrong;
  final String locale;
}

VoiceLines voiceLines(String languageId) {
  final language = getLanguage(languageId);
  return VoiceLines(language.correct, language.wrong, language.locale);
}

/// Game UI copy in English and Filipino (constants/languages.js GAME_TEXT).
const Map<String, Map<String, String>> kGameText = {
  'en': {
    'raceTitle': 'Number Race',
    'raceSubtitle': 'Ready to race?',
    'gateLabel': 'Gate',
    'of': 'of',
    'startRace': 'START RACE!',
    'pause': 'Pause',
    'resume': 'Resume',
    'restart': 'Restart',
    'correct': 'Correct! Great job!',
    'incorrect': 'Not quite! Try again.',
    'finishTitle': 'Fantastic racing!',
    'raceAgain': 'Race Again',
    'backToMenu': 'Back to Menu',
    'level': 'Level',
    'points': 'points',
    'stars': 'stars',
    'correctLabel': 'Correct!',
    'tryAgainLabel': 'Try again!',
  },
  'fil': {
    'raceTitle': 'Karera ng Numero',
    'raceSubtitle': 'Handa na sa karera?',
    'gateLabel': 'Pintuan',
    'of': 'ng',
    'startRace': 'SIMULAN ANG KARERA!',
    'pause': 'Hinti',
    'resume': 'Patuloy',
    'restart': 'Muling Simulan',
    'correct': 'Tama! Magaling!',
    'incorrect': 'Hindi pa tama! Subukan muli.',
    'finishTitle': 'Hindi makalimot sa karera!',
    'raceAgain': 'Muling Tumakbo',
    'backToMenu': 'Bumalik sa Menu',
    'level': 'Antas',
    'points': 'puntos',
    'stars': 'bituin',
    'correctLabel': 'Tama!',
    'tryAgainLabel': 'Subukan muli!',
  },
};

String gameText(String languageId, String key) {
  final table = kGameText[languageId] ?? kGameText['en']!;
  return table[key] ?? kGameText['en']![key] ?? key;
}
