// TAG-195: with «كل الفروع» the gift stock, vouchers and daily sales add up to
// the branches: a receipt is spent from its own branch's row only.
import 'package:al_mraay/core/services/daily_sales_aggregation_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/utils/file_download_stub.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/daily_branch_sales_model.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/presentation/company_manager_portal_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_vouchers_report_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' as xl;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Ids and names that contain each other, as in the live campaign.
const _branches = {
  'fathalla_2': 'فرع سموحة (الاسكندرية)',
  'fathalla_20': 'فرع سموحة ميني (الاسكندرية)',
  'fathalla_3': 'فرع نيس2',
};

AllocatedPrize _row(String branch, String gift, int allocated, int remaining) {
  final voucher = gift.contains('فواتشر');
  return AllocatedPrize(
    giftId: gift,
    name: gift,
    giftType: voucher ? 'voucher' : 'product',
    unitValue: voucher ? 50 : 0,
    allocatedQuantity: allocated,
    remainingQuantity: remaining,
    branchId: branch,
    branchName: _branches[branch] ?? '',
  );
}

EventModel _event(String slug, List<AllocatedPrize> prizes) => EventModel(
      id: 'a',
      eventName: 'حملة',
      targetCompany: 'شركة',
      companySlug: slug,
      minimumSpend: 0,
      requiredProducts: const [],
      branchIds: _branches.keys.toList(),
      branchNames: _branches.values.toList(),
      allocatedPrizes: prizes,
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2027, 12, 1),
    );

const _water = 'زجاجه مياه';
const _pen = 'قلم';
const _voucher = 'فواتشر 50 جنيه';

