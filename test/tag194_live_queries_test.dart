import 'dart:async';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/utils/browser_online.dart';
import 'package:al_mraay/core/services/live_queries.dart';
import 'package:al_mraay/core/widgets/live_queries_placeholder.dart';
import 'package:al_mraay/core/widgets/portal_data_error_view.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/campaigns_comparison_analytics_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_vouchers_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/daily_branch_sales_screen.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _savedText = 'أرقام محفوظة على الجهاز، بنحدّثها…';
const _slowText = 'الأرقام الجديدة لسه بتتحمّل من السيرفر…';

class _Metadata implements SnapshotMetadata {
  _Metadata(this.isFromCache);
  @override
  final bool isFromCache;
  @override
  bool get hasPendingWrites => false;
}

class _Snapshot implements QuerySnapshot<Object?> {
  _Snapshot(this.docs, {required bool fromCache}) : metadata = _Metadata(fromCache);
  @override
  final List<QueryDocumentSnapshot<Object?>> docs;
  @override
  final SnapshotMetadata metadata;
  @override
  int get size => docs.length;
  @override
  List<DocumentChange<Object?>> get docChanges => const [];
}

class _FakeSource extends LiveQuerySource {
  final List<(Query, StreamController<QuerySnapshot>)> opened = [];
  final List<Query> asked = [];

  @override
  Stream<QuerySnapshot> watch(Query query) {
    final stream = StreamController<QuerySnapshot>.broadcast();
    opened.add((query, stream));
    return stream.stream;
  }

  @override
  Future<QuerySnapshot> fetchFromServer(Query query) async {
    asked.add(query);
    return _Snapshot((await query.get()).docs, fromCache: false);
  }

  /// Query [i], in the order it was opened, answers with what the fake
  /// database holds now, or with [docs].
  Future<void> answer(int i, {required bool fromCache, List<QueryDocumentSnapshot>? docs}) async {
    final (query, stream) = opened[i];
    stream.add(_Snapshot(docs ?? (await query.get()).docs, fromCache: fromCache));
  }

  void fail(int i, String code) => opened[i].$2.addError(FirebaseException(plugin: 'firestore', code: code));
}

var _companies = 0;

class _World {
  final db = FakeFirebaseFirestore();
  final source = _FakeSource();

  /// Saved documents live in a static map, so every test uses its own company.
  final String slug = 'tag194co${++_companies}';
  String get campaign => '$slug-a';

  Future<void> init() async {
    await db.collection('events').doc(campaign).set({
      'eventName': campaign,
      'companySlug': slug,
      'targetCompany': slug,
      'branchNames': ['سموحة'],
      'branchIds': ['b1'],
      'isActive': true,
      'allocatedPrizes': [
        {
          'giftId': 'g1',
          'giftName': 'فاوتشر 50 جنيه',
          'giftType': 'voucher',
          'unitValue': 50,
          'branchId': 'b1',
          'branchName': 'سموحة',
          'allocatedQuantity': 40,
          'remainingQuantity': 40,
        },
      ],
    });
    await db.collection('company_gifts').doc('g1').set({
      'companySlug': slug,
      'giftName': 'فاوتشر 50 جنيه',
      'giftType': 'voucher',
      'unitValue': 50,
      'totalQuantity': 40,
      'availableQuantity': 40,
    });
    final now = DateTime.now();
    await db.collection('receipts_transactions').doc('$slug-r1').set({
      'campaignId': campaign,
      'companySlug': slug,
      'status': 'accepted',
      'is_valid': true,
      'receipt_number': '1',
      'receipt_date': '${now.year}-${now.month}-${now.day}',
      'timestamp': Timestamp.fromDate(now),
      'target_company_total': 7319.0,
      'branch_detected': 'سموحة',
      'branch_id': 'b1',
      'extracted_products': const [],
    });
  }

