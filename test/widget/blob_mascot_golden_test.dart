import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/widgets/blob_mascot.dart';
import 'package:numora_flutter/widgets/mascot.dart';

void main() {
  testWidgets('classic sprout mascot renders', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          backgroundColor: Color(0xFF7FD4F7),
          body: Center(
            child: ClassicSproutMascot(size: 210, mood: MascotMood.cheer, animate: false),
          ),
        ),
      ),
    );
    await tester.pump();
    await expectLater(
      find.byType(ClassicSproutMascot),
      matchesGoldenFile('goldens/classic_sprout.png'),
    );
  });
}
