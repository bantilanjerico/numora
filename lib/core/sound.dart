import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'storage.dart';
import 'voice.dart';

const _soundEnabledKey = 'numora_sound_enabled';
const soundVolumeKey = 'numora_sound_volume';

const Map<String, String> _sources = {
  'click': 'sfx/sfx-click.wav',
  'back': 'sfx/sfx-back.wav',
  'correct': 'sfx/sfx-correct.wav',
  'wrong': 'sfx/sfx-wrong.wav',
  'start': 'sfx/sfx-start.wav',
  'complete': 'sfx/sfx-complete.wav',
  'victory': 'sfx/sfx-victory.wav',
  'restart': 'sfx/sfx-restart.wav',
  'transition': 'sfx/sfx-transition.wav',
};

const Map<String, int> _cooldownMs = {
  'click': 70,
  'back': 70,
  'correct': 300,
  'wrong': 300,
  'start': 400,
  'complete': 1500,
  'victory': 1500,
  'restart': 400,
  'transition': 150,
};

const _answerCooldownMs = 700;
const _victoryDelayMs = 620;

/// Sound effects service. Cooldowns and the answer guard reproduce the
/// React Native service exactly.
class SoundService {
  SoundService._();
  static final SoundService instance = SoundService._();

  bool _enabled = true;
  bool _loaded = false;
  double _volume = 1.0;
  final Map<String, AudioPlayer> _players = {};
  final Map<String, int> _lastPlayedAt = {};
  int _lastAnswerAt = 0;
  bool _finishPending = false;
  Timer? _victoryTimer;

  bool get enabled => _enabled;
  double get volume => _volume;

  Future<void> init() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final stored = await Store.instance.readString(_soundEnabledKey);
      _enabled = stored != '0';
    } catch (_) {
      _enabled = true;
    }
    try {
      final storedVolume = await Store.instance.readString(soundVolumeKey);
      final parsed = double.tryParse(storedVolume ?? '');
      if (parsed != null) _volume = parsed.clamp(0.0, 1.0);
    } catch (_) {
      _volume = 1.0;
    }
  }

  Future<void> setSoundVolume(double value) async {
    _volume = value.clamp(0.0, 1.0);
    try {
      await Store.instance.writeString(soundVolumeKey, '$_volume');
    } catch (_) {}
    for (final player in _players.values) {
      try {
        await player.setVolume(_volume);
      } catch (_) {}
    }
  }

  Future<void> setSoundEnabled(bool value) async {
    _enabled = value;
    _lastAnswerAt = 0;
    _lastPlayedAt.clear();
    if (!value) {
      await stopAllEffects();
    } else {
      _buildPlayers();
    }
    try {
      await Store.instance.writeString(_soundEnabledKey, value ? '1' : '0');
    } catch (_) {}
  }

  void _buildPlayers() {
    if (_players.isNotEmpty) return;
    for (final entry in _sources.entries) {
      try {
        final player = AudioPlayer();
        try {
          player.setReleaseMode(ReleaseMode.stop);
          player.setVolume(_volume);
        } catch (_) {}
        _players[entry.key] = player;
      } catch (_) {
        // No audio on this device; playback silently no-ops.
      }
    }
  }

  Future<bool> _play(String name) async {
    if (!_enabled) return false;
    await init();
    _buildPlayers();
    final now = DateTime.now().millisecondsSinceEpoch;
    final cooldown = _cooldownMs[name] ?? 0;
    final last = _lastPlayedAt[name] ?? 0;
    if (now - last < cooldown) return false;
    _lastPlayedAt[name] = now;
    final player = _players[name];
    final source = _sources[name];
    if (player == null || source == null) return false;
    try {
      await player.stop();
      await player.play(AssetSource(source));
      return true;
    } catch (error) {
      if (kDebugMode) debugPrint('SoundService: could not play $name: $error');
      return false;
    }
  }

  Future<bool> playClick() => _play('click');

  /// Used by the app-wide tap listener. Deferred to the next frame so answer
  /// handlers run first; when they already played success/failure feedback
  /// the generic click is skipped instead of overlapping it.
  Future<bool> playTap() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_finishPending || now - _lastAnswerAt < _answerCooldownMs) return false;
    return _play('click');
  }
  Future<bool> playBack() => _play('back');
  Future<bool> playStart() => _play('start');
  Future<bool> playTransition() => _play('transition');
  Future<bool> playRestart() => _play('restart');
  Future<bool> playComplete() => _play('complete');
  Future<bool> playWrongOnly() => _play('wrong');

  Future<bool> _playAnswer(bool correct, String languageId) async {
    if (!_enabled) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastAnswerAt < _answerCooldownMs) return false;
    _lastAnswerAt = now;
    final played = await _play(correct ? 'correct' : 'wrong');
    final lines = VoiceService.linesFor(languageId);
    VoiceService.speakAfter(correct ? lines.correct : lines.wrong, correct ? 300 : 170);
    return played;
  }

  Future<bool> playCorrect(String languageId) => _playAnswer(true, languageId);
  Future<bool> playWrong(String languageId) => _playAnswer(false, languageId);

  Future<bool> celebrateFinish() async {
    if (!_enabled) return false;
    if (_finishPending) return false;
    _finishPending = true;
    await _play('complete');
    _victoryTimer?.cancel();
    _victoryTimer = Timer(const Duration(milliseconds: _victoryDelayMs), () async {
      _finishPending = false;
      await _play('victory');
    });
    return true;
  }

  Future<void> stopAllEffects() async {
    _victoryTimer?.cancel();
    _finishPending = false;
    for (final player in _players.values) {
      try {
        await player.stop();
      } catch (_) {}
    }
    await VoiceService.stopVoice();
  }

  Future<void> unlockAudio() async {
    await init();
    if (_enabled) _buildPlayers();
  }
}
