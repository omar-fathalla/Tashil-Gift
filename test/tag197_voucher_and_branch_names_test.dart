// TAG-197: vouchers and branch names are read the same way in the brand
// portal's reports.
import 'package:al_mraay/core/services/daily_sales_aggregation_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/utils/file_download_stub.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/branch_claim_tally.dart';
import 'package:al_mraay/features/company_portal/domain/receipt_gift.dart';
import 'package:al_mraay/features/company_portal/domain/unique_branch_names.dart';
import 'package:al_mraay/features/company_portal/domain/voucher_text.dart';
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

const _card = 'فاوتشر ٥٠ جنيه';
const _voucher = {'giftId': 'card', 'giftName': _card, 'quantity': 1, 'isVoucher': true, 'unitValue': 0};
const _pen = {'giftId': 'pen', 'giftName': 'قلم', 'quantity': 1};

AllocatedPrize _row(String id, String name, int allocated, int remaining) => AllocatedPrize(
      giftId: 'card',
      name: _card,
      giftType: 'voucher',
      unitValue: 50,
      allocatedQuantity: allocated,
      remainingQuantity: remaining,
      branchId: id,
      branchName: name,
    );

EventModel _event(String slug, String id, List<String> ids, List<String> names, List<AllocatedPrize> rows) => EventModel(
      id: id,
      eventName: 'حملة $id',
      targetCompany: 'شركة',
      companySlug: slug,
      minimumSpend: 0,
      requiredProducts: const [],
      branchIds: ids,
      branchNames: names,
      allocatedPrizes: rows,
      startDate: DateTime(2026, 12, 1),
      endDate: DateTime(2027, 12, 1),
    );

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  test('a voucher value is read in both kinds of digits, and a size is not a value', () {
    expect(VoucherText.valueIn(_card), 50);
    expect(VoucherText.valueIn('فاوتشر 75'), 75);
    expect(VoucherText.valueIn('voucher 25 EGP'), 25);
    expect(VoucherText.valueIn('كوبون شامبو 180 مل بقيمة 30'), 30);
    expect(VoucherText.valueIn('كوبون شامبو 180 مل'), 0);
  });

  group('vouchers of one receipt', () {
    int count(Map<String, dynamic> d, double value) =>
        CompanyVouchersReportScreen.receiptVoucherCount(d, giftName: 'فواتشر', denomination: value);

    test('voucher_value counts only when no field names a voucher', () {
      expect(count({'claimed_gifts': [_pen], 'voucher_value': 50}, 50), 1);
      final both = {'claimed_gifts': [_voucher], 'voucher_value': 100};
      expect(count(both, 50), 1);
      expect(count(both, 100), 0);
      expect(count({'claimed_gifts': [_pen], 'prize_won': 'فواتشر 50', 'voucher_value': 100}, 100), 0);
    });
  });

  test('a refused receipt gave nothing', () {
    expect(ReceiptGift.wasGiven({'status': 'accepted'}), isTrue);
    expect(ReceiptGift.wasGiven({'game_played': true}), isTrue);
    expect(ReceiptGift.wasGiven({'game_played': true, 'status': 'rejected'}), isFalse);
    expect(ReceiptGift.wasGiven({'status': 'accepted', 'is_valid': false}), isFalse);
    expect(ReceiptGift.wasGiven({'status': 'pending'}), isFalse);
  });

  test('daily sales: an empty name does not hide the next key', () {
    final day = DailySalesAggregationService.aggregateTransactionsData(companySlug: 'co', rawTransactions: [
      {
        'companySlug': 'co',
        'campaignId': 'a',
        'branch_id': 'b_1',
        'canonical_branch': 'فرع سموحة',
        'status': 'accepted',
        'is_valid': true,
        'total_value': 100,
        'timestamp': Timestamp.fromDate(DateTime(2026, 12, 23, 12)),
        'claimed_gifts': [
          {'giftId': 'x', 'giftName': '', 'gift_name': 'كارت هدية', 'gift_type': 'voucher', 'unit_value': 50},
        ],
      },
    ]).single;
    expect(day.giftsDisbursed.values.single.giftName, 'كارت هدية');
    expect(day.totalVouchersValue, 50);
  });

  test('balances: a voucher saved without its value is counted in one column', () {
    final tally = BranchClaimTally()..addEntry(giftId: 'old', giftName: 'فاوتشر ٥٠', qty: 1);
    int of(String id, String name) => tally.claimedFor(
          giftId: id,
          giftName: name,
          isVoucher: true,
          unitValue: 50,
          knownGiftIds: {'a', 'b'},
          knownGiftNames: {'فواتشر 50 أ', 'فواتشر 50 ب'},
          voucherGiftByValue: {50: 'a'},
        );
    expect([of('a', 'فواتشر 50 أ'), of('b', 'فواتشر 50 ب')], [1, 0]);
  });

  test('one name per branch id, and one id per name', () {
    final out = withUniqueBranchNames([
      _event('co', 'a', ['x_101', 'x_102', 'x_3'], ['فرع سموحة', 'فرع سموحة', 'فرع نيس2'],
          [_row('x_101', 'فرع سموحة', 1, 1), _row('', 'فرع نيس2', 1, 1), _row('', '', 1, 1)]),
      _event('co', 'b', ['X_3'], ['نيس2 (القاهرة)'], [_row('X_3', 'نيس2 (القاهرة)', 1, 1), _row('', 'فرع سموحة', 1, 1)]),
    ]);
    expect(out[0].branchNames, ['فرع سموحة (101)', 'فرع سموحة (102)', 'فرع نيس2']);
    expect(out[0].allocatedPrizes.map((p) => p.branchName), ['فرع سموحة (101)', 'فرع نيس2', '']);
    expect(out[1].branchNames, ['فرع نيس2']);
    // «فرع سموحة» with no id can be either branch: never guessed.
    expect(out[1].allocatedPrizes.map((p) => p.branchName), ['فرع نيس2', 'فرع سموحة']);
  });

  test('daily sales: a voucher and a gift with one id and one name stay two', () {
    const name = 'بطاقة هدية';
    Map<String, dynamic> gift(bool voucher) =>
        {'giftId': 'same', 'giftName': name, 'quantity': 1, 'isVoucher': voucher, 'unitValue': voucher ? 50 : 10};
    final day = DailySalesAggregationService.aggregateTransactionsData(companySlug: 'co', rawTransactions: [
      for (var i = 0; i < 2; i++)
        {
          'companySlug': 'co',
          'campaignId': 'a',
          'branch_id': 'b_1',
          'canonical_branch': 'فرع سموحة',
          'status': 'accepted',
          'is_valid': true,
          'timestamp': Timestamp.fromDate(DateTime(2026, 12, 23, 12)),
          'claimed_gifts': [gift(i == 0), gift(i != 0)],
        },
    ]).single;
    expect(day.giftsDisbursed.values.map((g) => (g.isVoucher, g.quantity)), {(true, 2), (false, 2)});
  });

  testWidgets('vouchers and gift stock: two branches with one name, and refused receipts', (tester) async {
    SharedPreferences.setMockInitialValues({});
    const slug = 'co197', same = 'فرع سموحة';
    final db = FakeFirebaseFirestore();
    await db.collection('company_gifts').doc('card').set(
        {'giftName': _card, 'companySlug': slug, 'targetCompany': 'شركة', 'giftType': 'voucher', 'unitValue': 50});
    await db.collection('events').doc('a').set(_event(slug, 'a', ['x_101', 'x_102'], [same, same],
        [_row('x_101', same, 10, 10), _row('x_102', same, 20, 20)]).toFirestore());
    var n = 0;
    Future<void> receipt(String branch, {String status = 'accepted', List<Map>? gifts}) =>
        db.collection('receipts_transactions').doc('r${++n}').set({
          'receipt_number': 'N$n',
          'campaignId': 'a',
          'companySlug': slug,
          'targetCompany': 'شركة',
          'branch_id': branch,
          'canonical_branch': same,
          'status': status,
          'is_valid': status == 'accepted',
          'game_played': true,
          'total_value': 100,
          'timestamp': Timestamp.fromDate(DateTime.now().subtract(const Duration(minutes: 5))),
          'claimed_gifts': gifts ?? [_voucher],
        });
    await receipt('x_101');
    await receipt('x_102');
    await receipt('x_102');
    await receipt('x_102', status: 'rejected');
    // One name on a gift and on a voucher.
    await receipt('x_101', gifts: [
      {'giftId': 'g9', 'giftName': 'بطاقة هدية', 'quantity': 1, 'unitValue': 10},
      {'giftId': 'v9', 'giftName': 'بطاقة هدية', 'quantity': 1, 'isVoucher': true, 'unitValue': 50},
    ]);

    tester.view.physicalSize = const Size(1400, 2600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final old = FlutterError.onError;
    FlutterError.onError = (d) {
      if (!d.exceptionAsString().contains('overflowed')) old?.call(d);
    };
    addTearDown(() => FlutterError.onError = old);
    await tester.pumpWidget(ProviderScope(
      overrides: [firestoreProvider.overrideWithValue(db)],
      child: const MaterialApp(
        locale: Locale('ar'),
        home: CompanyManagerPortalScreen(companySlug: slug, isAgencyOpsMode: true, initialEventId: 'a'),
      ),
    ));
    await tester.pumpAndSettle();

    Future<List<List<String>>> sheet(int tab, int index) async {
      tester.widget<NavigationRail>(find.byType(NavigationRail)).onDestinationSelected!(tab);
      await tester.pumpAndSettle();
      debugLastDownloadBytes = null;
      await tester.tap(find.byIcon(Icons.table_chart_rounded).first);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      final sheets = xl.Excel.decodeBytes(debugLastDownloadBytes!).tables.values.where((s) => s.rows.isNotEmpty).toList();
      return [for (final r in sheets[index].rows) r.map((c) => c?.value.toString() ?? '').toList()];
    }

    final daily = await sheet(3, 0);
    // Each gift in one column: 4 vouchers of 50 and 1 card.
    expect(daily.first.sublist(4, 6), ['$_card (فواتشر)', 'بطاقة هدية (هدية)']);
    expect(daily.last.sublist(4), ['4', '1', '5', '200']);

    final byBranch = {for (final r in (await sheet(2, 1)).skip(1)) r[0]: r.sublist(1, 4)};
    expect(byBranch['$same (101)'], ['10', '2', '8']);
    expect(byBranch['$same (102)'], ['20', '2', '18']);
    expect(byBranch.containsKey(same), isFalse);

    final stock = (await sheet(4, 0)).firstWhere((r) => r.contains(_card));
    expect(stock.sublist(4, 7), ['30', '4', '26']);
    expect(find.textContaining('$same (101)'), findsWidgets);
    expect(find.textContaining('$same (102)'), findsWidgets);
  });
}
