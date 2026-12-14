import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/app.dart';
import 'package:numora_flutter/state/app_state.dart';

Future<void> settle(WidgetTester tester, {int frames = 60}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('an offline administrator opens the dashboard with local learners', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    final learner = await state.register(name: 'Offline Kid', username: 'offlinekid', avatar: '🦊', secretCode: '1234');
    expect(learner.ok, isTrue);
    await state.logout();

    final admin = await state.staffRegister(
      name: 'Offline Admin',
      username: 'offlineadmin',
      passcode: 'password123',
      email: 'admin@example.com',
    );
    expect(admin.ok, isTrue, reason: admin.error);
    expect(state.isLocalAdmin, isTrue);

    await tester.pumpWidget(ChangeNotifierProvider<AppState>.value(value: state, child: const NumoraApp()));
    await settle(tester);

    expect(find.text('NUMORA · ADMINISTRATOR'), findsOneWidget);
    expect(find.text('Offline Admin'), findsWidgets);
    expect(find.text('Registered learners'), findsOneWidget);
    expect(find.textContaining('Offline administrator'), findsOneWidget);

    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await settle(tester, frames: 20);
    expect(find.text('Sync now'), findsOneWidget);
    expect(find.text('Learners'), findsOneWidget);
    expect(find.text('Offline Kid'), findsWidgets);
  });
}
