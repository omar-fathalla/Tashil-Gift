// TAG-350: the rep app on the iPhone. What differs from Android in the Dart
// code, and the iOS files that a build does not check by itself.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/anonymous_session_policy.dart';
import 'package:al_mraay/core/services/app_check_bootstrap.dart';
import 'package:al_mraay/core/services/app_check_guard.dart';
import 'package:al_mraay/core/services/receipt_save_failure.dart';
import 'package:al_mraay/core/utils/error_handler.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_update.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_strings.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_worker.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rep_queue_native/rep_queue_native.dart';

FirebaseFunctionsException _lost([String code = 'unknown']) =>
    FirebaseFunctionsException(
      code: code,
      message: 'يبدو أن الاتصال بالإنترنت غير متوفر.',
    );

String _read(String path) => File(path).readAsStringSync();

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  group('device check', () {
    test('the environment picks the provider, not the build mode', () {
      expect(appleAppCheckProvider(isDev: true), isA<AppleDebugProvider>());
      expect(appleAppCheckProvider(isDev: false), isA<AppleAppAttestProvider>());
      expect(
        _read('lib/core/services/app_check_bootstrap.dart'),
        contains('providerApple: appleAppCheckProvider(),'),
      );
    });

    test('no debug token is ever written in the code', () {
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        expect(
          f.readAsStringSync(),
          isNot(matches(RegExp(r'AppleDebugProvider\(\s*debugToken'))),
          reason: f.path,
        );
      }
    });

    test('each SDK error has its own code', () {
      String code(Object e) => AppCheckProblem.ofApple(e).logCode;
      Exception sdk(String text) =>
          Exception('[firebase_app_check/invalid-configuration] $text');
      expect(code(TimeoutException('x')), 'appcheck:timeout');
      expect(code(sdk('API request error.')), 'appcheck:offline');
      expect(
        code(sdk('Too many attempts. Underlying error: HTTP status code: 403')),
        'appcheck:too-many-attempts',
      );
      expect(
        code(sdk('The server responded with an error: \n - URL: x \n - HTTP status code: 403 \n - body')),
        'appcheck:not-registered:403',
      );
      expect(
        code(sdk('The server responded with an error: \n - HTTP status code: 503 \n')),
        'appcheck:server:503',
      );
      expect(
        code(sdk('The attestation provider AppAttestProvider is not supported on current platform and OS version.')),
        'appcheck:unsupported',
      );
      expect(code(Exception('boom')), 'appcheck:unknown');
    });

    test('a dead network is told as no connection', () async {
      final guard = AppCheckGuard(
        isApp: true,
        getToken: (_) async => throw Exception('API request error.'),
        wait: (_) async {},
      );
      final problem = await guard.ensureToken();
      expect(problem!.isOffline, isTrue);
      expect(guard.stopsScan(problem), isTrue);
    });
  });

  group('a server call with no answer', () {
    test('is a lost connection on the iPhone', () {
      expect(isLostConnectionOnIphone(_lost()), isTrue);
      expect(receiptErrorCode(_lost()), 'unavailable');
      expect(classifyReceiptException(_lost()), ReceiptIssueKind.network);
      expect(
        AppErrorHandler.claimFailureMessage(_lost()),
        'تعذر الاتصال بالخادم. تأكد من الإنترنت ثم أعد المحاولة.',
      );
    });

    test('is not on Android, nor for an answer of the server', () {
      expect(isLostConnectionOnIphone(_lost('internal')), isFalse);
      expect(isLostConnectionOnIphone(Exception('unknown')), isFalse);
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(isLostConnectionOnIphone(_lost()), isFalse);
      expect(receiptErrorCode(_lost()), 'unknown');
    });

    test('our server never answers "unknown"', () {
      for (final f in Directory('functions').listSync()) {
        if (f is! File || !f.path.endsWith('.js')) continue;
        expect(
          f.readAsStringSync(),
          isNot(matches(RegExp(r'''HttpsError\(\s*['"]unknown['"]'''))),
          reason: f.path,
        );
      }
    });
  });

  group('waiting receipts', () {
    test('the folder exists and stays out of the backup', () async {
      final home = Directory.systemTemp.createTempSync('tag350');
      addTearDown(() => home.deleteSync(recursive: true));
      final messenger = binding.defaultBinaryMessenger;
      const paths = MethodChannel('plugins.flutter.io/path_provider');
      messenger.setMockMethodCallHandler(paths, (_) async => home.path);
      final kept = <Object?>[];
      messenger.setMockMethodCallHandler(RepQueueNative.channel, (call) async {
        expect(call.method, 'keepOutOfBackup');
        expect(Directory(call.arguments as String).existsSync(), isTrue);
        kept.add(call.arguments);
        return null;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(paths, null);
        messenger.setMockMethodCallHandler(RepQueueNative.channel, null);
      });
      await openRepQueueStore();
      expect(kept, ['${home.path}/rep_queue']);
    });

    test('TAG-374: a check that keeps failing says to open the app again', () {
      for (final lang in ['ar', 'en', 'hi']) {
        final s = AppStrings.fromLocale(lang);
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final android = s.repDeviceCheckRetry;
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        expect(s.repDeviceCheckRetry, isNot(android), reason: lang);
      }
      expect(AppStrings.fromLocale('ar').repDeviceCheckRetry, contains('اقفل الأبلكيشن'));
    });

    test('nothing is asked of the system for later', () async {
      await scheduleRepQueue(fresh: true);
    });

    test('no text says that a closed app sends them', () {
      for (final (lang, open) in [
        ('ar', 'سيب الأبلكيشن مفتوح'),
        ('en', 'keep the app open'),
        ('hi', 'ऐप खुला रखें'),
      ]) {
        final s = RepQueueStrings(lang);
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final android = [s.listOffline, s.listSending];
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
        expect(s.listOffline, isNot(android[0]));
        expect(s.listSending, isNot(android[1]));
        expect(s.listSending, contains(open));
      }
    });
  });

  test('the iPhone has its own settings document, and no Google Play', () {
    expect(repAppConfigPath, 'rep_app_config/ios');
    // The tests run as the production app (no APP_ENV).
    expect(repAppStoreUrl.toString(), 'https://apps.apple.com/app/id6854279694');
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(repAppConfigPath, 'rep_app_config/android');
    expect(repAppStoreUrl!.host, 'play.google.com');
  });

  group('iOS files', () {
    test('the dev site gives the app the rep paths and no others', () {
      final json = jsonDecode(_read('tool/dev/apple-app-site-association.dev.json')) as Map;
      final detail = (json['applinks']['details'] as List).single as Map;
      final paths = [for (final c in detail['components'] as List) (c as Map)['/'] as String];
      final manifest = _read('android/app/src/dev/AndroidManifest.xml');
      expect(paths, [
        for (final m in RegExp(r'android:path(Prefix)?="([^"]+)"').allMatches(manifest))
          m[1] == null ? m[2]! : '${m[2]}*',
      ]);
      expect({for (final p in paths) p.split('/')[1].toLowerCase()}, kRepLinkRoots);
    });

    test('dev takes the dev links, prod takes none yet', () {
      expect(_read('ios/Runner/Runner-dev.entitlements'), contains('applinks:tashil-gift-dev.web.app'));
      final prod = _read('ios/Runner/Runner-prod.entitlements');
      expect(prod, isNot(contains('applinks')));
      expect(prod, contains('appattest-environment'));
    });

    test('each app build has its own entitlements and address', () {
      final project = _read('ios/Runner.xcodeproj/project.pbxproj');
      String appId(String file) =>
          RegExp(r"appId: '([^']+:ios:[^']+)'").firstMatch(_read(file))![1]!;
      final appIds = {
        'dev': appId('lib/firebase_options_dev.dart'),
        'prod': appId('lib/firebase_options.dart'),
      };
      var builds = 0;
      for (final m in RegExp(r'buildSettings = \{(.*?)\n\t\t\t\};\n\t\t\tname = "?([\w-]+)', dotAll: true).allMatches(project)) {
        if (!m[1]!.contains('INFOPLIST_FILE = Runner/Info.plist;')) continue;
        builds++;
        final env = m[2]!.split('-').last;
        expect(m[1], contains('Runner/Runner-$env.entitlements'), reason: m[2]);
        // The phone check of the marketing sign-up comes back to this address;
        // without it Firebase stops the app.
        expect(
          m[1],
          contains('"app-${appIds[env]!.replaceAll(':', '-')}"'),
          reason: m[2],
        );
      }
      expect(builds, 6);
      expect(_read('ios/Runner/Info.plist'), contains(r'<string>$(FIREBASE_URL_SCHEME)</string>'));
    });

    test('the phone check comes back to every Firebase app (TAG-402)', () {
      final scene = _read('ios/Runner/SceneDelegate.swift');
      // The plugin asks the default app only; a new number is on another one.
      expect(scene, contains('FirebaseApp.allApps'));
      expect(scene, contains(r'Auth.auth(app: $0).canHandle(url)'));
      // Any other link, such as a rep's campaign link, still reaches Flutter.
      expect(scene, contains('super.scene(scene, openURLContexts: others)'));
    });

    test('the free space question is declared to Apple', () {
      final privacy = _read('ios/Runner/PrivacyInfo.xcprivacy');
      expect(privacy, contains('NSPrivacyAccessedAPICategoryDiskSpace'));
      expect(privacy, contains('E174.1'));
    });
  });
}
