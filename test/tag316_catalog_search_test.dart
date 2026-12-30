import 'dart:async';
import 'dart:math';

import 'package:al_mraay/core/services/campaign_ai_assistant_service.dart';
import 'package:al_mraay/core/services/company_catalog_cache.dart';
import 'package:al_mraay/core/services/company_products_service.dart';
import 'package:al_mraay/features/admin/domain/catalog_product_search.dart';
import 'package:al_mraay/features/admin/domain/company_catalog_search.dart';
import 'package:al_mraay/features/admin/presentation/widgets/company_catalog_search_results.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/tag316_catalog_search_before.dart';

CompanyProductItem item(int i, {String slug = 'x', String? name}) => CompanyProductItem(
      id: '$slug-$i',
      companySlug: slug,
      productName: name ?? 'صنف ${i.toString().padLeft(5, '0')}',
      barcode: '62${(10000000000 + i)}',
    );

CatalogLoadResult loaded(List<CompanyProductItem> items, {String status = 'ok'}) => CatalogLoadResult(
      status: status, items: items, ms: 1, version: 'x@1', slugs: const ['x'], fromCache: false);

Future<void> show(WidgetTester tester, CompanyCatalogSearch search, String query, {String slug = 'x'}) =>
    tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SingleChildScrollView(
          child: CompanyCatalogSearchResults(
            search: search,
            companySlug: slug,
            companyName: 'شركة',
            query: query,
            tileBuilder: (_, p) => SizedBox(height: 10, child: Text(p.productName)),
          ),
        ),
      ),
    ));

