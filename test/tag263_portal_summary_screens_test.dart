// TAG-263: «التحليلات» and «المبيعات اليومية» show the same numbers from the
// server's ready totals as from the receipts, and read the receipts whenever
// the totals are not marked ready.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/campaign_reports_screen.dart';
import 'package:al_mraay/features/company_portal/domain/campaign_day.dart';
import 'package:al_mraay/features/company_portal/domain/daily_summary.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/presentation/campaigns_comparison_analytics_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/daily_branch_sales_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/portal_branch_scope.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

/// The two fixture days become yesterday and today, so «اليوم» shows the second.
final _fixture = () {
  final now = DateTime.now();
  var text = File('test/fixtures/daily_summary_screens.json').readAsStringSync();
  for (final (day, to) in [(26, DateTime(now.year, now.month, now.day - 1)), (27, now)]) {
    final m = '${to.month}'.padLeft(2, '0'), d = '${to.day}'.padLeft(2, '0');
    text = text.replaceAll('$day/12/2026', '#$d/$m/${to.year}').replaceAll('2026-12-$day', '#${to.year}-$m-$d');
  }
  return jsonDecode(text.replaceAll('#', '')) as Map<String, dynamic>;
}();

/// Counts the server reads an export asks for.
class _Source extends LiveQuerySource {
  int asked = 0;

  /// The collections the screens follow, as they are opened.
  final List<String> followed = [];
  @override
  Stream<QuerySnapshot> watch(Query query) => super.watch(query).map((s) {
        // The fake names a query's collection only on its documents.
        followed.addAll({for (final d in s.docs) d.reference.parent.id});
        return s;
      });

  @override
  Future<QuerySnapshot> fetchFromServer(Query query) {
    asked++;
    return query.get();
  }
}

var _runs = 0;

class _World {
  final db = FakeFirebaseFirestore();
  final source = _Source();

  /// The screens keep documents in static maps, so every world is a new campaign.
  final String id = 'camp${++_runs}';
  late final Map<String, dynamic> campaign = {
    ..._fixture['campaign'] as Map<String, dynamic>,
    'id': id,
    'allocatedPrizes': [
      ...(_fixture['campaign'] as Map)['allocatedPrizes'] as List,
      for (final (gift, name, value) in [('v50', 'فاوتشر 50 جنيه', 50), ('g1', 'كوب', 0)])
        for (final (branch, branchName) in [
          if (gift == 'v50') ('fathalla_201', 'فرع سموحة (الإسكندرية)'),
          ('fathalla_202', 'فرع سموحة ميني (الإسكندرية)'),
        ])
          {
            'giftId': gift,
            'name': name,
            'giftType': value > 0 ? 'voucher' : 'product',
            'unitValue': value,
            'branchId': branch,
            'branchName': branchName,
            'allocatedQuantity': 9,
            'remainingQuantity': 9,
          },
    ],
  };

  Map<String, dynamic> _own(Object raw) => {...raw as Map<String, dynamic>, 'campaignId': id};

  Future<void> init({required bool receipts, required bool docs, bool? ready}) async {
    await db.collection('events').doc(id).set({...campaign, 'targetCompany': 'co', 'isActive': true});
    if (receipts) {
      for (final (i, r) in (_fixture['receipts'] as List).indexed) {
        await db.collection('receipts_transactions').doc('$id-$i').set(_own(r as Object));
      }
    }
    if (docs) {
      for (final e in (_fixture['docs'] as Map<String, dynamic>).entries) {
        await db.collection('daily_campaign_branch_sales').doc('$id-${e.key}').set(_own(e.value as Object));
      }
      // The small upload-day documents of the invoices page are not these totals.
      await db.collection('daily_campaign_branch_sales').doc('$id-upload').set({
        ..._own((_fixture['docs'] as Map<String, dynamic>).values.first as Object),
        'dayType': 'upload',
      });
    }
    if (ready != null) await setReady(ready);
  }

  Future<void> setReady(bool ready) => db
      .collection('daily_campaign_branch_sales')
      .doc('state_$id')
      .set({'campaignId': id, 'companySlug': '2027', 'kind': 'state', 'ready': ready, 'rev': 2});

