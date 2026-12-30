// TAG-264 step 2: with a ready daily summary the portal's receipts page shows
// its totals from it and never loads every receipt until something needs them.
import 'dart:async';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/services/newest_first_source.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tells the three queries apart: the newest receipts, the summary and the
/// whole list, which answers on [release].
class _Line extends LiveQuerySource {
  _Line(this.db);
  final FakeFirebaseFirestore db;
  final List<String> calls = [];
  bool newestFails = false;
  Object? summaryError;
  Query? _whole;
  StreamController<QuerySnapshot>? _live;

  @override
  Stream<QuerySnapshot> watchNewest(Query query) {
    calls.add('newest');
    return newestFails
        ? Stream.error(FirebaseException(plugin: 'firestore', code: 'failed-precondition'))
        : query.snapshots();
  }

  @override
  Stream<QuerySnapshot> watch(Query query) async* {
    if ((await query.limit(1).get()).docs.any((d) => (d.data() as Map).containsKey('dayType'))) {
      calls.add('summary');
      if (summaryError != null) throw summaryError!;
      yield* query.snapshots();
      return;
    }
    calls.add('whole');
    _whole = query;
    _live = StreamController<QuerySnapshot>();
    yield* _live!.stream;
  }

  @override
  Future<void> reconnect(FirebaseFirestore firestore) async => calls.add('reconnect');

  Future<void> release() async => _live!.add(await _whole!.get());
}

var _worlds = 0;

class _World {
  final db = FakeFirebaseFirestore();
  late final line = _Line(db);
  final String slug = 'sum${++_worlds}';
  final now = DateTime.now();
  String get camp => '$slug-a';

  static String day(DateTime d) =>
      '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';

  Future<void> receipts(int count, {String status = 'accepted', String id = '', String branchId = 'b1', String branch = 'سموحة'}) async {
    for (var i = 1; i <= count; i++) {
      await db.collection('receipts_transactions').doc('$status$id$i').set({
        'campaignId': camp,
        'companySlug': slug,
        'targetCompany': slug,
        'status': status,
        'is_valid': status == 'accepted',
        'receipt_number': '$status$id$i',
        'timestamp': Timestamp.fromDate(now.subtract(Duration(milliseconds: i))),
        'target_company_total': 100.0,
        'branch_id': branchId,
        'branch_detected': branch,
        'extracted_products': const [],
      });
    }
  }

  Future<void> summary({DateTime? on, String branch = 'b1', String name = 'سموحة', int accepted = 333}) =>
      db.collection('daily_campaign_branch_sales').doc('u-$branch-${day(on ?? now)}').set({
        'schema': 2,
        'dayType': 'upload',
        'companySlug': slug,
        'campaignId': camp,
        'dateStr': day(on ?? now),
        'branchKey': branch.isEmpty ? 'unknown' : branch,
        'branchId': branch,
        'branchName': name,
        'receiptsCount': accepted + 7,
        'invoicesCount': accepted,
        'rejectedCount': 7,
        'totalSalesAmount': accepted * 100.5,
        'totalUnits': accepted * 2,
        'acceptedDurationSum': 30.0,
        'acceptedDurationCount': 4,
      });

  Future<void> ready(bool value) => db
      .collection('daily_campaign_branch_sales')
      .doc('state_$camp')
      .set({'kind': 'state', 'campaignId': camp, 'companySlug': slug, 'ready': value});

