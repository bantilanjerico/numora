import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/screens/addition_game_screen.dart';
import 'package:numora_flutter/state/app_state.dart';
import 'package:numora_flutter/widgets/hud.dart';

Widget testApp(AppState state) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: const MaterialApp(home: AdditionGameScreen()),
  );
}

Future<void> settle(WidgetTester tester, {int frames = 40}) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('a wrong answer costs exactly one of five hearts', (tester) async {
    final state = AppState();
    await state.boot();
    await state.register(name: 'Heart Test', username: 'heartkid', avatar: '🦊', secretCode: '1234');
    await tester.pumpWidget(testApp(state));
    await settle(tester, frames: 10);

    // Ready screen visible with five hearts expectation.
    expect(find.text("LET'S GO!"), findsOneWidget);
    await tester.tap(find.text("LET'S GO!"));
    await settle(tester, frames: 20);

    // Start with five hearts.
    expect(find.byType(HeartBar), findsOneWidget);
    expect(tester.widget<HeartBar>(find.byType(HeartBar)).lives, 5);

    // Read the sum, then tap any option button that is NOT the sum.
    final sumText = tester.widget<Text>(find.textContaining(RegExp(r'^\d+ \+ \d+$'))).data!;
    final parts = sumText.split(' + ');
    final sum = int.parse(parts[0]) + int.parse(parts[1]);
    final optionFinder = find.byWidgetPredicate((widget) {
      if (widget is! Text) return false;
      final text = widget.data;
      if (text == null) return false;
      if (!RegExp(r'^\d{1,4}$').hasMatch(text)) return false;
      return int.parse(text) != sum;
    });
    expect(optionFinder, findsWidgets);
    await tester.ensureVisible(optionFinder.first);
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(optionFinder.first);
    await tester.ensureVisible(find.text('CHECK'));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(find.text('CHECK'));
    await settle(tester, frames: 20);

    expect(tester.widget<HeartBar>(find.byType(HeartBar)).lives, 4);
    // No exceptions and the hearts rule holds.
    expect(tester.takeException(), isNull);
  });
}
