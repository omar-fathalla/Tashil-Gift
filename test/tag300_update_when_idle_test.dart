// TAG-300: the rep page updates to a new version when the rep comes back to it
// or starts a new receipt, and never while it holds work.
import 'dart:async';
import 'dart:convert';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/design/app_localizations.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/update/app_update_checker.dart';
import 'package:al_mraay/core/utils/browser_online.dart';
import 'package:al_mraay/core/utils/rep_customer_draft.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/domain/rep_queue.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// ignore: depend_on_referenced_packages
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _newer = '{"version":"99.0.0","build_number":"9999"}';
const _newerId = '99.0.0+9999';
const _draftKey = 'rep_customer_draft_v1:event:evt-300';
final _photo = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);
final _s = AppStrings('ar');

class _Server {
  int requests = 0;
  int reloads = 0;
  DateTime now = DateTime(2026, 12, 30, 9);
  Future<http.Response> Function() answer = () async =>
      http.Response(_newer, 200);

  late final checker = AppUpdateChecker(
    messengerKey: GlobalKey<ScaffoldMessengerState>(),
    client: MockClient((_) {
      requests++;
      return answer();
    }),
    reload: () => reloads++,
    now: () => now,
  );
}

class _Camera extends ImagePickerPlatform {
  int opened = 0;
  Completer<XFile?>? open;
  @override
  Future<XFile?> getImageFromSource({
    required ImageSource source,
    ImagePickerOptions options = const ImagePickerOptions(),
  }) async {
    opened++;
    return open?.future;
  }
}

