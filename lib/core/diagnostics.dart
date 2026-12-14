import 'dart:convert';
import 'storage.dart';

const diagnosticsKey = 'numora_diagnostics';
const lastFatalKey = 'numora_last_fatal';
const int _maxEntries = 300;

class DiagEntry {
  DiagEntry({required this.at, required this.tag, required this.message});
  final String at;
  final String tag;
  final String message;

  Map<String, dynamic> toJson() => {'at': at, 'tag': tag, 'message': message};
}

/// Bounded ring buffer of log lines, persisted so a crash on a child's
/// device can be reconstructed from the device itself.
Future<void> diag(String tag, String message) async {
  try {
    final raw = await Store.instance.readJsonList(diagnosticsKey) ?? <dynamic>[];
    final entries = <DiagEntry>[];
    for (final item in raw) {
      if (item is Map) {
        entries.add(DiagEntry(
          at: '${item['at'] ?? ''}',
          tag: '${item['tag'] ?? ''}',
          message: '${item['message'] ?? ''}',
        ));
      }
    }
    entries.add(DiagEntry(
      at: DateTime.now().toIso8601String(),
      tag: tag,
      message: message,
    ));
    if (entries.length > _maxEntries) {
      entries.removeRange(0, entries.length - _maxEntries);
    }
    await Store.instance.writeJson(
      diagnosticsKey,
      entries.map((e) => e.toJson()).toList(),
    );
  } catch (_) {
    // Diagnostics must never take the app down.
  }
}

Future<void> recordFatal(String error, StackTrace? stack) async {
  try {
    await Store.instance.writeJson(lastFatalKey, {
      'at': DateTime.now().toIso8601String(),
      'appVersion': '1.0.19 (build 20)',
      'error': error,
      'stack': stack?.toString() ?? '',
    });
  } catch (_) {}
}

Future<String?> readDiagnosticsExport() async {
  try {
    final raw = await Store.instance.readString(diagnosticsKey);
    final fatal = await Store.instance.readString(lastFatalKey);
    if (raw == null && fatal == null) return null;
    dynamic diagDecoded;
    dynamic fatalDecoded;
    try {
      diagDecoded = raw == null ? null : jsonDecode(raw);
    } catch (_) {
      diagDecoded = raw;
    }
    try {
      fatalDecoded = fatal == null ? null : jsonDecode(fatal);
    } catch (_) {
      fatalDecoded = fatal;
    }
    return jsonEncode({'diagnostics': diagDecoded, 'lastFatal': fatalDecoded});
  } catch (_) {
    return null;
  }
}
