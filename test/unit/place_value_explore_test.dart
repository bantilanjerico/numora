import 'package:flutter_test/flutter_test.dart';
import 'package:numora_flutter/games/place_value_explore_state.dart';

void main() {
  group('place value house (explore) — regrouping scenarios', () {
    test('9 ones + 1 = 10', () {
      final s = PlaceValueExploreState();
      for (var i = 0; i < 9; i++) {
        expect(s.change(PlaceValueExploreState.roomOnes, 1), isNull);
      }
      expect(s.ones, 9);
      expect(s.tens, 0);
      final event = s.change(PlaceValueExploreState.roomOnes, 1);
      expect(event, isNotNull, reason: 'the 10th + must auto-regroup 10 ones → 1 ten');
      expect(s.ones, 0);
      expect(s.tens, 1);
      expect(s.total, 10);
      expect(event!.messages, contains('10 ones make 1 ten!'));
      expect(s.regrouped, isTrue);
    });

    test('19 ones + 1 = 20', () {
      final s = PlaceValueExploreState();
      s.change(PlaceValueExploreState.roomTens, 1); // tens = 1
      for (var i = 0; i < 9; i++) {
        s.change(PlaceValueExploreState.roomOnes, 1); // ones = 9 → 19
      }
      expect(s.total, 19);
      s.change(PlaceValueExploreState.roomOnes, 1); // the 10th one
      expect(s.ones, 0);
      expect(s.tens, 2);
      expect(s.total, 20);
    });

    test('99 ones + 1 = 100', () {
      final s = PlaceValueExploreState();
      for (var i = 0; i < 9; i++) {
        s.change(PlaceValueExploreState.roomOnes, 1); // ones = 9
      }
      for (var i = 0; i < 9; i++) {
        s.change(PlaceValueExploreState.roomTens, 1); // tens = 9 (ones still 9) → 99
      }
      expect(s.total, 99);
      final event = s.change(PlaceValueExploreState.roomOnes, 1); // the 10th one
      expect(event, isNotNull);
      expect(s.ones, 0);
      expect(s.tens, 0);
      expect(s.hundreds, 1);
      expect(s.total, 100);
      expect(event!.messages, contains('10 ones make 1 ten!'));
      expect(event.messages, contains('10 tens make 1 hundred!'));
    });

    test('9 tens + 1 ten = 100', () {
      final s = PlaceValueExploreState();
      for (var i = 0; i < 9; i++) {
        s.change(PlaceValueExploreState.roomTens, 1);
      }
      expect(s.tens, 9);
      expect(s.total, 90);
      final event = s.change(PlaceValueExploreState.roomTens, 1);
      expect(event, isNotNull);
      expect(s.tens, 0);
      expect(s.hundreds, 1);
      expect(s.total, 100);
      expect(event!.messages, contains('10 tens make 1 hundred!'));
    });

    test('9 hundreds + 1 hundred: activity supports only 3 rooms — hundreds capped at 9', () {
      final s = PlaceValueExploreState();
      for (var i = 0; i < 9; i++) {
        s.change(PlaceValueExploreState.roomHundreds, 1);
      }
      final event = s.change(PlaceValueExploreState.roomHundreds, 1);
      expect(event, isNull, reason: 'the 3-room house has no thousands room');
      expect(s.hundreds, 9);
      expect(s.total, 900);
    });

    test('multiple consecutive regrouping operations', () {
      final s = PlaceValueExploreState();
      for (var i = 0; i < 10; i++) {
        s.change(PlaceValueExploreState.roomOnes, 1);
      }
      expect(s.ones, 0);
      expect(s.tens, 1);
      expect(s.total, 10);
      for (var i = 0; i < 10; i++) {
        s.change(PlaceValueExploreState.roomOnes, 1);
      }
      expect(s.ones, 0);
      expect(s.tens, 2);
      expect(s.total, 20);
      // A tens-room regroup round too.
      final s2 = PlaceValueExploreState();
      s2.change(PlaceValueExploreState.roomTens, 9);
      s2.change(PlaceValueExploreState.roomTens, 1);
      expect(s2.hundreds, 1);
      expect(s2.tens, 0);
      expect(s2.total, 100);
    });

    test('adding more blocks after regrouping', () {
      final s = PlaceValueExploreState();
      for (var i = 0; i < 10; i++) {
        s.change(PlaceValueExploreState.roomOnes, 1);
      }
      expect(s.tens, 1);
      s.change(PlaceValueExploreState.roomOnes, 1);
      expect(s.ones, 1);
      expect(s.tens, 1);
      expect(s.total, 11);
      for (var i = 0; i < 9; i++) {
        s.change(PlaceValueExploreState.roomOnes, 1);
      }
      expect(s.ones, 0);
      expect(s.tens, 2);
      expect(s.total, 20);
    });

    test('removing blocks', () {
      final s = PlaceValueExploreState(hundreds: 2, tens: 3, ones: 5);
      s.change(PlaceValueExploreState.roomOnes, -1);
      expect(s.ones, 4);
      s.change(PlaceValueExploreState.roomTens, -1);
      expect(s.tens, 2);
      s.change(PlaceValueExploreState.roomHundreds, -1);
      expect(s.hundreds, 1);
      expect(s.total, 124);
    });

    test('reversing a ones → tens regroup', () {
      final s = PlaceValueExploreState();
      s.change(PlaceValueExploreState.roomOnes, 10);
      expect(s.ones, 0);
      expect(s.tens, 1);
      expect(s.total, 10);
      final event = s.change(PlaceValueExploreState.roomOnes, -1);
      expect(event, isNotNull);
      expect(s.tens, 0);
      expect(s.ones, 10);
      expect(s.total, 10);
      expect(s.regrouped, isFalse);
    });

    test('reversing a tens → hundreds regroup', () {
      final s = PlaceValueExploreState();
      s.change(PlaceValueExploreState.roomTens, 10);
      expect(s.hundreds, 1);
      expect(s.tens, 0);
      expect(s.total, 100);
      final event = s.change(PlaceValueExploreState.roomTens, -1);
      expect(event, isNotNull);
      expect(s.hundreds, 0);
      expect(s.tens, 10);
      expect(s.total, 100);
      s.change(PlaceValueExploreState.roomTens, 1); // add a ten
      expect(s.tens, 1);
      expect(s.hundreds, 1);
      expect(s.total, 110);
    });

    test('automatic number and place-value updates', () {
      final s = PlaceValueExploreState();
      s.change(PlaceValueExploreState.roomOnes, 1);
      expect(s.total, 1);
      s.change(PlaceValueExploreState.roomOnes, 1);
      expect(s.total, 2);
      s.change(PlaceValueExploreState.roomOnes, 9); // ones = 11 → regroup
      expect(s.ones, 1);
      expect(s.tens, 1);
      expect(s.total, 11);
    });
  });
}
