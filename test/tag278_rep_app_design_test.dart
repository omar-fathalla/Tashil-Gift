// TAG-278: the rep app's own look: header, menu, full-height home, balance page
// and chances card. The web link keeps its look.
import 'dart:io';

import 'package:al_mraay/core/constants/country_currency_config.dart';
import 'package:al_mraay/core/constants/app_version_config.dart';
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/core/utils/firestore_same_data.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_stock.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_brief_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_stock_page.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_receipt_capture_view.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/games/presentation/choose_gift_screen.dart';
import 'package:al_mraay/features/games/presentation/scratch_card_screen.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/games/presentation/widgets/chances_card.dart';
import 'package:al_mraay/features/games/presentation/winner_celebration_dialog.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:cloud_firestore/cloud_firestore.dart' show Timestamp;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _mini = PortalBranchOption(id: 'b2', name: 'سموحة ميني');
const _smouha = PortalBranchOption(id: 'b1', name: 'سموحة');

Map<String, dynamic> _row(String branch, String id, String gift, int left, {int total = 100, String type = 'product'}) => {
  'giftId': gift,
  'name': gift,
  'allocatedQuantity': total,
  'remainingQuantity': left,
  'branchName': branch,
  'branchId': id,
  'giftType': type,
};

Map<String, dynamic> _campaign({List<Map<String, dynamic>>? rows, String name = 'مهرجان تجريبي'}) => {
  'eventName': name,
  'targetCompany': 'acme',
  'companySlug': 'acme',
  'isActive': true,
  'isPromoterActive': true,
  'gameType': 'wheel',
  'branchIds': ['b1', 'b2'],
  'branchNames': ['سموحة', 'سموحة ميني'],
  'allocatedPrizes': rows ??
      [
        _row('سموحة', 'b1', 'مج', 7),
        _row('سموحة ميني', 'b2', 'مج', 20),
        _row('سموحة ميني', 'b2', 'فاوتشر 50', 5, type: 'voucher'),
      ],
};

EventModel _event(Map<String, dynamic> m) => EventModel.fromFirestoreMap('Ev1', m);

late FakeFirebaseFirestore _fs;
int _changed = 0;

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 12; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<ProviderContainer> _open(
  WidgetTester t, {
  Size size = const Size(412, 860),
  String lang = 'ar',
  bool dark = false,
  double text = 1,
  bool app = true,
  bool still = false,
  PortalBranchOption? branch = _mini,
  Map<String, dynamic>? campaign,
  Widget? home,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  if (still) {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  _changed = 0;
  _fs = FakeFirebaseFirestore();
  final data = campaign ?? _campaign();
  await _fs.collection('events').doc('Ev1').set(data);
  if (branch != null) {
    final events = [_event(data)];
    await RepBranchStore().save(branch, RepBranchStore.indexFor(events), events);
  }
  final container = ProviderContainer(
    overrides: [
      firestoreProvider.overrideWithValue(_fs),
      firebaseAuthProvider.overrideWithValue(
        MockFirebaseAuth(signedIn: true, mockUser: MockUser(isAnonymous: true, uid: 'rep')),
      ),
      if (dark) themeModeProvider.overrideWith((_) => ThemeMode.dark),
    ],
  );
  addTearDown(container.dispose);
  container.read(localeProvider.notifier).state = Locale(lang);
  final screen = home ??
      ClientReceiptUploadScreen(
        companySlug: 'acme',
        appHost: app
            ? RepAppHost(onLoadState: (_) {}, onChangeCompany: () => _changed++)
            : null,
      );
  await t.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: app
          ? RepApp(home: screen)
          : MaterialApp(
              builder: (_, c) => Directionality(textDirection: TextDirection.rtl, child: c!),
              home: screen,
            ),
    ),
  );
  await _settle(t);
  return container;
}

Finder _key(String id) => find.byKey(ValueKey(id));

Future<void> _menu(WidgetTester t, [String? item]) async {
  await t.tap(_key(E2eIds.repMenu));
  await _settle(t);
  if (item != null) {
    await t.tap(_key(item));
    await _settle(t);
  }
}

