/// Named routes, mirroring navigation/routes.js.
class NumoraRoutes {
  static const splash = 'Splash';
  static const welcome = 'Welcome';
  static const register = 'Register';
  static const login = 'Login';
  static const teacherLogin = 'TeacherLogin';
  static const teacherDashboard = 'TeacherDashboard';
  static const teacherStudent = 'TeacherStudent';
  static const sessions = 'Sessions';
  static const activityIntro = 'ActivityIntro';
  static const difficulty = 'Difficulty';
  static const placeValueDiscover = 'PlaceValueDiscover';
  static const placeValueExplore = 'PlaceValueExplore';
  static const placeValuePractice = 'PlaceValuePractice';
  static const placeValuePlay = 'PlaceValuePlay';
  static const buildLearn = 'BuildTheNumberLearn';
  static const buildExplore = 'BuildTheNumberExplore';
  static const buildSimulate = 'BuildTheNumberSimulate';
  static const buildPlay = 'BuildTheNumberPlay';
  static const whatsMyNumber = 'WhatsMyNumber';
  static const placeValueChallenge = 'PlaceValueChallenge';
  static const additionGame = 'AdditionGame';
  static const fallingNumbers = 'FallingNumbers';
  static const regroupingStages = 'RegroupingFunStages';
  static const regroupingFun = 'RegroupingFun';
  static const numberRace = 'NumberRace';
  static const rewards = 'Rewards';
  static const progress = 'Progress';
  static const settings = 'Settings';
  static const profile = 'Profile';
  static const achievements = 'Achievements';
}

class GameLives {
  GameLives({int starting = 5}) : _lives = starting;
  int _lives;
  int get lives => _lives;
  bool get gameOver => _lives <= 0;
  int loseLife() {
    if (_lives > 0) _lives--;
    return _lives;
  }

  void resetLives([int to = 5]) => _lives = to;
}
