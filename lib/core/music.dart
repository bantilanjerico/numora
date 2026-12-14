import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'storage.dart';

const _musicEnabledKey = 'numora_music_enabled';
const musicVolumeKey = 'numora_music_volume';

const Map<String, String> kMusicTracks = {
  'practice': 'music/music-practice.wav',
  'challenge': 'music/music-challenge.wav',
  'story': 'music/music-story.wav',
  'learn': 'music/music-learn.wav',
  'placeValue': 'music/music-place-value.wav',
  'buildNumber': 'music/music-build-number.wav',
  'whatsMyNumber': 'music/music-whats-my-number.wav',
  'placeValueChallenge': 'music/music-place-value-challenge.wav',
  'addNumbers': 'music/music-add-numbers.wav',
  'regroupingFun': 'music/music-regrouping-fun.wav',
  'numberRace': 'music/music-number-race.wav',
  'fallingNumbers': 'music/music-falling-numbers.wav',
};

/// One musical theme per learning session. The route observer uses this map
/// so entering a session switches tracks automatically without restarting an
/// identical one.
const Map<String, String> kSessionMusic = {
  'placeValueHouse': 'placeValue',
  'buildTheNumber': 'buildNumber',
  'whatsMyNumber': 'whatsMyNumber',
  'placeValueChallenge': 'placeValueChallenge',
  'addNumbers': 'addNumbers',
  'regroupingFun': 'regroupingFun',
  'numberRace': 'numberRace',
  'fallingNumbers': 'fallingNumbers',
};

String sessionMusic(String activityId) => kSessionMusic[activityId] ?? 'practice';

const double kMusicVolume = 0.22;

/// Background music service. One track at a time; starting a new track
/// pauses all the others, matching the React Native music service.
class MusicService {
  MusicService._();
  static final MusicService instance = MusicService._();

  bool _enabled = true;
  bool _loaded = false;
  final Map<String, AudioPlayer> _players = {};
  String? _current;
  double _volume = kMusicVolume;

  bool get enabled => _enabled;
  String? get current => _current;
  double get volume => _volume;

  Future<void> init() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final stored = await Store.instance.readString(_musicEnabledKey);
      _enabled = stored != '0';
    } catch (_) {
      _enabled = true;
    }
    try {
      final storedVolume = await Store.instance.readString(musicVolumeKey);
      final parsed = double.tryParse(storedVolume ?? '');
      if (parsed != null) _volume = parsed.clamp(0.0, 1.0);
    } catch (_) {
      _volume = kMusicVolume;
    }
  }

  Future<void> setMusicEnabled(bool value) async {
    _enabled = value;
    try {
      await Store.instance.writeString(_musicEnabledKey, value ? '1' : '0');
    } catch (_) {}
    if (!value) await stopMusic();
  }

  Future<void> setMusicVolume(double value) async {
    final clamped = value.clamp(0.0, 1.0);
    _volume = clamped;
    try {
      await Store.instance.writeString(musicVolumeKey, '$clamped');
    } catch (_) {}
    for (final player in _players.values) {
      try {
        await player.setVolume(clamped);
      } catch (_) {}
    }
  }

  /// Starts [name] only when it is not already playing. Switching sessions
  /// therefore never restarts an identical track.
  Future<void> ensurePlaying(String name) async {
    await init();
    if (!_enabled) return;
    if (_current == name && _players[name] != null) return;
    await playMusic(name);
  }

  /// Android audio focus / lifecycle support: suspend and resume the active
  /// track instead of disposing players and restarting on every screen change.
  Future<void> pauseMusic() async {
    for (final player in _players.values) {
      try {
        await player.pause();
      } catch (_) {}
    }
  }

  Future<void> resumeMusic() async {
    if (!_enabled || _current == null) return;
    final player = _players[_current];
    if (player == null) return;
    try {
      await player.resume();
    } catch (_) {
      await playMusic(_current!);
    }
  }

  AudioPlayer _playerFor(String name) {
    return _players.putIfAbsent(name, () {
      AudioPlayer? player;
      try {
        player = AudioPlayer();
        try {
          player.setReleaseMode(ReleaseMode.loop);
          player.setVolume(_volume);
        } catch (_) {
          // Best-effort audio; a silent player beats a crashed run.
        }
      } catch (_) {
        player = null;
      }
      return player ?? AudioPlayer();
    });
  }

  Future<void> _pauseAllExcept(String keep) async {
    for (final entry in _players.entries) {
      if (entry.key == keep) continue;
      try {
        await entry.value.pause();
      } catch (_) {}
    }
  }

  Future<void> playMusic(String name) async {
    await init();
    if (!_enabled) return;
    final source = kMusicTracks[name];
    if (source == null) return;
    if (_current == name) return;
    try {
      await _pauseAllExcept(name);
      final player = _playerFor(name);
      await player.stop();
      await player.play(AssetSource(source));
      _current = name;
    } catch (error) {
      if (kDebugMode) debugPrint('MusicService: could not play $name: $error');
    }
  }

  Future<void> stopMusic() async {
    for (final player in _players.values) {
      try {
        await player.pause();
      } catch (_) {}
    }
    _current = null;
  }
}
