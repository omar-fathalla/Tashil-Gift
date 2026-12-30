// TAG-110: the delegate's invoices log rebuilt with the M3 kit. These tests
// pin the money paths that must not change with the new layout: the success
// dialog opens exactly one gift screen chosen by the campaign's game type,
// and the recheck action keeps its admin, busy and no-image guards.
import 'package:al_mraay/core/design/app_localizations.dart' show WesternDigitsMaterialLocalizations;
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart' as fl;
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/games/presentation/choose_gift_screen.dart';
import 'package:al_mraay/features/games/presentation/direct_gift_claim_screen.dart';
import 'package:al_mraay/features/games/presentation/scratch_card_screen.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _branch = 'فرع سموحة';

EventModel _event({String gameType = 'wheel', String ladder = 'exclusive'}) => EventModel(
      id: 'ev_tag110',
      eventName: 'حملة الشتاء',
      targetCompany: 'يونيليفر',
      companySlug: 'unilever',
      minimumSpend: 100,
      gameType: gameType,
      spendLadderMode: ladder,
      branchIds: const ['b1'],
      branchNames: const [_branch],
    );

Future<FakeFirebaseFirestore> _db() async {
  final db = FakeFirebaseFirestore();
  final now = Timestamp.fromDate(DateTime.now());
  await db.collection('receipts_transactions').doc('ok1').set({
    'campaignId': 'ev_tag110',
    'companySlug': 'unilever',
    'is_valid': true,
    'timestamp': now,
    'receipt_number': 'R-1001',
    'total_value': 250,
    'branch_id': 'b1',
    'branch_detected': _branch,
    'prize_won': 'قسيمة شراء 50 جنيه',
  });
  await db.collection('receipts_transactions').doc('bad1').set({
    'campaignId': 'ev_tag110',
    'companySlug': 'unilever',
    'is_valid': false,
    'timestamp': now,
    'receipt_number': 'R-2002',
    'total_value': 80,
    'branch_id': 'b1',
    'branch_detected': _branch,
    'unfulfilled_conditions': ['الفاتورة أقل من الحد الأدنى'],
    // no image_url / storage_path: the full AI scan must be disabled
  });
  return db;
}

class _Pushes extends legacy.NavigatorObserver {
  final routes = <Route<dynamic>>[];
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) => routes.add(route);
}

Widget _host(
  Widget child,
  FakeFirebaseFirestore db, {
  bool admin = false,
  bool dark = false,
  bool app = false,
  legacy.NavigatorObserver? observer,
}) =>
    ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        firebaseAuthProvider.overrideWithValue(MockFirebaseAuth()),
        isAdminProvider.overrideWithValue(admin),
        localeProvider.overrideWith((ref) => const Locale('ar')),
      ],
      child: legacy.MaterialApp(
        theme: legacy.ThemeData(brightness: dark ? Brightness.dark : Brightness.light),
        navigatorObservers: [?observer],
        // Same delegates as main.dart (kit sheets and pickers need them).
        localizationsDelegates: const [
          WesternDigitsMaterialLocalizations.delegate,
          fl.GlobalMaterialLocalizations.delegate,
          fl.GlobalWidgetsLocalizations.delegate,
          fl.GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [Locale('ar'), Locale('en')],
        locale: const Locale('ar'),
        builder: (_, c) => app ? RepAppScope(child: c!) : c!,
        home: legacy.Scaffold(body: child),
      ),
    );

Future<void> _size(WidgetTester tester, Size size) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

