import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/app.dart';
import 'package:numora_flutter/core/diagnostics.dart';
import 'package:numora_flutter/core/storage.dart';
import 'package:numora_flutter/core/sync.dart';
import 'package:numora_flutter/state/app_state.dart';

Widget testApp(AppState state) => ChangeNotifierProvider<AppState>.value(
      value: state,
      child: const NumoraApp(),
    );

Future<void> settle(WidgetTester tester, {int frames = 60}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('REGRESSION restart keeps local admin, learner records and dashboard navigation', (tester) async {
    SharedPreferences.setMockInitialValues({});

    var state = AppState();
    await state.boot();
    expect((await state.register(name: 'Restart Kid', username: 'restartkid', avatar: '🦊', secretCode: '1234')).ok, isTrue);
    expect((await state.login('restartkid', '1234')).ok, isTrue);
    expect(
      (await state.staffRegister(
        name: 'Restart Admin',
        username: 'restartadmin',
        passcode: 'password123',
        email: 'restart@example.com',
      ))
          .ok,
      isTrue,
    );

    state = AppState();
    await state.boot();
    expect(state.isAdminSignedIn, isTrue);
    expect(state.isLocalAdmin, isTrue);

    await tester.pumpWidget(testApp(state));
    await settle(tester);

    expect(find.text('NUMORA · ADMINISTRATOR'), findsOneWidget);
    expect(find.text('Registered learners'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -700));
    await settle(tester, frames: 20);
    expect(find.text('Restart Kid'), findsWidgets);

    await tester.tap(find.text('Restart Kid').first);
    await settle(tester, frames: 30);
    expect(find.text('Session progress'), findsOneWidget);
    expect(find.textContaining('@restartkid'), findsWidgets);

    final fatal = await Store.instance.readString(lastFatalKey);
    expect(fatal, isNull, reason: 'no fatal should be recorded during a clean restart');
  });

  testWidgets('REGRESSION admin login from settings opens the dashboard', (tester) async {
    SharedPreferences.setMockInitialValues({});

    final seed = AppState();
    await seed.boot();
    await seed.register(name: 'Login Kid', username: 'loginkid', avatar: '🐼', secretCode: '1234');
    expect(
      (await seed.staffRegister(
        name: 'Login Admin',
        username: 'loginadmin',
        passcode: 'password123',
        email: 'login@example.com',
      ))
          .ok,
      isTrue,
    );
    await seed.staffLogout();

    final state = AppState();
    await state.boot();
    expect(state.isAdminSignedIn, isFalse);
    expect((await state.login('loginkid', '1234')).ok, isTrue);

    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 30);

    await tester.ensureVisible(find.text('Settings'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Settings'));
    await settle(tester, frames: 30);
    expect(find.text('Teacher / Admin Login'), findsOneWidget);

    await tester.ensureVisible(find.text('Teacher / Admin Login'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Teacher / Admin Login'));
    await settle(tester, frames: 30);
    expect(find.text('Administrator sign in'), findsOneWidget);

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(1), 'loginadmin');
    await tester.enterText(fields.at(2), 'password123');
    await tester.ensureVisible(find.text('Sign in'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('Sign in'));
    await settle(tester, frames: 60);

    expect(state.isAdminSignedIn, isTrue, reason: 'local admin login must succeed offline');
    expect(find.text('NUMORA · ADMINISTRATOR'), findsOneWidget);

    final export = await readDiagnosticsExport();
    debugPrint('DIAGNOSTICS EXPORT AFTER ADMIN FLOWS: $export');
    expect(await Store.instance.readString(lastFatalKey), isNull);
  });

  testWidgets('REGRESSION sync initialization is safe offline and online', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    await state.register(name: 'Sync Kid', username: 'synckid', avatar: '🦊', secretCode: '1234');

    await state.syncNowNow();
    final summary = await deviceSyncSummary();
    expect(summary['pending'], isA<int>());
    expect(await Store.instance.readString(lastFatalKey), isNull);
  });
}
