// TAG-187: a settlement archives the receipts of its own campaign only. Before,
// the company's latest settlement hid the claims of every other campaign.
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/campaign_stock_settlement_model.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final settledAt = DateTime(2026, 12, 20, 12);

  group('cutoffsByCampaign', () {
    late FakeFirebaseFirestore db;
    setUp(() => db = FakeFirebaseFirestore());

    Future<Map<String, DateTime>> cutoffs(List<Map<String, dynamic>> docs) async {
      for (final d in docs) {
        await db.collection('campaign_stock_settlements').add(d);
      }
      final snap = await db.collection('campaign_stock_settlements').get();
      return CampaignStockSettlementModel.cutoffsByCampaign(
        snap.docs.map(CampaignStockSettlementModel.fromFirestore),
      );
    }

    Timestamp day(int d) => Timestamp.fromDate(DateTime(2026, 12, d));

    test('keeps the latest date of each campaign, whatever the order', () async {
      expect(
        await cutoffs([
          {'campaignId': 'a', 'settledAt': day(5)},
          {'campaignId': 'b', 'settledAt': day(20)},
          {'campaignId': 'a', 'settledAt': day(12)},
          {'campaignId': 'a', 'settledAt': day(1)},
        ]),
        {'a': DateTime(2026, 12, 12), 'b': DateTime(2026, 12, 20)},
      );
    });

    test('reads an old settlement saved with eventId only', () async {
      expect(
        await cutoffs([
          {'eventId': 'a', 'settledAt': day(5)},
        ]),
        {'a': DateTime(2026, 12, 5)},
      );
    });

    test('a settlement without a readable date settles nothing', () async {
      final result = await cutoffs([
        {'campaignId': 'a'},
        {'campaignId': 'b', 'settledAt': 'x'},
        {'campaignId': 'c'},
        {'campaignId': 'c', 'settledAt': day(3)},
      ]);
      expect(result['a'], CampaignStockSettlementModel.noDate);
      expect(result['b'], CampaignStockSettlementModel.noDate);
      expect(result['c'], DateTime(2026, 12, 3));
    });

    test('a settlement without a campaign is not applied to any', () async {
      expect(
        await cutoffs([
          {'settledAt': day(5)},
        ]),
        isEmpty,
      );
    });
  });

  group('balances screen', () {
    late FakeFirebaseFirestore db;

    Future<void> receipt(String id, String? campaign, DateTime at) =>
        db.collection('receipts_transactions').doc(id).set({
          'campaignId': ?campaign,
          'companySlug': 'any',
          'status': 'accepted',
          'branch_id': 'b1',
          'canonical_branch': 'فرع سموحة',
          'timestamp': Timestamp.fromDate(at),
          'claimed_gifts': [
            {'giftId': 'g1', 'giftName': 'كوب', 'quantity': 1},
          ],
        });

    Future<void> settle(String id, String campaign, String title, DateTime at) =>
        db.collection('campaign_stock_settlements').doc(id).set({
          'campaignId': campaign,
          'companySlug': 'any',
          'cycleTitle': title,
          'settledAt': Timestamp.fromDate(at),
        });

    /// [slug] differs per test: the screen keeps a static cache per company.
    Future<void> open(WidgetTester tester, String slug, {String? selected, String? locked}) async {
      tester.view.physicalSize = const Size(1400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await db.collection('company_gifts').doc('g1').set({
        'giftName': 'كوب',
        'companySlug': slug,
        'targetCompany': 'شركة',
        'giftType': 'product',
      });
      for (final id in ['a', 'b']) {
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
              allocatedQuantity: 50,
              remainingQuantity: 50,
              branchId: 'b1',
              branchName: 'فرع سموحة',
            ).toMap(),
          ],
        });
      }
      for (final c in ['receipts_transactions', 'campaign_stock_settlements']) {
        for (final d in (await db.collection(c).get()).docs) {
          await d.reference.update({'companySlug': slug});
        }
      }
      await tester.pumpWidget(ProviderScope(
        overrides: [firestoreProvider.overrideWithValue(db)],
        child: MaterialApp(
          home: Scaffold(
            body: BranchStockBalancesScreen(
              lockedCompanySlug: slug,
              initialEventId: selected,
              lockedEventId: locked,
            ),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    /// The claimed number under the only balance cell ("صرف: N" / "out: N").
    int claimed(WidgetTester tester) {
      final texts = tester
          .widgetList<Text>(find.byType(Text))
          .map((t) => RegExp(r'^(?:صرف|out): (\d+)$').firstMatch(t.data ?? ''))
          .nonNulls;
      return int.parse(texts.single.group(1)!);
    }

    List<DropdownButton<String?>> dropdowns(WidgetTester tester) =>
        tester.widgetList<DropdownButton<String?>>(find.byType(DropdownButton<String?>)).toList();
    DropdownButton<String?> waves(WidgetTester tester) =>
        dropdowns(tester).firstWhere((d) => !d.items!.any((i) => i.value == 'a'));
    DropdownButton<String?> campaigns(WidgetTester tester) =>
        dropdowns(tester).firstWhere((d) => d.items!.any((i) => i.value == 'a'));
    List<String?> waveIds(WidgetTester tester) => waves(tester).items!.map((i) => i.value).toList();

    setUp(() async {
      db = FakeFirebaseFirestore();
      // Campaign a: never settled. Campaign b: settled at noon.
      await receipt('a1', 'a', settledAt.subtract(const Duration(days: 2)));
      await receipt('a2', 'a', settledAt.add(const Duration(hours: 1)));
      await receipt('b1', 'b', settledAt.subtract(const Duration(hours: 1)));
      await receipt('b2', 'b', settledAt);
      await receipt('b3', 'b', settledAt.add(const Duration(hours: 1)));
      await settle('sb', 'b', 'تسوية ب', settledAt);
    });

    testWidgets("another campaign's settlement hides nothing here", (tester) async {
      await open(tester, 'tag187-a', selected: 'a');
      expect(claimed(tester), 2);
      expect(waveIds(tester), [null]);
    });

    testWidgets('its own settlement hides the receipts up to it', (tester) async {
      await open(tester, 'tag187-b', selected: 'b');
      expect(claimed(tester), 1);
      expect(waveIds(tester), [null, 'sb']);
    });

    testWidgets('a receipt without a campaign follows the settlement shown', (tester) async {
      await receipt('x1', null, settledAt.subtract(const Duration(days: 1)));
      await receipt('x2', null, settledAt.add(const Duration(days: 1)));
      await open(tester, 'tag187-x', selected: 'b');
      expect(claimed(tester), 2);
    });

    testWidgets('changing the campaign leaves the chosen settlement', (tester) async {
      await settle('sa', 'a', 'تسوية أ', settledAt.subtract(const Duration(days: 1)));
      await open(tester, 'tag187-switch', selected: 'b');
      waves(tester).onChanged!('sb');
      await tester.pumpAndSettle();
      expect(waves(tester).value, 'sb');

      campaigns(tester).onChanged!('a');
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(waves(tester).value, isNull);
      expect(waveIds(tester), [null, 'sa']);
      expect(claimed(tester), 1);
    });

    testWidgets('all campaigns together: each keeps its own settlement', (tester) async {
      await open(tester, 'tag187-all');
      // 2 of campaign a + 1 of campaign b after its settlement.
      expect(claimed(tester), 3);
      expect(waveIds(tester), [null, 'sb']);
      expect(tester.takeException(), isNull);
    });

    testWidgets('/ep/ counts and lists its own campaign only', (tester) async {
      await open(tester, 'tag187-ep', locked: 'a');
      expect(claimed(tester), 2);
      expect(waveIds(tester), [null]);
    });

    testWidgets('a settlement removed on the server leaves the screen', (tester) async {
      await open(tester, 'tag187-gone', selected: 'b');
      expect(claimed(tester), 1);
      await db.collection('campaign_stock_settlements').doc('sb').delete();
      await tester.pumpAndSettle();
      expect(claimed(tester), 3);
      expect(waveIds(tester), [null]);
    });
  });
}
