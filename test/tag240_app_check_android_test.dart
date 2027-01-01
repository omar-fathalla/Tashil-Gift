// TAG-240: the Android app proves the device to the server without a page to
// reload: provider by environment, the Android SDK's errors, and the message.
import 'dart:async';
import 'dart:io';

import 'package:al_mraay/core/config/app_env.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/app_check_bootstrap.dart';
import 'package:al_mraay/core/services/app_check_guard.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _p = '[firebase_app_check/unknown] ';

void main() {
  test('the environment picks the provider, not the build mode', () {
    expect(androidAppCheckProvider(isDev: true), isA<AndroidDebugProvider>());
    // Tests run in debug mode, so this is a production debug build.
    expect(
      androidAppCheckProvider(isDev: false),
      isA<AndroidPlayIntegrityProvider>(),
    );
    final source = File(
      'lib/core/services/app_check_bootstrap.dart',
    ).readAsStringSync();
    expect(source, contains('providerAndroid: androidAppCheckProvider(),'));
  });

  test('only the dev demo build swaps the debug provider (TAG-404)', () {
    expect(
      androidAppCheckProvider(isDev: true, devPlayIntegrity: true),
      isA<AndroidPlayIntegrityProvider>(),
    );
    // Production stays on Play Integrity whatever the demo value is.
    for (final demo in [true, false]) {
      expect(
        androidAppCheckProvider(isDev: false, devPlayIntegrity: demo),
        isA<AndroidPlayIntegrityProvider>(),
      );
    }
    // Off unless asked for, and never on without APP_ENV=dev.
    const asked =
        String.fromEnvironment('DEV_APP_CHECK') == 'play_integrity';
    expect(kDevPlayIntegrity, kIsDevEnv && asked);
  });

  test('no debug token is ever written in the code', () {
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is! File || !f.path.endsWith('.dart')) continue;
      expect(
        RegExp(r'AndroidDebugProvider\(\s*debugToken').hasMatch(f.readAsStringSync()),
        isFalse,
        reason: f.path,
      );
    }
  });

  group('Android SDK errors', () {
    String code(Object e) => AppCheckProblem.ofAndroid(e).logCode;

    test('each cause has its own code', () {
      expect(code(TimeoutException('x')), 'appcheck:timeout');
      expect(code(Exception('${_p}Too many attempts.')), 'appcheck:too-many-attempts');
      expect(
        code(Exception('${_p}Error returned from API. code: 403 body: App attestation failed.')),
        'appcheck:not-registered:403',
      );
      expect(
        code(Exception('${_p}Error returned from API. code: 500 body: Internal')),
        'appcheck:server:500',
      );
      expect(
        code(Exception('${_p}Unable to resolve host "firebaseappcheck.googleapis.com"')),
        'appcheck:offline',
      );
      expect(code(Exception('${_p}No AppCheckProvider installed.')), 'appcheck:no-provider');
      expect(code(Exception('boom')), 'appcheck:unknown');
    });

    test('none asks for a page reload', () {
      for (final e in ['Too many attempts.', 'code: 403 body: x', 'boom']) {
        expect(AppCheckProblem.ofAndroid(Exception(e)).blockedUntilReload, isFalse);
      }
    });
  });

  group('guard', () {
    AppCheckGuard guard(List<String?> answers, List<bool> forced, {bool isApp = true}) =>
        AppCheckGuard(
          isApp: isApp,
          getToken: (force) async {
            final a = answers[forced.length.clamp(0, answers.length - 1)];
            forced.add(force);
            if (a != null) throw Exception(a);
            return 'token';
          },
          wait: (_) async {},
        );

    test('with a token the scan goes on', () async {
      final forced = <bool>[];
      final g = guard([null], forced);
      expect(g.stopsScan(await g.ensureToken()), isFalse);
      expect(forced, [false]);
    });

    test('one failure is retried with a new token', () async {
      final forced = <bool>[];
      final g = guard(['Too many attempts.', null], forced);
      expect(g.stopsScan(await g.ensureToken()), isFalse);
      expect(forced, [false, true]);
    });

    test('no token after the second try stops the app, not the web', () async {
      final app = guard(['code: 403 body: x'], []);
      expect(app.stopsScan(await app.ensureToken()), isTrue);
      final web = guard(['AppCheck: ReCAPTCHA error. (appCheck/recaptcha-error).'], [], isApp: false);
      expect(web.stopsScan(await web.ensureToken()), isFalse);
    });

    test('a request that never answers stops the app', () async {
      final g = AppCheckGuard(
        isApp: true,
        getToken: (_) => Completer<String?>().future,
        limit: const Duration(milliseconds: 10),
      );
      final problem = await g.ensureToken();
      expect(problem!.code, 'timeout');
      expect(g.stopsScan(problem), isTrue);
    });

    // TAG-373: an exchange that always takes longer than the limit. Its token
    // is stored when it comes, and only an unforced request returns it.
    test('after a slow answer the next try takes the token that came', () async {
      String? stored;
      final requests = <bool>[];
      final g = AppCheckGuard(
        isApp: true,
        limit: const Duration(milliseconds: 20),
        getToken: (force) async {
          requests.add(force);
          if (!force && stored != null) return stored;
          await Future<void>.delayed(const Duration(milliseconds: 60));
          return stored = 'token';
        },
      );
      final problem = await g.ensureToken();
      expect(problem!.isUnanswered, isTrue);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(await g.ensureToken(forceRefresh: !problem.isUnanswered), isNull);
      expect(requests, [false, false]);
    });

    test('only a request without an answer is unanswered', () {
      for (final e in ['Too many attempts.', 'code: 403 body: x', 'boom', 'network error']) {
        expect(AppCheckProblem.ofAndroid(Exception(e)).isUnanswered, isFalse);
      }
    });

    test('the pause of the SDK does not hide the first cause (TAG-373)', () async {
      final g = guard(['code: 403 body: x', 'Too many attempts.'], []);
      expect((await g.ensureToken())!.logCode, 'appcheck:not-registered:403');
      final other = guard(['Too many attempts.', 'code: 500 body: x'], []);
      expect((await other.ensureToken())!.logCode, 'appcheck:server:500');
    });
  });

  testWidgets('the app message tries again and never says "refresh the page"', (tester) async {
    for (final lang in AppLanguage.values) {
      final s = AppStrings.fromLocale(lang.code);
      expect(s.repDeviceCheckRetry, isNot(contains('الصفحة')));
      expect(s.repDeviceCheckRetry.toLowerCase(), isNot(contains('page')));
    }
    var taps = 0;
    final s = AppStrings.fromLocale('ar');
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showReceiptIssueDialog(
              context: context,
              kind: ReceiptIssueKind.appCheckApp,
              isArabic: true,
              titleOverride: s.repDeviceCheckTitle,
              subtitleOverride: s.repDeviceCheckRetry,
              onPrimary: () => taps++,
            ),
            child: const Text('open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    expect(find.text('حدّث الصفحة'), findsNothing);
    await tester.tap(find.text('حاول مرة أخرى'));
    await tester.pumpAndSettle();
    expect(taps, 1);
  });

  test('the button runs the same scan, with a new token unless the last one was still coming (TAG-373)', () {
    final src = File(
      'lib/features/client_portal/presentation/client_receipt_upload_screen.dart',
    ).readAsStringSync();
    expect(src, contains('_forceDeviceCheck = !(_appCheckProblem?.isUnanswered ?? false);\n                _submitAndValidateReceipt();'));
    expect(src, contains('_checkDevice(forceRefresh: forceDeviceCheck)'));
  });
}
