import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

/// Thin wrapper around SharedPreferences that stores JSON-encoded values
/// under the same AsyncStorage keys the React Native app used, so existing
/// accounts, scores and preferences keep working.
class Store {
  Store._();
  static final Store instance = Store._();
  SharedPreferences? _prefs;

  Future<void> init() async {
    // Always re-fetch: getInstance() is cached natively, and tests swap the
    // mock backing store between cases.
    _prefs = await SharedPreferences.getInstance();
  }

  SharedPreferences get _p {
    final p = _prefs;
    if (p == null) {
      throw StateError('Store.init() must be called before using the store.');
    }
    return p;
  }

  Future<Map<String, dynamic>?> readJsonMap(String key) async {
    await init();
    try {
      final raw = _p.getString(key);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return decoded;
      if (decoded is Map) return decoded.map((k, v) => MapEntry('$k', v));
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<List<dynamic>?> readJsonList(String key) async {
    await init();
    try {
      final raw = _p.getString(key);
      if (raw == null) return null;
      final decoded = jsonDecode(raw);
      return decoded is List ? decoded : null;
    } catch (_) {
      return null;
    }
  }

  Future<dynamic> readJson(String key) async {
    await init();
    try {
      final raw = _p.getString(key);
      if (raw == null) return null;
      return jsonDecode(raw);
    } catch (_) {
      return null;
    }
  }

  Future<void> writeJson(String key, Object? value) async {
    await init();
    try {
      await _p.setString(key, jsonEncode(value));
    } catch (_) {
      // Storage full or unavailable; callers treat saves as best-effort.
    }
  }

  Future<String?> readString(String key) async {
    await init();
    return _p.getString(key);
  }

  Future<void> writeString(String key, String value) async {
    await init();
    try {
      await _p.setString(key, value);
    } catch (_) {}
  }

  Future<void> remove(String key) async {
    await init();
    await _p.remove(key);
  }

  Future<void> removeWhere(bool Function(String key) test) async {
    await init();
    for (final key in _p.getKeys().where(test)) {
      await _p.remove(key);
    }
  }

  Future<List<String>> keysWithPrefix(String prefix) async {
    await init();
    return _p.getKeys().where((k) => k.startsWith(prefix)).toList()..sort();
  }
}
