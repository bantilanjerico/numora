import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:numora_flutter/screens/settings_screen.dart';
import 'package:numora_flutter/state/app_state.dart';

void main() {
  testWidgets('sound preference persists across a rebuilt app state (restart)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    expect(state.soundEnabled, isTrue);

    await state.setSoundEnabled(false);
    expect(state.soundEnabled, isFalse);

    // Simulate a full app restart: new AppState, same persisted storage.
    final restarted = AppState();
    await restarted.boot();
    expect(restarted.soundEnabled, isFalse);
  });

  testWidgets('animations and stars preferences persist too', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    await state.setAnimationsEnabled(false);
    await state.setStarsEnabled(false);
    expect(state.animationsEnabled, isFalse);
    expect(state.starsEnabled, isFalse);

    final restarted = AppState();
    await restarted.boot();
    expect(restarted.animationsEnabled, isFalse);
    expect(restarted.starsEnabled, isFalse);
  });

  testWidgets('language switch persists and to Filipino', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    expect(state.language, 'en');
    await state.setLanguage('fil');
    expect(state.language, 'fil');

    final restarted = AppState();
    await restarted.boot();
    expect(restarted.language, 'fil');
  });

  testWidgets('corrupted preference values fall back to safe defaults', (tester) async {
    SharedPreferences.setMockInitialValues({
      'numora_animations_enabled': 'yes-not-zero-or-one',
      'numora_stars_enabled': '2',
      'numora_language': 'klingon',
    });
    final state = AppState();
    await state.boot();
    // 'yes...' != '0' -> treated as ON (lenient, matches RN behaviour)
    expect(state.animationsEnabled, isTrue);
    expect(state.starsEnabled, isTrue);
    expect(state.language, 'en');
  });

  testWidgets('Settings renders its sections', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final state = AppState();
    await state.boot();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: SettingsScreen()),
      ),
    );
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('Sound effects'), findsOneWidget);
    expect(find.text('Music'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('My stars'), findsOneWidget);
  });
}
