import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/music_observer.dart';
import 'navigation/routes.dart';
import 'screens/achievements_screen.dart';
import 'screens/activity_intro_screen.dart';
import 'screens/addition_game_screen.dart';
import 'screens/build_the_number_explore_screen.dart';
import 'screens/build_the_number_learn_screen.dart';
import 'screens/build_the_number_play_screen.dart';
import 'screens/difficulty_screen.dart';
import 'screens/falling_numbers_screen.dart';
import 'screens/login_screen.dart';
import 'screens/number_race_screen.dart';
import 'screens/place_value_challenge_screen.dart';
import 'screens/place_value_discover_screen.dart';
import 'screens/place_value_explore_screen.dart';
import 'screens/place_value_play_screen.dart';
import 'screens/place_value_practice_screen.dart';
import 'screens/profile_screen.dart';
import 'screens/progress_screen.dart';
import 'screens/regrouping_fun_screen.dart';
import 'screens/regrouping_fun_stages_screen.dart';
import 'screens/rewards_screen.dart';
import 'screens/sessions_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/teacher_dashboard_screen.dart';
import 'screens/teacher_login_screen.dart';
import 'screens/teacher_student_screen.dart';
import 'screens/welcome_screen.dart';
import 'screens/whats_my_number_screen.dart';
import 'screens/register_screen.dart';
import 'state/app_state.dart';
import 'theme/numora_theme.dart';
import 'widgets/modals.dart';
import 'widgets/tap_sound_listener.dart';

class NumoraApp extends StatefulWidget {
  const NumoraApp({super.key});

  @override
  State<NumoraApp> createState() => _NumoraAppState();
}

class _NumoraAppState extends State<NumoraApp> with WidgetsBindingObserver {
  Timer? _syncTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // 20-second background sync flush, mirroring SyncDaemon.js.
    _syncTimer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!mounted) return;
      context.read<AppState>().syncNowNow();
    });
  }

  @override
  void dispose() {
    _syncTimer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final appState = context.read<AppState>();
    if (state == AppLifecycleState.resumed) {
      appState.syncNowNow();
      appState.resumeAudio();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached ||
        state == AppLifecycleState.hidden) {
      appState.pauseAudio();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NUMORA',
      debugShowCheckedModeBanner: false,
      theme: buildNumoraTheme(),
      home: const TapSoundListener(child: _RootRouter()),
    );
  }
}

/// Root of the app. Mounts the teacher navigator, the learner navigator or
/// the guest (auth) navigator depending on who is signed in — remounting on
/// mode change, like AppNavigator's `key={authMode}`.
class _RootRouter extends StatelessWidget {
  const _RootRouter();

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    if (appState.isLoading) {
      return const _BootScreen();
    }
    final mode = appState.teacher != null
        ? 'teacher'
        : appState.account != null
            ? 'learner'
            : 'guest';
    final initialRoute = appState.teacher != null
        ? NumoraRoutes.teacherDashboard
        : appState.account != null
            ? (appState.freshSignIn ? NumoraRoutes.sessions : NumoraRoutes.splash)
            : NumoraRoutes.splash;

    final host = _NavigatorHost(key: ValueKey(mode), initialRoute: initialRoute);
    WidgetsBinding.instance.addPostFrameCallback((_) => appState.clearFreshSignIn());
    return host;
  }
}

Widget _screenFor(String? name) {
  switch (name) {
    case NumoraRoutes.splash:
      return const SplashScreen();
    case NumoraRoutes.welcome:
      return const WelcomeScreen();
    case NumoraRoutes.register:
      return const RegisterScreen();
    case NumoraRoutes.login:
      return const LoginScreen();
    case NumoraRoutes.teacherLogin:
      return const TeacherLoginScreen();
    case NumoraRoutes.teacherDashboard:
      return const TeacherDashboardScreen();
    case NumoraRoutes.teacherStudent:
      return const TeacherStudentScreen();
    case NumoraRoutes.sessions:
      return const SessionsScreen();
    case NumoraRoutes.activityIntro:
      return const ActivityIntroScreen();
    case NumoraRoutes.difficulty:
      return const DifficultyScreen();
    case NumoraRoutes.placeValueDiscover:
      return const PlaceValueDiscoverScreen();
    case NumoraRoutes.placeValueExplore:
      return const PlaceValueExploreScreen();
    case NumoraRoutes.placeValuePractice:
      return const PlaceValuePracticeScreen();
    case NumoraRoutes.placeValuePlay:
      return const PlaceValuePlayScreen();
    case NumoraRoutes.buildLearn:
      return const BuildTheNumberLearnScreen();
    case NumoraRoutes.buildExplore:
      return const BuildTheNumberExploreScreen();
    case NumoraRoutes.buildSimulate:
      return const BuildTheNumberSimulateScreen();
    case NumoraRoutes.buildPlay:
      return const BuildTheNumberPlayScreen();
    case NumoraRoutes.whatsMyNumber:
      return const WhatsMyNumberScreen();
    case NumoraRoutes.placeValueChallenge:
      return const PlaceValueChallengeScreen();
    case NumoraRoutes.additionGame:
      return const AdditionGameScreen();
    case NumoraRoutes.fallingNumbers:
      return const FallingNumbersScreen();
    case NumoraRoutes.regroupingStages:
      return const RegroupingFunStagesScreen();
    case NumoraRoutes.regroupingFun:
      return const RegroupingFunScreen();
    case NumoraRoutes.numberRace:
      return const NumberRaceScreen();
    case NumoraRoutes.rewards:
      return const RewardsScreen();
    case NumoraRoutes.progress:
      return const ProgressScreen();
    case NumoraRoutes.settings:
      return const SettingsScreen();
    case NumoraRoutes.profile:
      return const ProfileScreen();
    case NumoraRoutes.achievements:
      return const AchievementsScreen();
    default:
      return const SplashScreen();
  }
}

class _NavigatorHost extends StatefulWidget {
  const _NavigatorHost({super.key, required this.initialRoute});
  final String initialRoute;

  @override
  State<_NavigatorHost> createState() => _NavigatorHostState();
}

class _NavigatorHostState extends State<_NavigatorHost> {
  @override
  Widget build(BuildContext context) {
    return Navigator(
      initialRoute: widget.initialRoute,
      observers: [MusicRouteObserver()],
      onGenerateRoute: (settings) {
        return PageRouteBuilder(
          settings: settings,
          pageBuilder: (context, animation, secondaryAnimation) => _screenFor(settings.name),
          transitionsBuilder: (context, animation, secondaryAnimation, child) =>
              FadeTransition(opacity: animation, child: child),
          transitionDuration: const Duration(milliseconds: 220),
        );
      },
    );
  }
}

class _BootScreen extends StatelessWidget {
  const _BootScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF38B6F0),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            NumoraLogo(fontSize: 34),
            SizedBox(height: 24),
            CircularProgressIndicator(color: Colors.white, strokeWidth: 4),
          ],
        ),
      ),
    );
  }
}
