/// The NUMORA activity catalogue: eight sessions, entry points, replay
/// routes, badges and XP rules. Carried over 1:1 from constants/catalog.js.
class ActivityInfo {
  const ActivityInfo({
    required this.id,
    required this.title,
    required this.icon,
    required this.tint,
    required this.blurb,
    required this.howTo,
    required this.count,
    required this.engine,
    required this.route,
    this.difficulty = false,
    this.intro = false,
    this.lessonTitle,
    this.params,
  });

  final String id;
  final String title;
  final String icon;
  final String tint;
  final String blurb;
  final List<String> howTo;
  final int count;
  final String engine;
  final String route;
  final bool difficulty;
  final bool intro;
  final String? lessonTitle;
  final Map<String, String>? params;
}

const String kRoutePlaceValueDiscover = 'PlaceValueDiscover';
const String kRoutePlaceValueExplore = 'PlaceValueExplore';
const String kRoutePlaceValuePractice = 'PlaceValuePractice';
const String kRoutePlaceValuePlay = 'PlaceValuePlay';
const String kRouteBuildLearn = 'BuildTheNumberLearn';
const String kRouteBuildExplore = 'BuildTheNumberExplore';
const String kRouteBuildSimulate = 'BuildTheNumberSimulate';
const String kRouteBuildPlay = 'BuildTheNumberPlay';
const String kRouteWhatsMyNumber = 'WhatsMyNumber';
const String kRoutePlaceValueChallenge = 'PlaceValueChallenge';
const String kRouteDifficulty = 'Difficulty';
const String kRouteAdditionGame = 'AdditionGame';
const String kRouteActivityIntro = 'ActivityIntro';
const String kRouteRegroupingFunStages = 'RegroupingFunStages';
const String kRouteRegroupingFun = 'RegroupingFun';
const String kRouteNumberRace = 'NumberRace';
const String kRouteFallingNumbers = 'FallingNumbers';
const String kRouteRewards = 'Rewards';
const String kRouteSessions = 'Sessions';

