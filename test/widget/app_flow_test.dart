import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/app.dart';
import 'package:numora_flutter/state/app_state.dart';

Widget testApp(AppState state) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: const NumoraApp(),
  );
}

/// Pumps a few bounded frames; NUMORA uses infinite ambient animations so
/// pumpAndSettle would never return.
Future<void> settle(WidgetTester tester, {int frames = 40}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('boot shows the NUMORA splash with a START button', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 12);
    expect(find.text('START'), findsOneWidget);
  });

  testWidgets('registration creates an offline account and logs in', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 12);

    // Splash -> Welcome
    await tester.tap(find.text('START'));
    await settle(tester, frames: 12);
    expect(find.text('Create an Account'), findsOneWidget);

    // Welcome -> Register
    await tester.ensureVisible(find.text('Create an Account'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Create an Account'));
    await settle(tester, frames: 12);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Robo Kid');
    await tester.enterText(fields.at(1), 'testkid');
    await tester.enterText(fields.at(2), '1234');
    await tester.enterText(fields.at(3), '1234');
    await tester.ensureVisible(find.text('Create My Account'));
    await settle(tester, frames: 4);
    await tester.tap(find.text('Create My Account'));
    await settle(tester, frames: 60);

    expect(state.account, isNotNull);
    expect(state.account?['username'], 'testkid');
    // The one-shot freshSignIn flag is consumed by the router; the learner
    // lands directly on the sessions menu.
    expect(find.text('The 8 Sessions'), findsOneWidget);
  });

  testWidgets('offline login verifies the stored secret code', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    final registered = await state.register(
      name: 'Test Kid',
      username: 'loginkid',
      avatar: '🦊',
      secretCode: '4321',
    );
    expect(registered.ok, isTrue);
    await state.logout();
    expect(state.account, isNull);

    final login = await state.login('loginkid', '4321');
    expect(login.ok, isTrue);
    expect(state.account?['username'], 'loginkid');
  });

  testWidgets('offline login rejects a wrong secret code without crashing', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    final registered = await state.register(
      name: 'Test Kid',
      username: 'badcodekid',
      avatar: '🐼',
      secretCode: '4321',
    );
    expect(registered.ok, isTrue);
    await state.logout();
    expect(state.account, isNull);

    final login = await state.login('badcodekid', '9999');
    expect(login.ok, isFalse);
    expect(login.error, isNotNull);
    expect(state.account, isNull);
  });
}
