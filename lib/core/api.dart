import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'connectivity.dart';
import 'storage.dart';

const String apiUrlKey = 'api_url';
const _requestTimeout = Duration(seconds: 8);

class ApiResult {
  const ApiResult({
    required this.ok,
    this.status,
    this.data,
    this.error,
    this.offline = false,
  });

  final bool ok;
  final int? status;
  final dynamic data;
  final String? error;
  final bool offline;
}

class StudentApi {
  static Future<String> getApiUrl() async =>
      (await Store.instance.readString(apiUrlKey))?.trim() ?? '';

  static Future<bool> setApiUrl(String url) async {
    try {
      await Store.instance.writeString(apiUrlKey, url.trim());
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> isOnline() async => isBackendOnline(await getApiUrl());

  static Map<String, String> _authHeaders(String token) =>
      {'Authorization': 'Bearer $token'};

  /// The probe-gated request pipeline. Never throws.
  static Future<ApiResult> apiRequest(String endpoint, {String? method, Map<String, String>? headers, Object? body}) async {
    final baseUrl = await getApiUrl();
    if (baseUrl.isEmpty) {
      return const ApiResult(ok: false, error: 'No backend configured. Playing offline.', offline: true);
    }
    if (!await isBackendOnline(baseUrl)) {
      return const ApiResult(ok: false, error: 'Backend unreachable. Playing offline.', offline: true);
    }
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final merged = {'Content-Type': 'application/json', ...?headers};
      final verb = (method ?? (body == null ? 'GET' : 'POST')).toUpperCase();
      final client = http.Client();
      try {
        final request = http.Request(verb, uri)..headers.addAll(merged);
        if (body != null) request.body = jsonEncode(body);
        final streamed = await client.send(request).timeout(_requestTimeout);
        final response = await http.Response.fromStream(streamed);
        return _responseToResult(response);
      } finally {
        client.close();
      }
    } on TimeoutException {
      return const ApiResult(ok: false, offline: true, error: 'The server took too long to respond.');
    } catch (error) {
      return ApiResult(ok: false, offline: true, error: '$error');
    }
  }

  static ApiResult _responseToResult(http.Response response) {
    dynamic data;
    try {
      data = response.body.isEmpty ? null : jsonDecode(response.body);
    } catch (_) {
      data = null;
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = (data is Map && data['error'] != null)
          ? '${data['error']}'
          : 'HTTP error! status: ${response.statusCode}';
      return ApiResult(ok: false, status: response.statusCode, error: message, data: data);
    }
    return ApiResult(ok: true, status: response.statusCode, data: data);
  }

  // ---- student auth ----
  static Future<ApiResult> studentRegister(Map<String, dynamic> body) => apiRequest('/api/auth/student/register', body: body);
  static Future<ApiResult> studentLogin(Map<String, dynamic> body) => apiRequest('/api/auth/student/login', body: body);
  static Future<ApiResult> studentMe(String token) => apiRequest('/api/auth/student/me', headers: _authHeaders(token));
  static Future<ApiResult> getStudentProgress(String token) => apiRequest('/api/auth/student/progress', headers: _authHeaders(token));
  static Future<ApiResult> pushStudentProgress(String token, Map<String, dynamic> progress) =>
      apiRequest('/api/auth/student/progress', headers: _authHeaders(token), body: {'progress': progress});
  static Future<ApiResult> studentLogout(String token) => apiRequest('/api/auth/student/logout', headers: _authHeaders(token), body: {});
  static Future<ApiResult> resetProgress(String token) => apiRequest('/api/auth/student/reset-progress', headers: _authHeaders(token), body: {});
  static Future<ApiResult> updateProfile(String token, Map<String, dynamic> changes) =>
      apiRequest('/api/auth/student/profile', method: 'PATCH', headers: _authHeaders(token), body: changes);
  static Future<ApiResult> sessionsSync(String token, List<dynamic> sessions) =>
      apiRequest('/api/auth/student/sessions/sync', headers: _authHeaders(token), body: {'sessions': sessions});

  // ---- legacy gamification endpoints (kept for compatibility) ----
  static Future<ApiResult> health() => apiRequest('/api/health');
  static Future<ApiResult> getAchievements() => apiRequest('/api/achievements');
  static Future<ApiResult> addScore(int userId, num points, {num? challengeScore}) =>
      apiRequest('/api/score', body: {'user_id': userId, 'points': points, 'challenge_score': challengeScore});
}
