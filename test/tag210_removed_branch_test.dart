// TAG-210: a branch taken out of a campaign leaves the balances, the vouchers
// and the gift stock once it holds nothing and gave nothing. Its rows stay on
// the campaign document, because saving a campaign never writes stock (TAG-155).
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/removed_branches.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_vouchers_report_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

const _nice = 'فرع نيس (الإسكندرية / الساحل الشمالي)';
const _nice2 = 'فرع نيس2 (الإسكندرية / الساحل الشمالي)';
const _card = 'فواتشر 50 جنيه';

AllocatedPrize _row(String id, String name, int quantity, {String gift = 'g1'}) => AllocatedPrize(
      giftId: gift,
      name: gift == 'g1' ? _card : 'كوب',
      allocatedQuantity: quantity,
      remainingQuantity: quantity,
      branchId: id,
      branchName: name,
      giftType: gift == 'g1' ? 'voucher' : 'product',
      unitValue: gift == 'g1' ? 50 : 0,
    );

EventModel _event({
  String slug = 'co',
  List<String> names = const [_nice2],
  List<String> ids = const ['b2'],
  bool all = false,
  List<AllocatedPrize>? rows,
}) =>
    EventModel(
      id: 'e1',
      eventName: 'حملة',
      targetCompany: 'شركة',
      companySlug: slug,
      minimumSpend: 0,
      requiredProducts: const [],
      branchIds: ids,
      branchNames: names,
      isAllBranches: all,
      allocatedPrizes: rows ?? [_row('b2', _nice2, 5), _row('b1', _nice, 0), _row('b1', _nice, 0, gift: 'g2')],
    );

Map<String, dynamic> _receipt(Map<String, dynamic> branch, {String status = 'accepted', String campaign = 'e1'}) => {
      'campaignId': campaign,
      'status': status,
      if (status == 'accepted')
        'claimed_gifts': [
          {'giftId': 'g1', 'giftName': _card, 'quantity': 1},
        ],
      ...branch,
    };

void main() {
  GoogleFonts.config.allowRuntimeFetching = false;

  group('withoutEmptyRemovedBranches', () {
    List<String> shown(EventModel e, [List<Map<String, dynamic>> receipts = const [], Set<String> keep = const {}]) =>
        [for (final p in withoutEmptyRemovedBranches([e], receipts, keepNames: keep).single.allocatedPrizes) p.branchId];

    test('an empty removed branch goes, the similar name stays', () {
      expect(shown(_event()), ['b2']);
    });

    test('a listed branch with no stock stays', () {
      expect(shown(_event(rows: [_row('b2', _nice2, 0)])), ['b2']);
    });

    test('a removed branch that still holds stock keeps all its rows', () {
      expect(shown(_event(rows: [_row('b1', _nice, 3), _row('b1', _nice, 0, gift: 'g2')])), ['b1', 'b1']);
    });

    test('a removed branch that gave a gift stays, by id or by name', () {
      for (final branch in [
        {'branch_id': 'B1'},
        {'canonical_branch': 'نيس'},
        {'branch_id': 'old_code', 'branch_detected': _nice},
      ]) {
        expect(shown(_event(), [_receipt(branch)]), ['b2', 'b1', 'b1'], reason: '$branch');
      }
    });

    test('refused receipts, other campaigns and other branches do not keep it', () {
      expect(
        shown(_event(), [
          _receipt({'branch_id': 'b1'}, status: 'rejected'),
          _receipt({'branch_id': 'b1'}, campaign: 'other'),
          _receipt({'branch_id': 'b2', 'canonical_branch': _nice2}),
        ]),
        ['b2'],
      );
    });

    test('a branch of the settlement shown stays', () {
      expect(shown(_event(), const [], {_nice}), ['b2', 'b1', 'b1']);
    });

    test('campaigns without an own branch list are left alone', () {
      expect(shown(_event(all: true)), ['b2', 'b1', 'b1']);
      expect(shown(_event(names: const [], ids: const [])), ['b2', 'b1', 'b1']);
    });
  });

  test('a new wave gives no stock to an empty removed branch', () {
    final e = _event();
    final next = CompanyGiftsService.nextWaveRows(e, e.allocatedPrizes, 40);
    expect([for (final p in next) (p.branchId, p.allocatedQuantity, p.remainingQuantity)],
        [('b2', 40, 40), ('b1', 0, 0), ('b1', 0, 0)]);
  });

  final screens = <String, Widget Function(String slug)>{
    'balances': (slug) => BranchStockBalancesScreen(lockedCompanySlug: slug, initialEventId: 'e1'),
    'gift stock': (slug) => CompanyPrizesStockReportScreen(lockedCompanySlug: slug, lockedCompanyName: 'شركة'),
    'vouchers': (slug) => CompanyVouchersReportScreen(lockedCompanySlug: slug),
  };
  for (final MapEntry(key: name, value: build) in screens.entries) {
    for (final gave in [false, true]) {
      testWidgets('$name: the removed branch is ${gave ? 'shown, it gave a gift' : 'not shown'}', (tester) async {
        // The screens keep a static cache per company.
        final slug = 'tag210-${name.replaceAll(' ', '-')}-$gave';
        tester.view.physicalSize = const Size(1600, 6000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        final db = FakeFirebaseFirestore();
        for (final (id, gift, type) in [('g1', _card, 'voucher'), ('g2', 'كوب', 'product')]) {
          await db.collection('company_gifts').doc(id).set({
            'giftName': gift,
            'companySlug': slug,
            'targetCompany': 'شركة',
            'giftType': type,
            'unitValue': type == 'voucher' ? 50 : 0,
          });
        }
        await db.collection('events').doc('e1').set(_event(slug: slug).toFirestore());
        if (gave) {
          await db.collection('receipts_transactions').doc('r1').set({
            ..._receipt({'branch_id': 'b1', 'canonical_branch': _nice}),
            'companySlug': slug,
            'timestamp': Timestamp.fromDate(DateTime(2026, 12, 25)),
          });
        }
        await tester.pumpWidget(ProviderScope(
          overrides: [firestoreProvider.overrideWithValue(db)],
          child: MaterialApp(home: Scaffold(body: build(slug))),
        ));
        await tester.pumpAndSettle();
        // The gift stock names a branch with no stock in its branch filter only.
        final names = [
          for (final t in tester.widgetList<Text>(find.byType(Text))) t.data ?? '',
          for (final d in tester.widgetList(find.byWidgetPredicate((w) => w is DropdownButton)).cast<DropdownButton>())
            for (final i in d.items ?? const <DropdownMenuItem>[]) '${i.value}',
        ];
        expect(names.where((n) => n.contains('نيس2')), isNotEmpty);
        expect(names.where((n) => n.contains(RegExp('نيس(?!2)'))), gave ? isNotEmpty : isEmpty);
      });
    }
  }
}
