import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../config/app_env.dart';

/// Public reCAPTCHA Enterprise site key registered for the Tashil Gift web app
/// in Firebase App Check (project tashil-gift). Site keys are public by design.
const String kDefaultAppCheckRecaptchaSiteKey =
    '6LeDqgAuAAAAAG85Dr9wbiM2KPg-LTktjT_qfN6H';

/// Web reCAPTCHA Enterprise site key. Override at build time with
/// `--dart-define=APP_CHECK_RECAPTCHA_SITE_KEY=<key>`; pass an empty value
/// to disable web App Check (e.g. for local experiments).
///
/// The default key is registered for the production project only, so an
/// APP_ENV=dev build has no default: CI passes the dev project's own key
/// (GitHub Actions variable DEV_APP_CHECK_RECAPTCHA_SITE_KEY).
const String kAppCheckRecaptchaSiteKey = String.fromEnvironment(
  'APP_CHECK_RECAPTCHA_SITE_KEY',
  defaultValue: kIsDevEnv ? '' : kDefaultAppCheckRecaptchaSiteKey,
);

/// Activates Firebase App Check.
///
/// Release builds use Play Integrity (Android), App Attest (Apple), and
/// reCAPTCHA Enterprise (web). Debug builds use the App Check debug providers
/// so a local debug token can be registered in the Firebase console.
///
/// Web activation is skipped only if [kAppCheckRecaptchaSiteKey] is empty.
/// Callable functions still reject requests that arrive without an App Check token.
Future<void> activateFirebaseAppCheck({FirebaseApp? app}) async {
  if (kIsWeb && kAppCheckRecaptchaSiteKey.isEmpty) {
    debugPrint(
      'App Check web provider skipped: set APP_CHECK_RECAPTCHA_SITE_KEY via --dart-define.',
    );
    return;
  }

  try {
    await startAppCheck(
      app == null
          ? FirebaseAppCheck.instance
          : FirebaseAppCheck.instanceFor(app: app),
    );
  } catch (e) {
    debugPrint('App Check activation failed: $e');
  }
}

/// TAG-258: the web plugin never turns the SDK's own token refresh on, so a
/// token was only replaced after it had expired, in the middle of a scan.
/// With it on, the SDK renews the token around half of its lifetime, while the
/// old one still works. Both calls must be on the same instance: the portals
/// run on their own Firebase app.
@visibleForTesting
Future<void> startAppCheck(FirebaseAppCheck appCheck) async {
  await appCheck.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
    providerApple: kDebugMode
        ? const AppleDebugProvider()
        : const AppleAppAttestProvider(),
    providerWeb: kAppCheckRecaptchaSiteKey.isEmpty
        ? null
        : ReCaptchaEnterpriseProvider(kAppCheckRecaptchaSiteKey),
  );
  await appCheck.setTokenAutoRefreshEnabled(true);
}
