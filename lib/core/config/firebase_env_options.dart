import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter/services.dart' show appFlavor;

import '../../firebase_options.dart';
import '../../firebase_options_dev.dart';
import 'app_env.dart';

/// This build must not start: its environment and its Firebase project do not
/// belong together. main() shows [EnvConfigErrorApp] instead of crashing.
abstract interface class EnvConfigException {}

/// Thrown when a dev build starts while lib/firebase_options_dev.dart still
/// holds placeholders. A dev build must never fall back to production.
class DevFirebaseConfigMissing implements Exception, EnvConfigException {
  const DevFirebaseConfigMissing();
  @override
  String toString() =>
      'APP_ENV=dev but lib/firebase_options_dev.dart still has TODO_ '
      'placeholders. Fill in the tashil-gift-dev config '
      '(docs/DEV_ENVIRONMENT.md).';
}

/// Dev has a Firebase app for web, Android and iOS only.
class DevPlatformNotSupported extends UnsupportedError
    implements EnvConfigException {
  DevPlatformNotSupported()
    : super(
        'APP_ENV=dev runs on web, Android and iOS only. Register an app for '
        'this platform in tashil-gift-dev first.',
      );
}

/// The dev options point at a project other than tashil-gift-dev.
class DevFirebaseProjectMismatch extends StateError
    implements EnvConfigException {
  DevFirebaseProjectMismatch(String projectId)
    : super('Dev FirebaseOptions point at $projectId, expected $kDevProjectId.');
}

/// TAG-349: production has no iOS app yet. The ios block in
/// lib/firebase_options.dart still holds the web app's id, so a production
/// iPhone build must stop here until TAG-351 registers the real one.
class ProdIosNotReady implements Exception, EnvConfigException {
  const ProdIosNotReady();
  @override
  String toString() =>
      'The production iPhone app is not registered in Firebase yet (TAG-351). '
      'Build with "--flavor dev --dart-define=APP_ENV=dev".';
}

/// TAG-238: the flavor (package name, bundle id) and APP_ENV (Firebase project)
/// are two separate build flags. If they disagree, or the flavor is missing,
/// a "DEV" app could talk to production.
class EnvFlavorMismatch implements Exception, EnvConfigException {
  const EnvFlavorMismatch({required this.flavor, required this.env});
  final String? flavor;
  final AppEnvironment env;

  @override
  String toString() =>
      'Flavor "${flavor ?? 'none'}" does not match '
      'APP_ENV "${AppEnv.labelOf(env)}". Build with "--flavor dev '
      '--dart-define=APP_ENV=dev", or "--flavor prod" without APP_ENV '
      '(docs/DEV_ENVIRONMENT.md).';
}

/// FirebaseOptions for [env].
///
/// prod returns [DefaultFirebaseOptions.currentPlatform], unchanged, except on
/// iOS, which is refused until its app exists ([ProdIosNotReady]).
/// dev returns [DevFirebaseOptions.web], [DevFirebaseOptions.android] or
/// [DevFirebaseOptions.ios] and throws an [EnvConfigException] if they are not filled in, point at another
/// project, or the platform has no dev app.
///
/// On Android and iOS [flavor] must also match [env] (TAG-238, TAG-349). The web is decided
/// first and never looks at [platform] or [flavor]: in Chrome on an Android
/// phone [defaultTargetPlatform] is Android too, and that is the rep link.
///
/// The FIREBASE_EMULATOR mode does not come through here, so nothing on this
/// page is checked there (it only reaches a demo- project on localhost).
FirebaseOptions firebaseOptionsFor(
  AppEnvironment env, {
  bool? isWeb,
  TargetPlatform? platform,
  String? flavor = appFlavor,
  FirebaseOptions? devWebOptions,
  FirebaseOptions? devAndroidOptions,
  FirebaseOptions? devIosOptions,
}) {
  final onWeb = isWeb ?? kIsWeb;
  final target = platform ?? defaultTargetPlatform;
  final onAndroid = !onWeb && target == TargetPlatform.android;
  final onIos = !onWeb && target == TargetPlatform.iOS;
  if ((onAndroid || onIos) && flavor != AppEnv.labelOf(env)) {
    throw EnvFlavorMismatch(flavor: flavor, env: env);
  }
  switch (env) {
    case AppEnvironment.prod:
      if (onIos) throw const ProdIosNotReady();
      return DefaultFirebaseOptions.currentPlatform;
    case AppEnvironment.dev:
      final FirebaseOptions options;
      if (onWeb) {
        options = devWebOptions ?? DevFirebaseOptions.web;
      } else if (onAndroid) {
        options = devAndroidOptions ?? DevFirebaseOptions.android;
      } else if (onIos) {
        options = devIosOptions ?? DevFirebaseOptions.ios;
      } else {
        throw DevPlatformNotSupported();
      }
      if (!DevFirebaseOptions.isConfiguredOptions(options)) {
        throw const DevFirebaseConfigMissing();
      }
      if (options.projectId != kDevProjectId) {
        throw DevFirebaseProjectMismatch(options.projectId);
      }
      return options;
  }
}

/// Options for this build (APP_ENV).
FirebaseOptions get currentEnvFirebaseOptions =>
    firebaseOptionsFor(AppEnv.current);
