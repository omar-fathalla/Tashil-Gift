// TAG-231: a phone with no device-check (App Check) token is told to reload
// the page, and an idle page reloads itself, at most once in 10 minutes.
import 'dart:async';

import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/app_check_guard.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/utils/page_session_storage.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// The texts of @firebase/app-check 0.13.1.
const _firstRefusal =
    'AppCheck: 403 error. Attempts allowed again after 01d:00m:00s (appCheck/initial-throttle).';
const _stillBlocked =
    'AppCheck: Requests throttled due to previous 403 error. Attempts allowed again after 23h:59m:00s (appCheck/throttled).';
const _shortThrottle =
    'AppCheck: 401 error. Attempts allowed again after 00m:01s (appCheck/initial-throttle).';
const _recaptcha = 'AppCheck: ReCAPTCHA error. (appCheck/recaptcha-error).';

class _MemoryStorage extends PageSessionStorage {
  final values = <String, String>{};
  @override
  String? read(String key) => values[key];
  @override
  void write(String key, String value) => values[key] = value;
}

class _RefusingStorage extends PageSessionStorage {
  @override
  String? read(String key) => null;
  @override
  void write(String key, String value) {}
}

/// A guard whose requests answer [answers] in order (a String throws, null is
/// a token), recording forceRefresh and the waits.
class _Fake {
  _Fake(this.answers);
  final List<String?> answers;
  final forced = <bool>[];
  final waits = <Duration>[];
  late final guard = AppCheckGuard(
    getToken: (force) async {
      final a = answers[forced.length.clamp(0, answers.length - 1)];
      forced.add(force);
      if (a != null) throw Exception(a);
      return 'secret-token';
    },
    wait: (d) async => waits.add(d),
  );
}