  /// Another campaign of the company, with receipts only.
  Future<void> addOther() async {
    await db.collection('events').doc('$id-other').set(
        {...campaign, 'id': '$id-other', 'eventName': 'Other', 'targetCompany': 'co', 'isActive': false});
    for (final (i, r) in (_fixture['receipts'] as List).take(2).indexed) {
      await db.collection('receipts_transactions').doc('$id-other-$i').set({..._own(r as Object), 'campaignId': '$id-other'});
    }
  }

  Widget app(Widget screen, PortalBranchOption? branch) {
    final index = PortalBranchIndex.build([
      EventModel(
        id: id,
        eventName: 'Camp',
        targetCompany: 'co',
        companySlug: '2027',
        minimumSpend: 0,
        isAllBranches: false,
        branchIds: List<String>.from(campaign['branchIds'] as List),
        branchNames: List<String>.from(campaign['branchNames'] as List),
      ),
    ]);
    return ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        liveQuerySourceProvider.overrideWithValue(source),
      ],
      child: MaterialApp(
        home: Scaffold(
          body: PortalBranchScope(index: index, branch: branch, onPick: () {}, onClear: () {}, child: screen),
        ),
      ),
    );
  }

  Widget reports() => CampaignReportsScreen(
      lockedCompanySlug: '2027', lockedCompanyName: 'co', initialEventId: id, isEmbedded: true);
  Widget daily() => DailyBranchSalesScreen(lockedCompanySlug: '2027', initialEventId: id);
  Widget comparison() => CampaignsComparisonAnalyticsScreen(
      lockedCompanySlug: '2027', lockedCompanyName: 'co', initialEventId: id, isEmbedded: true);
  Widget stock() => CompanyPrizesStockReportScreen(
      lockedCompanySlug: '2027', lockedCompanyName: 'co', initialEventId: id, isEmbedded: true);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<_World> _show(
  WidgetTester tester,
  Widget Function(_World) screen, {
  required bool receipts,
  required bool docs,
  bool? ready,
  PortalBranchOption? branch,
}) async {
  final original = FlutterError.onError;
  FlutterError.onError = (d) {
    // Old rows overflow with the wide test font.
    if (!d.toString().contains('A RenderFlex overflowed by')) original?.call(d);
  };
  addTearDown(() => FlutterError.onError = original);
  tester.view.physicalSize = const Size(1280, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final w = _World();
  await w.init(receipts: receipts, docs: docs, ready: ready);
  await tester.pumpWidget(w.app(screen(w), branch));
  await _settle(tester);
  return w;
}

/// Sorted: the gift columns follow the order the documents arrive in.
List<String> _texts(WidgetTester tester) => [
      for (final t in tester.widgetList<Text>(find.byType(Text)))
        (t.data ?? t.textSpan?.toPlainText() ?? '').replaceAll(RegExp(r'camp\d+'), 'camp'),
    ]..sort();

void main() {
  const mini = PortalBranchOption(id: 'fathalla_202', name: 'فرع سموحة ميني (الإسكندرية)');

  final screens = <String, Widget Function(_World)>{'reports': (w) => w.reports(), 'daily sales': (w) => w.daily()};
  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final branch in [null, mini]) {
      for (final tab in ['', if (name == 'daily sales') 'اليوم', if (name == 'reports') ...['الفروع', 'أيام']]) {
        testWidgets('$name: ready totals = receipts, branch ${branch?.id}, tab "$tab"', (tester) async {
          Future<List<String>> read({required bool summary}) async {
            await _show(tester, screen, receipts: !summary, docs: summary, ready: summary ? true : null, branch: branch);
            if (tab.isNotEmpty) {
              await tester.tap((tab == 'الفروع' ? find.textContaining(tab) : find.text(tab)).hitTestable().first);
              await _settle(tester);
            }
            final texts = _texts(tester);
            await tester.pumpWidget(const SizedBox());
            return texts;
          }

          final fromReceipts = await read(summary: false);
          final fromSummary = await read(summary: true);
          expect(fromSummary, fromReceipts);
          final all = fromSummary.join('|');
          if (name == 'daily sales') {
            final total = branch != null ? (tab.isEmpty ? '560.00 ج.م' : '500.00 ج.م') : tab == 'اليوم' ? '850.10 ج.م' : '1,869.85 ج.م';
            expect(fromSummary, contains(total));
          } else if (tab != 'أيام') {
            expect(all, contains(branch == null ? 'من إجمالي 12 فاتورة' : 'من إجمالي 3 فاتورة'));
          } else {
            expect(all, contains(branch == null ? '7 فاتورة في اليوم ده' : '2 فاتورة في اليوم ده'));
          }
        });
      }
    }

    testWidgets('$name: totals that are not ready are not shown', (tester) async {
      await _show(tester, screen, receipts: true, docs: false);
      final right = _texts(tester);
      await tester.pumpWidget(const SizedBox());
      // Wrong totals on the server: one receipt's document is missing.
      final w = await _show(tester, screen, receipts: true, docs: true, ready: false);
      expect(_texts(tester), right);

      // Opened, then taken back by the daily check: the receipts again.
      await w.setReady(true);
      await _settle(tester);
      expect(_texts(tester), right);
      await w.setReady(false);
      await _settle(tester);
      expect(_texts(tester), right);
      await tester.pumpWidget(const SizedBox());
    });
  }

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    testWidgets('$name: a hidden tab shown again has its numbers in the first frame', (tester) async {
      final shown = ValueNotifier(true);
      addTearDown(shown.dispose);
      await _show(
        tester,
        (w) {
          final child = screen(w);
          return ValueListenableBuilder(
            valueListenable: shown,
            builder: (_, on, _) => TickerMode(enabled: on, child: child),
          );
        },
        receipts: false,
        docs: true,
        ready: true,
      );
      final before = _texts(tester);
      expect(before.join('|'), contains(RegExp(r'1,?869\.8')));
      shown.value = false;
      await _settle(tester);
      shown.value = true;
      await tester.pump();
      expect(_texts(tester), before);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('reports: the receipts are downloaded only for an export', (tester) async {
    final w = await _show(tester, (w) => w.reports(), receipts: true, docs: true, ready: true);
    expect(w.source.asked, 0);
    await tester.tap(find.byIcon(Icons.description_rounded).first);
    await _settle(tester);
    expect(w.source.asked, 1);
    await tester.pumpWidget(const SizedBox());
  });

  // TAG-377. The view by campaign and day always reads the receipts.
  group('gift stock', () {
    const campaigns = 'الأرصدة حسب الفعاليات';
    Future<List<String>> read(WidgetTester tester, String view, PortalBranchOption? branch, {required bool summary}) async {
      final w = await _show(tester, (w) => w.stock(),
          receipts: true, docs: summary, ready: summary ? true : null, branch: branch);
      await tester.tap(find.textContaining(view).hitTestable().first);
      await _settle(tester);
      if (view == campaigns) {
        await tester.tap(find.textContaining('كافة الأيام').hitTestable().first);
        await _settle(tester);
      }
      expect(w.source.followed, summary ? contains('daily_campaign_branch_sales') : isNot(contains('daily_campaign_branch_sales')));
      expect(w.source.followed.contains('receipts_transactions'), !summary || view == campaigns);
      final texts = _texts(tester);
      await tester.pumpWidget(const SizedBox());
      return texts;
    }

    for (final branch in [null, mini]) {
      for (final view in ['جرد الأصناف والهدايا', 'الأرصدة حسب الفروع', campaigns]) {
        testWidgets('ready totals = receipts, branch ${branch?.id}, view "$view"', (tester) async {
          final fromReceipts = await read(tester, view, branch, summary: false);
          // 2 vouchers and 3 cups were handed out, 1 cup of them at the picked branch.
          expect(fromReceipts, contains(branch == null ? '5' : '1'));
          expect(await read(tester, view, branch, summary: true), fromReceipts);
        });
      }
    }
  });

  // TAG-377. A campaign without ready totals beside it always reads its own receipts.
  group('comparison', () {
    Future<List<String>> read(WidgetTester tester, String mode, PortalBranchOption? branch, {required bool summary}) async {
      final original = FlutterError.onError;
      FlutterError.onError = (d) {
        if (!d.toString().contains('A RenderFlex overflowed by')) original?.call(d);
      };
      addTearDown(() => FlutterError.onError = original);
      tester.view.physicalSize = const Size(1280, 3000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final w = _World();
      // With ready totals the campaign has no receipts here: only the totals can give its numbers.
      await w.init(receipts: !summary, docs: true, ready: summary);
      await w.addOther();
      await tester.pumpWidget(w.app(w.comparison(), branch));
      await _settle(tester);
      await tester.tap(find.text(mode).hitTestable().first);
      await _settle(tester);
      expect(w.source.followed.contains('daily_campaign_branch_sales'), summary);
      final texts = _texts(tester);
      await tester.pumpWidget(const SizedBox());
      return texts;
    }

    for (final branch in [null, mini]) {
      for (final mode in ['المصفوفة', 'مقارنة حملتين', 'مقارنة ويك إند']) {
        testWidgets('ready totals = receipts, branch ${branch?.id}, "$mode"', (tester) async {
          final fromReceipts = await read(tester, mode, branch, summary: false);
          expect(await read(tester, mode, branch, summary: true), fromReceipts);
          final all = fromReceipts.join('|');
          if (mode == 'المصفوفة') expect(all, contains(branch == null ? '3,032.70' : '560.00'));
          if (mode == 'مقارنة حملتين' && branch == null) expect(all, contains('1869.8 ج.م'));
        });
      }
    }

    testWidgets('totals taken back while the page is open: the receipts', (tester) async {
      final w = await _show(tester, (w) => w.comparison(), receipts: true, docs: true, ready: true);
      await tester.tap(find.text('المصفوفة').hitTestable().first);
      await _settle(tester);
      final before = _texts(tester);
      expect(w.source.followed, isNot(contains('receipts_transactions')));
      await w.setReady(false);
      await _settle(tester);
      expect(w.source.followed, contains('receipts_transactions'));
      expect(_texts(tester), before);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('totals of an older rule have no customers yet: the receipts', (tester) async {
      final w = await _show(tester, (w) => w.comparison(), receipts: true, docs: true);
      await w.db.collection('daily_campaign_branch_sales').doc('state_${w.id}').set(
          {'campaignId': w.id, 'companySlug': '2027', 'kind': 'state', 'ready': true});
      await _settle(tester);
      expect(w.source.followed, isNot(contains('daily_campaign_branch_sales')));
      await tester.pumpWidget(const SizedBox());
    });
  });

  test('a day of the comparison: the same numbers from the receipts and the totals', () {
    final receipts = (_fixture['receipts'] as List).cast<Map<String, dynamic>>();
    final docs = (_fixture['docs'] as Map<String, dynamic>).entries;
    List<DailySummaryRow> rows(String type) => [
          for (final e in docs)
            if ((e.value as Map)['dayType'] == type) DailySummaryRow(e.key, e.value as Map<String, dynamic>),
        ];
    final from = {
      'receipts': CampaignDay.fromReceipts(receipts, (_) => 'camp1'),
      'totals': CampaignDay.fromSummary('camp1', rows('receipt'), rows('shopper')),
    };
    List<Object> numbers(CampaignTotals t) => [t.invoices, t.sales.toStringAsFixed(2), t.units, t.prizes, t.prizesValue, t.shoppers, t.activeDays];
    for (final MapEntry(key: source, value: days) in from.entries) {
      // 3 customers: one bought on both days, one in two branches; the refused receipt's is not one.
      expect(numbers(CampaignTotals.of(days)), [8, '1869.85', 19, 5, 100.0, 3, 2], reason: source);
      expect(numbers(CampaignTotals.of(const [])), [0, '0.00', 0, 0, 0.0, 0, 1]);
    }
    Map<String, List<Object>> byDay(String source) =>
        {for (final d in from[source]!) d.day: numbers(CampaignTotals.of([d]))};
    expect(byDay('totals'), byDay('receipts'));
  });

  test('the value of the gifts: a number in the name of a gift is not its price', () {
    CampaignTotals of(Map<String, dynamic> gift) => CampaignTotals.of(CampaignDay.fromReceipts([
          {'status': 'accepted', 'receipt_date': '26/12/2026', 'claimed_gifts': [gift]},
        ], (_) => 'c'));
    expect(of({'giftName': 'شنطة 5 قطع', 'quantity': 2}).prizesValue, 0);
    expect(of({'giftName': 'شنطة 5 قطع', 'unitValue': 80, 'quantity': 2}).prizesValue, 160);
    expect(of({'giftName': 'فاوتشر 50 جنيه', 'quantity': 2}).prizesValue, 100);
  });
}