  Widget app(Widget home) => ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          liveQuerySourceProvider.overrideWithValue(source),
        ],
        child: MaterialApp(home: Scaffold(body: home)),
      );
}

class _Screen {
  const _Screen(this.name, this.queries, this.exportIcon, this.build);
  final String name;

  /// How many live queries it opens; the receipts are always the last one.
  final int queries;
  final IconData exportIcon;
  final Widget Function(_World w) build;
}

final _screens = [
  _Screen('daily sales', 3, Icons.table_chart_rounded,
      (w) => DailyBranchSalesScreen(lockedCompanySlug: w.slug, initialEventId: w.campaign)),
  _Screen('balances', 4, Icons.table_chart_rounded,
      (w) => BranchStockBalancesScreen(lockedCompanySlug: w.slug, initialEventId: w.campaign, isEmbedded: true)),
  _Screen('vouchers', 3, Icons.table_chart_rounded,
      (w) => CompanyVouchersReportScreen(lockedCompanySlug: w.slug, lockedCompanyName: w.slug)),
  _Screen(
      'gift stock',
      3,
      Icons.table_chart_rounded,
      (w) => CompanyPrizesStockReportScreen(
          lockedCompanySlug: w.slug, lockedCompanyName: w.slug, isEmbedded: true, isReadOnly: true)),
  _Screen('comparison', 2, Icons.file_download_rounded,
      (w) => CampaignsComparisonAnalyticsScreen(lockedCompanySlug: w.slug, lockedCompanyName: w.slug, isEmbedded: true)),
];

/// Rows older than TAG-194 overflow with the wide test font.
void _ignoreOldRowOverflows() {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    final text = details.toString();
    if (text.contains('A RenderFlex overflowed by') &&
        !text.contains('report_scope_line.dart') &&
        !text.contains('saved_data_notice.dart')) {
      return;
    }
    original?.call(details);
  };
  addTearDown(() => FlutterError.onError = original);
}

/// pumpAndSettle never ends here: the notice has a spinner.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<_World> _pump(WidgetTester tester, Widget Function(_World) screen, {Size size = const Size(1280, 2400)}) async {
  _ignoreOldRowOverflows();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final w = _World();
  await w.init();
  await tester.pumpWidget(w.app(screen(w)));
  await _settle(tester);
  return w;
}

Future<void> _answerAll(WidgetTester tester, _World w, int queries, {required bool fromCache}) async {
  for (var i = 0; i < queries; i++) {
    await w.source.answer(i, fromCache: fromCache);
  }
  await _settle(tester);
}

bool _tappable(WidgetTester tester, IconData icon) => _canTap(tester, find.byIcon(icon).first);

