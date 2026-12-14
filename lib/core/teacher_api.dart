import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'api.dart';
import 'storage.dart';

const _tokenKey = 'numora_staff_token';
const _teacherKey = 'numora_staff_teacher';
const _timeout = Duration(seconds: 12);

Map<String, String> _query(Map<String, dynamic> filters) {
  final out = <String, String>{};
  filters.forEach((key, value) {
    if (value == null) return;
    final text = '$value'.trim();
    if (text.isEmpty) return;
    out[key] = text;
  });
  return out;
}

String _queryString(Map<String, dynamic> filters) {
  final params = _query(filters);
  if (params.isEmpty) return '';
  return '?${params.entries.map((e) => '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}').join('&')}';
}

Map<String, dynamic> _asMap(dynamic value) =>
    value is Map ? value.map((k, v) => MapEntry('$k', v)) : <String, dynamic>{};

/// Teacher API. Never throws; every method returns an
/// `{ ok, ... }` map like the React Native teacherApi service.
class TeacherApi {
  static Future<Map<String, dynamic>> _request(
    String endpoint, {
    String method = 'GET',
    Map<String, dynamic>? body,
    String? token,
    bool text = false,
  }) async {
    final baseUrl = await StudentApi.getApiUrl();
    if (baseUrl.isEmpty) {
      return {'ok': false, 'offline': true, 'error': 'Add the NUMORA server address first.'};
    }
    try {
      final uri = Uri.parse('$baseUrl$endpoint');
      final client = http.Client();
      try {
        final request = http.Request(method.toUpperCase(), uri)
          ..headers.addAll({
            'Content-Type': 'application/json',
            if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
          });
        if (body != null) request.body = jsonEncode(body);
        final streamed = await client.send(request).timeout(_timeout);
        final response = await http.Response.fromStream(streamed);
        if (text) {
          if (response.statusCode >= 200 && response.statusCode < 300) {
            return {'ok': true, 'status': response.statusCode, 'data': response.body};
          }
          return {'ok': false, 'status': response.statusCode, 'error': 'Request failed (${response.statusCode}).'};
        }
        dynamic data;
        try {
          data = response.body.isEmpty ? null : jsonDecode(response.body);
        } catch (_) {
          data = null;
        }
        if (response.statusCode >= 200 && response.statusCode < 300) {
          return {'ok': true, 'status': response.statusCode, 'data': data};
        }
        if (data == null) {
          return {
            'ok': false,
            'status': response.statusCode,
            'invalidResponse': true,
            'error': 'The server returned an empty or non-JSON response. Check that the address points to the NUMORA backend (usually port 5000).',
          };
        }
        final payload = _asMap(data);
        return {
          'ok': false,
          'status': response.statusCode,
          'unauthorized': response.statusCode == 401,
          'error': payload['error'] ?? 'Request failed (${response.statusCode}).',
          'data': data,
        };
      } finally {
        client.close();
      }
    } on TimeoutException {
      return {'ok': false, 'offline': true, 'error': 'The server took too long to answer.'};
    } catch (error) {
      return {'ok': false, 'offline': true, 'error': 'Cannot reach the NUMORA server. Check the address and Wi-Fi. ($error)'};
    }
  }

  // ---- auth ----
  static Future<Map<String, dynamic>> login({required String username, required String passcode}) =>
      _request('/api/auth/teacher/login', method: 'POST', body: {'username': username.trim(), 'password': passcode, 'passcode': passcode});

  static Future<Map<String, dynamic>> register({
    required String name,
    required String username,
    required String passcode,
    String? email,
    String? school,
    String? className,
    String? setupCode,
    String? confirmPassword,
  }) =>
      _request('/api/auth/teacher/register', method: 'POST', body: {
        'name': name.trim(),
        'username': username.trim().toLowerCase(),
        'passcode': passcode,
        'password': passcode,
        if (confirmPassword != null) 'confirm_password': confirmPassword,
        if (email != null && email.trim().isNotEmpty) 'email': email.trim(),
        if (school != null && school.trim().isNotEmpty) 'school': school.trim(),
        if (className != null && className.trim().isNotEmpty) 'class_name': className.trim(),
        if (setupCode != null && setupCode.trim().isNotEmpty) 'setup_code': setupCode.trim(),
      });

  static Future<Map<String, dynamic>> logout(String token) =>
      _request('/api/auth/teacher/logout', method: 'POST', token: token);

