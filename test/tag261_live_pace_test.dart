import 'dart:async';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/services/live_pace.dart';
import 'package:al_mraay/core/utils/memo.dart';
import 'package:al_mraay/features/admin/presentation/campaign_reports_screen.dart';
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
  final String slug = 'tag261co${++_companies}';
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

  /// A new accepted receipt with one voucher, and the live answer that brings it.
  Future<void> addReceipt(int n, {double total = 100}) async {
    final now = DateTime.now();
    await db.collection('receipts_transactions').doc('$slug-n$n').set({
      'campaignId': campaign,
      'companySlug': slug,
      'status': 'accepted',
      'is_valid': true,
      'receipt_number': 'n$n',
      'receipt_date': '${now.year}-${now.month}-${now.day}',
      'timestamp': Timestamp.fromDate(now),
      'target_company_total': total,
      'branch_detected': 'سموحة',
      'branch_id': 'b1',
      'extracted_products': const [],
      'claimed_gifts': [
        {'giftId': 'g1', 'giftName': 'فاوتشر 50 جنيه', 'giftType': 'voucher', 'unitValue': 50, 'quantity': 1},
      ],
    });
  }

  Future<void> setStock(int allocated) => db.collection('events').doc(campaign).update({
        'allocatedPrizes': [
          {
            'giftId': 'g1',
            'giftName': 'فاوتشر 50 جنيه',
            'giftType': 'voucher',
            'unitValue': 50,
            'branchId': 'b1',
            'branchName': 'سموحة',
            'allocatedQuantity': allocated,
            'remainingQuantity': allocated,
          },
        ],
      });

  Widget app(Widget home) => ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          liveQuerySourceProvider.overrideWithValue(source),
        ],
        child: MaterialApp(home: Scaffold(body: home)),
      );
}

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


class _Screen {
  const _Screen(this.name, this.receipts, this.build, {this.oneTotal, this.twoTotal});
  final String name;

  /// Which of its live queries is the receipts one.
  final int receipts;
  final Widget Function(_World w) build;

  /// A number of the first receipt, and the same after one of 100 more.
  final String? oneTotal, twoTotal;
}

final _screens = [
  _Screen('reports', 0,
      (w) => CampaignReportsScreen(lockedCompanySlug: w.slug, lockedCompanyName: w.slug, initialEventId: w.campaign, isEmbedded: true),
      oneTotal: '7319.0', twoTotal: '7419.0'),
  _Screen('daily sales', 2, (w) => DailyBranchSalesScreen(lockedCompanySlug: w.slug, initialEventId: w.campaign),
      oneTotal: '7,319', twoTotal: '7,419'),
  _Screen('balances', 3,
      (w) => BranchStockBalancesScreen(
          lockedCompanySlug: w.slug, initialEventId: w.campaign, isEmbedded: true, isReadOnly: true)),
  _Screen('vouchers', 2, (w) => CompanyVouchersReportScreen(lockedCompanySlug: w.slug, lockedCompanyName: w.slug)),
  _Screen('gift stock', 2,
      (w) => CompanyPrizesStockReportScreen(
          lockedCompanySlug: w.slug, lockedCompanyName: w.slug, isEmbedded: true, isReadOnly: true)),
  _Screen('comparison', 1,
      (w) => CampaignsComparisonAnalyticsScreen(lockedCompanySlug: w.slug, lockedCompanyName: w.slug, isEmbedded: true)),
  _Screen('invoices', 1,
      (w) => InvoicesLogScreen(lockedCompanySlug: w.slug, initialEventId: w.campaign, isEmbedded: true),
      oneTotal: '7,319', twoTotal: '7,419'),
];

class _Open {
  _Open(this.tester, this.w, this.visible, this.computed);
  final WidgetTester tester;
  final _World w;
  final ValueNotifier<bool> visible;
  final List<StatefulWidget> computed;

  /// How often the screen itself computed since the last call.
  int count(Object screen) {
    final n = computed.where((t) => t.runtimeType == screen).length;
    computed.clear();
    return n;
  }

  Future<void> show(bool value) async {
    visible.value = value;
    await _settle(tester);
  }
}

