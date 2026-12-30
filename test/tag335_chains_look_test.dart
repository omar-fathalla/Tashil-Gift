import 'dart:async';

import 'package:al_mraay/features/admin/domain/chain_product_model.dart';
import 'package:al_mraay/features/admin/presentation/chain_products_intelligence_screen.dart';
import 'package:al_mraay/features/admin/presentation/retail_chains_screen.dart';
import 'package:al_mraay/features/admin/presentation/widgets/chain_product_card.dart';
import 'package:al_mraay/features/admin/presentation/widgets/product_price_history_dialog.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/admin_look.dart';

/// TAG-335: chains, branches and product prices in the admin look, at phone and
/// desktop widths, with nothing cut.

const _fathalla = 'أسواق فتح الله';
const _other = 'جملة ماركت';

final _product = ChainProductItem.fromJson({
  'id': '6220000000000',
  'name': 'شوكولاتة تجريبية بالبندق حجم عائلي 150 جم',
  'barcode': '6220000000000',
  'brand': 'تجريبي',
  'category': 'حلويات',
  'latestPricesByChain': {_fathalla: 170.0, _other: 140.0, 'كارفور': 155.0, 'هايبر وان': 160.0},
  'latestRegularPricesByChain': {_fathalla: 170.0, _other: 180.0},
  'chainSummaries': {
    for (final (c, p) in [(_fathalla, 170.0), (_other, 140.0)])
      c: {'chainName': c, 'regularUnitPrice': 180.0, 'netUnitPrice': p, 'totalScans': 3, 'totalQuantity': 4},
  },
  'priceHistory': [
    for (final (c, p) in [(_fathalla, 170.0), (_other, 140.0), (_other, 150.0)])
      {
        'storeChain': c,
        'branchName': 'سموحة',
        'receiptNumber': '101/2/211',
        'receiptDate': '24/08/2026',
        'price': p,
        'originalPrice': 180.0,
        'quantity': 1,
        'receiptImageUrl': '',
      },
  ],
});

Future<FakeFirebaseFirestore> _world() async {
  final db = FakeFirebaseFirestore();
  await db.collection('retail_chains').doc('c1').set({'name': _fathalla, 'slug': 'fathalla', 'nameEn': 'Fathalla Market'});
  await db.collection('retail_chains').doc('c2').set({'name': _other, 'slug': 'gomla'});
  for (final (i, b) in ['سموحة', 'سيدي بشر (الإسكندرية)'].indexed) {
    await db.collection('branches').doc('b$i').set({
      'retailChainId': 'c1',
      'retailChainName': _fathalla,
      'branchName': b,
      'branchCode': '${211 + i}',
      'city': 'الإسكندرية',
      'address': '14 طريق تجريبي بجوار ميدان تجريبي',
      'receiptSignature': {
        'storeId': '${211 + i}',
        'posNumberPattern': 'POS 1-9',
        'taxNumber': '100-200-300',
        'commercialReg': '12345',
        'hotline': '19000',
        'addressOnReceipt': '14 طريق تجريبي',
      },
      if (i == 1)
        'pendingEnrichment': {
          'storeId': '212',
          'taxNumber': '100-200-301',
          'commercialReg': '54321',
          'hotline': '19001',
          'address': '20 طريق تجريبي آخر',
          'sourceReceiptId': 'r1',
        },
    });
  }
  await db.collection('chain_products_catalog').doc('p1').set(_product.toJson());
  return db;
}

void main() {
  setUpAll(loadCairo);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final (:width, :dark) in adminLooks) {
    final look = '${width.toInt()} ${dark ? 'dark' : 'light'}';

    testWidgets('chains and branches: $look', (tester) async {
      final db = await _world();
      final problems = await layoutProblems((part) async {
        await pumpAdminPage(tester, const RetailChainsScreen(), width: width, dark: dark, db: db);
        expect(find.text(_fathalla), findsWidgets);
        part('chains');
        final tab = find.textContaining('الفروع والمنافذ');
        await tester.ensureVisible(tab);
        await settleAdmin(tester);
        await tester.tap(tab);
        await settleAdmin(tester);
        expect(find.textContaining('سيدي بشر'), findsWidgets);
        part('branches');
        for (final (name, open) in [
          ('signature', find.textContaining('بصمة ذكية معتمدة')),
          ('enrichment', find.textContaining('مراجعة ودمج')),
          ('merge all', find.textContaining('دمج الكل')),
        ]) {
          await tester.ensureVisible(open.first);
          await settleAdmin(tester);
          expect(open.hitTestable(), findsWidgets, reason: '$name is not there to tap');
          await tester.tap(open.hitTestable().first);
          await settleAdmin(tester);
          expect(find.byType(ModalBarrier).evaluate().length, greaterThan(1), reason: '$name did not open');
          part(name);
          await closeAdminWindows(tester);
        }
      });
      expect(problems, isEmpty);
    });

    testWidgets('product prices: $look', (tester) async {
      final db = await _world();
      final problems = await layoutProblems((part) async {
        await pumpAdminPage(tester, const ChainProductsIntelligenceScreen(), width: width, dark: dark, db: db);
        expect(find.textContaining('شوكولاتة تجريبية'), findsWidgets);
        part('table');
        await tester.ensureVisible(find.byIcon(Icons.grid_view_rounded).first);
        await tester.tap(find.byIcon(Icons.grid_view_rounded).first);
        await settleAdmin(tester);
        expect(find.byType(ChainProductCard), findsWidgets);
        part('cards');
        final context = tester.element(find.byType(ChainProductsIntelligenceScreen));
        unawaited(showDialog<void>(context: context, builder: (_) => ProductPriceHistoryDialog(product: _product)));
        await settleAdmin(tester);
        expect(find.byType(ProductPriceHistoryDialog), findsOneWidget);
        part('price history');
        await closeAdminWindows(tester);
      });
      expect(problems, isEmpty);
    });
  }
}