void main() {
  setUp(CompanyCatalogCache.clearForTest);

  group('campaign editor search finds the same products as before', () {
    const words = [
      'دوف', 'Dove', 'ريكسونا', 'rexona', 'سيجنال', 'سجنال', 'كلوس', 'closeup', 'close up', 'اكس', 'axe', 'اكس لارج', //
      'كنور', 'Knorr', 'لوكس', 'deluxe', 'ديلوكس', 'فاين', 'fine', 'إيزي', 'easy', 'سندريلا', 'نسكافيه', 'جولد', 'كيت', //
      'شامبو', 'صابون', 'معجون', 'مناديل', 'عرض', 'كرتونة', 'أبيض', 'الأصلية', 'مزيلة', 'ك', 'ة', '100', '250جم', '1.5', //
    ];
    final rnd = Random(316);
    final products = [
      for (var i = 0; i < 8000; i++)
        CompanyProductItem(
          id: 'p$i',
          companySlug: '512',
          productName: [for (var k = 0; k < 2 + rnd.nextInt(4); k++) words[rnd.nextInt(words.length)]].join(rnd.nextInt(9) == 0 ? '-' : ' '),
          barcode: i % 7 == 0 ? '' : '${6220000000000 + i}',
          category: i % 5 == 0 ? 'عناية' : '',
          unitSize: i % 3 == 0 ? '250 مل' : '',
        ),
    ];
    final queries = [
      '', ' ', 'سج', 'كلوس اب', 'فاي', 'ايز', 'سندر', '622000000', '7999', 'عناية', '250 مل', 'دوف 100', 'DOVE ', 'xyz', //
      'شامبو دوف', 'ه', 'أ', '(', r'\', for (final w in words.take(31)) w,
    ];
    List<String> brandsOf(String slug) => CampaignAiAssistantService.resolveCompanySubBrands(
          slug, productNames: products.map((p) => p.productName).toList());
    final before = CatalogSearchBefore(brandsOf);
    final now = CatalogProductSearch();

    test('${queries.length} searches over 8000 products, with and without a brand', () {
      expect(queries.length, greaterThanOrEqualTo(50));
      var found = 0;
      for (final brand in [null, 'دوف', 'أكس', 'كلوس اب']) {
        for (final q in queries) {
          final a = before.filterCompanyProducts(products: products, searchQuery: q, selectedBrand: brand);
          final b = now.filter(products: products, searchQuery: q, selectedBrand: brand);
          expect(b.map((p) => p.id), a.map((p) => p.id), reason: '«$q» / $brand');
          found += a.length;
        }
      }
      expect(found, greaterThan(100000));
    }, timeout: const Timeout(Duration(minutes: 5)));

    // The old brand count alone takes minutes on all 8000 (checked once by hand).
    test('brand counts and brand words', () {
      final some = products.take(600).toList();
      for (final slug in ['512', 'fine', 'almarai', 'nestle', 'pg', 'other-co']) {
        final brands = brandsOf(slug);
        expect(now.brandCounts(some, knownBrands: brands), before.extractBrandCountsFromProducts(some, companySlug: slug), reason: slug);
        for (final b in [...brands, 'ماركة (جديدة)', 'لوزين', 'سفن دايز', 'نسكافيه جولد', 'نسكافيه', 'كيت كات']) {
          for (final p in products.take(100)) {
            expect(now.matchesBrand(p.productName, b), before.productMatchesBrandName(p.productName, b), reason: '$b / ${p.productName}');
          }
        }
      }
      for (final p in products) {
        expect(now.normalizedName(p.productName), before.normalizeCatalogSearchText(p.productName));
      }
    }, timeout: const Timeout(Duration(minutes: 5)));
  });

  testWidgets('typing waits for the last letter, and a closed dialog is left alone', (tester) async {
    final calls = <int>[];
    final delay = SearchDelay();
    delay.run(() => calls.add(1));
    await tester.pump(const Duration(milliseconds: 100));
    delay.run(() => calls.add(2));
    await tester.pump(const Duration(milliseconds: 149));
    expect(calls, isEmpty);
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls, [2]);
    delay.run(() => calls.add(3));
    delay.cancel();
    await tester.pump(const Duration(seconds: 1));
    expect(calls, [2]);
  });

  group('company catalog page', () {
    testWidgets('product 7999 of 8000 is found by name and by barcode', (tester) async {
      final all = [for (var i = 0; i < 8000; i++) item(i)];
      final search = CompanyCatalogSearch((_) async => loaded(all));
      await show(tester, search, '07999');
      expect(find.text('بنحمّل أصناف شركة…'), findsOneWidget);
      await tester.pump();
      expect(find.text('صنف 07999'), findsOneWidget);
      await show(tester, search, all[7999].barcode);
      expect(find.text('1 نتيجة'), findsOneWidget);
      // Many results: a page at a time.
      await show(tester, search, 'صنف');
      expect(find.text('8000 نتيجة، ظاهر منها 50'), findsOneWidget);
      await tester.ensureVisible(find.text('اعرض نتايج أكتر'));
      await tester.tap(find.text('اعرض نتايج أكتر'));
      await tester.pump();
      expect(find.text('8000 نتيجة، ظاهر منها 100'), findsOneWidget);
    });

    testWidgets('a deleted product goes at once and an older copy does not bring it back', (tester) async {
      final all = [item(1), item(2)];
      var next = Completer<CatalogLoadResult>()..complete(loaded(all));
      final search = CompanyCatalogSearch((_) => next.future);
      await show(tester, search, 'صنف');
      await tester.pump();
      next = Completer();
      search.retry(); // read before the delete, arrives after it
      search.removed('x', 'x-1');
      await tester.pump();
      expect(find.text('صنف 00001'), findsNothing);
      expect(find.text('صنف 00002'), findsOneWidget);
      next.complete(loaded(all));
      await tester.pump();
      await tester.pump();
      expect(find.text('صنف 00001'), findsNothing);
      expect(find.text('صنف 00002'), findsOneWidget);
    });

    testWidgets('products added while searching appear', (tester) async {
      var all = [item(1)];
      final search = CompanyCatalogSearch((_) async => loaded(all));
      await show(tester, search, 'صنف');
      await tester.pump();
      all = [item(1), item(2)];
      search.changed('other');
      await tester.pump();
      expect(find.text('صنف 00002'), findsNothing);
      search.changed('X ');
      await tester.pump();
      await tester.pump();
      expect(find.text('صنف 00002'), findsOneWidget);
    });

    testWidgets('failed, then retried; then a failed refresh keeps the old copy and says so', (tester) async {
      var result = loaded(const [], status: 'timeout');
      final search = CompanyCatalogSearch((_) async => result);
      await show(tester, search, 'صنف');
      await tester.pump();
      expect(find.textContaining('ما اتحمّلتش'), findsOneWidget);
      expect(find.textContaining('لا توجد نتائج'), findsNothing);
      result = loaded([item(1)]);
      await tester.tap(find.text('حاول تاني'));
      await tester.pump();
      await tester.pump();
      expect(find.text('صنف 00001'), findsOneWidget);
      expect(find.textContaining('نسخة قديمة'), findsNothing);
      result = loaded(const [], status: 'error');
      search.changed('x');
      await tester.pump();
      await tester.pump();
      expect(find.text('صنف 00001'), findsOneWidget);
      expect(find.textContaining('نسخة قديمة'), findsOneWidget);
      result = loaded([item(3)], status: 'stale');
      await tester.tap(find.text('حدّث'));
      await tester.pump();
      await tester.pump();
      expect(find.text('صنف 00003'), findsOneWidget);
      expect(find.textContaining('نسخة قديمة'), findsOneWidget);
    });

    testWidgets("Unilever's two codes stay apart", (tester) async {
      final both = [item(1, slug: '512'), item(2, slug: ' Unilever ')];
      final search = CompanyCatalogSearch((_) async => loaded(both));
      await show(tester, search, 'صنف', slug: '512');
      await tester.pump();
      expect(find.text('صنف 00001'), findsOneWidget);
      expect(find.text('صنف 00002'), findsNothing);
      await show(tester, search, 'صنف', slug: 'unilever');
      await tester.pump();
      expect(find.text('صنف 00001'), findsNothing);
      expect(find.text('صنف 00002'), findsOneWidget);
    });
  });

  test('deleting twice takes one off the count; the cache is read again after invalidate', () async {
    final db = FakeFirebaseFirestore();
    await db.doc('companies/x').set({'productsCount': 2});
    await db.doc('company_products/a').set({'companySlug': 'x', 'productName': 'أ', 'barcode': '1'});
    await db.doc('company_products/b').set({'companySlug': 'x', 'productName': 'ب', 'barcode': '2'});
    await db.doc('company_products/c').set({'companySlug': 'gone', 'productName': 'ج', 'barcode': '3'});
    final service = CompanyProductsService(db);
    final cache = CompanyCatalogCache.firestore(db, service);
    expect((await cache.load('x')).items, hasLength(2));

    expect(await service.deleteProduct('a'), isTrue);
    expect(await service.deleteProduct('a'), isFalse);
    expect((await db.doc('companies/x').get()).data()!['productsCount'], 1);
    expect(await service.deleteProduct('c'), isTrue); // its company doc is gone

    // The version has not moved yet (the server trigger comes later).
    expect((await cache.load('x')).items, hasLength(2));
    CompanyCatalogCache.invalidate('x');
    expect((await cache.load('x')).items.map((p) => p.id), ['b']);
  });
}