/// The dialog's state, called dynamically because the class is private.
dynamic _state(WidgetTester tester) => tester.state(find.byType(PromoterInvoicesDialog));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final dark in [false, true]) {
    testWidgets('360dp ${dark ? 'dark' : 'light'}: full screen, close key, list and filters',
        (tester) async {
      await _size(tester, const Size(360, 780));
      final db = await _db();
      await tester.pumpWidget(_host(PromoterInvoicesDialog(event: _event()), db, dark: dark));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(AppBar), findsOneWidget);
      expect(find.byKey(const ValueKey('promoter_invoices_close')), findsOneWidget);
      expect(find.byTooltip('إغلاق'), findsWidgets);
      expect(find.text('R-1001'), findsOneWidget);
      expect(find.text('R-2002'), findsOneWidget);
      expect(find.text('2 فاتورة'), findsOneWidget);

      // Status filter (C-11): rejected only.
      await tester.ensureVisible(find.textContaining('المرفوضة ('));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('المرفوضة ('));
      await tester.pumpAndSettle();
      expect(find.text('R-1001'), findsNothing);
      expect(find.text('R-2002'), findsOneWidget);

      // Date filter: «الكل» keeps them, «اليوم» is the default.
      await tester.ensureVisible(find.text('الكل').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('الكل').last);
      await tester.pumpAndSettle();
      expect(find.text('R-2002'), findsOneWidget);
    });
  }

  testWidgets('search narrows the list', (tester) async {
    await _size(tester, const Size(360, 780));
    final db = await _db();
    await tester.pumpWidget(_host(PromoterInvoicesDialog(event: _event()), db));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, '2002');
    await tester.pumpAndSettle();
    expect(find.text('R-1001'), findsNothing);
    expect(find.text('R-2002'), findsOneWidget);
  });

  testWidgets('date range: «يوم / فترة» opens the sheet with day and range', (tester) async {
    await _size(tester, const Size(360, 780));
    final db = await _db();
    await tester.pumpWidget(_host(PromoterInvoicesDialog(event: _event()), db));
    await tester.pumpAndSettle();

    await tester.tap(find.text('يوم / فترة...'));
    await tester.pumpAndSettle();
    expect(find.text('اختيار يوم محدد'), findsOneWidget);
    expect(find.text('اختيار فترة زمنية (من - إلى)'), findsOneWidget);
  });

  testWidgets('wide (>= 600dp): a basic dialog', (tester) async {
    await _size(tester, const Size(1100, 900));
    final db = await _db();
    await tester.pumpWidget(_host(PromoterInvoicesDialog(event: _event()), db));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(find.byType(Dialog), findsOneWidget);
    expect(find.byKey(const ValueKey('promoter_invoices_close')), findsOneWidget);
  });

  group('recheck guards (unchanged)', () {
    testWidgets('not an admin: no recheck button', (tester) async {
      await _size(tester, const Size(360, 780));
      final db = await _db();
      await tester.pumpWidget(_host(PromoterInvoicesDialog(event: _event()), db));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('promoter_recheck_bad1')), findsNothing);
      expect(find.textContaining('الفاتورة أقل من الحد الأدنى'), findsOneWidget);
    });

    testWidgets('admin: the button is there, disabled while rechecking', (tester) async {
      await _size(tester, const Size(360, 780));
      final db = await _db();
      await tester.pumpWidget(_host(PromoterInvoicesDialog(event: _event()), db, admin: true));
      await tester.pumpAndSettle();

      final button = find.byKey(const ValueKey('promoter_recheck_bad1'));
      expect(button, findsOneWidget);
      expect(tester.widget<ButtonStyleButton>(button).onPressed, isNotNull);

      _state(tester).debugMarkRechecking('bad1');
      await tester.pump();
      expect(tester.widget<ButtonStyleButton>(button).onPressed, isNull);
      expect(find.text('جاري الفحص...'), findsOneWidget);
    });

    testWidgets('admin, no image: the full AI scan option is disabled', (tester) async {
      await _size(tester, const Size(360, 780));
      final db = await _db();
      await tester.pumpWidget(_host(PromoterInvoicesDialog(event: _event()), db, admin: true));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.byKey(const ValueKey('promoter_recheck_bad1')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('promoter_recheck_bad1')));
      await tester.pumpAndSettle();

      final quick = tester.widget<ListTile>(find.byKey(const ValueKey('promoter_recheck_quick')));
      final full = tester.widget<ListTile>(find.byKey(const ValueKey('promoter_recheck_full_ai')));
      expect(quick.enabled, isTrue);
      expect(quick.onTap, isNotNull);
      expect(full.enabled, isFalse);
      expect(full.onTap, isNull);
      expect(find.text('غير متاح: لا توجد صورة مرفقة لهذه الفاتورة'), findsOneWidget);
    });
  });

  group('success dialog: one primary action per game type', () {
    final rounds = [
      const SpendAwardRound(
        ruleId: 'r1',
        ruleTitle: 'شريحة 500',
        tierMinSpend: 500,
        prizeNames: ['قسيمة شراء 150 جنيه'],
        giftIds: ['v150'],
        unitValues: [150],
      ),
      const SpendAwardRound(
        ruleId: 'r2',
        ruleTitle: 'شريحة 350',
        tierMinSpend: 350,
        prizeNames: ['قسيمة شراء 100 جنيه'],
        giftIds: ['v100'],
        unitValues: [100],
      ),
    ];

    final cases = <(String, EventModel, List<SpendAwardRound>, Object)>[
      ('choosegift', _event(gameType: 'choosegift'), const [], ChooseGiftScreen),
      ('consuming ladder', _event(gameType: 'choosegift', ladder: 'consuming'), rounds, ChooseGiftScreen),
      ('wheel', _event(gameType: 'wheel'), const [], SpinTheWheelScreen),
      ('scratch', _event(gameType: 'scratch'), const [], ScratchCardScreen),
      ('directgift', _event(gameType: 'directgift'), const [], DirectGiftClaimScreen),
    ];

    // TAG-183: a wheel campaign with two rules only offers the met rule's gifts.
    for (final (stock, linked) in [(0, true), (0, false), (3, true)]) {
      testWidgets('wheel tier with $stock in stock, gifts ${linked ? '' : 'not '}passed', (tester) async {
        await _size(tester, const Size(360, 780));
        final pushes = _Pushes();
        await tester.pumpWidget(_host(PromoterInvoicesDialog(event: _event()), await _db(), observer: pushes));
        await tester.pumpAndSettle();
        final gold = LinkedGiftAllocation(giftId: 'gold', giftName: 'الذهب');
        final cup = LinkedGiftAllocation(giftId: 'cup', giftName: 'كوب');
        PromotionalRuleItem rule(String id, LinkedGiftAllocation gift) => PromotionalRuleItem(
              id: id,
              ruleTitle: id,
              triggerProduct: 'منتج',
              rewardValue: 'لفة عجلة',
              linkedGifts: [gift],
            );
        AllocatedPrize row(LinkedGiftAllocation g, int left) => AllocatedPrize(
              giftId: g.giftId,
              name: g.giftName,
              allocatedQuantity: 5,
              remainingQuantity: left,
              branchId: 'b1',
              branchName: _branch,
            );
        final high = rule('high', gold);
        _state(tester).debugShowRecheckSuccess(
          winningCampaign: _event().copyWith(
            promotionalRules: [high, rule('low', cup)],
            allocatedPrizes: [row(gold, stock), row(cup, 5)],
          ),
          docId: 'bad1',
          resolvedBranchId: 'b1',
          resolvedBranchName: _branch,
          resolvedLinkedGifts: <LinkedGiftAllocation>[if (linked) gold],
          appliedRules: [high],
        );
        await tester.pumpAndSettle();
        final primary = find.byKey(const ValueKey('recheck_success_primary'));
        final noStock = find.byKey(const ValueKey('recheck_no_rule_stock'));
        if (stock == 0) {
          expect(noStock, findsOneWidget);
          expect(primary, findsNothing);
          return;
        }
        expect(noStock, findsNothing);
        final before = pushes.routes.length;
        await tester.tap(primary);
        final page = pushes.routes.skip(before).whereType<MaterialPageRoute<dynamic>>().single
            .builder(tester.element(find.byType(legacy.Scaffold).first)) as SpinTheWheelScreen;
        expect(page.prizes, ['الذهب']);
      });
    }

    // TAG-281: the same actions are one or two words in the rep app.
    for (final (name, web, short) in [
      ('choosegift', 'اختيار وتسليم الهدية للعميل الآن', 'اختار'),
      ('wheel', 'تدوير العجلة لتحديد الهدية', 'لف العجلة'),
      ('scratch', 'خربشة الكارت لكشف الهدية', 'اكشط'),
      ('directgift', 'صرف وتسليم الهدية للعميل', 'سلّم الهدية'),
    ]) {
      for (final app in [true, false]) {
        testWidgets('$name: ${app ? 'short in the app' : 'the web text'}', (tester) async {
          await _size(tester, const Size(360, 780));
          await tester.pumpWidget(_host(PromoterInvoicesDialog(event: _event()), await _db(), app: app));
          await tester.pumpAndSettle();
          _state(tester).debugShowRecheckSuccess(
            winningCampaign: _event(gameType: name),
            docId: 'bad1',
            prizeTitle: 'قسيمة شراء 50 جنيه',
            resolvedBranchId: 'b1',
            resolvedBranchName: _branch,
            onViewAccepted: () {},
          );
          await tester.pumpAndSettle();
          expect(find.text(app ? short : web), findsOneWidget);
          expect(find.text(app ? 'المقبولة' : 'عرض في المقبولة'), findsAtLeastNWidgets(1));
          if (app) expect(find.text('عرض في المقبولة'), findsNothing);
        });
      }
    }

    for (final (name, campaign, awardRounds, screen) in cases) {
      testWidgets('$name → exactly one primary button, opens $screen with the same arguments',
          (tester) async {
        await _size(tester, const Size(360, 780));
        final db = await _db();
        final pushes = _Pushes();
        await tester.pumpWidget(
          _host(PromoterInvoicesDialog(event: _event()), db, observer: pushes),
        );
        await tester.pumpAndSettle();

        _state(tester).debugShowRecheckSuccess(
          winningCampaign: campaign,
          docId: 'bad1',
          prizeTitle: 'قسيمة شراء 50 جنيه',
          totalChances: 2,
          resolvedBranchId: 'b1',
          resolvedBranchName: _branch,
          awardRounds: awardRounds,
          onViewAccepted: () {},
        );
        await tester.pumpAndSettle();

        final primary = find.byKey(const ValueKey('recheck_success_primary'));
        expect(primary, findsOneWidget);
        expect(find.text('عرض في المقبولة'), findsOneWidget);
        expect(find.byKey(const ValueKey('recheck_success_close')), findsOneWidget);

        final before = pushes.routes.length;
        await tester.tap(primary);
        // The gift screen itself is not built (it talks to Firebase): no
        // pump after the tap; the pushed route's builder is checked instead.
        final pushed = pushes.routes.skip(before).whereType<MaterialPageRoute<dynamic>>().toList();
        expect(pushed, hasLength(1));
        final page = pushed.single.builder(tester.element(find.byType(legacy.Scaffold).first));
        expect(page.runtimeType == screen, isTrue, reason: '${page.runtimeType} != $screen');

        switch (page) {
          case ChooseGiftScreen s:
            expect(s.transactionId, 'bad1');
            expect(s.eventId, campaign.id);
            expect(s.branchId, 'b1');
            expect(s.totalChances, awardRounds.isNotEmpty ? awardRounds.length : 2);
          case SpinTheWheelScreen s:
            expect(s.transactionId, 'bad1');
            expect(s.totalChances, 2);
            expect(s.branchId, 'b1');
          case ScratchCardScreen s:
            expect(s.transactionId, 'bad1');
            expect(s.totalChances, 2);
          case DirectGiftClaimScreen s:
            expect(s.transactionId, 'bad1');
            expect(s.prizeName, 'قسيمة شراء 50 جنيه');
            expect(s.branchId, 'b1');
        }
      });
    }
  });
}
