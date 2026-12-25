// TAG-199: a branch written with two names in two campaigns is listed once,
// and an old receipt's gift counts the same in the balances, the vouchers and
// the gift stock.
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/utils/file_download_stub.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/branch_claim_tally.dart';
import 'package:al_mraay/features/company_portal/domain/branch_columns.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/domain/receipt_gift.dart';
import 'package:al_mraay/features/company_portal/presentation/company_manager_portal_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:excel/excel.dart' as xl;
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _card = 'كارت مشتريات 100 جنيه';
const _cup = 'كوب';

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('branch columns', () {
    BranchColumns of(List<(String, String)> rows) {
      final c = BranchColumns();
      for (final (name, id) in rows) {
        c.add(name, id);
      }
      return c;
    }

    test('one id is one branch, whatever the names and the letter case', () {
      final c = of([('فرع سموحة', 'b_1'), ('فرع سموحة (الاسكندرية)', 'B_1'), ('الفرع الرئيسي', 'b_1')]);
      expect(c.names, ['فرع سموحة']);
      expect(c.idByName, {'فرع سموحة': 'b_1'});
      expect(c.shownNameOf(id: 'B_1', name: ''), 'فرع سموحة');
      expect(c.shownNameOf(id: '', name: 'الفرع الرئيسي'), 'فرع سموحة');
    });

    test('the id can come before or after the name without one', () {
      for (final rows in [
        [('فرع سموحة', ''), ('فرع سموحة (الاسكندرية)', 'b1')],
        [('فرع سموحة', 'b1'), ('فرع سموحة (الاسكندرية)', '')],
        [('فرع سموحة', ''), ('فرع سموحة', 'b1')],
      ]) {
        final c = of(rows);
        expect(c.names, ['فرع سموحة'], reason: '$rows');
        expect(c.idByName, {'فرع سموحة': 'b1'}, reason: '$rows');
        expect(c.shownNameOf(id: 'b1', name: 'أي اسم'), 'فرع سموحة');
      }
    });

    test('close names with different ids stay different branches', () {
      final c = of([
        ('فرع سموحة', 'b1'),
        ('فرع سموحة ميني', 'b2'),
        ('فرع المحطة (طنطا)', 'b3'),
        ('فرع المحطة (المنصورة)', 'b4'),
      ]);
      expect(c.names.length, 4);
      expect(c.shownNameOf(id: '', name: 'فرع سموحة'), 'فرع سموحة');
      // Two branches can be meant: never a guess.
      expect(c.shownNameOf(id: '', name: 'فرع المحطة'), isNull);
    });
  });

  test('every way a gift was saved is read the same', () {
    for (final m in <Map<String, dynamic>>[
      {'giftId': 'g', 'giftName': _card, 'quantity': 2, 'isVoucher': true, 'unitValue': 100},
      {'gift_id': 'g', 'gift_name': _card, 'count': 2, 'is_voucher': true, 'unit_value': 100},
      {'giftId': '', 'gift_id': 'g', 'name': _card, 'quantity': 2, 'giftType': 'voucher', 'unitValue': 100},
      {'gift_id': 'g', 'giftName': null, 'name': _card, 'quantity': 2, 'gift_type': 'voucher', 'unit_value': 100},
    ]) {
      final g = ReceiptGift.fromMap(m);
      expect((g.id, g.name, g.quantity, g.isVoucher, g.unitValue), ('g', _card, 2, true, 100.0), reason: '$m');
    }
    final empty = ReceiptGift.fromMap(const {'unit_value': null});
    expect((empty.id, empty.name, empty.quantity, empty.isVoucher, empty.unitValue), ('', '', 1, false, 0.0));
  });

  group('a voucher known only by its value', () {
    int claimed(BranchClaimTally t, String id, String name, double value, {bool voucher = true}) => t.claimedFor(
          giftId: id,
          giftName: name,
          isVoucher: voucher,
          unitValue: value,
          knownGiftIds: const {'v50', 'v150', 'v150b', 'cup'},
          knownGiftNames: const {'فواتشر 50', 'فواتشر 150', 'قسيمة 150', _cup},
          voucherGiftByValue: {50: 'v50', 150: 'v150'},
        );

    test('counts once, for one column of that value', () {
      for (final name in ['', 'اسم قديم 150']) {
        final t = BranchClaimTally()
          ..addEntry(giftId: 'campaign', giftName: name, qty: 1, isVoucher: true, unitValue: 150);
        expect(claimed(t, 'v150', 'فواتشر 150', 150), 1, reason: name);
        expect(claimed(t, 'v150b', 'قسيمة 150', 150), 0, reason: name);
        expect(claimed(t, 'v50', 'فواتشر 50', 50), 0, reason: name);
        expect(claimed(t, 'cup', _cup, 0, voucher: false), 0, reason: name);
      }
    });

    test('never takes an entry whose id or name is another gift', () {
      final t = BranchClaimTally()
        ..addEntry(giftId: 'v150b', giftName: '', qty: 1, isVoucher: true, unitValue: 150)
        ..addEntry(giftId: '', giftName: _cup, qty: 1, isVoucher: true, unitValue: 150);
      expect(claimed(t, 'v150', 'فواتشر 150', 150), 0);
      expect(claimed(t, 'v150b', 'قسيمة 150', 150), 1);
      expect(claimed(t, 'cup', _cup, 0, voucher: false), 1);
    });
  });

  group('portal', () {
    late FakeFirebaseFirestore db;

    // Campaign a writes the short names, campaign c the names with the city.
    Future<void> seed(String slug) async {
      db = FakeFirebaseFirestore();
      await db.collection('company_gifts').doc('card').set(
          {'giftName': _card, 'companySlug': slug, 'targetCompany': 'شركة', 'giftType': 'voucher', 'unitValue': 100});
      AllocatedPrize row(String id, String name, int allocated, int remaining) => AllocatedPrize(
            giftId: 'card',
            name: _card,
            giftType: 'voucher',
            unitValue: 100,
            allocatedQuantity: allocated,
            remainingQuantity: remaining,
            branchId: id,
            branchName: name,
          );
      Future<void> event(String id, List<String> ids, List<String> names, List<AllocatedPrize> rows) =>
          db.collection('events').doc(id).set({
            ...EventModel(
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
            ).toFirestore(),
          });
      const a = ['فرع الأول', 'فرع الثاني'];
      const c = ['فرع الأول (مدينة تجربة)', 'فرع الثاني (مدينة تجربة)'];
      await event('a', ['b_1', 'b_2'], a, [row('b_1', a[0], 10, 9), row('b_2', a[1], 5, 5)]);
      await event('c', ['B_1', 'b_2'], c, [row('B_1', c[0], 20, 20), row('b_2', c[1], 40, 39)]);
      var n = 0;
      Future<void> receipt(String campaign, String? id, String branch, Map<String, dynamic> gift) =>
          db.collection('receipts_transactions').doc('r${++n}').set({
            'receipt_number': 'N$n',
            'campaignId': campaign,
            'companySlug': slug,
            'targetCompany': 'شركة',
            'branch_id': ?id,
            'canonical_branch': branch,
            'status': 'accepted',
            'is_valid': true,
            'game_played': true,
            'total_value': 100,
            'target_company_total': 100,
            'timestamp': Timestamp.fromDate(DateTime.now().subtract(const Duration(minutes: 5))),
            'claimed_gifts': [gift],
          });
      // Branch 1: today's shape, then the three old ones found on dev.
      await receipt('a', 'b_1', a[0],
          {'giftId': 'card', 'giftName': _card, 'quantity': 1, 'isVoucher': true, 'unitValue': 100});
      await receipt('a', 'b_1', a[0],
          {'gift_id': 'a', 'gift_name': _card, 'quantity': 1, 'is_voucher': true, 'unit_value': 100});
      await receipt('a', 'b_1', a[0],
          {'gift_id': 'card', 'gift_name': _card, 'quantity': 1, 'is_voucher': false, 'unit_value': 0});
      await receipt('c', 'b_1', c[0],
          {'gift_id': 'c', 'gift_name': '', 'quantity': 1, 'is_voucher': true, 'unit_value': 100});
      // Branch 2, known by its name only.
      await receipt('c', null, c[1], {'giftId': 'card', 'name': _card, 'count': 1, 'giftType': 'voucher'});
    }

    Future<void> open(WidgetTester tester, String slug, {bool ops = true}) async {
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
        child: MaterialApp(
          locale: const Locale('ar'),
          home: CompanyManagerPortalScreen(companySlug: slug, isAgencyOpsMode: ops),
        ),
      ));
      await tester.pumpAndSettle();
    }

    Future<List<List<String>>> sheet(WidgetTester tester, int tab, int index) async {
      tester.widget<NavigationRail>(find.byType(NavigationRail)).onDestinationSelected!(tab);
      await tester.pumpAndSettle();
      // The portal opens on one campaign; this is the all-campaigns choice.
      tester
          .widgetList<DropdownButton<String?>>(find.byType(DropdownButton<String?>))
          .firstWhere((d) => d.items!.any((i) => i.value == 'a'))
          .onChanged!(null);
      await tester.pumpAndSettle();
      debugLastDownloadBytes = null;
      await tester.tap(find.byIcon(Icons.table_chart_rounded).first);
      await tester.pumpAndSettle(const Duration(seconds: 5));
      final sheets = xl.Excel.decodeBytes(debugLastDownloadBytes!).tables.values.where((s) => s.rows.isNotEmpty).toList();
      return [for (final r in sheets[index].rows) r.map((c) => c?.value.toString() ?? '').toList()];
    }

    testWidgets('all campaigns: two branches, and the same numbers in the three screens', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await seed('co199');
      await open(tester, 'co199');

      final balances = {for (final r in await sheet(tester, 1, 0)) r[0]: r.skip(1).take(3).toList()};
      expect(balances['فرع الأول'], ['30', '4', '26']);
      expect(balances['فرع الثاني'], ['45', '1', '44']);
      expect(balances.keys.where((k) => k.contains('مدينة تجربة')), isEmpty);

      final vouchers = (await sheet(tester, 2, 0))[1];
      expect([vouchers[1], vouchers[3], vouchers[5]], ['75', '5', '70']);

      final stock = (await sheet(tester, 4, 0)).firstWhere((r) => r.contains(_card));
      expect(stock.sublist(4, 7), ['75', '5', '70']);
    });

    testWidgets('the picked branch shows its part in the three screens', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await PortalBranchFilterStore.save('pick199', const PortalBranchOption(id: 'b_1', name: 'فرع الأول'));
      await seed('pick199');
      await open(tester, 'pick199', ops: false);

      final balances = (await sheet(tester, 4, 0)).firstWhere((r) => r[0].contains('الأول') && r.length > 3 && r[1] == '30');
      expect(balances.sublist(1, 4), ['30', '4', '26']);
      final vouchers = (await sheet(tester, 5, 0)).firstWhere((r) => r[0].startsWith('100'));
      expect([vouchers[1], vouchers[3], vouchers[5]], ['30', '4', '26']);
      final stock = (await sheet(tester, 7, 0)).firstWhere((r) => r.contains(_card));
      expect(stock.sublist(4, 7), ['30', '4', '26']);
    });
  });
}
