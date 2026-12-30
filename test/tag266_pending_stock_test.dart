// TAG-266: the pages take the gifts waiting in events/{id}/stock_used off the
// campaign's balances themselves, with the same result as the server.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/branch_stock_gate.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_pace.dart';
import 'package:al_mraay/core/services/pending_stock.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_spend.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_vouchers_report_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

AllocatedPrize _row(String branchId, String gift, int left) => AllocatedPrize(
      giftId: gift,
      name: 'هدية $gift',
      allocatedQuantity: 20,
      remainingQuantity: left,
      branchId: branchId,
      branchName: 'فرع $branchId',
    );

EventModel _campaign(String id, List<AllocatedPrize> rows) => EventModel(
      id: id,
      eventName: 'حملة $id',
      targetCompany: 'شركة',
      companySlug: 'co',
      minimumSpend: 0,
      branchIds: const ['b1', 'b2'],
      branchNames: const ['فرع b1', 'فرع b2'],
      allocatedPrizes: rows,
    );

Future<void> _wait(FakeFirebaseFirestore db, String event, String branch, Map<String, int> gifts) =>
    db.doc('events/$event/stock_used/b_$branch').set({
      'updatedAt': Timestamp.now(),
      'eventId': event,
      'bucket': 'b_$branch',
      'units': gifts.values.fold(0, (a, b) => a + b),
      'used': {
        for (final MapEntry(:key, :value) in gifts.entries)
          'g:$key#0': {'n': value, 'giftId': key, 'name': 'هدية $key', 'branchId': branch, 'branchName': 'فرع $branch'},
      },
    });

List<int> _left(EventModel e) => [for (final p in e.allocatedPrizes) p.remainingQuantity];

