import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/screens/place_value_explore_screen.dart';
import 'package:numora_flutter/state/app_state.dart';

void main() {
  testWidgets('explore: 9 ones + 1 = 10 — auto regroup, explanation, digits update', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: PlaceValueExploreScreen()),
      ),
    );
    await tester.pump();

    // Room order in the tree: Hundreds, Tens, Ones — the Ones + button is last.
    final onesPlus = find.byIcon(Icons.add_circle_outline).at(2);

    // Fill the Ones room to 9.
    for (var i = 0; i < 9; i++) {
      await tester.tap(onesPlus);
      await tester.pump();
      expect(find.text('Total: ${i + 1}'), findsOneWidget);
    }
    expect(find.text('9'), findsOneWidget); // Ones room digit

    // The 10th + auto-regroups: 10 ones become 1 ten.
    await tester.tap(onesPlus);
    await tester.pump();
    expect(find.text('Total: 10'), findsOneWidget);
    expect(find.text('10 ones make 1 ten!'), findsOneWidget);
    expect(find.text('0'), findsNWidgets(2)); // Hundred + Ones rooms
    expect(find.text('1'), findsOneWidget); // Tens room

    // Explanation auto-hides after a couple of seconds.
    await tester.pump(const Duration(milliseconds: 2800));
    expect(find.text('10 ones make 1 ten!'), findsNothing);
  });
}
