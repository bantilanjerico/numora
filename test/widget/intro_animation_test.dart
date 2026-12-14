import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/widgets/intro_animation.dart';

void main() {
  testWidgets('intro shows Nuna and a skip control, then finishes', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: IntroAnimation(onDone: () => done++),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.text('SKIP'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
    expect(find.text('⭐'), findsOneWidget);
    expect(done, 0);

    await tester.tap(find.text('SKIP'));
    expect(done, 1);
  });

  testWidgets('intro finishes automatically after its short duration', (tester) async {
    var done = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: IntroAnimation(onDone: () => done++),
      ),
    );
    await tester.pump(IntroAnimation.duration);
    expect(done, 1);
  });
}
