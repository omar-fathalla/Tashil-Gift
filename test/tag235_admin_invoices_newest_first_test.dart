import 'dart:async';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/services/newest_first_source.dart';
import 'package:al_mraay/core/services/receipt_deletion.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_storage/firebase_storage.dart' show FirebaseStorage;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

const _newestOnlyText = 'دي أحدث الفواتير بس. الباقي لسه بيتحمّل، والإجماليات هتظهر لما يكمل.';

/// The whole query answers only when [release] is called; small reads answer
/// at once, unless [headFails].
class _SlowLine extends LiveQuerySource {
  final List<Query> opened = [];
  final List<String> calls = [];
  int cancelled = 0;
  bool headFails = false;
  bool _released = false;

  /// How long a small read takes, so the screen draws a frame meanwhile.
  Duration delay = Duration.zero;
  StreamController<QuerySnapshot>? _live;

  /// How many whole queries were closed each time the connection was dropped.
  final List<int> cancelledAtReconnect = [];

  @override
  Future<void> reconnect(FirebaseFirestore firestore) async {
    calls.add('reconnect');
    cancelledAtReconnect.add(cancelled);
  }

  Future<void> release() async {
    _released = true;
    _live!.add(await opened.last.get());
  }

  @override
  Stream<QuerySnapshot> watch(Query query) {
    calls.add('whole');
    opened.add(query);
    _live = StreamController<QuerySnapshot>(onCancel: () => cancelled++);
    if (_released) query.get().then(_live!.add);
    return _live!.stream;
  }

  @override
  Future<QuerySnapshot> fetchFromServer(Query query) async {
    calls.add('server');
    if (delay > Duration.zero) await Future<void>.delayed(delay);
    if (headFails) throw TimeoutException('slow');
    return query.get();
  }

  @override
  Future<QuerySnapshot> fetchFromCache(Query query) async {
    calls.add('cache');
    return FakeFirebaseFirestore().collection('empty').get();
  }
}

class _NoStorage extends Fake implements FirebaseStorage {}

class _World {
  final firestore = FakeFirebaseFirestore();
  final line = _SlowLine();

  /// Stands for the deleteReceipt callable (TAG-233).
  final deleteCalls = <Map<String, Object?>>[];
  bool noStockRow = false;

  Future<Object?> _deleteOnServer(Map<String, Object?> data) async {
    deleteCalls.add(data);
    if (noStockRow && data['withoutReturn'] != true) {
      throw FirebaseFunctionsException(
        code: 'failed-precondition',
        message: '',
        details: {'reason': 'stock_row_missing', 'gifts': ['شنطة ظهر']},
      );
    }
    await firestore.collection('receipts_transactions').doc(data['receiptId']! as String).delete();
    return {'ok': true, 'deleted': true};
  }

  Future<void> add(String id, {required DateTime at, String campaign = 'a', String? number, String status = 'accepted'}) =>
      firestore.collection('receipts_transactions').doc(id).set({
        'campaignId': campaign,
        'companySlug': 'x',
        'targetCompany': 'x',
        'status': status,
        'is_valid': status == 'accepted',
        'receipt_number': number ?? id,
        'receipt_date': '2026-12-27',
        'timestamp': Timestamp.fromDate(at),
        'target_company_total': 100.0,
        'branch_detected': 'سموحة',
        'extracted_products': const [],
      });

  Future<void> open(WidgetTester tester, {String? campaign, bool admin = false}) async {
    // The old compact rows overflow with the wide test font.
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.toString().contains('A RenderFlex overflowed by')) original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
    tester.view.physicalSize = const Size(1400, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final id in ['a', 'b']) {
      await firestore.collection('events').doc(id).set({
        'eventName': 'حملة $id',
        'companySlug': 'x',
        'targetCompany': 'x',
        'branchNames': ['سموحة'],
        'isActive': true,
      });
    }
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(firestore),
        liveQuerySourceProvider.overrideWithValue(line),
        if (admin) ...[
          isAdminProvider.overrideWith((ref) => true),
          firebaseStorageProvider.overrideWithValue(_NoStorage()),
          receiptDeletionProvider.overrideWithValue(ReceiptDeletion(_deleteOnServer)),
        ],
      ],
      child: MaterialApp(home: InvoicesLogScreen(initialEventId: campaign)),
    ));
    await settle(tester);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  /// Unmounting stops the timers of the screen.
  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 30));
  }
}

