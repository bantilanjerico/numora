import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/app.dart';
import 'package:numora_flutter/core/accounts.dart';
import 'package:numora_flutter/games/falling_data.dart';
import 'package:numora_flutter/games/session_attempt.dart';
import 'package:numora_flutter/navigation/routes.dart';
import 'package:numora_flutter/state/app_state.dart';

const String _username = 'fallkid';

Widget testApp(AppState state) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: const NumoraApp(),
  );
}

Future<void> settle(WidgetTester tester, {int frames = 30}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<AppState> signedInState() async {
  SharedPreferences.setMockInitialValues({});
  final state = AppState();
  await state.boot();
  await state.register(name: 'Test Kid', username: _username, avatar: '🦊', secretCode: '1234');
  final login = await state.login(_username, '1234');
  assert(login.ok, 'offline login must succeed');
  return state;
}

Finder cardFinder(int value) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == 'Card $value',
    );

Finder heartsFinder(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

Future<void> openFallingNumbers(WidgetTester tester, AppState state) async {
  await tester.pumpWidget(testApp(state));
  await settle(tester, frames: 30);
  tester.state<NavigatorState>(find.byType(Navigator).last).pushNamed(NumoraRoutes.fallingNumbers);
  await settle(tester, frames: 20);
  expect(find.text('Next: Catch!'), findsOneWidget);
}

Future<void> startCatch(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Next: Catch!'));
  await tester.pump(const Duration(milliseconds: 100));
  await tester.tap(find.text('Next: Catch!'));
  await settle(tester, frames: 6);
  await tester.pump(const Duration(milliseconds: 1000));
}

Future<void> tapCardDirectly(WidgetTester tester, int value) async {
  final gesture = find.ancestor(
    of: cardFinder(value),
    matching: find.byType(GestureDetector),
  );
  expect(gesture, findsWidgets, reason: 'card $value must have a tap handler');
  tester.widget<GestureDetector>(gesture.first).onTap!();
}

Future<void> tapPair(WidgetTester tester, List<int> pair, {int settleMs = 1200}) async {
  for (final value in pair) {
    expect(cardFinder(value), findsOneWidget, reason: 'card $value must be rendered');
    await tapCardDirectly(tester, value);
    await tester.pump(const Duration(milliseconds: 50));
  }
  await tester.pump(Duration(milliseconds: settleMs));
}

void main() {
  testWidgets('falling cards render, move, accept taps and deduct a life on a wrong pair', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await signedInState();
    await openFallingNumbers(tester, state);
    await startCatch(tester);

    expect(tester.takeException(), isNull, reason: 'falling cards must not throw during layout');
    for (final value in kCatchRounds.first.cards) {
      expect(cardFinder(value), findsOneWidget, reason: 'card $value must be rendered');
    }
    expect(heartsFinder('5 of 5 hearts left'), findsOneWidget);

    final before = tester.getTopLeft(cardFinder(38));
    await tester.pump(const Duration(milliseconds: 400));
    final after = tester.getTopLeft(cardFinder(38));
    expect(after.dy, greaterThan(before.dy), reason: 'numbers must actually fall');

    await tester.tap(cardFinder(38));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.textContaining('Selected: 38'), findsOneWidget);

    await tester.tap(cardFinder(24));
    await settle(tester, frames: 25);
    expect(find.textContaining('Round 2 of 3'), findsWidgets, reason: 'a correct pair must advance the round');

    await tapPair(tester, const [148, 163], settleMs: 1000);
    expect(heartsFinder('4 of 5 hearts left'), findsOneWidget, reason: 'a wrong pair must cost one life');
    expect(tester.takeException(), isNull);
  });

  testWidgets('complete falling numbers run: catch, solve, all 50 beat rounds and rewards', (tester) async {
    final state = await signedInState();
    await openFallingNumbers(tester, state);
    await startCatch(tester);

    for (final round in kCatchRounds) {
      await tapPair(tester, round.pair);
    }
    expect(find.textContaining('Solve 1 of 3'), findsWidgets, reason: 'catch must hand off to solve');

    for (final round in kSolveRounds) {
      final answer = round.answer;
      expect(find.text('$answer'), findsOneWidget);
      await tester.tap(find.text('$answer'));
      await tester.pump(const Duration(milliseconds: 1600));
    }
    await settle(tester, frames: 10);
    expect(find.textContaining('BEAT'), findsWidgets, reason: 'solve must hand off to beat');

    var attempt = await SessionAttempt.resume(username: _username, activityId: 'fallingNumbers', levelId: 'beat');
    expect(attempt, isNotNull);
    final totalRounds = attempt!.total;
    expect(totalRounds, 50);

    for (var i = 0; i < totalRounds; i++) {
      attempt = await SessionAttempt.resume(username: _username, activityId: 'fallingNumbers', levelId: 'beat');
      final round = attempt!.items[attempt.index];
      final pair = [
        for (final value in round.data['pair'] as List) (value as num).toInt(),
      ];
      await tapPair(tester, pair);
    }

    await settle(tester, frames: 20);
    expect(tester.takeException(), isNull);
    expect(find.textContaining('BEAT'), findsNothing, reason: 'the run must leave the game on completion');
    final cleared = await SessionAttempt.resume(username: _username, activityId: 'fallingNumbers', levelId: 'beat');
    expect(cleared, isNull, reason: 'the checkpoint must be discarded after finishing');

    final data = await Accounts.getAccountData(_username);
    expect(data['activitiesCompleted'], contains('fallingNumbers'));
    expect(data['totalPoints'], greaterThan(0), reason: 'beat scoring must be saved');
  });
}
