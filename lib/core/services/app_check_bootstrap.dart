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
/// The phone app follows the environment, see [androidAppCheckProvider] and
/// [appleAppCheckProvider]. The web uses reCAPTCHA Enterprise.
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
    // TAG-240: the code only; the text of a debug provider can hold its token.
    debugPrint(
      'App Check activation failed: ${e is FirebaseException ? e.code : e.runtimeType}',
    );
  }
}

/// TAG-404: `--dart-define=DEV_APP_CHECK=play_integrity` makes the client demo
/// build of dev: any genuine Android phone may use it, with no registration.
/// tashil-gift-dev accepts apps from outside Google Play for it. Production
/// never reads this value.
const bool kDevPlayIntegrity =
    kIsDevEnv && String.fromEnvironment('DEV_APP_CHECK') == 'play_integrity';

/// TAG-240: the environment decides, not the build mode. A dev build uses the
/// debug provider (its token must first be registered in the tashil-gift-dev
/// console), except the demo build, see [kDevPlayIntegrity]. Production always
/// uses Play Integrity, even in a debug build.
AndroidAppCheckProvider androidAppCheckProvider({
  bool isDev = kIsDevEnv,
  bool devPlayIntegrity = kDevPlayIntegrity,
}) => isDev && !devPlayIntegrity
    ? const AndroidDebugProvider()
    : const AndroidPlayIntegrityProvider();

/// TAG-350: the same rule on the iPhone. App Attest needs the app's own signing
/// profile, which only the store build has.
AppleAppCheckProvider appleAppCheckProvider({bool isDev = kIsDevEnv}) => isDev
    ? const AppleDebugProvider()
    : const AppleAppAttestProvider();

/// TAG-258: the web plugin never turns the SDK's own token refresh on, so a
/// token was only replaced after it had expired, in the middle of a scan.
/// With it on, the SDK renews the token around half of its lifetime, while the
/// old one still works. Both calls must be on the same instance: the portals
/// run on their own Firebase app.
@visibleForTesting
Future<void> startAppCheck(FirebaseAppCheck appCheck) async {
  await appCheck.activate(
    providerAndroid: androidAppCheckProvider(),
    providerApple: appleAppCheckProvider(),
    providerWeb: kAppCheckRecaptchaSiteKey.isEmpty
        ? null
        : ReCaptchaEnterpriseProvider(kAppCheckRecaptchaSiteKey),
  );
  await appCheck.setTokenAutoRefreshEnabled(true);
}