void main() {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day, 0, 1);
  final yesterday = today.subtract(const Duration(days: 1));

  group('NewestFirstSource', () {
    test('asks for the newest documents before it opens the whole query', () async {
      final world = _World();
      for (var i = 0; i < 40; i++) {
        await world.add('r$i', at: today.add(Duration(seconds: i)));
      }
      final early = <String>[];
      final sub = NewestFirstSource(
        world.line,
        orderField: 'timestamp',
        onEarly: (docs) => early.addAll(docs.map((d) => d.id)),
      ).watch(world.firestore.collection('receipts_transactions')).listen((_) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(world.line.calls, ['cache', 'server', 'whole']);
      expect(early, [for (var i = 39; i >= 15; i--) 'r$i']);
      await sub.cancel();
      expect(world.line.cancelled, 1);
    });

    test('opens the whole query when the newest documents fail', () async {
      final world = _World()..line.headFails = true;
      final sub = NewestFirstSource(
        world.line,
        orderField: 'timestamp',
        onEarly: (_) => fail('nothing arrived early'),
      ).watch(world.firestore.collection('receipts_transactions')).listen((_) {});
      await Future<void>.delayed(const Duration(milliseconds: 20));

      expect(world.line.calls.last, 'whole');
      await sub.cancel();
    });
  });

  test('a number search finds that trans and pos only', () async {
    final world = _World();
    for (final n in ['337/7/268/271226', '337/70/268/271226', '1337/7/268/271226', '337/2/210/261226', '337', '338/7/268']) {
      await world.add('id-${n.replaceAll('/', '_')}', at: today, number: n);
    }
    Future<Set<Object?>> find(String trans, String pos) async => {
          for (final q in receiptNumberQueries(world.firestore.collection('receipts_transactions'), trans: trans, pos: pos))
            for (final d in (await q.get()).docs) d['receipt_number'],
        };

    expect(await find('337', '7'), {'337/7/268/271226'});
    expect(await find('337', ''), {'337/7/268/271226', '337/70/268/271226', '337/2/210/261226', '337'});
  });

  testWidgets('the newest receipts show while the day is loading, without totals', (tester) async {
    final world = _World();
    for (var i = 0; i < 30; i++) {
      await world.add('n${100 + i}', at: today.add(Duration(seconds: i)));
    }
    await world.open(tester);

    expect(find.textContaining('n129'), findsWidgets);
    expect(find.text(_newestOnlyText), findsOneWidget);
    expect(find.text('…'), findsNWidgets(4));
    expect(find.text('30'), findsNothing);
    expect(find.text('25'), findsNothing);

    await world.line.release();
    await world.settle(tester);
    expect(find.text(_newestOnlyText), findsNothing);
    expect(find.text('…'), findsNothing);
    expect(find.text('30'), findsWidgets);
    await world.close(tester);
  });

  testWidgets('a picked campaign still loads its period only', (tester) async {
    final world = _World();
    await world.add('mine-today', at: today);
    await world.add('mine-old', at: yesterday);
    await world.add('other-today', at: today, campaign: 'b');
    await world.open(tester, campaign: 'a');
    await world.line.release();
    await world.settle(tester);

    final loaded = (await world.line.opened.last.get()).docs.map((d) => d.id);
    expect(loaded, isNot(contains('mine-old')));
    expect(find.textContaining('mine-today'), findsWidgets);
    expect(find.textContaining('other-today'), findsNothing);
    await world.close(tester);
  });

  testWidgets('a receipt of another day opens by its number while the day is loading', (tester) async {
    final world = _World();
    await world.add('new', at: today, number: '1/1/268/271226');
    await world.add('old', at: yesterday, number: '337/7/268/261226', status: 'rejected');
    await world.open(tester);
    expect(find.textContaining('337/7/268'), findsNothing);
    world.line.delay = const Duration(milliseconds: 100);

    await tester.tap(find.text('بحث مفصل بالفاتورة'));
    await world.settle(tester);
    await tester.enterText(find.byType(TextField).first, '337');
    await world.settle(tester);
    await tester.tap(find.text('دوّر في كل الأيام'));
    await world.settle(tester);
    // The large query was closed for the lookup and opened again after it.
    expect(world.line.cancelled, 1);
    expect(world.line.opened, hasLength(2));
    // Its answer was still on the way, so the connection was dropped after the
    // query closed and before the number was asked for.
    expect(world.line.cancelledAtReconnect, [1]);
    final dropped = world.line.calls.indexOf('reconnect');
    expect(world.line.calls.sublist(dropped + 1, dropped + 3), ['server', 'server']);

    await tester.tap(find.textContaining('فتح وفحص الفاتورة'));
    await world.settle(tester);
    expect(find.textContaining('337/7/268'), findsWidgets);
    final uploadedAt = find.textContaining('12:01 AM');
    expect(uploadedAt, findsWidgets);

    await world.firestore.collection('receipts_transactions').doc('old').delete();
    await world.settle(tester);
    // The search filter chip still names the number, the receipt is gone.
    expect(uploadedAt, findsNothing);
    await world.close(tester);
  });

  testWidgets('a delete does not wait behind the download of the day', (tester) async {
    final world = _World();
    await world.add('keep', at: today, number: '1/1/268/271226');
    await world.add('gone', at: today.add(const Duration(minutes: 1)), number: '337/7/268/271226');
    await world.open(tester, admin: true);

    await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
    await world.settle(tester);
    await tester.tap(find.textContaining('حذف الفاتورة').last);
    await world.settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'حذف الفاتورة'));
    await world.settle(tester);

    expect(world.line.cancelledAtReconnect, [1]);
    // The download starts again after it.
    expect(world.line.opened, hasLength(2));
    final left = await world.firestore.collection('receipts_transactions').get();
    expect(left.docs.map((d) => d.id), ['keep']);
    expect(find.textContaining('337/7/268'), findsNothing);
    await world.close(tester);
  });

  testWidgets('TAG-233: a gift with no stock row is deleted only after a second yes', (tester) async {
    final world = _World()..noStockRow = true;
    await world.add('gone', at: today, number: '337/7/268/271226');
    await world.open(tester, admin: true);
    // The full answer replaces the receipts an earlier test left on the screen.
    await world.line.release();
    await world.settle(tester);

    Future<void> askToDelete() async {
      await tester.tap(find.byIcon(Icons.more_vert_rounded).first);
      await world.settle(tester);
      await tester.tap(find.textContaining('حذف الفاتورة').last);
      await world.settle(tester);
      await tester.tap(find.widgetWithText(FilledButton, 'حذف الفاتورة'));
      await world.settle(tester);
      expect(find.text('الهدية مش هترجع للرصيد'), findsOneWidget);
      expect(find.textContaining('شنطة ظهر'), findsOneWidget);
    }

    Future<bool> stored() async =>
        (await world.firestore.collection('receipts_transactions').doc('gone').get()).exists;

    await askToDelete();
    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await world.settle(tester);
    expect(await stored(), isTrue);
    expect(world.deleteCalls, hasLength(1));

    await askToDelete();
    await tester.tap(find.widgetWithText(FilledButton, 'حذف الفاتورة'));
    await world.settle(tester);
    expect(await stored(), isFalse);
    expect(world.deleteCalls.last, {'receiptId': 'gone', 'withoutReturn': true});
    await world.close(tester);
  });
}
