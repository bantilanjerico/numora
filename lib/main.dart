import 'dart:io' show Platform;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'core/diagnostics.dart';
import 'core/music.dart';
import 'state/app_state.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  _installErrorHandlers();
  final appState = AppState();
  appState.boot().then((_) {
    final underTest = !kIsWeb && Platform.environment['FLUTTER_TEST'] == 'true';
    if (!underTest) MusicService.instance.ensurePlaying('practice');
  });
  runApp(
    ChangeNotifierProvider<AppState>.value(
      value: appState,
      child: const NumoraApp(),
    ),
  );
}

/// Install last-resort error handlers that persist a crash record to the
/// device (numora_last_fatal) so a child's device can tell us what happened.
/// Skipped under flutter_test so the test binding keeps its own handlers.
void _installErrorHandlers() {
  if (!kIsWeb) {
    try {
      if (Platform.environment['FLUTTER_TEST'] == 'true') return;
    } catch (_) {
      return;
    }
  }
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    recordFatal(details.exceptionAsString(), details.stack);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    recordFatal('$error', stack);
    return true;
  };
}