void main() {
  group('AppCheckProblem', () {
    test('403 blocks until a reload, other statuses do not', () {
      expect(AppCheckProblem.of(Exception(_firstRefusal)).blockedUntilReload, isTrue);
      expect(AppCheckProblem.of(Exception(_stillBlocked)).blockedUntilReload, isTrue);
      expect(AppCheckProblem.of(Exception(_shortThrottle)).blockedUntilReload, isFalse);
      expect(AppCheckProblem.of(Exception(_recaptcha)).blockedUntilReload, isFalse);
    });

    test('log codes name the real error', () {
      String code(Object e) => AppCheckProblem.of(e).logCode;
      expect(code(Exception(_firstRefusal)), 'appcheck:initial-throttle:403');
      expect(code(Exception(_stillBlocked)), 'appcheck:throttled:403');
      expect(code(Exception(_shortThrottle)), 'appcheck:initial-throttle:401');
      expect(code(Exception(_recaptcha)), 'appcheck:recaptcha-error');
      expect(code(TimeoutException('x')), 'appcheck:timeout');
      expect(code(Exception('boom')), 'appcheck:unknown');
    });
  });

  group('AppCheckGuard', () {
    test('a stored token needs one request and no refresh', () async {
      final f = _Fake([null]);
      expect(await f.guard.ensureToken(), isNull);
      expect(f.forced, [false]);
    });

    test('blocked until a reload: no second request', () async {
      final f = _Fake([_stillBlocked, null]);
      expect((await f.guard.ensureToken())!.logCode, 'appcheck:throttled:403');
      expect(f.forced, [false]);
      expect(f.waits, isEmpty);
    });

    test('a short throttle waits, then forces one more request', () async {
      final f = _Fake([_shortThrottle, null]);
      expect(await f.guard.ensureToken(), isNull);
      expect(f.forced, [false, true]);
      expect(f.waits, hasLength(1));
    });

    test('a reCAPTCHA error gets exactly one more request', () async {
      final f = _Fake([_recaptcha]);
      expect((await f.guard.ensureToken())!.code, 'recaptcha-error');
      expect(f.forced, [false, true]);
      expect(f.waits, isEmpty);
    });

    test('after a server refusal the first request is already forced', () async {
      final f = _Fake([null]);
      await f.guard.ensureToken(forceRefresh: true);
      expect(f.forced, [true]);
    });

    test('a request that never answers ends at the limit, once', () async {
      var calls = 0;
      final guard = AppCheckGuard(
        getToken: (_) {
          calls++;
          return Completer<String?>().future;
        },
        limit: const Duration(milliseconds: 10),
      );
      expect((await guard.ensureToken())!.code, 'timeout');
      expect(calls, 1);
    });
  });

  group('DeviceCheckReload', () {
    test('automatic: once, then again only after 10 minutes', () {
      var now = DateTime(2026, 12, 27, 12);
      var reloads = 0;
      final r = DeviceCheckReload(
        storage: _MemoryStorage(),
        now: () => now,
        reload: () => reloads++,
      );
      expect(r.reloadAutomatically(), isTrue);
      now = now.add(const Duration(minutes: 9));
      expect(r.reloadAutomatically(), isFalse);
      now = now.add(const Duration(minutes: 1));
      expect(r.reloadAutomatically(), isTrue);
      expect(reloads, 2);
    });

    test('automatic: never without a memory of the last one', () {
      var reloads = 0;
      final r = DeviceCheckReload(
        storage: _RefusingStorage(),
        reload: () => reloads++,
      );
      expect(r.reloadAutomatically(), isFalse);
      expect(reloads, 0);
      r.reload(); // the button still works
      expect(reloads, 1);
    });

    test('the button stops an automatic reload right after it', () {
      final r = DeviceCheckReload(storage: _MemoryStorage(), reload: () {});
      expect(r.reloadedRecently, isFalse);
      r.reload();
      expect(r.reloadedRecently, isTrue);
      expect(r.reloadAutomatically(), isFalse);
    });
  });

  group('dialog', () {
    test('only the device check reloads the page', () {
      expect(
        [
          for (final e in receiptIssueSpecs.entries)
            if (e.value.action == ReceiptIssueAction.reloadPage) e.key,
        ],
        [ReceiptIssueKind.appCheck],
      );
    });

    testWidgets('«حدّث الصفحة» runs the reload', (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => showReceiptIssueDialog(
                context: context,
                kind: ReceiptIssueKind.appCheck,
                isArabic: true,
                onPrimary: () => taps++,
              ),
              child: const Text('open'),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.textContaining('صوّر الفاتورة تاني'), findsOneWidget);
      expect(find.text('حاول مرة أخرى'), findsNothing);
      await tester.tap(find.text('حدّث الصفحة'));
      await tester.pumpAndSettle();
      expect(taps, 1);
    });

    test('after a reload the hint suggests another connection', () {
      expect(deviceCheckRepeatedHint(isArabic: true), contains('باقة الموبايل'));
      expect(deviceCheckRepeatedHint(isArabic: false), contains('mobile data'));
    });
  });

  group('idle page', () {
    late int reloads;

    Future<void> pumpPage(
      WidgetTester tester, {
      required List<String?> answers,
      bool preview = false,
      Map<String, Object> prefs = const {},
      Future<String?> Function(bool)? getToken,
    }) async {
      SharedPreferences.setMockInitialValues(prefs);
      reloads = 0;
      ClientReceiptUploadScreen.debugAppCheckGuard = getToken == null
          ? _Fake(answers).guard
          : AppCheckGuard(getToken: getToken);
      ClientReceiptUploadScreen.debugDeviceCheckReload = DeviceCheckReload(
        storage: _MemoryStorage(),
        reload: () => reloads++,
      );
      addTearDown(() {
        ClientReceiptUploadScreen.debugAppCheckGuard = null;
        ClientReceiptUploadScreen.debugDeviceCheckReload = null;
      });
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [localeProvider.overrideWith((ref) => const Locale('ar'))],
          child: MaterialApp(
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: ClientReceiptUploadScreen(
              isPortalPreview: preview,
              event: EventModel(
                id: 'evt-231',
                eventName: 'حملة التجربة',
                welcomeTitle: '',
                welcomeMessage: '',
                targetCompany: 'DevCo',
                companyLogoUrl: '',
                minimumSpend: 100,
                termsAndConditions: '',
                gameType: 'wheel',
                allocatedPrizes: const [],
                createdAt: DateTime(2026, 12, 1),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('blocked: reloads once', (tester) async {
      await pumpPage(tester, answers: [_firstRefusal]);
      expect(reloads, 1);
    });

    testWidgets('with a token, or another error: stays', (tester) async {
      await pumpPage(tester, answers: [null]);
      expect(reloads, 0);
      await tester.pumpWidget(const SizedBox());
      await pumpPage(tester, answers: [_recaptcha]);
      expect(reloads, 0);
    });

    testWidgets('a name typed while the check runs: stays', (tester) async {
      final answer = Completer<String?>();
      await pumpPage(tester, answers: const [], getToken: (_) => answer.future);
      await tester.enterText(
        find.byKey(const ValueKey(E2eIds.promoterCustomerName)),
        'عميل',
      );
      answer.completeError(Exception(_firstRefusal));
      await tester.pump(const Duration(milliseconds: 500));
      expect(reloads, 0);
    });

    testWidgets('the brand portal preview never checks', (tester) async {
      await pumpPage(tester, answers: [_firstRefusal], preview: true);
      expect(reloads, 0);
    });
  });
}