class _Queue extends ChangeNotifier implements RepQueue {
  @override
  final ValueNotifier<RepOpenedReceipt?> opened = ValueNotifier(null);
  @override
  final ValueNotifier<RepRetake?> retake = ValueNotifier(null);
  @override
  bool get offline => false;
  @override
  bool get offersToKeep => false;
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  late _Server server;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    UpdatePromptGuard.resetForTest();
    server = _Server();
  });
  tearDown(() {
    server.checker.dispose();
    AppUpdateChecker.current = null;
    browserOnline.value = true;
  });

  Future<String?> attempt() async =>
      (await SharedPreferences.getInstance()).getString(kForcedReloadKey);

  group('checker', () {
    testWidgets('busy after the answer: nothing written, then one reload', (
      tester,
    ) async {
      final answer = Completer<http.Response>();
      server.answer = () => answer.future;
      final check = server.checker.check();
      await tester.pump();
      UpdatePromptGuard.begin(); // a scan starts while the request runs
      answer.complete(http.Response(_newer, 200));
      await check;
      expect(server.reloads, 0);
      expect(await attempt(), isNull);

      await tester.pump(const Duration(seconds: 20));
      expect(server.reloads, 0);
      expect(await attempt(), isNull);

      UpdatePromptGuard.end();
      await tester.pump(AppUpdateChecker.idleRetry);
      expect(server.reloads, 1);
      expect(await attempt(), startsWith('$_newerId|'));
      await tester.pump(const Duration(minutes: 5));
      await server.checker.check();
      expect(server.reloads, 1);
      expect(server.requests, 1);
    });

    test('a registered page holds the reload until it is idle or gone', () async {
      var idle = false;
      final unregister = server.checker.registerIdleCheck(() => idle);
      await server.checker.check();
      await server.checker.checkNow();
      expect(server.reloads, 0);
      expect(server.requests, 1, reason: 'the known version needs no request');
      unregister();
      await server.checker.checkNow();
      expect(server.reloads, 1);
    });

    test('work that starts while the page saves: no reload', () async {
      var idle = true;
      server.checker.registerIdleCheck(
        () => idle,
        beforeReload: () async {
          idle = false;
          return true;
        },
      );
      await server.checker.check();
      expect(server.reloads, 0);
      expect(await attempt(), isNull);
    });

    test('work that could not be saved: no reload', () async {
      server.checker.registerIdleCheck(
        () => true,
        beforeReload: () async => false,
      );
      await server.checker.check();
      expect(server.reloads, 0);
      expect(await attempt(), isNull);
    });

    test('at most one request in 60 seconds', () async {
      server.answer = () async => http.Response('{}', 200);
      await server.checker.checkNow();
      server.now = server.now.add(const Duration(seconds: 59));
      await server.checker.checkNow();
      expect(server.requests, 1);
      server.now = server.now.add(const Duration(seconds: 1));
      await server.checker.checkNow();
      expect(server.requests, 2);
    });

    testWidgets('the same version is not tried again for 30 minutes', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({
        kForcedReloadKey:
            '$_newerId|${server.now.subtract(const Duration(minutes: 29)).millisecondsSinceEpoch}',
      });
      await server.checker.check();
      expect(server.checker.reloadReady, isFalse);
      expect(server.reloads, 0);
      server.now = server.now.add(const Duration(minutes: 1));
      await server.checker.check();
      expect(server.reloads, 1);
    });

    test('a failed request changes nothing', () async {
      server.answer = () => throw http.ClientException('no network');
      await server.checker.check();
      expect(server.checker.reloadReady, isFalse);
      expect(server.reloads, 0);
    });

    test('offline: a known version is not loaded', () async {
      server.checker.registerIdleCheck(() => false);
      await server.checker.check();
      expect(server.checker.reloadReady, isTrue);
      browserOnline.value = false;
      expect(server.checker.reloadReady, isFalse);
    });
  });

  group('rep page', () {
    late _Camera camera;

    Future<void> pumpPage(
      WidgetTester tester, {
      RepAppHost? appHost,
      bool preview = false,
    }) async {
      AppUpdateChecker.current = server.checker;
      camera = _Camera();
      ImagePickerPlatform.instance = camera;
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [localeProvider.overrideWith((ref) => const Locale('ar'))],
          child: MaterialApp(
            scaffoldMessengerKey: server.checker.messengerKey,
            locale: const Locale('ar'),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              WesternDigitsMaterialLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: ClientReceiptUploadScreen(
              isPortalPreview: preview,
              appHost: appHost,
              event: EventModel(
                id: 'evt-300',
                eventName: 'حملة التجربة',
                welcomeTitle: '',
                welcomeMessage: '',
                targetCompany: 'DevCo',
                companySlug: 'devco',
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

    RepReceiptCaptureView view(WidgetTester tester) =>
        tester.widget(find.byType(RepReceiptCaptureView));

    Future<void> comeBack(WidgetTester tester) async {
      for (final s in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(s);
      }
      await tester.pump();
      await tester.pump();
    }

    Future<void> typeCustomer(WidgetTester tester) async {
      await tester.enterText(
        find.byKey(const ValueKey(E2eIds.promoterCustomerName)),
        'منى',
      );
      await tester.enterText(
        find.byKey(const ValueKey(E2eIds.promoterCustomerPhone)),
        '01000000000',
      );
      await tester.pump();
    }

    Future<void> tapCamera(WidgetTester tester) async {
      view(tester).onCamera();
      await tester.pump();
      await tester.pump();
    }

    testWidgets('coming back to an empty page updates it', (tester) async {
      await pumpPage(tester);
      expect(server.requests, 0);
      await comeBack(tester);
      expect(server.requests, 1);
      expect(server.reloads, 1);
    });

    testWidgets('typing asks early; the first photo saves, then updates', (
      tester,
    ) async {
      await pumpPage(tester);
      await typeCustomer(tester);
      expect(server.requests, 1);
      expect(server.reloads, 0, reason: 'not under the rep\'s fingers');

      await tapCamera(tester);
      expect(server.reloads, 1);
      expect(camera.opened, 0);
      expect(find.text(_s.updatingPageNotice), findsOneWidget);
      final draft = await RepCustomerDraftStore().load(_draftKey);
      expect((draft?.name, draft?.phone), ('منى', '01000000000'));

      await tapCamera(tester);
      expect(camera.opened, 0, reason: 'the page is on its way out');
      await tester.pump(const Duration(seconds: 11));
      await tapCamera(tester);
      expect(camera.opened, 1, reason: 'the reload never came');
    });

    testWidgets('a customer left typed for 30 seconds is saved, then updated', (
      tester,
    ) async {
      await pumpPage(tester);
      await typeCustomer(tester);
      await tester.pump(const Duration(seconds: 25));
      expect(server.reloads, 0);
      await tester.pump(const Duration(seconds: 10));
      expect(server.reloads, 1);
      expect(await RepCustomerDraftStore().load(_draftKey), isNotNull);
    });

    testWidgets('no newer version known, or tried recently: camera opens', (
      tester,
    ) async {
      server.answer = () => throw http.ClientException('no network');
      await pumpPage(tester);
      await typeCustomer(tester);
      await tapCamera(tester);
      expect(camera.opened, 1);

      server.answer = () async => http.Response(_newer, 200);
      (await SharedPreferences.getInstance()).setString(
        kForcedReloadKey,
        '$_newerId|${server.now.millisecondsSinceEpoch}',
      );
      await server.checker.check();
      await tapCamera(tester);
      expect(camera.opened, 2);
      expect(server.reloads, 0);
    });

    testWidgets('camera open: no update until it closes', (tester) async {
      await pumpPage(tester);
      camera.open = Completer();
      await tapCamera(tester);
      expect(camera.opened, 1);
      await comeBack(tester);
      await tester.pump(const Duration(minutes: 1));
      expect(server.requests, 1);
      expect(server.reloads, 0);
      camera.open!.complete(null);
      await tester.pump(AppUpdateChecker.idleRetry);
      expect(server.reloads, 1);
    });

    testWidgets('a dialog or a game on top, or a scan: no update', (
      tester,
    ) async {
      await pumpPage(tester);
      final context = tester.element(find.byType(ClientReceiptUploadScreen));
      unawaited(
        Navigator.of(context).push(
          MaterialPageRoute<void>(builder: (_) => const Scaffold()),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await comeBack(tester);
      await tester.pump(const Duration(minutes: 1));
      expect(server.requests, 1);
      expect(server.reloads, 0);

      UpdatePromptGuard.begin();
      Navigator.of(context).pop();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(minutes: 1));
      expect(server.reloads, 0);

      UpdatePromptGuard.end();
      await tester.pump(AppUpdateChecker.idleRetry);
      expect(server.reloads, 1);
    });

    testWidgets('a photo taken: no update, and the second part opens the camera', (
      tester,
    ) async {
      await pumpPage(tester);
      camera.open = Completer()
        ..complete(XFile.fromData(_photo, name: 'r.png'));
      await tapCamera(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(view(tester).partCount, 1);
      await comeBack(tester);
      await tester.pump(const Duration(minutes: 1));
      expect(server.requests, 1);
      expect(server.reloads, 0);

      final add = find.textContaining(_s.addNextReceiptPartBtn).first;
      await tester.ensureVisible(add);
      await tester.tap(add);
      await tester.pumpAndSettle();
      await tester.tap(find.text(_s.captureNextPartCamera));
      await tester.pump(const Duration(seconds: 1));
      expect(camera.opened, 2);
      expect(server.reloads, 0);
      server.checker.dispose();
    });

    testWidgets('the banner button: not over a photo, and saves the customer', (
      tester,
    ) async {
      await pumpPage(tester);
      // Tried a minute ago, so the banner shows instead of a reload.
      SharedPreferences.setMockInitialValues({
        kForcedReloadKey: '$_newerId|${server.now.millisecondsSinceEpoch}',
      });
      camera.open = Completer()
        ..complete(XFile.fromData(_photo, name: 'r.png'));
      await tapCamera(tester);
      await tester.pump(const Duration(seconds: 1));
      expect(view(tester).partCount, 1);

      Future<void> pressUpdate() async {
        await server.checker.check();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));
        tester
            .widget<SnackBarAction>(
              find.widgetWithText(SnackBarAction, 'تحديث'),
            )
            .onPressed();
        await tester.pump();
        await tester.pump();
      }

      await pressUpdate();
      expect(server.reloads, 0);
      expect(view(tester).partCount, 1);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(kUpdateHandledVersionKey), isNull);

      // An empty page with a customer typed a while ago.
      server.checker.messengerKey.currentState!.clearSnackBars();
      await tester.pumpWidget(const SizedBox());
      await pumpPage(tester);
      await typeCustomer(tester);
      await tester.pump(const Duration(seconds: 31));
      await pressUpdate();
      expect(server.reloads, 1);
      expect(
        (await RepCustomerDraftStore().load(_draftKey))?.phone,
        '01000000000',
      );
    });

    testWidgets('a retake from the queue always opens the camera', (
      tester,
    ) async {
      final queue = _Queue();
      await pumpPage(tester, appHost: RepAppHost(
          onLoadState: (_) {},
          onChangeCompany: () {},
          queue: queue,
        ));
      // Known, and allowed: only the retake itself keeps the page here.
      server.checker.registerIdleCheck(() => false);
      await server.checker.check();
      expect(server.checker.reloadReady, isTrue);
      queue.retake.value = const RepRetake(
        companySlug: 'devco',
        name: 'منى',
        phone: '01000000000',
      );
      await tester.pump();
      await tester.pump();
      expect(camera.opened, 1);
      expect(server.reloads, 0);
      server.checker.dispose();
    });

    testWidgets('TAG-337: a closed page is not busy for the app', (
      tester,
    ) async {
      final page = RepPageProbe();
      await pumpPage(tester, appHost: RepAppHost(
          onLoadState: (_) {},
          onChangeCompany: () {},
          page: page,
        ));
      await typeCustomer(tester);
      expect(page.mayClose, isFalse);
      await tester.pumpWidget(const SizedBox());
      expect(page.mayClose, isTrue);
      server.checker.dispose();
    });

    testWidgets('the portal preview and a closed page do not take part', (
      tester,
    ) async {
      await pumpPage(tester, preview: true);
      await comeBack(tester);
      expect(server.requests, 0);
      await tester.pumpWidget(const SizedBox());
      await pumpPage(tester);
      await tester.pumpWidget(const SizedBox());
      await comeBack(tester);
      expect(server.requests, 0);
      await server.checker.check();
      expect(server.reloads, 1, reason: 'a closed page holds nothing back');
    });
  });
}