bool _canTap(WidgetTester tester, Finder target) {
  final found = find
      .ancestor(
        of: target,
        matching: find.byWidgetPredicate((w) => w is ButtonStyleButton || w is InkWell),
      )
      .evaluate()
      .map((e) => e.widget)
      .toList();
  expect(found, isNotEmpty);
  return found.every((w) => w is ButtonStyleButton ? w.enabled : (w as InkWell).onTap != null);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('LiveQueries', () {
    late FakeFirebaseFirestore db;
    late _FakeSource source;
    late LiveQueries queries;
    var changes = 0;

    void open(String name, {String? key}) => queries.open(
        name, source, db.collection(name), cacheKey: key ?? 'unit$_companies/$name');

    setUp(() async {
      _companies++;
      changes = 0;
      db = FakeFirebaseFirestore();
      await db.collection('a').doc('1').set({'n': 1});
      await db.collection('b').doc('1').set({'n': 1});
      source = _FakeSource();
      queries = LiveQueries(onChanged: () => changes++);
    });
    tearDown(() => queries.dispose());

    test('the state is the worst of all queries', () async {
      expect(queries.state, DataFreshness.idle);
      expect(queries.blocksExport, isFalse);
      open('a');
      open('b');
      expect(queries.hasAll, isFalse);
      await source.answer(0, fromCache: false);
      await source.answer(1, fromCache: true);
      await pumpEventQueue();
      expect(queries.hasAll, isTrue);
      expect(queries.state, DataFreshness.saved);
      expect(queries.blocksExport, isTrue);

      await source.answer(1, fromCache: false);
      await pumpEventQueue();
      expect(queries.state, DataFreshness.confirmed);
      expect(queries.blocksExport, isFalse);

      source.fail(0, 'permission-denied');
      await pumpEventQueue();
      expect(queries.state, DataFreshness.failed);
      expect('${queries.error}', contains('permission-denied'));
    });

    test('opening again with the same key does nothing; a new key drops the old query', () async {
      open('a');
      open('a');
      expect(source.opened, hasLength(1));
      await source.answer(0, fromCache: false);
      await pumpEventQueue();
      open('a', key: 'unit$_companies/other');
      expect(source.opened, hasLength(2));
      expect(queries.docs('a'), isNull);
      final before = changes;
      await source.answer(0, fromCache: false);
      await pumpEventQueue();
      expect(queries.docs('a'), isNull);
      expect(changes, before);
    });

    test('only an empty answer from the server clears what is saved', () async {
      open('a');
      await source.answer(0, fromCache: true);
      await source.answer(0, fromCache: true, docs: const []);
      await pumpEventQueue();
      expect(queries.docs('a'), hasLength(1));
      await source.answer(0, fromCache: false, docs: const []);
      await pumpEventQueue();
      expect(queries.docs('a'), isEmpty);
    });

    test('an empty copy from the device is nothing to show until the server confirms it', () async {
      open('a');
      queries.open('b', source, db.collection('b'), cacheKey: 'unit$_companies/b', mayBeEmpty: true);
      await source.answer(0, fromCache: true, docs: const []);
      await source.answer(1, fromCache: true, docs: const []);
      await pumpEventQueue();
      expect(queries.docs('a'), isNull);
      expect(queries.docs('b'), isEmpty);
      expect(queries.hasAll, isFalse);
      await source.answer(0, fromCache: false, docs: const []);
      await pumpEventQueue();
      expect(queries.docs('a'), isEmpty);
      expect(queries.hasAll, isTrue);
    });

    test('refresh asks only for the queries the server did not confirm', () async {
      open('a');
      open('b');
      await source.answer(0, fromCache: false);
      await source.answer(1, fromCache: true);
      await pumpEventQueue();
      await queries.refresh();
      expect(source.asked, hasLength(1));
      expect(source.opened, hasLength(3));
      await source.answer(2, fromCache: false);
      await pumpEventQueue();
      expect(queries.state, DataFreshness.confirmed);
    });
  });

  for (final s in _screens) {
    group(s.name, () {
      for (final width in [1280.0, 360.0]) {
        testWidgets('one unconfirmed query keeps the notice and the export closed at $width', (tester) async {
          final w = await _pump(tester, s.build, size: Size(width, 2400));
          expect(w.source.opened, hasLength(s.queries));
          expect(find.byIcon(s.exportIcon), findsNothing);

          await _answerAll(tester, w, s.queries, fromCache: true);
          expect(find.text(_savedText), findsOneWidget);
          expect(_tappable(tester, s.exportIcon), isFalse);

          await _answerAll(tester, w, s.queries - 1, fromCache: false);
          expect(find.text(_savedText), findsOneWidget);
          expect(_tappable(tester, s.exportIcon), isFalse);

          await tester.pump(LiveDataFreshness.slowAfter);
          expect(find.text(_slowText), findsOneWidget);
          expect(find.text('حدّث'), findsOneWidget);

          await w.source.answer(s.queries - 1, fromCache: false);
          await _settle(tester);
          expect(find.text(_savedText), findsNothing);
          expect(find.text(_slowText), findsNothing);
          expect(_tappable(tester, s.exportIcon), isTrue);
          expect(tester.takeException(), isNull);
          await tester.pumpWidget(const SizedBox());
        });
      }

      testWidgets('an error with nothing saved offers a retry, not zeros', (tester) async {
        final w = await _pump(tester, s.build);
        w.source.fail(s.queries - 1, 'permission-denied');
        await _settle(tester);
        expect(find.byType(PortalDataErrorView), findsOneWidget);
        await tester.tap(find.text('إعادة المحاولة'));
        await _settle(tester);
        final again = w.source.opened.length;
        expect(again, greaterThan(s.queries));
        for (var i = 0; i < again; i++) {
          await w.source.answer(i, fromCache: false);
        }
        await _settle(tester);
        expect(find.byType(PortalDataErrorView), findsNothing);
        expect(_tappable(tester, s.exportIcon), isTrue);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('first open without a connection: loading, then a retry, never zeros', (tester) async {
        final w = await _pump(tester, s.build);
        for (var i = 0; i < s.queries; i++) {
          await w.source.answer(i, fromCache: true, docs: const []);
        }
        await _settle(tester);
        expect(find.byType(LiveQueriesPlaceholder), findsOneWidget);
        expect(find.byIcon(s.exportIcon), findsNothing);
        await tester.pump(LiveDataFreshness.slowAfter);
        expect(find.byType(PortalDataErrorView), findsNothing);
        expect(find.textContaining('لسه بتتحمّل'), findsOneWidget);
        expect(find.text('إعادة المحاولة'), findsOneWidget);
        addTearDown(() => browserOnline.value = true);
        browserOnline.value = false;
        await _settle(tester);
        expect(find.byType(PortalDataErrorView), findsOneWidget);
        browserOnline.value = true;

        // The connection is back: the same live queries answer.
        await _answerAll(tester, w, s.queries, fromCache: false);
        expect(find.byType(LiveQueriesPlaceholder), findsNothing);
        expect(_tappable(tester, s.exportIcon), isTrue);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('saved campaigns with receipts never loaded are not shown as zero', (tester) async {
        final w = await _pump(tester, s.build);
        await _answerAll(tester, w, s.queries - 1, fromCache: true);
        await w.source.answer(s.queries - 1, fromCache: true, docs: const []);
        await _settle(tester);
        expect(find.byType(LiveQueriesPlaceholder), findsOneWidget);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('an error over saved numbers keeps them and says so', (tester) async {
        final w = await _pump(tester, s.build);
        await _answerAll(tester, w, s.queries, fromCache: true);
        w.source.fail(s.queries - 1, 'permission-denied');
        await _settle(tester);
        expect(find.textContaining('مفيش صلاحية'), findsOneWidget);
        expect(find.byIcon(s.exportIcon), findsWidgets);
        expect(_tappable(tester, s.exportIcon), isFalse);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('receipts deleted on the server do not stay from the last visit', (tester) async {
        final w = await _pump(tester, s.build);
        await _answerAll(tester, w, s.queries, fromCache: false);
        Iterable<String> texts() => tester.widgetList<Text>(find.byType(Text)).map((t) => t.data ?? '');
        final hadSales = texts().any((t) => t.contains('7,319') || t.contains('7319'));
        if (s.name == 'daily sales' || s.name == 'comparison') expect(hadSales, isTrue);

        await tester.pumpWidget(const SizedBox());
        await tester.pumpWidget(w.app(s.build(w)));
        await _settle(tester);
        expect(find.text(_savedText), findsOneWidget);
        for (var i = s.queries; i < s.queries * 2; i++) {
          await w.source.answer(i, fromCache: false, docs: i == s.queries * 2 - 1 ? const [] : null);
        }
        await _settle(tester);
        expect(find.text(_savedText), findsNothing);
        expect(texts().any((t) => t.contains('7,319') || t.contains('7319')), isFalse);
        await tester.pumpWidget(const SizedBox());
      });
    });
  }

  testWidgets('balances: cells, bulk, save and settlement wait for the server; typed numbers stay', (tester) async {
    final w = await _pump(tester, _screens[1].build);
    await _answerAll(tester, w, 4, fromCache: false);
    final cell = find.byWidgetPredicate((x) => x is TextField && x.controller?.text == '40');
    expect(cell, findsOneWidget);
    await tester.enterText(cell, '55');
    await _settle(tester);

    void expectOpen(bool open) {
      final typed = tester.widget<TextField>(
          find.byWidgetPredicate((x) => x is TextField && x.controller?.text == '55'));
      expect(typed.readOnly, !open);
      expect(find.byIcon(Icons.save_rounded), findsNWidgets(2));
      for (final target in [
        find.byIcon(Icons.save_rounded).first,
        find.byIcon(Icons.save_rounded).last,
        find.text('تطبيق موحد على كافة الفروع'),
        find.text('تصفير الصنف'),
        find.text('تصفير كل الأرصدة (0)'),
        find.byIcon(Icons.published_with_changes_rounded).first,
      ]) {
        expect(_canTap(tester, target), open, reason: '$target');
      }
    }

    expectOpen(true);
    await w.source.answer(3, fromCache: true);
    await _settle(tester);
    expect(find.text(_savedText), findsOneWidget);
    expectOpen(false);

    await w.source.answer(3, fromCache: false);
    await _settle(tester);
    expectOpen(true);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('balances: a settlement opened before the connection dropped is not run', (tester) async {
    final w = await _pump(tester, _screens[1].build);
    await _answerAll(tester, w, 4, fromCache: false);
    await tester.tap(find.byIcon(Icons.published_with_changes_rounded).first);
    await _settle(tester);
    expect(find.text('تأكيد التسوية والأرشفة'), findsOneWidget);

    await w.source.answer(3, fromCache: true);
    await _settle(tester);
    await tester.tap(find.text('تأكيد التسوية والأرشفة'));
    await _settle(tester);
    expect(find.textContaining('التعديل هيفتح أول ما'), findsOneWidget);
    expect((await w.db.collection('campaign_stock_settlements').get()).docs, isEmpty);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('gift stock: the movements ledger has its own notice', (tester) async {
    final w = await _pump(tester, _screens[3].build);
    await w.db.collection('gift_stock_movements').doc('m1').set({
      'companySlug': w.slug,
      'giftId': 'g1',
      'giftName': 'فاوتشر 50 جنيه',
      'movementType': 'supply_batch',
      'quantityChange': 40,
      'timestamp': Timestamp.now(),
    });
    await _answerAll(tester, w, 3, fromCache: false);
    expect(find.text(_savedText), findsNothing);

    await tester.tap(find.textContaining('حركات').first);
    await _settle(tester);
    expect(w.source.opened, hasLength(4));
    await w.source.answer(3, fromCache: true);
    await _settle(tester);
    expect(find.text(_savedText), findsOneWidget);
    await w.source.answer(3, fromCache: false);
    await _settle(tester);
    expect(find.text(_savedText), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('invoices: the cards say they cover today only, and one tap shows all days', (tester) async {
    final w = await _pump(
        tester, (w) => InvoicesLogScreen(lockedCompanySlug: w.slug, lockedCompanyName: w.slug, isEmbedded: true));
    await w.source.answer(w.source.opened.length - 1, fromCache: false);
    await _settle(tester);
    expect(find.text('فواتير النهارده بس'), findsOneWidget);
    await tester.tap(find.text('اعرض كل الأيام'));
    await _settle(tester);
    await w.source.answer(w.source.opened.length - 1, fromCache: false);
    await _settle(tester);
    expect(find.text('كل الأيام'), findsOneWidget);
    expect(find.text('اعرض كل الأيام'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
}
