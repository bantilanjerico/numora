// Captures the real NUMORA widgets (every route, key modal and scrolled
// state) into docs/screenshots as high-resolution PNGs.
//
// Run with:
//   flutter test test/widget/screenshot_capture_test.dart
//
// The images are written directly (not through golden matchers) so the
// capture can use a 2x pixel ratio while the layout stays at phone size.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/app.dart';
import 'package:numora_flutter/core/accounts.dart';
import 'package:numora_flutter/core/admin_accounts.dart';
import 'package:numora_flutter/core/music.dart';
import 'package:numora_flutter/core/sound.dart';
import 'package:numora_flutter/navigation/routes.dart';
import 'package:numora_flutter/state/app_state.dart';
import 'package:numora_flutter/widgets/modals.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _width = 430.0;
const _height = 932.0;
const _pixelRatio = 2.0;
const _outDir = 'docs/screenshots';

Future<void> _loadFonts() async {
  final baloo = FontLoader('Baloo2');
  for (final weight in ['Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    baloo.addFont(rootBundle.load('assets/fonts/Baloo2-$weight.ttf'));
  }
  // Register the emoji face under the app's own family so missing glyphs can
  // fall back to it inside the same family.
  final emoji = File(r'C:\Windows\Fonts\seguiemj.ttf');
  if (emoji.existsSync()) {
    baloo.addFont(Future.value(ByteData.sublistView(emoji.readAsBytesSync())));
  }
  await baloo.load();

  final icons = File(
    r'E:\Win11\flutter\bin\cache\artifacts\material_fonts\materialicons-regular.otf',
  );
  if (icons.existsSync()) {
    final loader = FontLoader('MaterialIcons');
    loader.addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())));
    await loader.load();
  }

  if (emoji.existsSync()) {
    final loader = FontLoader('Segoe UI Emoji');
    loader.addFont(Future.value(ByteData.sublistView(emoji.readAsBytesSync())));
    await loader.load();
  }
}

