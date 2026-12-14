import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/app.dart';
import 'package:numora_flutter/navigation/routes.dart';
import 'package:numora_flutter/state/app_state.dart';

Future<void> settle(WidgetTester tester, {int frames = 30}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 40));
  }
}

void main() {
  const sizes = [
    Size(320, 568),
    Size(360, 740),
    Size(430, 932),
  ];

  for (final size in sizes) {
    testWidgets('no overflow at ${size.width.toInt()}x${size.height.toInt()} on core screens', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      SharedPreferences.setMockInitialValues({});
      final state = AppState();
      await state.boot();
      await state.register(name: 'Small Kid', username: 'smallkid', avatar: '🦊', secretCode: '1234');
      await state.login('smallkid', '1234');

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(value: state, child: const NumoraApp()),
      );
      await settle(tester);

      final navigator = tester.state<NavigatorState>(find.byType(Navigator).last);
      for (final route in [
        NumoraRoutes.sessions,
        NumoraRoutes.progress,
        NumoraRoutes.settings,
        NumoraRoutes.profile,
        NumoraRoutes.rewards,
        NumoraRoutes.achievements,
        NumoraRoutes.placeValuePlay,
        NumoraRoutes.placeValueDiscover,
        NumoraRoutes.placeValueExplore,
        NumoraRoutes.buildPlay,
        NumoraRoutes.whatsMyNumber,
        NumoraRoutes.placeValueChallenge,
        NumoraRoutes.additionGame,
        NumoraRoutes.regroupingFun,
        NumoraRoutes.numberRace,
        NumoraRoutes.fallingNumbers,
      ]) {
        navigator.pushNamed(route, arguments: {'level': 'easy', 'activityId': 'addNumbers'});
        await settle(tester, frames: 35);
        final error = tester.takeException();
        expect(error, isNull, reason: '${size.width.toInt()}px route $route threw $error');
        navigator.pop();
        await settle(tester, frames: 5);
      }
    });
  }
}
