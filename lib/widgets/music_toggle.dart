import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/app_state.dart';

/// Round music on/off toggle for game screens (RN had one mid-game).
class MusicToggle extends StatefulWidget {
  const MusicToggle({super.key, this.track = 'practice'});
  final String track;

  @override
  State<MusicToggle> createState() => _MusicToggleState();
}

class _MusicToggleState extends State<MusicToggle> {
  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final enabled = appState.musicEnabled;
    return Semantics(
      button: true,
      label: enabled ? 'Turn music off' : 'Turn music on',
      child: Material(
        color: Colors.black.withValues(alpha: 0.28),
        shape: const CircleBorder(),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () async {
            await appState.setMusicEnabled(!enabled);
            if (!enabled) await appState.ensureTrack(widget.track);
          },
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(enabled ? Icons.music_note_rounded : Icons.music_off_rounded, color: Colors.white, size: 22),
          ),
        ),
      ),
    );
  }
}
