import 'dart:async';
import 'package:http/http.dart' as http;

const _probeTimeout = Duration(seconds: 4);
const _backendCacheTtlMs = 10000;

bool? _lastResult;
int _lastCheckedAt = 0;
String? _lastUrl;

/// HEAD probe against a URL. Anything except ok/405 means unreachable.
Future<bool> canReach(String url) async {
  if (url.trim().isEmpty) return false;
  try {
    final uri = Uri.tryParse(url);
    if (uri == null || !uri.hasAbsolutePath) {
      final withPath = Uri.tryParse(url.endsWith('/') ? url : '$url/');
      if (withPath == null || !withPath.hasAuthority) return false;
      return await _probe(withPath);
    }
    return await _probe(uri);
  } catch (_) {
    return false;
  }
}

Future<bool> _probe(Uri uri) async {
  try {
    final response = await http.head(uri).timeout(_probeTimeout);
    return response.statusCode < 400 || response.statusCode == 405;
  } catch (_) {
    return false;
  }
}

/// 10-second cached answer for "is the NUMORA backend up?".
Future<bool> isBackendOnline(String url) async {
  if (url.trim().isEmpty) return false;
  final now = DateTime.now().millisecondsSinceEpoch;
  if (_lastResult != null && _lastUrl == url && now - _lastCheckedAt < _backendCacheTtlMs) {
    return _lastResult!;
  }
  final result = await canReach(url);
  _lastResult = result;
  _lastUrl = url;
  _lastCheckedAt = now;
  return result;
}

/// Best-effort device internet probe.
Future<bool> isDeviceOnline() async {
  try {
    final response = await http.get(Uri.parse('https://clients3.google.com/generate_204')).timeout(_probeTimeout);
    return response.statusCode == 204 || response.statusCode == 200;
  } catch (_) {
    return false;
  }
}
