import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../config/firebase_env_options.dart';
import 'app_check_bootstrap.dart';
import 'firebase_emulator_config.dart';

/// Starts Firebase and App Check for the rep app. Needs no UI, so a
/// background task can call it too, and a second call does nothing.
///
/// Throws only `EnvConfigException` (a build made for the wrong environment).
/// Same limits as main.dart: nothing optional may hang the start.
Future<void> startRepFirebase() => _started ??= _start().catchError((Object e) {
  _started = null;
  throw e;
});

Future<void>? _started;

Future<void> _start() async {
  final options = kFirebaseEmulator
      ? kFirebaseEmulatorOptions
      : currentEnvFirebaseOptions;
  for (var attempt = 0; attempt < 2; attempt++) {
    try {
      await Firebase.initializeApp(
        options: options,
      ).timeout(const Duration(seconds: 12));
      break;
    } catch (e) {
      debugPrint('Firebase init attempt ${attempt + 1} failed: $e');
      if (Firebase.apps.isNotEmpty) break;
    }
  }
  if (kFirebaseEmulator) {
    await attachFirebaseEmulators();
    return;
  }
  final activation = Stopwatch()..start();
  try {
    await activateFirebaseAppCheck().timeout(const Duration(seconds: 8));
  } catch (_) {}
  debugPrint('App Check activation: ${activation.elapsedMilliseconds} ms');
}