const Map<String, ActivityInfo> kActivities = {
  'placeValueHouse': ActivityInfo(
    id: 'placeValueHouse',
    title: 'Place Value',
    icon: '🏠',
    tint: '#E8A33D',
    blurb: 'Learn how digits have value in each place: hundreds, tens and ones.',
    howTo: [
      'DISCOVER: Meet the hundreds, tens and ones rooms with Tala the Owl.',
      'EXPLORE: Build numbers block by block and collect star cards.',
      'PRACTICE: Answer place value questions and check each one.',
      'PLAY: Answer 50 questions to build your house brick by brick.',
    ],
    count: 50,
    engine: 'placeValueHouse',
    route: kRoutePlaceValueDiscover,
    lessonTitle: 'Place Value',
  ),
  'buildTheNumber': ActivityInfo(
    id: 'buildTheNumber',
    title: 'Build the Number',
    icon: '🧱',
    tint: '#63C356',
    blurb: 'Use the blocks to form the given number.',
    howTo: [
      'LEARN: See how 125 = 1 hundred + 2 tens + 5 ones.',
      'DISCOVER: Drag blocks to build 243.',
      'SIMULATE: Build 316, 470, 508 on your own.',
      'PLAY: 50 rounds with new targets every time.',
    ],
    count: 50,
    engine: 'buildTheNumber',
    route: kRouteBuildLearn,
    lessonTitle: 'Build the Number',
  ),
  'whatsMyNumber': ActivityInfo(
    id: 'whatsMyNumber',
    title: "What's My Number?",
    icon: '❓',
    tint: '#2E7CC0',
    blurb: 'Find the number from the clues.',
    howTo: [
      'LEARN: Read the clue and pick the right number.',
      'EXPLORE: Compare the answer choices.',
      'APPLY: Solve practice clues independently.',
      'GAME TIME: 50 rounds of number clues.',
    ],
    count: 50,
    engine: 'whatsMyNumber',
    route: kRouteWhatsMyNumber,
    lessonTitle: "What's My Number?",
  ),
  'placeValueChallenge': ActivityInfo(
    id: 'placeValueChallenge',
    title: 'Place Value Challenge',
    icon: '🏅',
    tint: '#E8A800',
    blurb: 'Identify the value of the digit in its place.',
    howTo: [
      'Look at the number and the question.',
      'Choose the correct value of the digit.',
      'Get immediate feedback on every answer.',
      'Complete all questions to earn your score.',
    ],
    count: 50,
    engine: 'placeValueChallenge',
    route: kRoutePlaceValueChallenge,
    lessonTitle: 'Place Value Challenge',
  ),
  'addNumbers': ActivityInfo(
    id: 'addNumbers',
    title: 'Add Numbers',
    icon: '➕',
    tint: '#2E7CC0',
    blurb: 'Add the given numbers. Practice stays addition only.',
    howTo: [
      'Tap "Add Numbers".',
      'Choose Easy, Medium or Hard.',
      'Read the two numbers and choose the sum.',
      'Check your answer and move on.',
    ],
    count: 50,
    difficulty: true,
    engine: 'addition',
    route: kRouteDifficulty,
  ),
  'regroupingFun': ActivityInfo(
    id: 'regroupingFun',
    title: 'Regrouping Fun',
    icon: '🔄',
    tint: '#E8590C',
    blurb: 'Solve the problem by regrouping the ones.',
    howTo: [
      'LEARN how ten ones become one ten.',
      'EXPLORE a regrouping example with the mascot.',
      'APPLY what you learned to new sums.',
      'GAME TIME: solve 50 regrouping puzzles.',
    ],
    count: 50,
    engine: 'regrouping',
    route: kRouteRegroupingFunStages,
    intro: true,
  ),
  'numberRace': ActivityInfo(
    id: 'numberRace',
    title: 'Number Race',
    icon: '🏁',
    tint: '#1C7ED6',
    blurb: 'Race to the finish line. Every gate needs the right sum to open it.',
    howTo: [
      'Tap "Number Race".',
      'Choose Easy, Medium or Hard.',
      'Press START and your car drives to the first gate.',
      'Solve 50 sums to open every gate and drive on.',
      'Reach the finish line before the clock runs away!',
    ],
    count: 50,
    engine: 'numberRace',
    route: kRouteNumberRace,
    intro: true,
    difficulty: true,
  ),
  'fallingNumbers': ActivityInfo(
    id: 'fallingNumbers',
    title: 'Falling Numbers',
    icon: '🌧️',
    tint: '#1C7ED6',
    blurb: 'Catch two falling numbers that add up to the target sum.',
    howTo: [
      'LEARN: Watch how a pair can make the target sum.',
      'CATCH: Tap two falling cards that add up to the target.',
      'SOLVE: Solve the addition, then catch the right answer.',
      'BEAT: Catch pairs for 50 rounds to beat your score.',
    ],
    count: 50,
    engine: 'fallingNumbers',
    route: kRouteFallingNumbers,
  ),
};

const List<String> kActivityIds = [
  'placeValueHouse',
  'buildTheNumber',
  'whatsMyNumber',
  'placeValueChallenge',
  'addNumbers',
  'regroupingFun',
  'numberRace',
  'fallingNumbers',
];

ActivityInfo? getActivity(String? id) => id == null ? null : kActivities[id];

/// Route + params to ENTER an activity the way the Sessions menu does.
({String route, Map<String, String> params}) entryPointFor(String activityId) {
  final activity = kActivities[activityId];
  if (activity == null) return (route: kRouteSessions, params: const {});
  if (activity.intro) {
    return (route: kRouteActivityIntro, params: {'activityId': activityId});
  }
  return (route: activity.route, params: activity.params ?? const {});
}

