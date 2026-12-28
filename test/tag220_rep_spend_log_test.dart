// TAG-220: the rep's daily spend log shows the server's numbers, and a failure
// is never shown as zero gifts.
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

const _smouha = 'فرع سموحة';
const _mini = 'فرع سموحة ميني';

AllocatedPrize _row(String id, String name, {int left = 5, String branch = _smouha, double value = 0}) => AllocatedPrize(
      giftId: id,
      name: name,
      allocatedQuantity: 9,
      remainingQuantity: left,
      branchId: branch == _smouha ? 'b1' : 'b2',
      branchName: branch,
      unitValue: value,
      giftType: value > 0 ? 'voucher' : 'product',
    );

EventModel _event({int left = 5}) => EventModel(
      id: 'e1',
      eventName: 'حملة',
      targetCompany: 'شركة',
      companySlug: 'co',
      minimumSpend: 100,
      branchIds: const ['b1', 'b2'],
      branchNames: const [_smouha, _mini],
      allocatedPrizes: [_row('cup', 'كوب', left: left), _row('cup', 'كوب', branch: _mini)],
    );

void main() {
  final ar = AppStrings.fromLocale('ar');
  late FakeFirebaseFirestore db;
  late List<BranchSpendQuery> asked;

  setUp(() {
    // TAG-236: a pinned branch opens at once.
    SharedPreferences.setMockInitialValues({'pinned_branch_global': _smouha});
    db = FakeFirebaseFirestore();
    asked = [];
  });

  Future<void> open(WidgetTester tester, BranchSpendLoader load) async {
    tester.view.physicalSize = const Size(360, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await db.collection('events').doc('e1').set(_event().toFirestore());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        branchSpendLoaderProvider.overrideWithValue((q) {
          asked.add(q);
          return load(q);
        }),
      ],
      child: MaterialApp(home: Scaffold(body: CampaignGiftBalanceDialog(event: _event()))),
    ));
  }

  BranchSpend cups(int n) => BranchSpend(invoices: n, gifts: [ReceiptGift(id: 'cup', name: 'كوب', quantity: n)]);

  testWidgets('a failure shows a message and a retry, never a zero', (tester) async {
    var fail = true;
    await open(tester, (_) async => fail ? throw StateError('permission-denied') : cups(3));
    await tester.pumpAndSettle();
    expect(find.text(ar.repBalanceLogFailed), findsOneWidget);
    expect(find.text(ar.repBalanceInvoices(0)), findsNothing);
    expect(find.text(ar.repBalancePieces(0)), findsNothing);

    fail = false;
    await tester.tap(find.text(ar.wheelTryAgain));
    await tester.pumpAndSettle();
    expect(find.text(ar.repBalanceLogFailed), findsNothing);
    expect(find.text(ar.repBalanceInvoices(3)), findsOneWidget);
    expect(find.text(ar.repBalancePieces(3)), findsNWidgets(2)); // total + the gift
  });

  testWidgets('no zero while the numbers load', (tester) async {
    final answer = Completer<BranchSpend>();
    await open(tester, (_) => answer.future);
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(ar.repBalanceInvoices(0)), findsNothing);
    answer.complete(cups(1));
    await tester.pumpAndSettle();
    expect(find.text(ar.repBalanceInvoices(1)), findsOneWidget);
  });

  testWidgets('asks once for the branch and day on screen; a late answer for another day is dropped', (tester) async {
    final answers = <Completer<BranchSpend>>[];
    await open(tester, (_) => (answers..add(Completer())).last.future);
    await tester.pump(const Duration(milliseconds: 300));
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    expect(asked, [BranchSpendQuery(campaignId: 'e1', branchName: _smouha, day: today)]);

    await tester.tap(find.byTooltip(ar.previousDayTooltip));
    await tester.pump(const Duration(milliseconds: 300));
    expect(asked, hasLength(2));
    answers[1].complete(cups(7));
    await tester.pump();
    answers[0].complete(cups(2));
    await tester.pumpAndSettle();
    expect(find.text(ar.repBalanceInvoices(7)), findsOneWidget);

    await tester.tap(find.text(ar.allTimeShortcut));
    await tester.pump(const Duration(milliseconds: 300));
    expect(asked.last, const BranchSpendQuery(campaignId: 'e1', branchName: _smouha));
    answers[2].complete(cups(9));
    await tester.pumpAndSettle();
  });

  testWidgets('a gift given in this branch asks again and keeps the numbers meanwhile', (tester) async {
    var n = 1;
    await open(tester, (_) async => cups(n));
    await tester.pumpAndSettle();
    expect(asked, hasLength(1));
    n = 2;
    await db.collection('events').doc('e1').set(_event(left: 4).toFirestore());
    await tester.pump();
    await tester.pump(const Duration(seconds: 2)); // changes close together ask once (TAG-237)
    await tester.pumpAndSettle();
    expect(asked, hasLength(2));
    expect(find.text(ar.repBalanceInvoices(2)), findsOneWidget);
  });

  group('BranchSpend', () {
    test('sends the day as the calendar date and no branch for all branches', () {
      expect(BranchSpendQuery(campaignId: 'e1', day: DateTime(2026, 3, 7)).toMap(), {'campaignId': 'e1', 'day': '2026-03-07'});
      expect(const BranchSpendQuery(campaignId: 'e1', branchName: _mini).toMap(), {'campaignId': 'e1', 'branchName': _mini});
    });

    test('an answer without numbers is an error', () {
      expect(() => BranchSpend.fromMap(const {}), throwsA(anything));
      expect(() => BranchSpend.fromMap(const {'invoices': 1}), throwsA(anything));
    });

    test('each gift goes to one row', () {
      final rows = [
        _row('v50', 'فاوتشر 50 جنيه', value: 50),
        _row('v100', 'فاوتشر 100 جنيه', value: 100),
        _row('clear90', 'كلير 90 مل'),
        _row('clear250', 'كلير 250 مل'),
      ];
      final spend = BranchSpend.fromMap(const {
        'invoices': 6,
        'gifts': [
          {'giftId': 'v50', 'name': 'اسم قديم', 'quantity': 2, 'isVoucher': true, 'unitValue': 50},
          {'giftId': '', 'name': 'كارت مشتريات', 'quantity': 1, 'isVoucher': true, 'unitValue': 100},
          {'giftId': 'e1', 'name': 'كلير ٩٠ مل', 'quantity': 3, 'isVoucher': false, 'unitValue': 0},
          {'giftId': 'gone', 'name': 'هدية اتشالت', 'quantity': 4, 'isVoucher': false, 'unitValue': 0},
        ],
      });
      expect(spend.perRow(rows), [(pieces: 2, value: 100), (pieces: 1, value: 100), (pieces: 3, value: 0), (pieces: 0, value: 0)]);
      expect(spend.pieces, 10);
      expect(spend.vouchersValue, 200);
    });
  });
}
