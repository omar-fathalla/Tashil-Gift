import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'rep_session_guard.dart' show signInAnonymouslyOnce;

/// TAG-239: the rep app keeps one anonymous uid for as long as it is
/// installed. Waits for the stored session, and signs in only when there is
/// none. The sign-in is not awaited (TAG-252): the rep screen joins it.
Future<void> startRepAppSession(
  FirebaseAuth auth, {
  Duration restoreLimit = const Duration(seconds: 5),
}) async {
  try {
    await auth.authStateChanges().first.timeout(restoreLimit);
  } catch (_) {}
  if (auth.currentUser != null) return;
  unawaited(
    signInAnonymouslyOnce(auth).catchError((Object e) {
      debugPrint('[RepApp] anonymous sign-in failed: $e');
    }),
  );
}
