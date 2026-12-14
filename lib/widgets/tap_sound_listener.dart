import 'package:flutter/material.dart';

import '../core/sound.dart';

/// Plays a soft click for every interactive tap. The sound is scheduled after
/// the current frame so screen-specific feedback (correct / wrong / reward)
/// wins and never overlaps the generic click.
class TapSoundListener extends StatelessWidget {
  const TapSoundListener({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          SoundService.instance.playTap();
        });
      },
      child: child,
    );
  }
}
