import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/painting.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/firebase_env_options.dart';
import '../../../core/services/app_check_bootstrap.dart';
import '../../../core/services/firebase_emulator_config.dart';
import '../../../core/services/firebase_scope.dart'
    show kFunctionsRegion, kPartnerPortalAppName;
import '../../../core/services/firebase_service.dart';
import 'account_models.dart';

/// The Firebase side of an account. Everything here is on its own app
/// (`partner-portal`), never on the default app: the rep's anonymous session
/// and the waiting receipts belong to that one.
abstract class AccountBackend {
  /// Gets the app ready. Called only when an account is used, so the rep's
  /// start waits for nothing of it.
  Future<void> start();

  /// The signed-in person; null when there is none.
  Future<String?> uid();

  /// The company of the session's token; null when it has none or the phone
  /// cannot tell now.
  Future<String?> sessionCompany();

  /// `portalSession`, or the callable [to]. Throws [AccountException] only.
  Future<Map<dynamic, dynamic>> call(
    Map<String, Object?> data, {
    String to = 'portalSession',
  });

  Future<void> signIn(String customToken);
  Future<void> signOut();

  /// Removes everything Firestore kept of the open company. Throws when it
  /// could not.
  Future<void> wipe();

  /// The providers the account's screens run on.
  List<Override> get overrides;
}

/// A Firebase app beside the rep's, with its own sign-in. The project and the
/// device check are the same.
Future<FirebaseApp> startNamedApp(String name) async {
  final app =
      Firebase.apps.where((a) => a.name == name).firstOrNull ??
      await Firebase.initializeApp(
        name: name,
        options: kFirebaseEmulator
            ? kFirebaseEmulatorOptions
            : currentEnvFirebaseOptions,
      ).timeout(const Duration(seconds: 12));
  if (kFirebaseEmulator) {
    await attachFirebaseEmulators(app: app);
  } else {
    try {
      await activateFirebaseAppCheck(
        app: app,
      ).timeout(const Duration(seconds: 8));
    } catch (_) {} // The server decides.
  }
  return app;
}

class FirebaseAccountBackend implements AccountBackend {
  Future<FirebaseApp>? _starting;
  FirebaseApp get _app => Firebase.app(kPartnerPortalAppName);

  FirebaseAuth get _auth => FirebaseAuth.instanceFor(app: _app);
  FirebaseFirestore get _firestore => FirebaseFirestore.instanceFor(app: _app);
  FirebaseFunctions get _functions =>
      FirebaseFunctions.instanceFor(app: _app, region: kFunctionsRegion);

  @override
  Future<void> start() async {
    try {
      await (_starting ??= _start());
    } catch (e) {
      _starting = null;
      throw AccountException.from(e);
    }
  }

  static Future<FirebaseApp> _start() => startNamedApp(kPartnerPortalAppName);

  @override
  Future<String?> uid() async {
    final now = _auth.currentUser;
    if (now != null) return now.uid;
    // The first event comes once the kept session was read from the phone.
    final kept = await _auth.authStateChanges().first.timeout(
      const Duration(seconds: 5),
      onTimeout: () => null,
    );
    return kept?.uid;
  }

  @override
  Future<String?> sessionCompany() async {
    try {
      final result = await _auth.currentUser?.getIdTokenResult().timeout(
        const Duration(seconds: 5),
      );
      return result?.claims?['companySlug']?.toString();
    } catch (_) {
      return null;
    }
  }

  static const _endedCodes = {
    'user-token-expired',
    'user-disabled',
    'user-not-found',
    'invalid-user-token',
  };

  @override
  Future<Map<dynamic, dynamic>> call(
    Map<String, Object?> data, {
    String to = 'portalSession',
  }) async {
    try {
      if (data['action'] != 'login') {
        final user = _auth.currentUser;
        if (user == null) throw const AccountException(AccountProblem.ended);
        try {
          await user.getIdToken().timeout(const Duration(seconds: 20));
        } on FirebaseAuthException catch (e) {
          // Told apart from a refused device: both reach the server as
          // "unauthenticated".
          if (_endedCodes.contains(e.code)) {
            throw const AccountException(AccountProblem.ended);
          }
          rethrow;
        }
      }
      final result = await _functions
          .httpsCallable(
            to,
            options: HttpsCallableOptions(timeout: const Duration(seconds: 20)),
          )
          .call<dynamic>(data);
      final answer = result.data as Map;
      if (answer['ok'] != true) throw AccountException.reason(answer['reason']);
      return answer;
    } catch (e) {
      throw AccountException.from(e);
    }
  }

  @override
  Future<void> signIn(String customToken) async {
    try {
      await _auth
          .signInWithCustomToken(customToken)
          .timeout(const Duration(seconds: 20));
    } catch (e) {
      throw AccountException.from(e);
    }
  }

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> wipe() async {
    PaintingBinding.instance.imageCache
      ..clear()
      ..clearLiveImages();
    await _firestore.terminate();
    await _firestore.clearPersistence();
  }

  @override
  List<Override> get overrides => [
    firebaseAuthProvider.overrideWith((ref) => _auth),
    firestoreProvider.overrideWith((ref) => withAppSettings(_firestore)),
    firebaseFunctionsProvider.overrideWith((ref) => _functions),
    firebaseStorageProvider.overrideWith(
      (ref) => FirebaseStorage.instanceFor(app: _app),
    ),
  ];
}