  static Future<Map<String, dynamic>> me(String token) =>
      _request('/api/auth/teacher/me', token: token);

  static Future<Map<String, dynamic>> health() async {
    final result = await _request('/api/health');
    if (!result['ok']) {
      if (result['unauthorized'] == true || (result['status'] is int && result['status'] != 401)) {
        return {
          ...result,
          'invalidResponse': true,
          'error': 'The server answered, but it is not the NUMORA backend (or it is on the wrong port). Port 5000 is expected.',
        };
      }
      return result;
    }
    final data = result['data'];
    if (data is! Map || data['status'] != 'healthy') {
      return {
        'ok': false,
        'invalidResponse': true,
        'error': 'The server answered, but it is not the NUMORA backend (or it is on the wrong port). Port 5000 is expected.',
      };
    }
    return result;
  }

  static Future<Map<String, dynamic>> setupStatus() async {
    final result = await _request('/api/teacher/setup-status');
    if (!result['ok']) return result;
    final data = result['data'];
    if (data is! Map || data['needs_setup'] is! bool) {
      return {
        'ok': false,
        'invalidResponse': true,
        'error': 'The server answered, but it is not the NUMORA backend (or it is on the wrong port). Port 5000 is expected.',
      };
    }
    return result;
  }

  // ---- dashboard & management ----
  static Future<Map<String, dynamic>> dashboard(String token, [Map<String, dynamic>? filters]) =>
      _request('/api/teacher/dashboard${_queryString(filters ?? const {})}', token: token);

  static Future<Map<String, dynamic>> students(String token, {String? search}) =>
      _request('/api/teacher/students${search == null || search.trim().isEmpty ? '' : '?search=${Uri.encodeQueryComponent(search.trim())}'}', token: token);

  static Future<Map<String, dynamic>> student(String token, int id) =>
      _request('/api/teacher/students/$id', token: token);

  static Future<Map<String, dynamic>> createStudent(String token, {required String username, required String displayName, String? className}) =>
      _request('/api/teacher/students', method: 'POST', token: token, body: {
        'username': username.trim().toLowerCase(),
        'display_name': displayName.trim(),
        if (className != null && className.trim().isNotEmpty) 'class_name': className.trim(),
      });

  static Future<Map<String, dynamic>> updateStudent(String token, int id, Map<String, dynamic> changes) =>
      _request('/api/teacher/students/$id', method: 'PATCH', token: token, body: changes);

  static Future<Map<String, dynamic>> deleteStudent(String token, int id) =>
      _request('/api/teacher/students/$id', method: 'DELETE', token: token);

  static Future<Map<String, dynamic>> sessions(String token, [Map<String, dynamic>? filters]) =>
      _request('/api/teacher/sessions${_queryString(filters ?? const {})}', token: token);

  static Future<Map<String, dynamic>> reportCsv(String token, [Map<String, dynamic>? filters]) =>
      _request('/api/teacher/reports.csv${_queryString(filters ?? const {})}', token: token, text: true);

  // ---- session storage ----
  static bool isTeacherSession(dynamic payload) {
    if (payload is! Map) return false;
    final teacher = payload['teacher'];
    return payload['token'] is String &&
        (payload['token'] as String).isNotEmpty &&
        teacher is Map &&
        teacher['role'] == 'teacher_admin';
  }

  static Future<({Map<String, dynamic> teacher, String token, String expiresAt})?> persistSession(dynamic payload) async {
    if (!isTeacherSession(payload)) return null;
    final map = payload as Map;
    final token = '${map['token']}';
    final teacher = _asMap(map['teacher']);
    try {
      await Store.instance.writeString(_tokenKey, token);
      await Store.instance.writeString(_teacherKey, jsonEncode(teacher));
      return (teacher: teacher, token: token, expiresAt: '${map['expires_at'] ?? ''}');
    } catch (_) {
      await clearSession();
      return null;
    }
  }

  static Future<({String token, Map<String, dynamic> teacher})?> loadSession() async {
    try {
      final token = await Store.instance.readString(_tokenKey);
      final teacherRaw = await Store.instance.readString(_teacherKey);
      if (token == null || token.isEmpty || teacherRaw == null) return null;
      final teacher = jsonDecode(teacherRaw);
      if (teacher is! Map) return null;
      return (token: token, teacher: _asMap(teacher));
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearSession() async {
    try {
      await Store.instance.remove(_tokenKey);
      await Store.instance.remove(_teacherKey);
    } catch (_) {}
  }
}