/// Route + params for the "Play Again" button on the Rewards screen.
/// Skips level pickers the child already chose, mirroring playRouteFor().
({String route, Map<String, String> params})? playRouteFor(String activityId, String? level) {
  final activity = kActivities[activityId];
  if (activity == null) return null;
  switch (activity.engine) {
    case 'regrouping':
      return (route: kRouteRegroupingFun, params: {'activityId': activityId, if (level != null) 'level': level});
    case 'numberRace':
      return (route: kRouteNumberRace, params: {'activityId': activityId, if (level != null) 'level': level});
    case 'addition':
      return (route: kRouteAdditionGame, params: {'levelId': level ?? 'easy', 'activityId': activityId});
    case 'placeValueHouse':
      return (route: kRoutePlaceValuePlay, params: const {});
    case 'buildTheNumber':
      return (route: kRouteBuildPlay, params: const {});
    case 'whatsMyNumber':
      return (route: kRouteWhatsMyNumber, params: const {});
    case 'placeValueChallenge':
      return (route: kRoutePlaceValueChallenge, params: const {});
    default:
      return (route: activity.route, params: activity.params ?? const {});
  }
}

/// The eight sessions in course order.
class SessionInfo {
  const SessionInfo({
    required this.id,
    required this.number,
    required this.activityId,
    required this.title,
    required this.icon,
    required this.blurb,
  });
  final String id;
  final int number;
  final String activityId;
  final String title;
  final String icon;
  final String blurb;
}

const List<SessionInfo> kSessions = [
  SessionInfo(id: 'session-1', number: 1, activityId: 'placeValueHouse', title: 'Place Value', icon: '🏠', blurb: 'Hundreds, tens and ones: build the number.'),
  SessionInfo(id: 'session-2', number: 2, activityId: 'buildTheNumber', title: 'Build the Number', icon: '🧱', blurb: 'Use blocks to build the number you are given.'),
  SessionInfo(id: 'session-3', number: 3, activityId: 'whatsMyNumber', title: "What's My Number?", icon: '🔎', blurb: 'Read the clues and find the number.'),
  SessionInfo(id: 'session-4', number: 4, activityId: 'placeValueChallenge', title: 'Place Value Challenge', icon: '🏆', blurb: 'Name the value of a digit in its place.'),
  SessionInfo(id: 'session-5', number: 5, activityId: 'addNumbers', title: 'Add Numbers', icon: '➕', blurb: 'Add two numbers and choose the sum.'),
  SessionInfo(id: 'session-6', number: 6, activityId: 'regroupingFun', title: 'Regrouping Fun', icon: '🧩', blurb: 'Regroup ones into tens to solve the sum.'),
  SessionInfo(id: 'session-7', number: 7, activityId: 'numberRace', title: 'Number Race', icon: '🏎️', blurb: 'Solve each gate to race to the finish.'),
  SessionInfo(id: 'session-8', number: 8, activityId: 'fallingNumbers', title: 'Falling Numbers', icon: '🌧️', blurb: 'Catch two cards that make the target sum.'),
];

SessionInfo? getSession(String? sessionId) {
  for (final session in kSessions) {
    if (session.id == sessionId) return session;
  }
  return null;
}

/// The activity that must be completed before [sessionId] opens.
SessionInfo? requiredSessionFor(String sessionId) {
  final current = getSession(sessionId);
  if (current == null || current.number <= 1) return null;
  return kSessions[current.number - 2];
}

const String kXpPerStar = '2';
const int xpPerStar = 2; // XP_PER_STAR in constants/catalog.js
const int starsPerCorrect = 10; // STARS_PER_CORRECT

/// One badge per activity, awarded on first completion.
class BadgeInfo {
  const BadgeInfo({required this.id, required this.activityId, required this.icon, required this.title, required this.description, required this.tint});
  final String id;
  final String activityId;
  final String icon;
  final String title;
  final String description;
  final String tint;
}

BadgeInfo? badgeFor(String activityId) {
  final activity = kActivities[activityId];
  if (activity == null) return null;
  return BadgeInfo(
    id: 'badge-$activityId',
    activityId: activityId,
    icon: activity.icon,
    title: activity.title,
    description: 'Finished ${activity.title}',
    tint: activity.tint,
  );
}

final List<BadgeInfo> kAllBadges = [
  for (final id in kActivityIds) badgeFor(id)!,
];
