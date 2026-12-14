/// Progression rules: session unlocks and per-activity difficulty ladders.
/// Mirrors services/progression.js.
const int startingLives = 5; // STARTING_LIVES

const List<String> _levelOrder = ['easy', 'medium', 'hard'];

bool isKnownLevel(String? levelId) => _levelOrder.contains(levelId);

List<dynamic> completedActivityLevels(Map<String, dynamic> data, String activityId) {
  final byActivity = data['levelsByActivity'];
  final fallback = data['levelsCompleted'];
  if (byActivity is Map && byActivity[activityId] is List) {
    return List<dynamic>.from(byActivity[activityId] as List);
  }
  // Legacy fallback only for activities already completed.
  final completed = data['activitiesCompleted'];
  final wasCompleted = completed is List && completed.contains(activityId);
  if (wasCompleted && fallback is List) return List<dynamic>.from(fallback);
  return <dynamic>[];
}

Map<String, dynamic> withLevelCompleted(Map<String, dynamic> data, String? levelId) {
  if (!isKnownLevel(levelId)) return data;
  final legacy = List<dynamic>.from(data['levelsCompleted'] as List? ?? []);
  if (!legacy.contains(levelId)) legacy.add(levelId);
  return {...data, 'levelsCompleted': legacy};
}

Map<String, dynamic> withActivityLevelCompleted(Map<String, dynamic> data, String? activityId, String? levelId) {
  if (activityId == null || activityId.isEmpty || !isKnownLevel(levelId)) return data;
  final done = completedActivityLevels(data, activityId);
  final levels = done.contains(levelId) ? done : [...done, levelId!];
  final byActivity = Map<String, dynamic>.from(data['levelsByActivity'] as Map? ?? {});
  byActivity[activityId] = levels;
  return {...withLevelCompleted(data, levelId), 'levelsByActivity': byActivity};
}

/// Easy always open; Medium needs Easy finished in the same activity;
/// Hard needs Medium finished in the same activity.
bool isActivityLevelUnlocked(Map<String, dynamic> data, String activityId, String? levelId) {
  if (levelId == 'easy' || levelId == null) return true;
  final done = completedActivityLevels(data, activityId);
  if (levelId == 'medium') return done.contains('easy');
  if (levelId == 'hard') return done.contains('medium');
  return false;
}

String activityLevelLockMessage(String levelId) {
  if (levelId == 'medium') return 'Finish Easy to unlock Medium.';
  if (levelId == 'hard') return 'Finish Medium to unlock Hard.';
  return 'Finish the earlier level first.';
}

const bool kSessionLocksEnabled = false;

/// The eight-session course: session N opens once session N-1's activity
/// is in activitiesCompleted.
const Map<String, String> _sessionActivityByNumber = {
  '1': 'placeValueHouse',
  '2': 'buildTheNumber',
  '3': 'whatsMyNumber',
  '4': 'placeValueChallenge',
  '5': 'addNumbers',
  '6': 'regroupingFun',
  '7': 'numberRace',
  '8': 'fallingNumbers',
};

const Map<int, String> _sessionIdByNumber = {
  1: 'session-1',
  2: 'session-2',
  3: 'session-3',
  4: 'session-4',
  5: 'session-5',
  6: 'session-6',
  7: 'session-7',
  8: 'session-8',
};

bool isSessionUnlocked(Map<String, dynamic> data, String sessionId) {
  int? number;
  for (final entry in _sessionIdByNumber.entries) {
    if (entry.value == sessionId) number = entry.key;
  }
  if (number == null || number <= 1 || !kSessionLocksEnabled) return true;
  final previousActivity = _sessionActivityByNumber['${number - 1}'];
  final completed = data['activitiesCompleted'];
  return completed is List && completed.contains(previousActivity);
}

String sessionLockMessage(String sessionId) {
  int? number;
  for (final entry in _sessionIdByNumber.entries) {
    if (entry.value == sessionId) number = entry.key;
  }
  if (number == null || number <= 1 || !kSessionLocksEnabled) return '';
  return 'Finish Session ${number - 1} to unlock Session $number.';
}

bool hasCompletedActivityLevel(Map<String, dynamic> data, String activityId, String levelId) =>
    completedActivityLevels(data, activityId).contains(levelId);
