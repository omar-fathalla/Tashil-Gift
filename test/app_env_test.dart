import 'package:al_mraay/core/config/app_env.dart';
import 'package:al_mraay/core/config/firebase_env_options.dart';
import 'package:al_mraay/core/constants/app_version_config.dart';
import 'package:al_mraay/core/utils/url_builder.dart';
import 'package:al_mraay/core/widgets/env_config_error_app.dart';
import 'package:al_mraay/firebase_options.dart';
import 'package:al_mraay/firebase_options_dev.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('APP_ENV (TAG-8)', () {
    test('a build without --dart-define is production, as before', () {
      // flutter test runs without APP_ENV, exactly like the prod build.
      expect(kAppEnvRaw, '');
      expect(kIsDevEnv, isFalse);
      expect(AppEnv.current, AppEnvironment.prod);
      expect(AppEnv.label, 'prod');
      expect(kDefaultHostingOrigin, 'https://tashil-gift.web.app');
      expect(AppUrlBuilder.productionDomain, 'https://tashil-gift.web.app');
      expect(AppVersionConfig.environment, 'Production (Firebase)');
      expect(AppVersionConfig.envLabel, 'prod');
    });

    test('people accounts in the rep app: on in dev only (TAG-353)', () {
      expect(kPeopleAccountsEnabled, kIsDevEnv);
      expect(kPeopleAccountsEnabled, isFalse);
    });

    test('agency accounts in the app: on in dev only (TAG-370)', () {
      expect(kAgencyAccountsEnabled, kIsDevEnv);
      expect(kAgencyAccountsEnabled, isFalse);
    });

    test('parse accepts only known values', () {
      expect(parseAppEnvironment(''), AppEnvironment.prod);
      expect(parseAppEnvironment('prod'), AppEnvironment.prod);
      expect(parseAppEnvironment('production'), AppEnvironment.prod);
      expect(parseAppEnvironment('dev'), AppEnvironment.dev);
      expect(parseAppEnvironment('development'), AppEnvironment.dev);
      expect(() => parseAppEnvironment('dve'), throwsArgumentError);
      expect(() => parseAppEnvironment('DEV'), throwsArgumentError);
    });

    test('prod options are the unchanged tashil-gift options', () {
      final o = firebaseOptionsFor(AppEnvironment.prod, flavor: 'prod');
      expect(o, same(DefaultFirebaseOptions.currentPlatform));
      expect(o.projectId, 'tashil-gift');
    });

    test('dev never falls back to production', () {
      // Placeholders still in place -> refuse.
      if (!DevFirebaseOptions.isConfigured) {
        expect(
          () => firebaseOptionsFor(AppEnvironment.dev, isWeb: true),
          throwsA(isA<DevFirebaseConfigMissing>()),
        );
      }
      expect(
        () => firebaseOptionsFor(
          AppEnvironment.dev,
          isWeb: false,
          platform: TargetPlatform.windows,
        ),
        throwsUnsupportedError,
      );
      const filled = FirebaseOptions(
        apiKey: 'k',
        appId: '1:2:web:3',
        messagingSenderId: '2',
        projectId: 'tashil-gift-dev',
        authDomain: 'tashil-gift-dev.firebaseapp.com',
        storageBucket: 'tashil-gift-dev.firebasestorage.app',
      );
      final o = firebaseOptionsFor(AppEnvironment.dev, isWeb: true, devWebOptions: filled);
      expect(o.projectId, 'tashil-gift-dev');
      const wrong = FirebaseOptions(
        apiKey: 'k',
        appId: '1:2:web:3',
        messagingSenderId: '2',
        projectId: 'tashil-gift',
        authDomain: 'tashil-gift.firebaseapp.com',
        storageBucket: 'tashil-gift.firebasestorage.app',
      );
      expect(
        () => firebaseOptionsFor(AppEnvironment.dev, isWeb: true, devWebOptions: wrong),
        throwsStateError,
      );
    });

    test('dev options file only targets tashil-gift-dev', () {
      expect(DevFirebaseOptions.web.projectId, 'tashil-gift-dev');
      expect(DevFirebaseOptions.web.storageBucket, isNot(contains('tashil-gift.')));
      expect(DevFirebaseOptions.web.authDomain, isNot(startsWith('tashil-gift.')));
    });

    test('dev web config is filled in with the tashil-gift-dev web app', () {
      final o = DevFirebaseOptions.web;
      expect(DevFirebaseOptions.isConfigured, isTrue);
      expect(o.messagingSenderId, '871169518648');
      expect(o.appId, startsWith('1:871169518648:web:'));
      expect(o.authDomain, 'tashil-gift-dev.firebaseapp.com');
      expect(o.storageBucket, 'tashil-gift-dev.firebasestorage.app');
      // Never the production web app.
      final prod = DefaultFirebaseOptions.web;
      expect(o.apiKey, isNot(prod.apiKey));
      expect(o.appId, isNot(prod.appId));
      expect(o.messagingSenderId, isNot(prod.messagingSenderId));
      expect(firebaseOptionsFor(AppEnvironment.dev, isWeb: true), same(o));
    });

    test('labels and origins per environment', () {
      expect(AppEnv.labelOf(AppEnvironment.dev), 'dev');
      expect(AppEnv.projectIdOf(AppEnvironment.dev), 'tashil-gift-dev');
      expect(AppEnv.hostingOriginOf(AppEnvironment.dev), 'https://tashil-gift-dev.web.app');
      expect(AppEnv.hostingOriginOf(AppEnvironment.prod), 'https://tashil-gift.web.app');
    });
  });

  group('iOS flavor (TAG-349)', () {
    FirebaseOptions ios(
      AppEnvironment env,
      String? flavor, [
      FirebaseOptions? options,
    ]) => firebaseOptionsFor(
      env,
      isWeb: false,
      platform: TargetPlatform.iOS,
      flavor: flavor,
      devIosOptions: options,
    );

    test('dev flavor + APP_ENV=dev is the tashil-gift-dev iOS app', () {
      final o = ios(AppEnvironment.dev, 'dev');
      expect(o, same(DevFirebaseOptions.ios));
      expect(o.projectId, 'tashil-gift-dev');
      expect(o.messagingSenderId, '871169518648');
      expect(o.appId, startsWith('1:871169518648:ios:'));
      expect(o.iosBundleId, 'com.tashil.gift.dev');
      expect(o.storageBucket, 'tashil-gift-dev.firebasestorage.app');
      expect(o.apiKey, isNot(DefaultFirebaseOptions.ios.apiKey));
    });

    test('prod flavor is the tashil-gift iOS app, not the web one (TAG-351)', () {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final o = ios(AppEnvironment.prod, 'prod');
      expect(o, same(DefaultFirebaseOptions.ios));
      expect(o.projectId, 'tashil-gift');
      expect(o.messagingSenderId, '940605090190');
      expect(o.appId, startsWith('1:940605090190:ios:'));
      expect(o.iosBundleId, 'com.tashil.gift');
      expect(o.storageBucket, 'tashil-gift.firebasestorage.app');
      // The browser key only answers pages of our own sites.
      expect(o.apiKey, isNot(DefaultFirebaseOptions.web.apiKey));
    });

    test('a flavor that does not match APP_ENV, or none, is refused', () {
      for (final (env, flavor) in [
        (AppEnvironment.dev, 'prod'),
        (AppEnvironment.prod, 'dev'),
        (AppEnvironment.dev, null),
        (AppEnvironment.prod, null),
      ]) {
        expect(
          () => ios(env, flavor),
          throwsA(isA<EnvFlavorMismatch>()),
          reason: '$env + $flavor',
        );
      }
    });

    test('dev iOS options must be filled in and point at dev', () {
      final o = DevFirebaseOptions.ios;
      expect(
        () => ios(AppEnvironment.dev, 'dev', o.copyWith(projectId: 'tashil-gift')),
        throwsA(isA<DevFirebaseProjectMismatch>()),
      );
      expect(
        () => ios(AppEnvironment.dev, 'dev', o.copyWith(apiKey: 'TODO_KEY')),
        throwsA(isA<DevFirebaseConfigMissing>()),
      );
    });

    test('the rep link in a browser on iPhone ignores platform and flavor', () {
      for (final flavor in [null, 'dev', 'prod']) {
        FirebaseOptions web(AppEnvironment env) => firebaseOptionsFor(
          env,
          isWeb: true,
          platform: TargetPlatform.iOS,
          flavor: flavor,
        );
        expect(web(AppEnvironment.dev), same(DevFirebaseOptions.web));
        expect(web(AppEnvironment.prod).projectId, 'tashil-gift');
      }
    });
  });

  group('Android flavor (TAG-238)', () {
    FirebaseOptions android(AppEnvironment env, String? flavor) =>
        firebaseOptionsFor(
          env,
          isWeb: false,
          platform: TargetPlatform.android,
          flavor: flavor,
        );

    test('dev flavor + APP_ENV=dev is the tashil-gift-dev Android app', () {
      final o = android(AppEnvironment.dev, 'dev');
      expect(o, same(DevFirebaseOptions.android));
      expect(o.projectId, 'tashil-gift-dev');
      expect(o.messagingSenderId, '871169518648');
      expect(o.appId, startsWith('1:871169518648:android:'));
      expect(o.storageBucket, 'tashil-gift-dev.firebasestorage.app');
      expect(o.apiKey, isNot(DefaultFirebaseOptions.android.apiKey));
    });

    test('prod Android has its own app and key: the web key refuses an app (TAG-353)', () {
      const android = DefaultFirebaseOptions.android;
      expect(android.projectId, 'tashil-gift');
      expect(android.appId, startsWith('1:940605090190:android:'));
      expect(android.apiKey, isNot(DefaultFirebaseOptions.web.apiKey));
    });

    test('prod flavor without APP_ENV is production', () {
      expect(AppEnv.current, AppEnvironment.prod);
      expect(android(AppEnv.current, 'prod').projectId, 'tashil-gift');
    });

    test('a flavor that does not match APP_ENV, or none, is refused', () {
      for (final (env, flavor) in [
        (AppEnvironment.dev, 'prod'),
        (AppEnvironment.prod, 'dev'),
        (AppEnvironment.dev, null),
        (AppEnvironment.prod, null),
      ]) {
        expect(
          () => android(env, flavor),
          throwsA(isA<EnvFlavorMismatch>()),
          reason: '$env + $flavor',
        );
      }
    });

    test('dev Android options must be filled in and point at dev', () {
      FirebaseOptions build(FirebaseOptions o) => firebaseOptionsFor(
        AppEnvironment.dev,
        isWeb: false,
        platform: TargetPlatform.android,
        flavor: 'dev',
        devAndroidOptions: o,
      );
      expect(
        () => build(
          DevFirebaseOptions.android.copyWith(projectId: 'tashil-gift'),
        ),
        throwsA(isA<DevFirebaseProjectMismatch>()),
      );
      expect(
        () => build(DevFirebaseOptions.android.copyWith(apiKey: 'TODO_KEY')),
        throwsA(isA<DevFirebaseConfigMissing>()),
      );
    });

    test('the rep link in Chrome on Android ignores platform and flavor', () {
      for (final flavor in [null, 'dev', 'prod']) {
        expect(
          firebaseOptionsFor(
            AppEnvironment.dev,
            isWeb: true,
            platform: TargetPlatform.android,
            flavor: flavor,
          ),
          same(DevFirebaseOptions.web),
        );
        expect(
          firebaseOptionsFor(
            AppEnvironment.prod,
            isWeb: true,
            platform: TargetPlatform.android,
            flavor: flavor,
          ).projectId,
          'tashil-gift',
        );
      }
    });

    testWidgets('every refusal shows a message screen', (tester) async {
      final refusals = <EnvConfigException>[
        const EnvFlavorMismatch(flavor: 'prod', env: AppEnvironment.dev),
        const EnvFlavorMismatch(flavor: null, env: AppEnvironment.prod),
        const DevFirebaseConfigMissing(),
        DevPlatformNotSupported(),
        DevFirebaseProjectMismatch('tashil-gift'),
      ];
      for (final e in refusals) {
        await tester.pumpWidget(EnvConfigErrorApp(error: e));
        expect(find.textContaining(e.toString()), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });
}
