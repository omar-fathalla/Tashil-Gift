// TAG-303: the portal's default campaign moves when a campaign is added or
// closed. Branch balances stays on its campaign, with the numbers typed in it.
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_manager_portal_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_vouchers_report_screen.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Type;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  late FakeFirebaseFirestore db;
  final strings = AppStrings('ar');

  final cell = find.descendant(
    of: find.byWidgetPredicate((w) => w is Semantics && w.properties.identifier == E2eIds.balanceCell),
    matching: find.byType(TextField),
  );
  String typed(WidgetTester tester) => tester.widget<TextField>(cell.first).controller!.text;
  String? campaign(WidgetTester tester) => tester
      .widget<DropdownButton<String?>>(find.descendant(
        of: find.byType(BranchStockBalancesScreen),
        matching: find.byWidgetPredicate(
            (w) => w is DropdownButton<String?> && w.items!.any((i) => i.value == 'e1' || i.value == 'e2')),
      ))
      .value;

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> addCampaign(String id, String slug, {required int day, int quantity = 20}) =>
      db.collection('events').doc(id).set({
        ...EventModel(
          id: id,
          eventName: 'حملة $id',
          targetCompany: slug,
          companySlug: slug,
          minimumSpend: 0,
          requiredProducts: const [],
          branchIds: const ['b1'],
          branchNames: const ['فرع سموحة'],
        ).toFirestore(),
        'isActive': true,
        'isManagerActive': true,
        'isAgencyActive': true,
        'createdAt': Timestamp.fromDate(DateTime(2026, 12, day)),
        'allocatedPrizes': [
          AllocatedPrize(
            giftId: 'g1',
            name: 'كوب',
            allocatedQuantity: quantity,
            remainingQuantity: quantity,
            branchId: 'b1',
            branchName: 'فرع سموحة',
          ).toMap(),
        ],
      });

  Future<void> show(WidgetTester tester, Widget home, {bool admin = false}) async {
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        isAdminProvider.overrideWithValue(admin),
      ],
      child: MaterialApp(home: Scaffold(body: home)),
    ));
    await settle(tester);
  }

  /// [slug] differs per test: the screens keep a static cache per company.
  Future<void> start(WidgetTester tester, String slug) async {
    tester.view.physicalSize = const Size(1400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.exceptionAsString().contains('overflowed')) old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
    db = FakeFirebaseFirestore();
    await db.collection('company_gifts').doc('g1').set({
      'giftName': 'كوب',
      'companySlug': slug,
      'targetCompany': slug,
      'giftType': 'product',
    });
    await addCampaign('e1', slug, day: 5);
  }

  Future<void> openPortal(WidgetTester tester, String slug, {bool ops = true, bool admin = false}) async {
    await show(tester, CompanyManagerPortalScreen(companySlug: slug, isAgencyOpsMode: ops), admin: admin);
    await tester.tap(find.byIcon(Icons.account_balance_wallet_outlined).first);
    await settle(tester);
  }

  for (final ops in [true, false]) {
    testWidgets('a new running campaign leaves the typed number (${ops ? 'ops' : 'admin in brand'})', (tester) async {
      final slug = 'tag303-new-$ops';
      await start(tester, slug);
      await openPortal(tester, slug, ops: ops, admin: !ops);
      await tester.enterText(cell.first, '35');
      await settle(tester);

      await addCampaign('e2', slug, day: 9, quantity: 7);
      await settle(tester);
      expect(campaign(tester), 'e1');
      expect(typed(tester), '35');
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('closing the campaign on the screen leaves it and the typed number', (tester) async {
    await start(tester, 'tag303-closed');
    await addCampaign('e2', 'tag303-closed', day: 1, quantity: 7);
    await openPortal(tester, 'tag303-closed');
    expect(campaign(tester), 'e1');
    await tester.enterText(cell.first, '35');
    await db.collection('events').doc('e1').update({'isActive': false});
    await settle(tester);
    expect(campaign(tester), 'e1');
    expect(typed(tester), '35');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the campaign the user picked stays when another one starts', (tester) async {
    await start(tester, 'tag303-picked');
    await addCampaign('e2', 'tag303-picked', day: 1, quantity: 7);
    await openPortal(tester, 'tag303-picked');
    await tester.tap(find.text('حملة e1').hitTestable().last);
    await settle(tester);
    await tester.tap(find.text('حملة e2').hitTestable().last);
    await settle(tester);
    expect(campaign(tester), 'e2');
    await addCampaign('e3', 'tag303-picked', day: 9);
    await settle(tester);
    expect(campaign(tester), 'e2');
    expect(typed(tester), '7');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a deleted campaign shows a message, not another campaign to type in', (tester) async {
    await start(tester, 'tag303-deleted');
    await addCampaign('e2', 'tag303-deleted', day: 1, quantity: 7);
    await openPortal(tester, 'tag303-deleted');
    await tester.enterText(cell.first, '35');
    await db.collection('events').doc('e1').delete();
    await settle(tester);
    expect(find.text(strings.balancesCampaignDeleted), findsOneWidget);
    expect(cell, findsNothing);
    expect(find.text('حفظ').hitTestable(), findsNothing);
    final page = tester.getRect(find.byType(BranchStockBalancesScreen));
    final card = tester.getRect(
      find.ancestor(of: find.text(strings.balancesCampaignDeleted), matching: find.byType(Card)),
    );
    expect(card.center.dx, moreOrLessEquals(page.center.dx, epsilon: 1));
    expect(card.center.dy, moreOrLessEquals(page.center.dy, epsilon: 1));

    await tester.tap(find.text(strings.balancesShowOtherCampaigns));
    await settle(tester);
    expect(find.text(strings.balancesCampaignDeleted), findsNothing);
    expect(typed(tester), '7');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('another locked campaign moves the screen and starts over', (tester) async {
    await start(tester, 'tag303-locked');
    await addCampaign('e2', 'tag303-locked', day: 1, quantity: 7);
    Widget locked(String id) => BranchStockBalancesScreen(lockedCompanySlug: 'tag303-locked', lockedEventId: id);
    await show(tester, locked('e1'));
    await tester.enterText(cell.first, '35');
    await show(tester, locked('e2'));
    expect(typed(tester), '7');
    await show(tester, locked('e1'));
    expect(typed(tester), '20');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the first campaign to arrive is taken once', (tester) async {
    await start(tester, 'tag303-late');
    await addCampaign('e2', 'tag303-late', day: 1, quantity: 7);
    Widget with_(String? id) => BranchStockBalancesScreen(lockedCompanySlug: 'tag303-late', initialEventId: id);
    await show(tester, with_(null));
    expect(campaign(tester), isNull);
    await show(tester, with_('e1'));
    expect(campaign(tester), 'e1');
    await show(tester, with_('e2'));
    expect(campaign(tester), 'e1');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('«all campaigns» picked before the default one arrives stays', (tester) async {
    await start(tester, 'tag303-all');
    await addCampaign('e2', 'tag303-all', day: 1, quantity: 7);
    Widget with_(String? id) => BranchStockBalancesScreen(lockedCompanySlug: 'tag303-all', initialEventId: id);
    await show(tester, with_(null));
    final list = find.byWidgetPredicate(
        (w) => w is DropdownButton<String?> && w.items!.any((i) => i.value == 'e1'));
    tester.widget<DropdownButton<String?>>(list).onChanged!(null);
    await settle(tester);
    await show(tester, with_('e1'));
    expect(campaign(tester), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the other tabs still follow the new campaign', (tester) async {
    await start(tester, 'tag303-others');
    await openPortal(tester, 'tag303-others');
    String? shown(Type type) => switch (tester.widget(find.byType(type, skipOffstage: false))) {
          final InvoicesLogScreen s => s.initialEventId,
          final CompanyVouchersReportScreen s => s.initialEventId,
          _ => null,
        };
    await tester.tap(find.byIcon(Icons.confirmation_number_outlined).first);
    await settle(tester);
    expect([shown(InvoicesLogScreen), shown(CompanyVouchersReportScreen)], ['e1', 'e1']);
    await addCampaign('e2', 'tag303-others', day: 9);
    await settle(tester);
    expect([shown(InvoicesLogScreen), shown(CompanyVouchersReportScreen)], ['e2', 'e2']);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('losing the edit right rebuilds the tab as view only', (tester) async {
    await start(tester, 'tag303-readonly');
    await openPortal(tester, 'tag303-readonly', ops: false, admin: true);
    expect(tester.widget<BranchStockBalancesScreen>(find.byType(BranchStockBalancesScreen)).isReadOnly, isFalse);
    await show(tester, const CompanyManagerPortalScreen(companySlug: 'tag303-readonly'));
    expect(tester.widget<BranchStockBalancesScreen>(find.byType(BranchStockBalancesScreen)).isReadOnly, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}
