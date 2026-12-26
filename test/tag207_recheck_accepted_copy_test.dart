import 'package:al_mraay/core/services/accepted_copy_lookup.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/utils/superseded_refusals.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _own = {'accepted': false, 'claimed': false, 'chancesLeft': 1};
Map<String, Object?> _copy({bool claimed = false, int left = 1, String? gift}) => {
  'own': _own,
  'copy': {'receiptId': 'ok', 'receiptNumber': '113/3/245/261226', 'claimed': claimed, 'chancesLeft': left, 'gift': gift},
};

/// TAG-207: a recheck of a refused attempt asks for the accepted record of the
/// same paper first.
void main() {
  final day = DateTime.now();

  Map<String, dynamic> receipt(String status, {int chances = 0}) => {
    'campaignId': 'ev',
    'companySlug': 'co',
    'targetCompany': 'شركة',
    'status': status,
    'is_valid': status == 'accepted',
    'receipt_number': '113/3/245/261226',
    'receipt_date': '2026-12-26',
    'branch_detected': 'فرع أ',
    'canonical_branch': 'فرع أ',
    if (chances > 0) 'chances_earned': chances,
    'target_company_total': 400,
    'total_value': 400,
    'extracted_products': [
      {'name': 'شاي', 'price': 400.0, 'quantity': 1, 'isTargetCompany': true, 'barcode': '6221000000011'},
    ],
    if (status == 'rejected') 'unfulfilled_conditions': ['الصورة غير واضحة'],
    'timestamp': Timestamp.fromDate(day),
  };

  Future<FakeFirebaseFirestore> seed({String gameType = 'wheel', bool withAccepted = true}) async {
    final db = FakeFirebaseFirestore();
    await db.collection('events').doc('ev').set({
      'eventName': 'حملة',
      'companySlug': 'co',
      'targetCompany': 'شركة',
      'isActive': true,
      'gameType': gameType,
      'branchIds': ['b1'],
      'branchNames': ['فرع أ'],
      'startDate': Timestamp.fromDate(day.subtract(const Duration(days: 30))),
      'endDate': Timestamp.fromDate(day.add(const Duration(days: 30))),
      'allocatedPrizes': [
        {'giftId': 'g', 'name': 'كوب', 'branchId': 'b1', 'branchName': 'فرع أ', 'allocatedQuantity': 5, 'remainingQuantity': 5},
      ],
      'promotionalRules': [
        {
          'id': 'r', 'ruleTitle': 'عرض', 'conditionType': 'by_spend', 'minSpend': 300, 'rewardType': 'game_spin',
          'selectedProductNames': ['شاي'], 'selectedProductBarcodes': ['6221000000011'], 'matchBrandWords': false,
          'linkedGifts': [{'giftId': 'g', 'giftName': 'كوب', 'quantity': 1}],
        },
      ],
    });
    final receipts = db.collection('receipts_transactions');
    await receipts.doc('no').set(receipt('rejected'));
    if (withAccepted) {
      // Another branch text and no branch_id: the list alone cannot pair them.
      await receipts.doc('ok').set(receipt('accepted', chances: 1));
    }
    return db;
  }

  Future<Map<String, dynamic>> doc(FakeFirebaseFirestore db, String id) async =>
      (await db.collection('receipts_transactions').doc(id).get()).data()!;

  /// Presses «إعادة الفحص» then the quick mode on the refused attempt.
  Future<void> recheck(
    WidgetTester tester,
    FakeFirebaseFirestore db,
    Future<Object?> Function(Map<String, Object?>) server, {
    required bool promoter,
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(2400, 1600);
    addTearDown(tester.view.reset);
    final event = EventModel.fromFirestore(await db.collection('events').doc('ev').get());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        firebaseAuthProvider.overrideWithValue(MockFirebaseAuth()),
        isAdminProvider.overrideWithValue(true),
        acceptedCopyLookupProvider.overrideWithValue(AcceptedCopyLookup(server)),
      ],
      child: MaterialApp(
        // The test font is twice as wide as the real one; the cards are not the subject.
        builder: (_, child) => MediaQuery.withClampedTextScaling(maxScaleFactor: 0.4, minScaleFactor: 0.4, child: child!),
        home: Scaffold(body: promoter ? PromoterInvoicesDialog(event: event) : const InvoicesLogScreen(isEmbedded: true)),
      ),
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    final dynamic state = tester.state(find.byType(promoter ? PromoterInvoicesDialog : InvoicesLogScreen));
    // ignore: avoid_dynamic_calls
    await state.debugRecheck({...await doc(db, 'no'), 'id': 'no', 'docId': 'no'}, event);
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 6));
  }

  for (final promoter in [false, true]) {
    final where = promoter ? 'rep page invoices' : 'invoices log';

    testWidgets('$where: gift already given: a message, nothing accepted, the attempt hides', (tester) async {
      final db = await seed();
      await recheck(tester, db, (_) async => _copy(claimed: true, left: 0, gift: 'كوب'), promoter: promoter);
      expect(find.byKey(const ValueKey('recheck_stop_dialog')), findsOneWidget);
      expect(find.textContaining('العميل أخد هديته (كوب)'), findsOneWidget);
      expect(find.byKey(const ValueKey('recheck_success_primary')), findsNothing);
      final no = await doc(db, 'no');
      expect([no['status'], no['superseded_by'], no['chances_earned']], ['rejected', 'ok', null]);
      expect(isSupersededRefusal(no), isTrue);
      await close(tester);
    });

    testWidgets('$where: accepted and not played: the game opens on the accepted record', (tester) async {
      final db = await seed();
      final before = await doc(db, 'ok');
      await recheck(tester, db, (_) async => _copy(), promoter: promoter);
      expect(find.textContaining('والعميل لسه ما لعبش'), findsOneWidget);
      expect(find.textContaining('حذف سبب الرفض'), findsNothing);
      expect(await doc(db, 'ok'), before, reason: 'the accepted record is not rewritten');
      final no = await doc(db, 'no');
      expect([no['status'], no['superseded_by']], ['rejected', 'ok']);
      await tester.tap(find.text(promoter ? 'تدوير العجلة لتحديد الهدية' : '🎡 تدوير العجلة لتحديد الهدية'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      final wheel = tester.widget<SpinTheWheelScreen>(find.byType(SpinTheWheelScreen));
      expect([wheel.transactionId, wheel.totalChances], ['ok', 1]);
      await close(tester);
    });

    testWidgets('$where: no accepted record: rechecked as before', (tester) async {
      final db = await seed(withAccepted: false);
      await recheck(tester, db, (_) async => {'own': _own, 'copy': null}, promoter: promoter);
      final no = await doc(db, 'no');
      expect([no['status'], no['chances_earned'], no['game_played'], no['branch_id']], ['accepted', 1, false, 'b1']);
      expect(no.containsKey('superseded_by'), isFalse);
      await close(tester);
    });

    testWidgets('$where: a direct gift is not listed as given before the server gives it', (tester) async {
      final db = await seed(withAccepted: false, gameType: 'directGift');
      await recheck(tester, db, (_) async => {'own': _own, 'copy': null}, promoter: promoter);
      final no = await doc(db, 'no');
      expect(no['status'], 'accepted');
      expect(no.containsKey('claimed_gifts'), isFalse);
      await close(tester);
    });

    testWidgets('$where: no answer from the server: nothing is accepted', (tester) async {
      final db = await seed();
      final before = await doc(db, 'no');
      await recheck(tester, db, (_) async => throw Exception('offline'), promoter: promoter);
      expect(await doc(db, 'no'), before);
      expect(find.textContaining('حدث خطأ أثناء إعادة الفحص'), findsOneWidget);
      await close(tester);
    });
  }

  test('played meanwhile: the accept write is dropped; an old unpaid gift list is removed', () async {
    final db = FakeFirebaseFirestore();
    final r = db.collection('receipts_transactions');
    await r.doc('a').set({'status': 'accepted', 'game_played': true, 'claimed_gifts': [1]});
    await r.doc('b').set({'status': 'rejected', 'claimed_gifts': [1]});
    expect(await AcceptedCopyLookup.acceptUnlessPlayed(db, 'a', {'status': 'accepted', 'chances_earned': 9}), isFalse);
    expect((await r.doc('a').get()).data()!.containsKey('chances_earned'), isFalse);
    expect(await AcceptedCopyLookup.acceptUnlessPlayed(db, 'b', {'status': 'accepted'}), isTrue);
    expect((await r.doc('b').get()).data(), {'status': 'accepted', 'game_played': false});
  });

  test('what stops a recheck', () {
    AcceptedCopyResult result({bool claimed = false, int left = 1, ReceiptClaimState? copy}) =>
        (own: ReceiptClaimState(claimed: claimed, chancesLeft: left), copy: copy);
    expect(RecheckStop.of(result(), refused: true), isNull);
    // One of two gifts used: no second acceptance, and no game from here.
    final partly = RecheckStop.of(
      result(copy: const ReceiptClaimState(receiptId: 'ok', claimed: true, chancesLeft: 1)),
      refused: true,
    )!;
    expect(partly.canPlay, isFalse);
    expect(partly.message(true), contains('ولسه ليه 1 فرصة'));
    final own = RecheckStop.of(result(claimed: true, left: 0), refused: false)!;
    expect([own.canPlay, own.onCopy], [false, false]);
    expect(own.message(true), isNot(contains('المرفوضة')));
  });
}
