import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/app.dart';
import 'package:numora_flutter/core/catalog.dart';
import 'package:numora_flutter/state/app_state.dart';

Widget testApp(AppState state) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: const NumoraApp(),
  );
}

Future<void> settle(WidgetTester tester, {int frames = 40}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Finder sessionCardFinder(String label) => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == label,
    );

Future<AppState> signedInState() async {
  SharedPreferences.setMockInitialValues({});
  final state = AppState();
  await state.boot();
  await state.register(name: 'Test Kid', username: 'testkid', avatar: '🦊', secretCode: '1234');
  final login = await state.login('testkid', '1234');
  assert(login.ok, 'offline login must succeed');
  return state;
}

void main() {
  testWidgets('sessions menu shows all 8 sessions unlocked with no lock UI for a new account', (tester) async {
    final state = await signedInState();
    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 30);

    expect(find.text('The 8 Sessions'), findsOneWidget);
    for (final session in kSessions) {
      expect(find.text(session.title), findsOneWidget, reason: '${session.title} should be listed');
    }
    expect(find.textContaining('to unlock Session'), findsNothing);
    expect(find.byIcon(Icons.lock_rounded), findsNothing);
    expect(
      find.byWidgetPredicate((widget) => widget is Semantics && (widget.properties.label ?? '').contains('locked')),
      findsNothing,
    );
    for (final session in kSessions) {
      expect(
        sessionCardFinder('Start session ${session.number}: ${session.title}'),
        findsOneWidget,
        reason: 'Session ${session.number} should be enabled',
      );
    }
  });

  testWidgets('all 8 session cards can be tapped to open their activity', (tester) async {
    final state = await signedInState();
    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 20);
    for (final session in kSessions) {
      final card = sessionCardFinder('Start session ${session.number}: ${session.title}');
      expect(card, findsOneWidget, reason: 'Session ${session.number} card should exist');
      await tester.ensureVisible(card);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(card);
      await settle(tester, frames: 6);
      expect(
        find.text('The 8 Sessions'),
        findsNothing,
        reason: 'Tapping Session ${session.number} should navigate into its activity',
      );
      tester.state<NavigatorState>(find.byType(Navigator).last).pop();
      await settle(tester, frames: 6);
    }
  });

  testWidgets('progress screen renders level, stats, sessions and badges', (tester) async {
    final state = await signedInState();
    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 30);

    // Navigate to Progress via the side button.
    await tester.ensureVisible(find.text('Progress'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Progress'));
    await settle(tester, frames: 30);
    expect(find.textContaining('Your Progress'), findsOneWidget);
    expect(find.text('Completed Activities'), findsOneWidget);
    expect(find.text('Best Scores'), findsOneWidget);
    expect(find.textContaining('My Badges'), findsWidgets);
    expect(find.text('See all my Badges →'), findsOneWidget);
  });

  testWidgets('profile screen shows the Animals, Humans and Robots categories', (tester) async {
    final state = await signedInState();
    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 30);

    await tester.ensureVisible(find.text('Hi, Test Kid!'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Hi, Test Kid!'));
    await settle(tester, frames: 30);
    expect(find.textContaining('My Profile'), findsOneWidget);
    expect(find.text('Animals'), findsOneWidget);
    expect(find.text('Humans'), findsOneWidget);
    expect(find.text('Robots'), findsOneWidget);
    expect(find.text('Change your buddy'), findsOneWidget);
  });

  testWidgets('settings shows every preference toggle and teacher access', (tester) async {
    final state = await signedInState();
    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 30);

    await tester.ensureVisible(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Settings'));
    await settle(tester, frames: 30);
    expect(find.text('Sound effects'), findsOneWidget);
    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Animations'), findsOneWidget);
    expect(find.text('Star sparkles'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('My stars'), findsOneWidget);
    expect(find.text('Teacher / Admin Login'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);
    expect(find.text('Filipino'), findsOneWidget);
  });
}