  Future<void> open(
    WidgetTester tester, {
    Size size = const Size(1400, 6000),
    ValueNotifier<bool>? visible,
    List<String> branchNames = const ['سموحة', 'ميامي'],
  }) async {
    final original = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.toString().contains('A RenderFlex overflowed by')) original?.call(details);
    };
    addTearDown(() => FlutterError.onError = original);
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await db.collection('events').doc(camp).set({
      'eventName': slug,
      'companySlug': slug,
      'targetCompany': slug,
      'branchIds': ['b1', 'b2'],
      'branchNames': branchNames,
      'isAllBranches': branchNames.isEmpty,
      'isActive': true,
    });
    await tester.pumpWidget(ProviderScope(
      key: UniqueKey(),
      overrides: [
        firestoreProvider.overrideWithValue(db),
        liveQuerySourceProvider.overrideWithValue(line),
      ],
      child: MaterialApp(
        home: ValueListenableBuilder(
          valueListenable: visible ?? ValueNotifier(true),
          builder: (_, on, child) => Offstage(offstage: !on, child: TickerMode(enabled: on, child: child!)),
          child: InvoicesLogScreen(
            lockedCompanySlug: slug,
            lockedCompanyName: slug,
            initialEventId: camp,
            isEmbedded: true,
          ),
        ),
      ),
    ));
    await settle(tester);
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 40));
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    WholeListSizes.clear();
  });

  testWidgets('totals come from the summary and the whole list stays closed', (tester) async {
    final w = _World();
    await w.receipts(60);
    await w.summary();
    await w.summary(branch: 'b2', name: 'ميامي', accepted: 11);
    await w.summary(on: w.now.subtract(const Duration(days: 1)), accepted: 1000);
    await w.ready(true);
    await w.open(tester);

    expect(w.line.calls, ['newest', 'summary']);
    expect(find.text('344'), findsWidgets, reason: 'today only: 333 + 11');
    expect(find.text('688'), findsWidgets);
    expect(find.textContaining('34572.0'), findsWidgets);
    expect(find.text('7.50s'), findsWidgets);
    expect(find.text('…'), findsNothing);
    expect(find.textContaining('accepted1'), findsWidgets);
    expect(find.textContaining('الباقي لسه بيتحمّل'), findsNothing);
    expect(find.textContaining('توزيع فواتير الفروع'), findsWidgets);

    await tester.tap(find.text('اعرض كل الأيام').first);
    await w.settle(tester);
    expect(find.text('1344'), findsWidgets);
    expect(w.line.calls, ['newest', 'summary']);
    await w.close(tester);
  });

  testWidgets('a new receipt moves the cards when the summary moves', (tester) async {
    final w = _World();
    await w.receipts(3);
    await w.summary(accepted: 3);
    await w.ready(true);
    await w.open(tester);
    await w.summary(accepted: 4);
    await tester.pump(const Duration(seconds: 11));
    await w.settle(tester);
    expect(find.text('4'), findsWidgets);
    await w.close(tester);
  });

  testWidgets('refused receipts load the whole list and count it', (tester) async {
    final w = _World();
    await w.receipts(60);
    await w.receipts(2, status: 'rejected');
    await w.summary();
    await w.ready(true);
    await w.open(tester);
    w.line.calls.clear();
    await tester.tap(find.text('المرفوضة').first);
    await w.settle(tester);
    expect(w.line.calls, ['whole']);
    expect(find.text('333'), findsNothing);
    expect(find.text('…'), findsAtLeastNWidgets(4));
    await w.line.release();
    await w.settle(tester);
    expect(find.textContaining('rejected2'), findsWidgets);
    // Back on the accepted ones: now added up from the receipts.
    await tester.tap(find.text('المقبولة').first);
    await w.settle(tester);
    expect(find.text('60'), findsWidgets);
    expect(w.line.calls, ['whole']);
    await w.close(tester);
  });

  testWidgets('a summary taken back opens the receipts', (tester) async {
    final w = _World();
    await w.receipts(2);
    await w.summary();
    await w.ready(true);
    await w.open(tester);
    await w.ready(false);
    await w.settle(tester);
    expect(w.line.calls, ['newest', 'summary', 'whole']);
    expect(find.text('333'), findsNothing);
    await w.line.release();
    await w.settle(tester);
    expect(find.text('2'), findsWidgets);
    await w.close(tester);
  });

  testWidgets('without the index of the newest the whole list opens', (tester) async {
    final w = _World()..line.newestFails = true;
    await w.receipts(5);
    await w.summary();
    await w.ready(true);
    await w.open(tester);
    expect(w.line.calls.last, 'whole');
    await w.line.release();
    await w.settle(tester);
    expect(find.text('5'), findsWidgets);
    await w.close(tester);
  });

  testWidgets('a refused summary opens the receipts', (tester) async {
    final w = _World();
    w.line.summaryError = FirebaseException(plugin: 'firestore', code: 'permission-denied');
    await w.receipts(5);
    await w.summary();
    await w.ready(true);
    await w.open(tester);
    expect(w.line.calls, ['newest', 'summary', 'whole']);
    await w.line.release();
    await w.settle(tester);
    expect(find.text('5'), findsWidgets);
    await w.close(tester);
  });

  testWidgets('an export loads every receipt first', (tester) async {
    final w = _World();
    await w.receipts(60);
    await w.summary();
    await w.ready(true);
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') copied = (call.arguments as Map)['text'] as String;
      return null;
    });
    addTearDown(() => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(SystemChannels.platform, null));
    await w.open(tester, size: const Size(2400, 6000));
    tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'CSV')).onPressed!();
    await w.settle(tester);
    await tester.tap(find.byIcon(Icons.table_chart_rounded));
    await w.settle(tester);
    expect(w.line.calls, ['newest', 'summary', 'whole']);
    expect(find.text('بنحمّل كل الفواتير. الملف هينزل لوحده لما تكمل.'), findsOneWidget);
    expect(copied, isNull);
    await w.line.release();
    await w.settle(tester);
    expect(RegExp(r'accepted\d+').allMatches(copied!).length, 60);
    await w.close(tester);
  });

  testWidgets('leaving the tab and coming back opens nothing again', (tester) async {
    final w = _World();
    await w.receipts(60);
    await w.summary();
    await w.ready(true);
    final visible = ValueNotifier(true);
    addTearDown(visible.dispose);
    await w.open(tester, visible: visible);
    expect(w.line.calls, ['newest', 'summary']);
    visible.value = false;
    await w.settle(tester);
    visible.value = true;
    await w.settle(tester);
    expect(w.line.calls, ['newest', 'summary']);
    await w.close(tester);
  });

  testWidgets('the branch chart is the same from the summary and from the receipts', (tester) async {
    final w = _World();
    await w.receipts(60);
    await w.receipts(2, id: 'x', branchId: '', branch: 'محل مش معروف');
    await w.receipts(1, id: 'y', branchId: '', branch: 'اسم تاني');
    await w.summary(accepted: 60);
    await w.summary(branch: '', name: '', accepted: 3);
    await w.ready(true);
    await w.open(tester);
    void expectChart({int names = 1}) {
      expect(find.text('إجمالي الفروع النشطة: 1 من أصل 2 فرع معتمد'), findsOneWidget);
      expect(find.text('60 فاتورة'), findsOneWidget);
      expect(find.text('3 فاتورة'), findsOneWidget);
      expect(find.text('فرع غير محدد'), findsNWidgets(names));
    }

    expect(w.line.calls, ['newest', 'summary']);
    expectChart();
    // The row of the uncertain receipts opens them, counted from the receipts.
    await tester.tap(find.text('فرع غير محدد'));
    await w.settle(tester);
    await w.line.release();
    await w.settle(tester);
    expect(find.textContaining('acceptedx1'), findsWidgets);
    expect(find.textContaining('acceptedy1'), findsWidgets);
    expect(find.textContaining('#accepted1'), findsNothing);
    // The branch filter names the picked row too.
    expectChart(names: 2);
    await w.close(tester);
  });

  testWidgets('a campaign without its own branch list keeps the whole receipts', (tester) async {
    final w = _World();
    await w.receipts(60);
    await w.summary();
    await w.ready(true);
    await w.open(tester, branchNames: const []);
    expect(w.line.calls, contains('whole'));
    await w.line.release();
    await w.settle(tester);
    expect(find.text('60 فاتورة'), findsOneWidget);
    await w.close(tester);
  });
}
