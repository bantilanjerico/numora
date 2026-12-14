import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/app.dart';
import 'package:numora_flutter/navigation/routes.dart';
import 'package:numora_flutter/state/app_state.dart';
import 'package:numora_flutter/widgets/game_button.dart';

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
  await state.register(name: 'Test Kid', username: 'racekid', avatar: '🦊', secretCode: '1234');
  final login = await state.login('racekid', '1234');
  assert(login.ok, 'offline login must succeed');
  return state;
}

Finder get carFinder => find.byWidgetPredicate(
      (widget) => widget is Semantics && widget.properties.label == 'Racing car',
    );

void main() {
  testWidgets('number race car is horizontal, centered on the road and clear of answer buttons on a phone layout', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final state = await signedInState();
    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 30);
    tester.state<NavigatorState>(find.byType(Navigator).last).pushNamed(
          NumoraRoutes.numberRace,
          arguments: {'level': 'easy'},
        );
    await settle(tester, frames: 20);

    await tester.ensureVisible(find.text('START RACE!'));
    await tester.tap(find.text('START RACE!'));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.takeException(), isNull, reason: 'racing HUD must not overflow at 320x568');

    expect(carFinder, findsOneWidget);
    final size = tester.getSize(carFinder);
    expect(size.width, greaterThan(size.height), reason: 'the car must be a horizontal vehicle');
    expect(size.width, 64);
    expect(size.height, 34);

    final startLeft = tester.getTopLeft(carFinder).dx;
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.getTopLeft(carFinder).dx, greaterThan(startLeft), reason: 'the car must move along the road');

    await tester.pump(const Duration(milliseconds: 2500));
    expect(find.textContaining('Gate 1:'), findsOneWidget, reason: 'the car must stop at the first gate');
    final buttons = find.byWidgetPredicate((widget) => widget is GameButton);
    expect(buttons, findsWidgets);
    expect(
      tester.getBottomLeft(carFinder).dy,
      lessThanOrEqualTo(tester.getTopLeft(buttons.first).dy),
      reason: 'the car must not overlap the answer buttons',
    );
    expect(tester.takeException(), isNull);
  });
}