Future<void> _settle(WidgetTester tester, {int frames = 45}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _capture(WidgetTester tester, String name) async {
  final RenderObject start = tester.element(find.byType(MaterialApp)).renderObject!;
  var boundary = start;
  while (!boundary.isRepaintBoundary && boundary.parent != null) {
    boundary = boundary.parent!;
  }
  final layer = boundary.debugLayer! as OffsetLayer;
  final bounds = boundary.paintBounds;
  late Uint8List bytes;
  await tester.runAsync(() async {
    final image = await layer.toImage(bounds, pixelRatio: _pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    bytes = data!.buffer.asUint8List();
    image.dispose();
  });
  final dir = Directory(_outDir);
  if (!dir.existsSync()) dir.createSync(recursive: true);
  File('$_outDir/$name.png').writeAsBytesSync(bytes);
}

Widget _app(AppState state) {
  return ChangeNotifierProvider<AppState>.value(value: state, child: const NumoraApp());
}

void _setPhoneSize(WidgetTester tester) {
  tester.view.physicalSize = const Size(_width * _pixelRatio, _height * _pixelRatio);
  tester.view.devicePixelRatio = _pixelRatio;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<AppState> _learnerState() async {
  SharedPreferences.setMockInitialValues({});
  final state = AppState();
  await state.boot();
  await state.register(name: 'Alex', username: 'demokid', avatar: '🦊', secretCode: '1234');
  await state.login('demokid', '1234');
  await Accounts.setAccountData('demokid', {
    'totalPoints': 1250,
    'xp': 480,
    'streak': 5,
    'bestEasy': 90,
    'bestMedium': 70,
    'bestHard': 40,
    'bestGame': 95,
    'lessonsCompleted': ['placeValueHouse', 'buildTheNumber', "whatsMyNumber"],
    'achievements': ['badge-placeValueHouse', 'badge-buildTheNumber', 'badge-whatsMyNumber', 'badge-placeValueChallenge'],
    'activitiesCompleted': ['placeValueHouse', 'buildTheNumber', 'whatsMyNumber', 'placeValueChallenge'],
    'bestByActivity': {
      'placeValueHouse': 90,
      'buildTheNumber': 75,
      "whatsMyNumber": 80,
      'addNumbers:easy': 90,
      'regroupingFun:easy': 70,
    },
    'lastPlayedOn': '2026-12-16',
    'levelsCompleted': ['addNumbers:easy', 'regroupingFun:easy'],
    'levelsByActivity': {
      'addNumbers': ['easy', 'medium'],
      'numberRace': ['easy'],
    },
  });
  return state;
}

void main() {
  setUpAll(_loadFonts);

  setUp(() async {
    await SoundService.instance.setSoundEnabled(false);
    await MusicService.instance.setMusicEnabled(false);
  });

  testWidgets('capture auth and onboarding screens', (tester) async {
    _setPhoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    await tester.pumpWidget(_app(state));
    // Let the 2.6s intro animation finish so the splash itself is captured.
    await _settle(tester, frames: 90);
    await _capture(tester, '01_splash');

    final nav = tester.state<NavigatorState>(find.byType(Navigator).last);
    nav.pushNamed(NumoraRoutes.welcome);
    await _settle(tester);
    await _capture(tester, '02_welcome');

    nav.pushNamed(NumoraRoutes.register);
    await _settle(tester);
    await _capture(tester, '03_register');

    await tester.ensureVisible(find.text('Already have an account? Log In'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Already have an account? Log In'));
    await _settle(tester, frames: 15);
    await _capture(tester, '04_register_confirm_modal');
    await tester.tap(find.text('Stay Here'));
    await _settle(tester, frames: 10);
    nav.pop();
    await _settle(tester, frames: 10);

    nav.pushNamed(NumoraRoutes.login);
    await _settle(tester);
    await _capture(tester, '05_login');
    nav.pop();
    await _settle(tester, frames: 10);

    nav.pushNamed(NumoraRoutes.teacherLogin);
    await _settle(tester);
    await _capture(tester, '06_teacher_login');
  });

  testWidgets('capture learner screens and activities', (tester) async {
    _setPhoneSize(tester);
    final state = await _learnerState();
    await tester.pumpWidget(_app(state));
    await _settle(tester);
    await _capture(tester, '10_sessions');

    final nav = tester.state<NavigatorState>(find.byType(Navigator).last);

    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, -650));
    await _settle(tester, frames: 15);
    await _capture(tester, '11_sessions_scrolled');
    await tester.drag(find.byType(SingleChildScrollView).first, const Offset(0, 650));
    await _settle(tester, frames: 15);

    Future<void> route(String name, String file, {Object? arguments}) async {
      nav.pushNamed(name, arguments: arguments);
      await _settle(tester);
      await _capture(tester, file);
      nav.pop();
      await _settle(tester, frames: 10);
    }

    await route(NumoraRoutes.profile, '12_profile');
    await route(NumoraRoutes.progress, '13_progress');
    await route(NumoraRoutes.settings, '14_settings');
    await route(NumoraRoutes.achievements, '15_achievements');
    await route(NumoraRoutes.rewards, '16_rewards', arguments: {
      'activityId': 'addNumbers',
      'stars': 120,
      'xp': 24,
      'total': 10,
      'correct': 9,
      'newBest': true,
      'firstTime': true,
      'level': 'easy',
    });

    await route(NumoraRoutes.activityIntro, '20_activity_intro', arguments: {'activityId': 'regroupingFun'});
    await route(NumoraRoutes.difficulty, '21_difficulty', arguments: {'activityId': 'addNumbers'});
    await route(NumoraRoutes.placeValueDiscover, '22_place_value_discover');
    await route(NumoraRoutes.placeValueExplore, '23_place_value_explore');
    await route(NumoraRoutes.placeValuePractice, '24_place_value_practice');
    await route(NumoraRoutes.placeValuePlay, '25_place_value_play');
    await route(NumoraRoutes.buildLearn, '26_build_learn');
    await route(NumoraRoutes.buildExplore, '27_build_explore');
    await route(NumoraRoutes.buildSimulate, '28_build_simulate');
    await route(NumoraRoutes.buildPlay, '29_build_play');
    await route(NumoraRoutes.whatsMyNumber, '30_whats_my_number');
    await route(NumoraRoutes.placeValueChallenge, '31_place_value_challenge');
    await route(NumoraRoutes.additionGame, '32_addition_game', arguments: {'levelId': 'easy', 'activityId': 'addNumbers'});
    await route(NumoraRoutes.fallingNumbers, '33_falling_numbers');
    await route(NumoraRoutes.regroupingStages, '34_regrouping_stages');
    await route(NumoraRoutes.regroupingFun, '35_regrouping_fun', arguments: {'activityId': 'regroupingFun', 'level': 'easy'});
    await route(NumoraRoutes.numberRace, '36_number_race', arguments: {'activityId': 'numberRace', 'level': 'easy'});
  });

  testWidgets('capture teacher dashboard and game-over modal', (tester) async {
    _setPhoneSize(tester);
    SharedPreferences.setMockInitialValues({});
    await Accounts.createAccount(name: 'Alex', username: 'demokid', avatar: '🦊', secretCode: '1234');
    final created = await AdminAccounts.create(
      name: 'Teacher Demo',
      username: 'teacher',
      password: 'password123',
      email: 'teacher@example.com',
      school: 'Numora Elementary',
      className: 'Grade 2',
    );
    expect(created.ok, isTrue);
    await AdminAccounts.login('teacher', 'password123');

    final state = AppState();
    await state.boot();
    await tester.pumpWidget(_app(state));
    await _settle(tester);
    await _capture(tester, '40_teacher_dashboard');

    final nav = tester.state<NavigatorState>(find.byType(Navigator).last);
    nav.pushNamed(NumoraRoutes.teacherStudent, arguments: {'username': 'demokid', 'localOnly': true});
    await _settle(tester);
    await _capture(tester, '41_teacher_student');
    nav.pop();
    await _settle(tester, frames: 10);

    await tester.ensureVisible(find.text('Sign out'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Sign out'));
    await _settle(tester, frames: 12);
    await _capture(tester, '42_teacher_signout_modal');
    if (find.text('Stay').evaluate().isNotEmpty) {
      await tester.tap(find.text('Stay'));
      await _settle(tester, frames: 10);
    }

    showDialog<void>(
      context: tester.element(find.byType(Navigator).last),
      barrierColor: const Color(0x99000000),
      builder: (context) => GameOverModal(onRetry: () {}, onLeave: () {}),
    );
    await _settle(tester, frames: 15);
    await _capture(tester, '43_game_over_modal');
    tester.state<NavigatorState>(find.byType(Navigator).last).pop();
    await _settle(tester, frames: 10);
  });
}
