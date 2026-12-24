// TAG-188: "all campaigns" is a read-only total. Before, a cell showed the
// first campaign's balance and Save wrote it to every campaign, and the claims
// were counted once per campaign.
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/utils/file_download_stub.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/campaign_stock_settlement_model.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' as xl;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final settledAt = DateTime(2026, 12, 20, 12);
  late FakeFirebaseFirestore db;

  /// Campaign a: 10 cups, 2 claimed. Campaign b: 50 cups, 1 claimed. Same gift
  /// and branch. [slug] differs per test: the screen caches per company.
  Future<void> open(
    WidgetTester tester,
    String slug, {
    String? selected,
    String? locked,
    List<String> campaigns = const ['a', 'b'],
    List<Map<String, dynamic>> extraReceipts = const [],
    bool settledB = false,
  }) async {
    tester.view.physicalSize = const Size(1400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    db = FakeFirebaseFirestore();
    await db.collection('company_gifts').doc('g1').set({
      'giftName': 'كوب',
      'companySlug': slug,
      'targetCompany': 'شركة',
      'giftType': 'product',
    });
    for (final id in campaigns) {
      final quantity = id == 'a' ? 10 : 50;
      await db.collection('events').doc(id).set({
        ...EventModel(
          id: id,
          eventName: 'حملة $id',
          targetCompany: 'شركة',
          companySlug: slug,
          minimumSpend: 0,
          requiredProducts: const [],
          branchIds: const ['b1'],
          branchNames: const ['فرع سموحة'],
        ).toFirestore(),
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
    }
    for (final fields in [
      {'campaignId': 'a'},
      {'campaignId': 'a'},
      {'campaignId': 'b'},
      ...extraReceipts,
    ]) {
      await db.collection('receipts_transactions').add({
        'companySlug': slug,
        'status': 'accepted',
        'branch_id': 'b1',
        'canonical_branch': 'فرع سموحة',
        'timestamp': Timestamp.fromDate(settledAt.add(const Duration(hours: 1))),
        'claimed_gifts': [
          {'giftId': 'g1', 'giftName': 'كوب', 'quantity': 1},
        ],
        ...fields,
      });
    }
    if (settledB) {
      await db.collection('campaign_stock_settlements').doc('sb').set({
        'campaignId': 'b',
        'companySlug': slug,
        'cycleTitle': 'تسوية ب',
        'settledAt': Timestamp.fromDate(settledAt),
        'totalClaimed': 77,
      });
    }
    await tester.pumpWidget(ProviderScope(
      overrides: [firestoreProvider.overrideWithValue(db)],
      child: MaterialApp(
        home: Scaffold(
          body: BranchStockBalancesScreen(lockedCompanySlug: slug, initialEventId: selected, lockedEventId: locked),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  Finder byId(String id) => find.byWidgetPredicate((w) => w is Semantics && w.properties.identifier == id);
  int number(WidgetTester tester, String pattern) => int.parse(tester
      .widgetList<Text>(find.byType(Text))
      .map((t) => RegExp(pattern).firstMatch(t.data ?? ''))
      .nonNulls
      .single
      .group(1)!);
  int claimed(WidgetTester tester) => number(tester, r'^(?:صرف|out): (\d+)$');
  int remaining(WidgetTester tester) => number(tester, r'^(?:باقي|rem): (\d+)$');
  DropdownButton<String?> dropdown(WidgetTester tester, String withValue) => tester
      .widgetList<DropdownButton<String?>>(find.byType(DropdownButton<String?>))
      .firstWhere((d) => d.items!.any((i) => i.value == withValue));

  Future<List<String>> excelRow(WidgetTester tester) async {
    debugLastDownloadBytes = null;
    await tester.tap(find.byIcon(Icons.table_chart_rounded).first);
    await tester.pumpAndSettle();
    final sheet = xl.Excel.decodeBytes(debugLastDownloadBytes!).tables.values.firstWhere((s) => s.rows.isNotEmpty);
    return sheet.rows.last.map((c) => c?.value.toString() ?? '').toList();
  }

  testWidgets('the total is the sum of the campaigns, everywhere', (tester) async {
    await open(tester, 'tag188-sum');
    expect(claimed(tester), 3);
    expect(remaining(tester), 57);
    // Cell, row total and KPI card.
    expect(find.text('60'), findsAtLeastNWidgets(2));
    expect((await excelRow(tester)).sublist(1, 7), ['60', '3', '57', '60', '3', '57']);

    await tester.tap(find.byIcon(Icons.view_agenda_rounded));
    await tester.pumpAndSettle();
    expect(number(tester, r'^(?:منصرف|claimed): (\d+)$'), 3);
    expect(find.textContaining('57 / 60'), findsOneWidget);
    expect(find.byType(ActionChip), findsNothing);
    expect(byId(E2eIds.balanceCell), findsNothing);
  });

  testWidgets('no edit, save or settlement until a campaign is picked', (tester) async {
    await open(tester, 'tag188-ro');
    final settle = find.byIcon(Icons.published_with_changes_rounded);
    expect(byId(E2eIds.balanceCell), findsNothing);
    expect(byId(E2eIds.balancesSave), findsNothing);
    expect(find.byIcon(Icons.save_rounded), findsNothing);
    expect(settle, findsNothing);
    expect(find.byIcon(Icons.visibility_outlined), findsOneWidget);

    dropdown(tester, 'a').onChanged!('b');
    await tester.pumpAndSettle();
    expect(byId(E2eIds.balanceCell), findsOneWidget);
    expect(byId(E2eIds.balancesSave), findsOneWidget);
    expect(settle, findsOneWidget);
    expect(find.byIcon(Icons.visibility_outlined), findsNothing);
    expect(claimed(tester), 1);
    expect(remaining(tester), 49);
  });

  testWidgets('a company with one campaign edits as before', (tester) async {
    await open(tester, 'tag188-one', campaigns: ['a']);
    expect(byId(E2eIds.balanceCell), findsOneWidget);
    expect(byId(E2eIds.balancesSave), findsOneWidget);
    expect(claimed(tester), 2);
    expect(remaining(tester), 8);
  });

  testWidgets('a receipt without a campaign counts once', (tester) async {
    await open(tester, 'tag188-none', extraReceipts: [{}]);
    expect(claimed(tester), 4);
  });

  testWidgets('a settlement removed on the server closes', (tester) async {
    await open(tester, 'tag188-gone', selected: 'b', settledB: true);
    dropdown(tester, 'sb').onChanged!('sb');
    await tester.pumpAndSettle();
    expect(find.text('77'), findsWidgets);
    expect(byId(E2eIds.balancesSave), findsNothing);

    await db.collection('campaign_stock_settlements').doc('sb').delete();
    await tester.pumpAndSettle();
    expect(find.text('77'), findsNothing);
    expect(byId(E2eIds.balancesSave), findsOneWidget);
    expect(claimed(tester), 1);
  });

  testWidgets('/ep/ stays on its own campaign and editable', (tester) async {
    await open(tester, 'tag188-ep', locked: 'a');
    expect(claimed(tester), 2);
    expect(remaining(tester), 8);
    expect(byId(E2eIds.balancesSave), findsOneWidget);
  });

  test('campaignIdOf takes the first non-empty name', () {
    String id(Map<String, dynamic> d) => CampaignStockSettlementModel.campaignIdOf(d);
    expect(id({'campaignId': '', 'eventId': 'abc'}), 'abc');
    expect(id({'campaignId': '  ', 'event_id': ' abc '}), 'abc');
    expect(id({'campaignId': 'a', 'eventId': 'b'}), 'a');
    expect(id({'campaignId': '', 'eventId': null}), '');
  });
}