void main() {
  // The test font is about twice as wide as Cairo; the layout checks need the
  // real widths.
  setUpAll(() async {
    final bytes = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final weight in ['regular', '500', '600', '700', '800', '900']) {
      await (FontLoader('Cairo_$weight')..addFont(Future.value(ByteData.sublistView(bytes)))).load();
    }
  });
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('home', () {
    for (final (size, lang, dark, text) in [
      (const Size(360, 640), 'ar', false, 1.0),
      (const Size(360, 640), 'en', true, 2.0),
      (const Size(412, 860), 'ar', true, 1.0),
      (const Size(412, 960), 'hi', false, 1.3),
      (const Size(800, 1280), 'ar', false, 1.0),
    ]) {
      testWidgets('fits $size $lang dark=$dark text=$text', (t) async {
        await _open(t, size: size, lang: lang, dark: dark, text: text);
        expect(t.takeException(), isNull);
        await t.scrollUntilVisible(_key(E2eIds.repCamera), 200, scrollable: find.byType(Scrollable).first);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('the camera fills the phone, no web buttons', (t) async {
      await _open(t);
      final gallery = t.getRect(find.text('المعرض'));
      expect(gallery.bottom, inInclusiveRange(800, 860));
      expect(t.getSize(_key(E2eIds.repCamera)).height, greaterThan(200));
      for (final id in [E2eIds.promoterBrief, E2eIds.promoterGiftBalance, E2eIds.promoterInvoices, E2eIds.promoterBranch]) {
        expect(_key(id), findsNothing, reason: id);
      }
      // The header says the branch.
      expect(find.text('سموحة ميني'), findsOneWidget);
    });

    testWidgets('the page ends above the gesture bar', (t) async {
      await _open(t);
      t.view.padding = const FakeViewPadding(bottom: 48);
      t.view.viewPadding = const FakeViewPadding(bottom: 48);
      await _settle(t);
      final page = find.descendant(
        of: find.byType(RepReceiptCaptureView),
        matching: find.byType(CustomScrollView),
      );
      expect(t.getRect(page).bottom, 860 - 48);
    });

    testWidgets('with animations removed everything is there at once', (t) async {
      await _open(t, still: true);
      final camera = find.ancestor(of: _key(E2eIds.repCamera), matching: find.byType(Opacity));
      expect(t.widget<Opacity>(camera.first).opacity, 1);
    });

    testWidgets('the web link keeps its buttons and its header', (t) async {
      await _open(t, app: false);
      for (final id in [E2eIds.promoterBrief, E2eIds.promoterGiftBalance, E2eIds.promoterInvoices, E2eIds.promoterBranch]) {
        expect(_key(id), findsOneWidget, reason: id);
      }
      expect(_key(E2eIds.repMenu), findsNothing);
      expect(_key(E2eIds.repCamera), findsNothing);
    });
  });

  group('menu', () {
    testWidgets('back closes the menu, not the app', (t) async {
      final handled = <bool>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method == 'SystemNavigator.setFrameworkHandlesBack') handled.add(c.arguments as bool);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await _open(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await _menu(t);
      expect(handled.last, isTrue, reason: 'Android 13+ asks the app only after this');
      expect(await t.binding.handlePopRoute(), isTrue);
      await _settle(t);
      expect(_key(E2eIds.repChangeCompany), findsNothing);
      expect(find.byType(ClientReceiptUploadScreen), findsOneWidget);
      expect(handled.last, isFalse);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    // TAG-288
    testWidgets('back closes the open offers menu, not the app', (t) async {
      final handled = <bool>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method == 'SystemNavigator.setFrameworkHandlesBack') handled.add(c.arguments as bool);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await _open(t);
      await _fs.collection('events').doc('Ev2').set(_campaign(name: 'عرض تاني'));
      await _settle(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final picker = find.byWidgetPredicate((w) => w.runtimeType.toString() == 'DropdownMenu<String>');
      final offer = find.text('عرض تاني').hitTestable();
      expect(picker, findsOneWidget);

      for (var i = 0; i < 2; i++) {
        await t.tap(picker);
        await _settle(t);
        expect(offer, findsWidgets);
        expect(handled.last, isTrue, reason: 'Android 13+ asks the app only after this');
        expect(await t.binding.handlePopRoute(), isTrue);
        await _settle(t);
        expect(offer, findsNothing);
        expect(find.byType(ClientReceiptUploadScreen), findsOneWidget);
        expect(handled.last, isFalse, reason: 'the next back leaves the app');
      }

      // Choosing an offer closes the menu too.
      await t.tap(picker);
      await _settle(t);
      await t.tap(offer.last);
      await _settle(t);
      expect(handled.last, isFalse);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    // TAG-288: with gesture navigation the swipe's first touch lands on the
    // page and closes the menu before the back itself arrives.
    testWidgets('a back swipe from the edge closes the open offers menu, not the app', (t) async {
      final handled = <bool>[];
      t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
        if (c.method == 'SystemNavigator.setFrameworkHandlesBack') handled.add(c.arguments as bool);
        return null;
      });
      addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
      await _open(t);
      await _fs.collection('events').doc('Ev2').set(_campaign(name: 'عرض تاني'));
      await _settle(t);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final picker = find.byWidgetPredicate((w) => w.runtimeType.toString() == 'DropdownMenu<String>');
      final offer = find.text('عرض تاني').hitTestable();
      const edge = Offset(2, 40);

      Future<TestGesture> openThenTouchTheEdge() async {
        await t.tap(picker);
        await _settle(t);
        expect(offer, findsWidgets);
        handled.clear();
        final touch = await t.startGesture(edge);
        await _settle(t);
        expect(offer, findsNothing, reason: 'the touch alone closes the menu');
        expect(handled, isNot(contains(false)), reason: 'back is still ours while the finger is down');
        return touch;
      }

      // Android cancels the touch when it takes it for a swipe; back follows.
      await (await openThenTouchTheEdge()).cancel();
      await _settle(t);
      expect(handled, isNot(contains(false)));
      expect(await t.binding.handlePopRoute(), isTrue);
      await _settle(t);
      expect(find.byType(ClientReceiptUploadScreen), findsOneWidget);
      expect(handled.last, isFalse, reason: 'the next back leaves the app');

      // A plain tap beside the menu: the next back leaves the app at once.
      await (await openThenTouchTheEdge()).up();
      await _settle(t);
      expect(handled.last, isFalse);

      // A swipe the rep gave up on: any later touch lets back go again.
      await (await openThenTouchTheEdge()).cancel();
      await _settle(t);
      await t.tapAt(edge);
      await _settle(t);
      expect(handled.last, isFalse);
    }, variant: TargetPlatformVariant.only(TargetPlatform.android));

    testWidgets('web: the offers menu adds no back handling', (t) async {
      await _open(t, app: false);
      await _fs.collection('events').doc('Ev2').set(_campaign(name: 'عرض تاني'));
      await _settle(t);
      final icon = find.byIcon(Icons.layers_rounded);
      expect(icon, findsOneWidget);
      final menu = find.byWidgetPredicate((w) => w.runtimeType.toString() == 'DropdownMenu<String>');
      expect(find.descendant(of: menu, matching: find.byWidgetPredicate((w) => w is PopScope)), findsNothing);
    });

    testWidgets('on the right in Arabic, on the left in English', (t) async {
      await _open(t);
      expect(t.getCenter(_key(E2eIds.repMenu)).dx, greaterThan(300));
      await _menu(t);
      expect(t.getRect(find.byType(Drawer)).right, 412);
      await _open(t, lang: 'en');
      expect(t.getCenter(_key(E2eIds.repMenu)).dx, lessThan(100));
    });

    testWidgets('opens the guide, without its own gift and receipt buttons', (t) async {
      await _open(t);
      await _menu(t, E2eIds.promoterBrief);
      expect(find.byType(CampaignBriefDialog), findsOneWidget);
      expect(find.byType(Drawer), findsNothing);
      expect(find.text('أرصدة الهدايا والفواتير'), findsNothing);
      expect(t.takeException(), isNull);
    });

    testWidgets('opens the receipts log on the own branch, no other to pick', (t) async {
      await _open(t);
      await _menu(t, E2eIds.promoterInvoices);
      expect(find.byType(PromoterInvoicesDialog), findsOneWidget);
      expect(find.text('سجل الفواتير'), findsWidgets);
      expect(find.text('كل الفروع'), findsNothing);
      expect(find.text('سموحة'), findsNothing);
      expect(t.takeException(), isNull);
    });

    for (final lang in ['ar', 'en', 'hi']) {
      testWidgets('TAG-296: back leaves the app after a touch on the menu side ($lang)', (t) async {
        final handled = <bool>[];
        t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (c) async {
          if (c.method == 'SystemNavigator.setFrameworkHandlesBack') handled.add(c.arguments as bool);
          return null;
        });
        addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
        await _open(t, lang: lang);
        t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
        final edge = Offset(lang == 'ar' ? 410 : 2, 400);
        final inward = Offset(lang == 'ar' ? -300 : 300, 0);

        // Android takes the swipe over after the first moves, and sends "back"
        // when the finger leaves: the menu must not have started to open.
        final touch = await t.startGesture(edge);
        for (var i = 0; i < 4; i++) {
          await touch.moveBy(inward / 20);
          await t.pump(const Duration(milliseconds: 16));
        }
        await touch.cancel();
        await t.pump(const Duration(milliseconds: 16));
        expect(handled.lastOrNull ?? false, isFalse);
        expect(await t.binding.handlePopRoute(), isFalse, reason: 'back leaves the app');

        await t.dragFrom(edge, inward);
        await _settle(t);
        expect(find.byType(Drawer), findsNothing);

        // The button opens the menu, and a swipe still closes it.
        await _menu(t);
        expect(find.byType(Drawer), findsOneWidget);
        await t.drag(find.byType(Drawer), -inward);
        await _settle(t);
        expect(find.byType(Drawer), findsNothing);
        expect(find.byType(ClientReceiptUploadScreen), findsOneWidget);
      }, variant: TargetPlatformVariant.only(TargetPlatform.android));
    }

    testWidgets('changing the branch asks only when something is typed', (t) async {
      await _open(t);
      await _menu(t, E2eIds.repChangeCompany);
      expect(_changed, 1);
      await _open(t);
      await t.enterText(_key(E2eIds.promoterCustomerName), 'منى');
      await _menu(t, E2eIds.repChangeCompany);
      expect(_changed, 0);
      expect(find.text('تغيّر الفرع؟'), findsOneWidget);
    });

    for (final (size, lang) in const [(Size(412, 860), 'ar'), (Size(360, 640), 'en'), (Size(320, 480), 'hi')]) {
      testWidgets('TAG-283: the version stays at the bottom at $size in $lang', (t) async {
        await _open(t, size: size, lang: lang, text: size.width < 400 ? 1.5 : 1);
        await _menu(t);
        final version = find.text(AppVersionConfig.versionDisplay);
        final bottom = t.getRect(version).bottom;
        expect(size.height - bottom, inInclusiveRange(0, 24));
        expect(t.renderObject<RenderParagraph>(version).didExceedMaxLines, isFalse);
        final list = find.descendant(of: find.byType(Drawer), matching: find.byType(Scrollable)).first;
        await t.scrollUntilVisible(find.byIcon(Icons.settings_outlined), 80, scrollable: list);
        await t.tap(find.byIcon(Icons.settings_outlined));
        await _settle(t);
        await t.drag(list, const Offset(0, -600));
        await _settle(t);
        expect(version, findsOneWidget);
        expect(t.getRect(version).bottom, bottom);
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('settings: dark mode and language', (t) async {
      final c = await _open(t);
      await _menu(t);
      await t.tap(find.text('الإعدادات'));
      await _settle(t);
      await t.tap(find.text('الوضع الداكن'));
      await _settle(t);
      expect(c.read(themeModeProvider), ThemeMode.dark);
      expect(find.text('الإصدار'), findsNothing);
      expect(find.text('English'), findsNothing, reason: 'TAG-314: one line until it is tapped');
      await t.tap(_key(E2eIds.repCountry));
      await _settle(t);
      await t.tap(find.textContaining('السعودية').last);
      await _settle(t);
      expect(c.read(activeCountryProvider).code, 'SA');
      await t.tap(_key(E2eIds.repLanguage));
      await _settle(t);
      await t.tap(find.text('English'));
      await _settle(t);
      expect(c.read(localeProvider).languageCode, 'en');
      expect(find.text('Change branch'), findsOneWidget);
    });
  });

  group('balance', () {
    testWidgets('own branch only, and it follows the campaign', (t) async {
      await _open(t);
      await _menu(t, E2eIds.promoterGiftBalance);
      expect(find.byType(RepStockPage), findsOneWidget);
      expect(find.text('25 هدية'), findsOneWidget);
      expect(find.text('20'), findsOneWidget);
      expect(find.text('7'), findsNothing);
      await _fs.collection('events').doc('Ev1').update({
        'allocatedPrizes': [_row('سموحة ميني', 'b2', 'مج', 19)],
      });
      await _settle(t);
      expect(find.text('19'), findsOneWidget);
      expect(t.takeException(), isNull);
    });

    testWidgets('saved numbers are named until the server confirms', (t) async {
      final stock = ValueNotifier<RepStockNow>((events: [_event(_campaign())], confirmed: false));
      await _open(
        t,
        size: const Size(360, 640),
        text: 2,
        home: RepStockPage(stock: stock, branch: _mini, index: PortalBranchIndex.build([_event(_campaign())])),
      );
      expect(find.textContaining('أرقام محفوظة'), findsOneWidget);
      stock.value = (events: stock.value.events, confirmed: true);
      await _settle(t);
      expect(find.textContaining('أرقام محفوظة'), findsNothing);
      expect(t.takeException(), isNull);
    });

    RepBranchStock? of(PortalBranchOption b, List<Map<String, dynamic>> rows) =>
        RepBranchStock.of(_event(_campaign(rows: rows)), b);

    test('rows go by id, then by the whole name', () {
      final rows = [
        _row('سموحة', 'b1', 'مج', 7),
        _row('سموحة ميني', '', 'مج', 20),
      ];
      expect(of(_smouha, rows)!.left, 7);
      expect(of(_mini, rows)!.left, 20);
      expect(of(const PortalBranchOption(name: 'سموحة'), rows)!.left, 7);
      // The id wins over a wrong name.
      final renamed = [_row('سموحة ميني', 'b1', 'قلم', 3), _row('سموحة ميني', 'b2', 'مج', 20)];
      expect(of(_smouha, renamed)!.left, 3);
      expect(of(_mini, renamed)!.left, 20);
    });

    test('no rows for the branch is zero, never the general stock', () {
      final rows = [_row('سموحة', 'b1', 'مج', 7), _row('', '', 'مج', 50)];
      expect(of(_mini, rows)!.left, 0);
      expect(of(_mini, rows)!.shared, isFalse);
    });

    test('one shared stock is marked, untracked is null', () {
      final shared = of(_mini, [_row('', '', 'مج', 50)])!;
      expect((shared.shared, shared.left, shared.gifts.length), (true, 50, 1));
      expect(of(_mini, []), isNull);
    });

    test('the page and the rep line never disagree', () {
      final e = _event(_campaign());
      for (final b in [_smouha, _mini]) {
        expect(RepBranchStock.of(e, b)!.left, repBranchUnits(e, b));
      }
    });
  });

  group('chances', () {
    final ar = AppStrings.fromLocale('ar');
    test('titles', () {
      expect(ar.chancesTitle(won: 0, left: 2), 'ليك فرصتين');
      expect(ar.chancesTitle(won: 1, left: 1), 'لسه ليك فرصة تانية');
      expect(ar.chancesTitle(won: 1, left: 2), 'لسه ليك فرصتين');
      expect(ar.chancesTitle(won: 0, left: 5), 'ليك 5 فرص');
    });

    Future<void> card(WidgetTester t, List<String> won, int left) => t.pumpWidget(
      MaterialApp(home: Scaffold(body: ChancesCard(strings: ar, won: won, left: left))),
    );

    testWidgets('one tile per chance; none for one; the gifts for many', (t) async {
      await card(t, const ['مج'], 1);
      expect(find.text('مج'), findsOneWidget);
      expect(find.text('العبها دلوقتي'), findsOneWidget);
      // The server closed the second chance: it is not promised.
      await card(t, const [], 1);
      expect(find.text('الفرصة 1'), findsNothing);
      expect(find.text('ليك فرصة واحدة'), findsOneWidget);
      await card(t, const ['مج', 'قلم'], 3);
      expect(find.text('الفرصة 1'), findsNothing);
      expect(find.text('كسبت: مج + قلم'), findsOneWidget);
    });

    Widget wheel(int chances, List<String> won) => SpinTheWheelScreen(
      totalChances: chances,
      wonPrizes: won,
      eventId: 'Ev1',
      branchId: 'b2',
      transactionId: 'r1',
      prizes: const ['مج', 'قلم', 'كاب'],
    );
    for (final size in const [Size(360, 640), Size(412, 860), Size(780, 360)]) {
      testWidgets('on the wheel at $size', (t) async {
        await _open(t, size: size, home: wheel(2, const []));
        expect(find.byType(ChancesCard), findsOneWidget);
        expect(find.text('ليك فرصتين'), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
    testWidgets('on the scratch and choose games', (t) async {
      await _open(t, home: const ScratchCardScreen(totalChances: 2, isDemo: true));
      expect(find.text('ليك فرصتين'), findsOneWidget);
      expect(t.takeException(), isNull);
      await _open(t, home: const ChooseGiftScreen(totalChances: 2, isDemo: true));
      expect(find.text('ليك فرصتين'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
    testWidgets('one chance keeps the game as it was', (t) async {
      await _open(t, home: wheel(1, const []));
      expect(find.byType(ChancesCard), findsNothing);
    });

    testWidgets('the win message shows the next chance without scrolling', (t) async {
      await _open(
        t,
        home: Builder(
          builder: (c) => TextButton(
            onPressed: () => showWinnerCelebrationDialog(
              context: c,
              prizeName: 'مج',
              remainingChances: 1,
              wonPrizes: const ['مج'],
              onNextCustomer: () {},
              onNextChance: () {},
            ),
            child: const Text('go'),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await _settle(t);
      expect(find.text('لسه ليك فرصة تانية'), findsOneWidget);
      expect(t.getRect(find.text('الفرصة التالية')).bottom, lessThan(860));
      expect(t.takeException(), isNull);
    });

    for (final (lang, text) in [
      ('ar', 'لسه ليك فرصة تانية'),
      ('en', 'You still have 1 more chance'),
      ('hi', 'आपके पास 1 मौका और है'),
    ]) {
      testWidgets('a receipt played in part shows the card ($lang)', (t) async {
        await _open(
          t,
          home: ReceiptIssueDialog(
            kind: ReceiptIssueKind.resumePartial,
            isArabic: lang == 'ar',
            chances: (won: const ['مج'], left: 1, strings: AppStrings.fromLocale(lang)),
          ),
        );
        expect(find.text(text), findsOneWidget);
        expect(t.takeException(), isNull);
      });
    }
  });

  test('a snapshot is new only when its data changed', () {
    Map<String, dynamic> doc(int left) => {
      'at': Timestamp(5, 0),
      'allocatedPrizes': [
        {'name': 'مج', 'remainingQuantity': left},
      ],
    };
    expect(sameFirestoreData(doc(3), doc(3)), isTrue);
    expect(sameFirestoreData(doc(3), doc(2)), isFalse);
    expect(sameFirestoreData(doc(3), null), isFalse);
    expect(sameFirestoreData({'a': null}, {'b': null}), isFalse);
  });

  testWidgets('one campaign link: a changed stock still reaches the page', (t) async {
    await _open(
      t,
      home: ClientReceiptUploadScreen(
        initialEventId: 'Ev1',
        appHost: RepAppHost(onLoadState: (_) {}, onChangeCompany: () {}),
      ),
    );
    await _menu(t, E2eIds.promoterGiftBalance);
    expect(find.text('20'), findsOneWidget);
    await _fs.collection('events').doc('Ev1').update({
      'allocatedPrizes': [_row('سموحة ميني', 'b2', 'مج', 13)],
    });
    await _settle(t);
    expect(find.text('20'), findsNothing);
    expect(find.text('13'), findsOneWidget);
  });

  testWidgets('the app marks its pages; nothing else does', (t) async {
    await _open(t);
    expect(RepAppScope.of(t.element(find.byType(ClientReceiptUploadScreen))), isTrue);
    await _open(t, app: false);
    expect(RepAppScope.of(t.element(find.byType(ClientReceiptUploadScreen))), isFalse);
  });
}
