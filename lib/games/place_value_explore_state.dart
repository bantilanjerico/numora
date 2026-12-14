/// Pure place-value room state machine for the Place Value House (Explore)
/// screen. The screen uses it to drive gameplay; the unit tests replay the
/// user's regrouping scenarios against it, so every scenario is verified
/// against the same math.
class PlaceValueExploreState {
  PlaceValueExploreState({this.hundreds = 0, this.tens = 0, this.ones = 0});

  static const roomHundreds = 0;
  static const roomTens = 1;
  static const roomOnes = 2;

  int hundreds = 0;
  int tens = 0;
  int ones = 0;

  /// True after an automatic regroup (mission progress).
  bool regrouped = false;
  String? lastRegroupMessage;
  int? lastRegroupRoom;

  int get total => hundreds * 100 + tens * 10 + ones;

  /// Applies a delta (1 or -1, from the +/- buttons) to [room] and returns
  /// the regroup/split event when one happened, or null.
  RegroupEvent? change(int room, int delta) {
    RegroupEvent? event;
    switch (room) {
      case roomHundreds:
        hundreds = (hundreds + delta).clamp(0, 9);
        break;
      case roomTens:
        tens += delta;
        if (tens >= 10) {
          // 10 tens become 1 hundred.
          final groups = tens ~/ 10;
          tens -= groups * 10;
          hundreds = (hundreds + groups).clamp(0, 9);
          event = RegroupEvent(messages: const ['10 tens make 1 hundred!'], room: roomHundreds);
          regrouped = true;
        } else if (tens < 0) {
          if (hundreds > 0) {
            // Reverse the tens → hundreds regroup.
            hundreds -= 1;
            tens = 10;
            regrouped = false;
            event = RegroupEvent(messages: const ['1 hundred split back — the Tens room shows 10!'], room: roomTens);
          } else {
            tens = 0;
          }
        }
        break;
      case roomOnes:
        ones += delta;
        if (ones >= 10) {
          // The 10th one auto-regroups: 10 ones become 1 ten.
          final messages = <String>['10 ones make 1 ten!'];
          ones -= 10;
          tens += 1;
          if (tens >= 10) {
            // Cascade: the new ten forms a hundred as well.
            final groups = tens ~/ 10;
            tens -= groups * 10;
            hundreds = (hundreds + groups).clamp(0, 9);
            messages.add('10 tens make 1 hundred!');
          }
          event = RegroupEvent(messages: messages, room: roomTens);
          regrouped = true;
        } else if (ones < 0) {
          if (tens > 0) {
            // Reverse the ones → tens regroup.
            tens -= 1;
            ones = 10;
            regrouped = false;
            event = RegroupEvent(messages: const ['1 ten split back — the Ones room shows 10!'], room: roomOnes);
          } else {
            ones = 0;
          }
        }
        break;
    }
    if (event != null) {
      lastRegroupMessage = event.messages.first;
      lastRegroupRoom = event.room;
    }
    return event;
  }

  void reset() {
    hundreds = 0;
    tens = 0;
    ones = 0;
    regrouped = false;
    lastRegroupMessage = null;
    lastRegroupRoom = null;
  }
}

/// Fired when a regroup (or a split) happens so the screen can animate.
class RegroupEvent {
  RegroupEvent({required List<String> messages, required this.room}) : messages = List.of(messages);

  final List<String> messages;
  final int room;
}
