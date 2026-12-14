import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'languages.dart';

const _voiceCooldownMs = 700;

/// Text-to-speech for the two feedback lines ("Excellent!" / "Good try!").
/// Cooldown and single-pending-timer semantics match the RN voice service.
class VoiceService {
  VoiceService._();

  static FlutterTts? _tts;
  static String? _lastText;
  static int _lastSpokenAt = 0;
  static Timer? _pendingTimer;
  static String _languageId = 'en';

  static void setLanguage(String languageId) => _languageId = languageId;

  static VoiceLines linesFor(String languageId) {
    final lines = voiceLines(languageId);
    return lines;
  }

  static Future<FlutterTts> _engine() async {
    final existing = _tts;
    if (existing != null) return existing;
    final tts = FlutterTts();
    await tts.setVolume(1.0);
    await tts.setSpeechRate(1.0);
    await tts.setPitch(1.15);
    _tts = tts;
    return tts;
  }

  static Future<bool> speak(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (_lastText == trimmed && now - _lastSpokenAt < _voiceCooldownMs) {
      return false;
    }
    _lastText = trimmed;
    _lastSpokenAt = now;
    try {
      final tts = await _engine();
      final lines = voiceLines(_languageId);
      await tts.setLanguage(lines.locale);
      await tts.stop();
      await tts.speak(trimmed);
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool speakAfter(String text, int delayMs) {
    _pendingTimer?.cancel();
    if (delayMs <= 0) {
      speak(text);
      return true;
    }
    _pendingTimer = Timer(Duration(milliseconds: delayMs), () {
      speak(text);
    });
    return true;
  }

  static Future<void> stopVoice() async {
    _pendingTimer?.cancel();
    _pendingTimer = null;
    _lastText = null;
    _lastSpokenAt = 0;
    try {
      final tts = _tts;
      await tts?.stop();
    } catch (_) {}
  }

  static void forgetLastSpoken() {
    _lastText = null;
    _lastSpokenAt = 0;
  }
}