Map<String, dynamic> _gift(String name, {String id = '', num value = 0}) =>
    {'giftId': id, 'giftName': name, 'quantity': 1, 'unitValue': value, 'isVoucher': name.contains('فواتشر')};

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('which stock row a receipt is spent from', () {
    PortalBranchOption b(String id) => PortalBranchOption(id: id, name: _branches[id]!);
    final event = _event('co', [_row('fathalla_2', _pen, 1, 1)]);
    bool on(PortalBranchOption? receipt, {String id = '', String name = '', EventModel? e}) =>
        PortalBranchIndex.isRowReceipt(receipt, e ?? event, rowBranchId: id, rowBranchName: name);

    test('ids and names that contain each other are different branches', () {
      expect(on(b('fathalla_2'), id: 'fathalla_2'), isTrue);
      expect(on(b('fathalla_20'), id: 'fathalla_2'), isFalse);
      expect(on(b('fathalla_2'), id: 'fathalla_20'), isFalse);
      expect(on(b('fathalla_2'), name: 'سموحة'), isTrue);
      expect(on(b('fathalla_20'), name: 'سموحة'), isFalse);
    });

    test('a receipt with no certain branch is on no branch row', () {
      expect(on(null, id: 'fathalla_2', name: 'فرع سموحة'), isFalse);
    });

    test('a row with no branch takes receipts only where all the stock is shared', () {
      expect(on(b('fathalla_2')), isFalse);
      final shared = _event('co', [_row('', _pen, 5, 5)]);
      expect(on(b('fathalla_2'), e: shared), isTrue);
      expect(on(null, e: shared), isTrue);
    });
  });

  group('vouchers of one receipt', () {
    int count(Map<String, dynamic> d) =>
        CompanyVouchersReportScreen.receiptVoucherCount(d, giftName: _voucher, denomination: 50);

    test('the same voucher written in several fields counts once', () {
      expect(
        count({
          'claimed_gifts': [_gift(_water), _gift(_voucher)],
          'linkedGifts': [_gift(_voucher)],
          'prizes_won': [_voucher],
          'prize_won': _voucher,
          'voucher_value': 50,
        }),
        1,
      );
      expect(count({'prizes_won': [_voucher, _water, _voucher], 'prize_won': _voucher}), 2);
      expect(count({'prize_won': _voucher, 'voucher_value': 50}), 1);
      expect(count({'voucher_value': 50}), 1);
    });

    test('another value, or a gift that is not a voucher, does not count', () {
      expect(count({'claimed_gifts': [_gift('فواتشر 150 جنيه')]}), 0);
      expect(count({'claimed_gifts': [_gift('كوب 50 مل')]}), 0);
      expect(count({}), 0);
    });
  });

  group('daily sales', () {
    Map<String, dynamic> receipt(List<Map<String, dynamic>> gifts, {Map<String, dynamic> extra = const {}}) => {
          'companySlug': 'co',
          'campaignId': 'a',
          'branch_id': 'fathalla_2',
          'canonical_branch': 'فرع سموحة',
          'status': 'accepted',
          'is_valid': true,
          'total_value': 100,
          'target_company_total': 100,
          'timestamp': Timestamp.fromDate(DateTime(2026, 12, 23, 12)),
          'claimed_gifts': gifts,
          ...extra,
        };
    DailyBranchSalesModel only(List<Map<String, dynamic>> docs) {
      final out = DailySalesAggregationService.aggregateTransactionsData(
        rawTransactions: docs,
        companySlug: 'co',
      );
      return out.single;
    }

    for (final id in ['', 'same']) {
      test('water and a voucher under the id «$id» stay two gifts', () {
        final day = only([
          receipt([_gift(_water, id: id), _gift(_voucher, id: id)]),
          receipt([_gift(_voucher, id: id), _gift(_water, id: id)]),
        ]);
        expect(day.totalVouchersValue, 100);
        final gifts = day.giftsDisbursed.values;
        expect({for (final g in gifts) g.giftName: (g.quantity, g.isVoucher)}, {_water: (2, false), _voucher: (2, true)});
      });
    }

    test('a voucher saved only as a value counts for every receipt of the day', () {
      final day = only([
        receipt([_gift(_voucher)]),
        receipt(const [], extra: {'voucher_value': 50}),
        receipt([_gift(_voucher)], extra: {'voucher_value': 50}),
      ]);
      expect(day.totalVouchersValue, 150);
    });
  });

  group('portal', () {
    late FakeFirebaseFirestore db;

    Future<void> seed(String slug, {List<String> gifts = const [_water, _pen, _voucher]}) async {
      db = FakeFirebaseFirestore();
      for (final g in gifts) {
        final v = g == _voucher;
        await db.collection('company_gifts').doc(g).set({
          'giftName': g,
          'companySlug': slug,
          'targetCompany': 'شركة',
          'giftType': v ? 'voucher' : 'product',
          'unitValue': v ? 50 : 0,
        });
      }
      await db.collection('events').doc('a').set(_event(slug, [
            _row('fathalla_2', _water, 10, 8),
            _row('fathalla_2', _pen, 10, 10),
            _row('fathalla_2', _voucher, 10, 8),
            _row('fathalla_20', _water, 20, 17),
            _row('fathalla_20', _pen, 20, 19),
            // Saved as unspent although a receipt holds it, and the branch of
            // an older wave: more receipts than its allocation.
            _row('fathalla_20', _voucher, 20, 20),
            _row('fathalla_3', _pen, 2, 1),
          ]).toFirestore());
      var n = 0;
      Future<void> add(String? branch, List<Map<String, dynamic>> gifts) => db.collection('receipts_transactions').doc('r${++n}').set({
            'receipt_number': 'N$n',
            'campaignId': 'a',
            'companySlug': slug,
            'targetCompany': 'شركة',
            'branch_id': ?branch,
            'canonical_branch': ?_branches[branch],
            'branch_detected': ?_branches[branch],
            'status': 'accepted',
            'is_valid': true,
            'game_played': true,
            'total_value': 100,
            'target_company_total': 100,
            'timestamp': Timestamp.fromDate(DateTime.now().subtract(const Duration(minutes: 5))),
            'claimed_gifts': gifts,
          });
      await add('fathalla_2', [_gift(_water), _gift(_voucher)]);
      await add('fathalla_2', [_gift(_water), _gift(_voucher)]);
      await add('fathalla_20', [_gift(_water), _gift(_voucher)]);
      await add('fathalla_20', [_gift(_water), _gift(_pen)]);
      await add('fathalla_20', [_gift(_water)]);
      for (var i = 0; i < 4; i++) {
        await add('fathalla_3', [_gift(_pen)]);
      }
    }

    Future<List<List<String>>> sheet(WidgetTester tester, int tab, int index) async {
      tester.widget<NavigationRail>(find.byType(NavigationRail)).onDestinationSelected!(tab);
      await tester.pumpAndSettle();
      debugLastDownloadBytes = null;
      await tester.tap(find.byIcon(Icons.table_chart_rounded).first);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      final sheets = xl.Excel.decodeBytes(debugLastDownloadBytes!).tables.values.where((s) => s.rows.isNotEmpty).toList();
      return [for (final r in sheets[index].rows) r.map((c) => c?.value.toString() ?? '').toList()];
    }

    Future<void> open(WidgetTester tester, String slug, {bool ops = false}) async {
      tester.view.physicalSize = const Size(1400, 2600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final old = FlutterError.onError;
      FlutterError.onError = (d) {
        if (!d.exceptionAsString().contains('overflowed')) old?.call(d);
      };
      addTearDown(() => FlutterError.onError = old);
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [firestoreProvider.overrideWithValue(db)],
        child: MaterialApp(
          locale: const Locale('ar'),
          home: CompanyManagerPortalScreen(companySlug: slug, isAgencyOpsMode: ops, initialEventId: 'a'),
        ),
      ));
      await tester.pumpAndSettle();
    }

    // Name → allocated, claimed, remaining. Four receipts on a row of 2 stay 2.
    const stock = {
      _water: ['30', '5', '25'],
      _pen: ['32', '3', '29'],
      _voucher: ['30', '3', '27'],
    };
    Map<String, List<String>> stockOf(List<List<String>> rows) =>
        {for (final r in rows.skip(1)) r[1]: r.sublist(4, 7)};

    // Outside /portal/ there is no shared index: the screens build their own.
    for (final ops in [false, true]) {
      testWidgets('all branches = the sum of the branches, ${ops ? '/ops/' : '/portal/'}', (tester) async {
        SharedPreferences.setMockInitialValues({});
        final slug = ops ? 'ops195' : 'brand195';
        await seed(slug);
        await open(tester, slug, ops: ops);

        expect(stockOf(await sheet(tester, ops ? 4 : 7, 0)), stock);

        final vouchers = await sheet(tester, ops ? 2 : 5, 1);
        final byBranch = {for (final r in vouchers.skip(1)) r[0]: r.sublist(1, 4)};
        expect(byBranch['فرع سموحة (الاسكندرية)'], ['10', '2', '8']);
        expect(byBranch['فرع سموحة ميني (الاسكندرية)'], ['20', '1', '19']);
        final total = (await sheet(tester, ops ? 2 : 5, 0))[1];
        expect([total[1], total[3], total[5]], ['30', '3', '27']);

        final daily = await sheet(tester, 3, 0);
        expect(daily.last.first, 'الإجمالي العام');
        expect(num.parse(daily.last.last), 150);
      });
    }

    testWidgets('picking each branch gives parts that add up to all branches', (tester) async {
      final sum = <String, List<int>>{};
      for (final e in _branches.entries) {
        SharedPreferences.setMockInitialValues({});
        final slug = 'part_${e.key}';
        await PortalBranchFilterStore.save(slug, PortalBranchOption(id: e.key, name: e.value));
        await seed(slug);
        await open(tester, slug);
        final rows = await sheet(tester, 7, 0);
        for (final row in stockOf(rows.sublist(1)).entries) {
          final t = sum.putIfAbsent(row.key, () => [0, 0, 0]);
          for (var i = 0; i < 3; i++) {
            t[i] += int.parse(row.value[i]);
          }
        }
      }
      expect(sum.map((k, v) => MapEntry(k, v.map((n) => '$n').toList())), stock);
    });

    testWidgets('a gift is matched by its letters and size, never by what is left of its name', (tester) async {
      SharedPreferences.setMockInitialValues({});
      const rows = ['أطباق هديّه', 'طقم أكواب (٦ قطع)', 'طقم أكواب (12 قطع)', 'كلير شامبو 180', 'كلير شامبو 360'];
      await seed('names195', gifts: rows);
      await db.collection('events').doc('a').set(
          _event('names195', [for (final r in rows) _row('fathalla_2', r, 9, 9)]).toFirestore());
      final receipts = await db.collection('receipts_transactions').get();
      for (final d in receipts.docs) {
        await d.reference.delete();
      }
      for (final name in ['اطباق هدية', 'طقم اكواب 6 قطع', 'clear 360', 'مج']) {
        await db.collection('receipts_transactions').add({
          ...receipts.docs.first.data(),
          'claimed_gifts': [_gift(name)],
        });
      }
      await open(tester, 'names195');
      final got = stockOf(await sheet(tester, 7, 0)).map((k, v) => MapEntry(k, v[1]));
      expect([for (final r in rows) got[r]], ['1', '1', '0', '0', '1']);
    });
  });
}