/// Opens a screen the way the portal holds a tab, with every query confirmed.
Future<_Open> _open(WidgetTester tester, Widget Function(_World) screen) async {
  _ignoreOldRowOverflows();
  tester.view.physicalSize = const Size(1280, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final w = _World();
  await w.init();
  final computed = <StatefulWidget>[];
  LivePace.debugOnCompute = computed.add;
  addTearDown(() => LivePace.debugOnCompute = null);
  final visible = ValueNotifier(true);
  addTearDown(visible.dispose);
  final child = screen(w);
  await tester.pumpWidget(w.app(ValueListenableBuilder(
    valueListenable: visible,
    builder: (_, on, _) => Offstage(offstage: !on, child: TickerMode(enabled: on, child: child)),
  )));
  await _settle(tester);
  for (var i = 0; i < w.source.opened.length; i++) {
    await w.source.answer(i, fromCache: false);
    // One query may open only after another answered.
    await _settle(tester);
  }
  await _settle(tester);
  // Nothing of the opening is left to wait for.
  await tester.pump(LivePace.every);
  await _settle(tester);
  computed.clear();
  return _Open(tester, w, visible, computed);
}

Finder _text(String text) => find.textContaining(text, findRichText: true, skipOffstage: false);

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final s in _screens) {
    group(s.name, () {
      testWidgets('hidden: 5 receipts compute nothing, coming back computes once', (tester) async {
        final o = await _open(tester, s.build);
        final type = s.build(o.w).runtimeType;
        await o.show(false);
        expect(o.count(type), 0, reason: 'hiding the screen');
        for (var i = 0; i < 5; i++) {
          await o.w.addReceipt(i, total: i == 0 ? 100 : 0);
          await o.w.source.answer(s.receipts, fromCache: false);
          await tester.pump(const Duration(seconds: 4));
        }
        expect(o.computed, isEmpty);
        await o.show(true);
        await tester.pump(LivePace.every);
        expect(o.count(type), 1);
        if (s.twoTotal != null) expect(_text(s.twoTotal!), findsWidgets);

        await o.show(false);
        await o.show(true);
        expect(o.count(type), 1);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('visible: 10 receipts in 5 seconds compute once', (tester) async {
        final o = await _open(tester, s.build);
        final type = s.build(o.w).runtimeType;
        for (var i = 0; i < 10; i++) {
          await o.w.addReceipt(i, total: i == 0 ? 100 : 0);
          await o.w.source.answer(s.receipts, fromCache: false);
          await tester.pump(const Duration(milliseconds: 500));
        }
        expect(o.computed, isEmpty);
        if (s.oneTotal != null) expect(_text(s.oneTotal!), findsWidgets);
        await tester.pump(LivePace.every);
        await _settle(tester);
        expect(o.count(type), 1);
        if (s.twoTotal != null) expect(_text(s.twoTotal!), findsWidgets);
        await tester.pump(LivePace.every);
        expect(o.count(type), 0);
        await tester.pumpWidget(const SizedBox());
      });

      testWidgets('a lost connection shows at once', (tester) async {
        final o = await _open(tester, s.build);
        expect(find.text(_savedText), findsNothing);
        await o.w.source.answer(s.receipts, fromCache: true);
        await tester.pump(const Duration(milliseconds: 20));
        expect(find.text(_savedText), findsOneWidget);
        await o.w.source.answer(s.receipts, fromCache: false);
        await tester.pump(const Duration(milliseconds: 20));
        expect(find.text(_savedText), findsNothing);
        o.w.source.fail(s.receipts, 'unavailable');
        await tester.pump(const Duration(milliseconds: 20));
        expect(find.text(_savedText), findsNothing);
        expect(_text('حدّث'), findsWidgets);
        await tester.pumpWidget(const SizedBox());
      });
    });
  }

  for (final readOnly in [false, true]) {
    testWidgets('balances ${readOnly ? 'read-only wait' : 'being edited follow every update; typed cells stay'}',
        (tester) async {
      final o = await _open(
          tester,
          (w) => BranchStockBalancesScreen(
              lockedCompanySlug: w.slug, initialEventId: w.campaign, isEmbedded: true, isReadOnly: readOnly));
      Iterable<String> cells() => tester
          .widgetList<EditableText>(find.byType(EditableText, skipOffstage: false))
          .map((e) => e.controller.text);
      await o.w.setStock(55);
      await o.w.source.answer(0, fromCache: false);
      await tester.pump(const Duration(milliseconds: 20));
      if (readOnly) {
        expect(o.computed, isEmpty);
        await tester.pumpWidget(const SizedBox());
        return;
      }
      expect(cells(), contains('55'));

      await tester.enterText(find.widgetWithText(TextField, '55').first, '70');
      await o.show(false);
      await o.w.setStock(60);
      await o.w.source.answer(0, fromCache: false);
      await _settle(tester);
      await o.show(true);
      expect(cells(), contains('70'));
      expect(cells(), isNot(contains('60')));
      await tester.pumpWidget(const SizedBox());
    });
  }

  // The admin refuses and re-checks receipts on these screens.
  for (final (name, build) in <(String, Widget Function(_World))>[
    ('invoices', (w) => InvoicesLogScreen(initialEventId: w.campaign)),
    ('reports', (w) => CampaignReportsScreen(initialEventId: w.campaign)),
  ]) {
    testWidgets('admin $name: every update shows at once', (tester) async {
      final o = await _open(tester, build);
      final receipts = o.w.source.opened.lastIndexWhere((q) => q.$2.hasListener);
      expect(_text('7,419'), findsNothing);
      await o.w.addReceipt(0);
      await o.w.source.answer(receipts, fromCache: false);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 50));
      expect(o.count(build(o.w).runtimeType), greaterThan(0));
      expect(_text(name == 'reports' ? '7419' : '7,419'), findsWidgets);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 40));
    });
  }

  testWidgets('a filter changed in the hidden screen is right when it is back', (tester) async {
    final campaign = ValueNotifier<String?>(null);
    addTearDown(campaign.dispose);
    final o = await _open(
        tester,
        (w) => ValueListenableBuilder(
              valueListenable: campaign,
              builder: (_, id, _) =>
                  DailyBranchSalesScreen(lockedCompanySlug: w.slug, initialEventId: w.campaign, lockedEventId: id),
            ));
    await o.w.db.collection('events').doc('${o.w.slug}-b').set({
      'eventName': 'another',
      'companySlug': o.w.slug,
      'targetCompany': o.w.slug,
      'branchNames': ['سموحة'],
      'isActive': true,
    });
    await o.w.source.answer(0, fromCache: false);
    await tester.pump(LivePace.every);
    await _settle(tester);
    expect(_text('7,319'), findsWidgets);
    o.computed.clear();
    await o.show(false);
    campaign.value = '${o.w.slug}-b';
    await _settle(tester);
    expect(o.computed, isEmpty);
    await o.show(true);
    expect(_text('7,319'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('an export takes the receipts that are still waiting to show', (tester) async {
    var numbers = 1;
    final exported = <int>[];
    final key = GlobalKey<_ProbeState>();
    await tester.pumpWidget(MaterialApp(home: _Probe(key: key, numbers: () => numbers, exported: exported.add)));
    numbers = 2;
    key.currentState!.liveDataChanged();
    await tester.pump();
    expect(find.text('1'), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    await tester.pump();
    expect(exported, [2]);
    expect(find.text('2'), findsOneWidget);
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(exported, [2, 2]);
  });

  testWidgets('PacedStreamBuilder: first data and errors at once, like StreamBuilder on a new stream',
      (tester) async {
    Widget app(Stream<int> stream) => MaterialApp(
        home: PacedStreamBuilder<int>(stream: stream, builder: (_, s) => Text('${s.connectionState.name} ${s.data} ${s.error}')));
    final one = StreamController<int>(), two = StreamController<int>();
    await tester.pumpWidget(app(one.stream));
    expect(find.text('waiting null null'), findsOneWidget);
    one.add(1);
    await tester.pump(Duration.zero);
    await tester.pump();
    expect(find.text('active 1 null'), findsOneWidget);
    one.add(2);
    await tester.pump(const Duration(seconds: 9));
    expect(find.text('active 1 null'), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(find.text('active 2 null'), findsOneWidget);
    await tester.pumpWidget(app(two.stream));
    expect(find.text('waiting 2 null'), findsOneWidget);
    two.addError('no');
    await tester.pump(Duration.zero);
    await tester.pump();
    expect(find.text('active null no'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  test('Memo computes again only when an input changes', () {
    final memo = Memo<int>();
    var runs = 0;
    int run() => ++runs;
    final docs = [1];
    expect(memo.of([docs, 'a'], run), 1);
    expect(memo.of([docs, 'a'], run), 1);
    expect(memo.of([docs, 'b'], run), 2);
    expect(memo.of([[1], 'b'], run), 3);
  });
}

class _Probe extends StatefulWidget {
  const _Probe({super.key, required this.numbers, required this.exported});
  final int Function() numbers;
  final void Function(int) exported;

  @override
  State<_Probe> createState() => _ProbeState();
}

class _ProbeState extends State<_Probe> with LivePace {
  @override
  Object? get liveStatus => null;

  @override
  Widget build(BuildContext context) => paced(context, () {
        final n = widget.numbers();
        return TextButton(onPressed: withLatest('x', () => widget.exported(n)), child: Text('$n'));
      });
}
