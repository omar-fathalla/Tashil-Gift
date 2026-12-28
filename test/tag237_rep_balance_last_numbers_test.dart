// TAG-237: «الرصيد» shows the last numbers of the same view while the new ones
// load, says so, and never sends the same question twice at once.
import 'dart:async';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_spend.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/company_portal/domain/receipt_gift.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _branch = 'فرع سموحة';

EventModel _event({int left = 5}) => EventModel(
      id: 'e1',
      eventName: 'حملة',
      targetCompany: 'شركة',
      companySlug: 'co',
      minimumSpend: 100,
      branchIds: const ['b1'],
      branchNames: const [_branch],
      allocatedPrizes: [
        AllocatedPrize(
          giftId: 'cup',
          name: 'كوب',
          allocatedQuantity: 9,
          remainingQuantity: left,
          branchId: 'b1',
          branchName: _branch,
          giftType: 'product',
        ),
      ],
    );

BranchSpend _cups(int n) => BranchSpend(invoices: n, gifts: [ReceiptGift(id: 'cup', name: 'كوب', quantity: n)]);

void main() {
  final ar = AppStrings.fromLocale('ar');
  final updating = find.textContaining('بتتحدّث…');
  final updated = find.textContaining('آخر تحديث الساعة');
  final notUpdated = find.textContaining('ما اتحدّثتش');
  late FakeFirebaseFirestore db;
  late List<BranchSpendQuery> asked;
  late List<Completer<BranchSpend>> answers;

  setUp(() {
    // The branch is pinned, so the window opens on it.
    SharedPreferences.setMockInitialValues({'pinned_branch_e1': _branch});
    db = FakeFirebaseFirestore();
    asked = [];
    answers = [];
  });

  Future<void> settle(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
  }

  Future<void> open(WidgetTester tester) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await db.collection('events').doc('e1').set(_event().toFirestore());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        branchSpendLoaderProvider.overrideWithValue((q) {
          asked.add(q);
          return (answers..add(Completer())).last.future;
        }),
      ],
      child: MaterialApp(home: Scaffold(body: CampaignGiftBalanceDialog(event: _event()))),
    ));
    await settle(tester);
  }

  testWidgets('back on a day already seen: its numbers at once, marked as updating, then the new ones', (tester) async {
    await open(tester);
    expect(updating, findsNothing);
    answers[0].complete(_cups(3));
    await settle(tester);
    expect(updated, findsOneWidget);

    await tester.tap(find.byTooltip(ar.previousDayTooltip));
    await settle(tester);
    expect(find.text(ar.repBalanceInvoices(3)), findsNothing, reason: 'never the numbers of another day');
    answers[1].complete(_cups(7));
    await settle(tester);

    await tester.tap(find.text(ar.repBalanceBackToToday));
    await settle(tester);
    expect(find.text(ar.repBalanceInvoices(3)), findsOneWidget);
    expect(updating, findsOneWidget);
    answers[2].complete(_cups(4));
    await settle(tester);
    expect(find.text(ar.repBalanceInvoices(4)), findsOneWidget);
    expect(updated, findsOneWidget);
  });

  testWidgets('a failed update keeps the old numbers, says so, and can be tried again', (tester) async {
    await open(tester);
    answers[0].complete(_cups(3));
    await settle(tester);
    await tester.tap(find.byTooltip(ar.previousDayTooltip));
    await settle(tester);
    answers[1].completeError(StateError('unavailable'));
    await settle(tester);
    expect(find.text(ar.repBalanceLogFailed), findsOneWidget, reason: 'nothing to show for that day');

    await tester.tap(find.text(ar.repBalanceBackToToday));
    await settle(tester);
    answers[2].completeError(StateError('unavailable'));
    await settle(tester);
    expect(find.text(ar.repBalanceInvoices(3)), findsOneWidget);
    expect(notUpdated, findsOneWidget);
    expect(updated, findsNothing);

    await tester.tap(find.text(ar.wheelTryAgain));
    await settle(tester);
    expect(updating, findsOneWidget);
    answers[3].complete(_cups(5));
    await settle(tester);
    expect(find.text(ar.repBalanceInvoices(5)), findsOneWidget);
    expect(notUpdated, findsNothing);
  });

  testWidgets('many stock changes while a call runs ask once more, after it', (tester) async {
    await open(tester);
    for (var left = 4; left >= 0; left--) {
      await db.collection('events').doc('e1').set(_event(left: left).toFirestore());
      await settle(tester);
    }
    await tester.pump(const Duration(seconds: 5));
    expect(asked, hasLength(1), reason: 'the first call has not answered yet');
    answers[0].complete(_cups(1));
    await settle(tester);
    expect(asked, hasLength(2));
    answers[1].complete(_cups(6));
    await settle(tester);
    await tester.pump(const Duration(seconds: 5));
    expect(asked, hasLength(2));
    expect(find.text(ar.repBalanceInvoices(6)), findsOneWidget);
  });

  testWidgets('closing the window with a refresh waiting leaves nothing behind', (tester) async {
    await open(tester);
    answers[0].complete(_cups(1));
    await db.collection('events').doc('e1').set(_event(left: 4).toFirestore());
    await settle(tester);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 5));
    expect(asked, hasLength(1));
  });

  test('the same view asked twice at once is one call; another branch is its own', () async {
    final cache = BranchSpendCache();
    var calls = 0;
    Future<BranchSpend> ask(BranchSpendQuery q) async => _cups(++calls);
    const a = BranchSpendQuery(campaignId: 'e1', branchName: _branch);
    const b = BranchSpendQuery(campaignId: 'e1');
    await Future.wait([cache.load(ask, a), cache.load(ask, a), cache.load(ask, b)]);
    expect(calls, 2);
    expect(cache.last(a)!.spend.invoices, 1);
    expect(cache.last(const BranchSpendQuery(campaignId: 'e2', branchName: _branch)), isNull);
  });
}