void main() {
  group('same numbers as the server', () {
    final cases = jsonDecode(File('test/fixtures/pending_stock_parity.json').readAsStringSync()) as List;
    for (final c in cases.cast<Map<String, dynamic>>()) {
      test(c['name'], () {
        final rows = [for (final r in c['rows'] as List) AllocatedPrize.fromMap(Map<String, dynamic>.from(r))];
        final docs = [for (final u in c['used'] as List) <String, dynamic>{'used': u}];
        expect([for (final p in PendingStock.takeOff(rows, docs)) p.remainingQuantity], c['left']);
      });
    }
  });

  test('follows every campaign on screen, live, and a move onto the campaign is not counted twice', () async {
    final db = FakeFirebaseFirestore();
    var changes = 0;
    final pending = PendingStock(onChanged: () => changes++);
    addTearDown(pending.dispose);
    final a = _campaign('a', [_row('b1', 'cup', 5), _row('b2', 'cup', 5)]);
    final b = _campaign('b', [_row('b1', 'pen', 9)]);
    pending.follow(db, [a, b]);
    expect(_left(pending.apply(a)), [5, 5]);

    await _wait(db, 'a', 'b1', {'cup': 2});
    await _wait(db, 'b', 'b1', {'pen': 1});
    await pumpEventQueue();
    expect(changes, greaterThan(0));
    final shown = pending.apply(a);
    expect(_left(shown), [3, 5]);
    expect(_left(pending.apply(b)), [8]);

    // One more claim: worked out from the campaign's own rows, not from the
    // rows already reduced.
    await _wait(db, 'a', 'b1', {'cup': 3});
    await pumpEventQueue();
    expect(_left(pending.again(shown)), [2, 5]);

    // The server moved the counts.
    await db.doc('events/a/stock_used/b_b1').set({'units': 0, 'used': <String, dynamic>{}});
    await pumpEventQueue();
    expect(_left(pending.apply(_campaign('a', [_row('b1', 'cup', 2), _row('b2', 'cup', 5)]))), [2, 5]);

    // A campaign that left the screen is forgotten.
    pending.follow(db, [a]);
    expect(_left(pending.again(b)), [9]);
  });

  test('the campaign arrives before the emptied counts: never taken off twice, on any page of the way', () async {
    final db = FakeFirebaseFirestore();
    final pending = PendingStock(onChanged: () {});
    addTearDown(pending.dispose);
    EventModel at(int b1, int b2) => _campaign('a', [_row('b1', 'cup', b1), _row('b2', 'cup', b2)]);
    await _wait(db, 'a', 'b1', {'cup': 2});
    await _wait(db, 'a', 'b2', {'cup': 1});
    pending.follow(db, [at(2, 5)]);
    await pumpEventQueue();
    expect(_left(pending.apply(at(2, 5))), [0, 4]);
    // The move, with an edit of the first branch in the same save.
    expect(_left(pending.apply(at(10, 4))), [10, 4]);
    expect(_left(pending.apply(at(10, 4))), [10, 4], reason: 'built again before the counts come');
    // Then the counts come empty, and a new claim counts from there.
    for (final b in ['b1', 'b2']) {
      await db.doc('events/a/stock_used/b_$b').set({'bucket': 'b_$b', 'units': 0, 'used': <String, dynamic>{}});
    }
    await pumpEventQueue();
    expect(_left(pending.apply(at(10, 4))), [10, 4]);
    await _wait(db, 'a', 'b1', {'cup': 1});
    await pumpEventQueue();
    expect(_left(pending.apply(at(10, 4))), [9, 4]);
  });

  testWidgets('a change that moved nothing: the counts are off again after a few seconds', (tester) async {
    final db = FakeFirebaseFirestore();
    var changes = 0;
    final pending = PendingStock(onChanged: () => changes++);
    EventModel at(int b1, int b2) => _campaign('a', [_row('b1', 'cup', b1), _row('b2', 'cup', b2)]);
    await _wait(db, 'a', 'b1', {'cup': 2});
    await _wait(db, 'a', 'b2', {'cup': 1});
    pending.follow(db, [at(9, 5)]);
    await tester.pump();
    expect(_left(pending.apply(at(9, 5))), [7, 4]);
    final shown = pending.apply(at(10, 5));
    expect(_left(shown), [10, 4], reason: 'the other branch did not change, its count stays off');
    changes = 0;
    await tester.pump(PendingStock.moveGap);
    expect(changes, 1);
    expect(_left(pending.again(shown)), [8, 4]);
    pending.dispose();
  });

  test('nothing but the balances changes on the campaign', () async {
    final db = FakeFirebaseFirestore();
    final pending = PendingStock(onChanged: () {});
    addTearDown(pending.dispose);
    final event = EventModel.fromFirestoreMap('a', {
      ..._campaign('a', [_row('b1', 'cup', 5)]).toFirestore(),
      'lowBranchStockThreshold': 3,
      'voucherSerialMode': 'hidden',
      'brandColor': '#FF6600',
      'wheelLogoUrls': ['https://example.com/a.png'],
      'stockRev': 7,
    });
    await _wait(db, 'a', 'b1', {'cup': 2});
    pending.follow(db, [event]);
    await pumpEventQueue();
    final before = event.toFirestore()..remove('allocatedPrizes');
    final after = pending.apply(event);
    expect((after.toFirestore()..remove('allocatedPrizes')).toString(), before.toString());
    expect(after.stockRev, 7);
    expect(_left(after), [3]);
  });

  test('the stock check before and after the scan sees what waits, in the branch of the receipt', () async {
    final db = FakeFirebaseFirestore();
    final pending = PendingStock(onChanged: () {});
    addTearDown(pending.dispose);
    final event = _campaign('a', [_row('b1', 'cup', 2), _row('b2', 'cup', 1)]);
    pending.follow(db, [event]);
    await _wait(db, 'a', 'b1', {'cup': 2});
    await pumpEventQueue();
    var live = pending.apply(event);
    expect(BranchStockGate.remainingFor(live, 'فرع b1'), 0);
    expect(BranchStockGate.remainingFor(live, 'فرع b2'), 1);
    expect(BranchStockGate.blocksBeforeScan([live]), isFalse);

    await _wait(db, 'a', 'b2', {'cup': 1});
    await pumpEventQueue();
    live = pending.apply(event);
    expect(BranchStockGate.blocksBeforeScan([live]), isTrue);
    expect(BranchStockGate.blocksBeforeScan([live, _campaign('b', [_row('b1', 'pen', 1)])]), isFalse);
  });

  testWidgets('the rep balance window shows the real number and follows it', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = FakeFirebaseFirestore();
    final event = _campaign('a', [_row('b1', 'cup', 9), _row('b2', 'cup', 9)]);
    await db.doc('events/a').set(event.toFirestore());
    await _wait(db, 'a', 'b1', {'cup': 2});
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        branchSpendLoaderProvider.overrideWithValue((_) async => const BranchSpend(invoices: 0, gifts: [])),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: CampaignGiftBalanceDialog(
            event: event,
            isPortalPreview: true,
            portalBranch: PortalBranchOption(id: 'b1', name: 'فرع b1'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.textContaining('7 من إجمالي 20'), findsOneWidget);
    await _wait(db, 'a', 'b1', {'cup': 4});
    await tester.pumpAndSettle();
    expect(find.textContaining('5 من إجمالي 20'), findsOneWidget);
  });

  testWidgets('the rep balance window keeps the last numbers when the campaign stops, and follows it again', (tester) async {
    SharedPreferences.setMockInitialValues({});
    tester.view.physicalSize = const Size(400, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = FakeFirebaseFirestore();
    final opened = _campaign('a', [_row('b1', 'cup', 9)]);
    await db.doc('events/a').set(opened.toFirestore());
    await tester.pumpWidget(ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        branchSpendLoaderProvider.overrideWithValue((_) async => const BranchSpend(invoices: 0, gifts: [])),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: CampaignGiftBalanceDialog(
            event: opened,
            isPortalPreview: true,
            portalBranch: PortalBranchOption(id: 'b1', name: 'فرع b1'),
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
    await db.doc('events/a').set(_campaign('a', [_row('b1', 'cup', 5)]).toFirestore());
    await tester.pumpAndSettle();
    expect(find.textContaining('5 من إجمالي 20'), findsOneWidget);

    (db.doc('events/a') as dynamic).snapshotStreamController.addError(
        FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied'));
    await tester.pumpAndSettle();
    expect(find.textContaining('5 من إجمالي 20'), findsOneWidget);

    // Still stopped: the next try answers «no such document» first.
    await db.doc('events/a').delete();
    await tester.pump(PendingStock.retryAfter);
    await tester.pumpAndSettle();
    expect(find.textContaining('5 من إجمالي 20'), findsOneWidget);

    await db.doc('events/a').set(_campaign('a', [_row('b1', 'cup', 4)]).toFirestore());
    await tester.pumpAndSettle();
    expect(find.textContaining('4 من إجمالي 20'), findsOneWidget);
  });

  testWidgets('the balances screen: a gift waiting to be moved is not a wrong balance', (tester) async {
    tester.view.physicalSize = const Size(1400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final db = FakeFirebaseFirestore();
    await db.doc('company_gifts/cup').set({
      'giftName': 'هدية cup', 'companySlug': 'tag266', 'targetCompany': 'شركة', 'giftType': 'product',
    });
    await db.doc('events/a').set({
      ..._campaign('a', [_row('b1', 'cup', 20), _row('b2', 'cup', 20)]).toFirestore(),
      'companySlug': 'tag266',
    });
    await db.doc('receipts_transactions/r1').set({
      'companySlug': 'tag266',
      'campaignId': 'a',
      'status': 'accepted',
      'branch_id': 'b1',
      'canonical_branch': 'فرع b1',
      'timestamp': Timestamp.now(),
      'claimed_gifts': [
        {'giftId': 'cup', 'giftName': 'هدية cup', 'quantity': 3},
      ],
    });
    await tester.pumpWidget(ProviderScope(
      overrides: [firestoreProvider.overrideWithValue(db)],
      child: const MaterialApp(
        home: Scaffold(body: BranchStockBalancesScreen(lockedCompanySlug: 'tag266', initialEventId: 'a')),
      ),
    ));
    await tester.pumpAndSettle();
    final cell = find.byKey(const ValueKey('stored_remaining_a_فرع b1_cup'));
    final warning = find.descendant(of: cell, matching: find.byIcon(Icons.warning_amber_rounded));
    expect(warning, findsOneWidget);

    await _wait(db, 'a', 'b1', {'cup': 3});
    await tester.pumpAndSettle();
    expect(find.descendant(of: cell, matching: find.textContaining('17')), findsOneWidget);
    expect(warning, findsNothing);
  });

  // The portal pages keep their computed numbers (TAG-261): a change in what
  // waits must compute them again, also while the campaign stays the same.
  for (final (name, screen) in <(String, Widget)>[
    ('balances', const BranchStockBalancesScreen(
        lockedCompanySlug: 'tag266p', initialEventId: 'p', isEmbedded: true, isReadOnly: true)),
    ('vouchers', const CompanyVouchersReportScreen(lockedCompanySlug: 'tag266p', lockedCompanyName: 'شركة')),
    ('gift stock', const CompanyPrizesStockReportScreen(
        lockedCompanySlug: 'tag266p', lockedCompanyName: 'شركة', isEmbedded: true, isReadOnly: true)),
  ]) {
    testWidgets('portal $name: the first count and every later one reach the numbers', (tester) async {
      final original = FlutterError.onError;
      FlutterError.onError = (d) {
        if (!d.toString().contains('A RenderFlex overflowed by')) original?.call(d);
      };
      addTearDown(() => FlutterError.onError = original);
      tester.view.physicalSize = const Size(1400, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final db = FakeFirebaseFirestore();
      await db.doc('company_gifts/v50').set({
        'giftName': 'فاوتشر 50 جنيه', 'companySlug': 'tag266p', 'targetCompany': 'شركة',
        'giftType': 'voucher', 'unitValue': 50, 'totalQuantity': 987, 'availableQuantity': 987,
      });
      await db.doc('events/p').set({
        ..._campaign('p', const []).toFirestore(),
        'companySlug': 'tag266p',
        'allocatedPrizes': [
          {
            'giftId': 'v50', 'giftName': 'فاوتشر 50 جنيه', 'giftType': 'voucher', 'unitValue': 50,
            'branchId': 'b1', 'branchName': 'فرع b1', 'allocatedQuantity': 987, 'remainingQuantity': 987,
          },
        ],
      });
      Future<void> wait(int n) => db.doc('events/p/stock_used/b_b1').set({
            'eventId': 'p', 'bucket': 'b_b1', 'units': n,
            'used': {
              'g:v50#0': {'n': n, 'giftId': 'v50', 'name': 'فاوتشر 50 جنيه', 'branchId': 'b1', 'branchName': 'فرع b1'},
            },
          });
      await tester.pumpWidget(ProviderScope(
        overrides: [firestoreProvider.overrideWithValue(db)],
        child: MaterialApp(home: Scaffold(body: screen)),
      ));
      await tester.pumpAndSettle();
      expect(find.textContaining('983'), findsNothing);

      await wait(4);
      await tester.pumpAndSettle();
      expect(find.textContaining('983'), findsWidgets, reason: 'the first count shows at once');

      await wait(9);
      await tester.pump();
      await tester.pump(LivePace.every);
      await tester.pumpAndSettle();
      expect(find.textContaining('978'), findsWidgets, reason: 'a later count, with the next pace');
      expect(find.textContaining('983'), findsNothing);
    });
  }
}
