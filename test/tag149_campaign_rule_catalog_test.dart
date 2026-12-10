// TAG-149: the rep page matches a receipt against the products picked in the
// campaign's offer rules, not the whole company catalog, and the company
// catalog (when still needed) has one time budget and a stale fallback.
import 'dart:async';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/campaign_rule_catalog.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/core/services/company_catalog_cache.dart';
import 'package:al_mraay/core/services/company_products_service.dart';
import 'package:al_mraay/core/utils/receipt_scan_checks.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

// Names and barcodes exactly as on the «مهرجان الحلويات» rule (prod, read
// only, 2026-12-10).
const _barName = 'سويس فرو بار شيكولاته';
const _bar = '6224010205901';
const _premiumName = 'سويس فيرو بريميم';
const _premium = '6224010205659';

PromotionalRuleItem _rule(
  String id, {
  required List<String> names,
  required List<String> barcodes,
  Object? matchBrandWords = false,
  Map<String, dynamic>? extra,
}) =>
    PromotionalRuleItem.fromMap({
      'id': id,
      'ruleTitle': 'شراء ب 500',
      'triggerProduct': 'الاصناف المختارة',
      'conditionType': 'by_spend',
      'minSpend': 500,
      'discountTolerance': 5,
      'selectedBarcodes': barcodes,
      'selectedProductNames': names,
      'matchBrandWords': matchBrandWords,
      'rewardType': 'free_product',
      'rewardValue': 'هدية',
      ...?extra,
    });

ExtractedProductItem _line(String name, double price, int qty, {String barcode = ''}) =>
    ExtractedProductItem(
      name: name,
      price: price,
      quantity: qty,
      isTargetCompany: true,
      barcode: barcode,
    );

CompanyProductItem _p(int i) => CompanyProductItem(
      id: 'p$i',
      companySlug: 'acme',
      productName: 'صنف $i',
      barcode: '62200000${i.toString().padLeft(5, '0')}',
    );

void main() {
  group('CampaignRuleCatalog.fromRules', () {
    test('5 picked products: the scan catalog is those 5, not the company catalog', () async {
      final names = [for (var i = 0; i < 5; i++) 'صنف $i'];
      final barcodes = [for (var i = 0; i < 5; i++) '62200000${i.toString().padLeft(5, '0')}'];
      final rc = CampaignRuleCatalog.fromRules([_rule('r1', names: names, barcodes: barcodes)]);
      expect(rc.usesRules, isTrue);
      expect(rc.items!.length, 5);
      expect(rc.toDiagnostics()['source'], 'campaign_rules');
      expect(rc.toDiagnostics()['count'], 5);

      // The company has 300 products; the rule path never reads them.
      var fetches = 0;
      var metaReads = 0;
      CompanyCatalogCache.clearForTest();
      final cache = CompanyCatalogCache(
        readVersion: (_) async {
          metaReads++;
          return 1;
        },
        fetch: (_) async {
          fetches++;
          return [for (var i = 0; i < 300; i++) _p(i)];
        },
      );
      expect(CompanyCatalogCache.peek('acme'), isEmpty);
      expect(fetches, 0);
      expect(metaReads, 0);
      // The old path (for comparison) reads all 300.
      final full = await cache.load('acme');
      expect(full.items.length, 300);
      expect(fetches, 1);
    });

    test('pairs keep their order and repeated barcodes count once', () {
      final rc = CampaignRuleCatalog.fromRules([
        _rule('r1', names: [_barName, _premiumName], barcodes: [_bar, _premium]),
        _rule('r2', names: [_barName], barcodes: [_bar]),
      ]);
      expect(rc.items!.map((e) => '${e.name}|${e.barcode}'), [
        '$_barName|$_bar',
        '$_premiumName|$_premium',
      ]);
    });

    test('lists that do not line up are never used', () {
      // «مهرجان ادكو» on prod: 341 barcodes, 332 names.
      final shorter = CampaignRuleCatalog.fromRules([
        _rule('r1', names: [_barName], barcodes: [_bar, _premium]),
      ]);
      expect(shorter.usesRules, isFalse);
      expect(shorter.reason, 'misaligned');
      expect(shorter.ruleId, 'r1');
      final blank = CampaignRuleCatalog.fromRules([
        _rule('r1', names: [_barName, ''], barcodes: [_bar, _premium]),
      ]);
      expect(blank.reason, 'misaligned');
    });

    test('rules that need the company catalog keep the old path', () {
      expect(CampaignRuleCatalog.fromRules(const []).reason, 'no_rules');
      expect(
        CampaignRuleCatalog.fromRules([
          _rule('r1', names: [_barName], barcodes: [_bar], matchBrandWords: null),
        ]).reason,
        'brand_words',
      );
      expect(
        CampaignRuleCatalog.fromRules([
          _rule('r1', names: const [], barcodes: const []),
        ]).reason,
        'no_listed_items',
      );
      expect(
        CampaignRuleCatalog.fromRules([
          _rule('r1', names: [_barName], barcodes: [_bar], extra: {
            'productScope': {'type': 'all_company_except', 'excludeRuleIds': ['r2']},
          }),
        ]).reason,
        'product_scope',
      );
      expect(
        CampaignRuleCatalog.fromRules([
          _rule('r1', names: const [], barcodes: const [], extra: {
            'productSetVersion': 3,
            'productSetCount': 600,
            'productSetBarcodeCount': 300,
            'productSetNameCount': 300,
          }),
        ]).reason,
        'set_backed',
      );
      // One rule that needs the catalog is enough.
      expect(
        CampaignRuleCatalog.fromRules([
          _rule('r1', names: [_barName], barcodes: [_bar]),
          _rule('r2', names: [_barName], barcodes: [_bar], matchBrandWords: true),
        ]).usesRules,
        isFalse,
      );
    });

    test('the rule list fills a barcode-less line even when the company catalog timed out', () async {
      final rule = _rule('r1', names: [_barName, _premiumName], barcodes: [_bar, _premium]);
      final rc = CampaignRuleCatalog.fromRules([rule]);
      // Receipt 39 line, read with no barcode: «شيكو» is the start of «شيكولاته».
      final lines = [_line('سويس فرو بار شيكو', 100, 1)];
      // Before: catalog timeout -> empty catalog -> nothing filled.
      final before = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: lines,
        catalog: const <CatalogProductRef>[],
        rules: [rule],
      );
      expect(before.single.barcode, isEmpty);
      // Now: the rule list is the catalog.
      final after = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: lines,
        catalog: rc.items!,
        rules: [rule],
      );
      expect(after.single.barcode, _bar);
      expect(after.single.barcodeSource, kBarcodeSourceCatalogFill);
    });
  });

  group('CampaignRuleCatalog.fromCampaigns («كل عروض الشركة»)', () {
    test('a campaign with no rules (minimum spend only) loads the company catalog', () {
      final rc = CampaignRuleCatalog.fromCampaigns([
        [_rule('r1', names: [_barName], barcodes: [_bar])],
        const <PromotionalRuleItem>[],
      ]);
      expect(rc.usesRules, isFalse);
      expect(rc.reason, 'campaign_without_rules');
    });

    test('two list-only campaigns: the scan uses their lists, no catalog read', () {
      final rc = CampaignRuleCatalog.fromCampaigns([
        [_rule('r1', names: [_barName], barcodes: [_bar])],
        [_rule('r2', names: [_premiumName], barcodes: [_premium])],
      ]);
      expect(rc.usesRules, isTrue);
      expect(rc.items!.map((e) => e.barcode), [_bar, _premium]);
      expect(rc.toDiagnostics()['source'], 'campaign_rules');
    });

    test('one campaign with an «all company except» rule loads the catalog', () {
      final rc = CampaignRuleCatalog.fromCampaigns([
        [_rule('r1', names: [_barName], barcodes: [_bar])],
        [
          _rule('r2', names: const [], barcodes: const [], extra: {
            'productScope': {'type': 'all_company_except', 'excludeRuleIds': ['r1']},
          }),
        ],
      ]);
      expect(rc.usesRules, isFalse);
    });
  });

  group('CatalogRetryBudget («حاول مرة أخرى»)', () {
    test('stops after 2 tries for the same photos, new photos start again', () {
      final b = CatalogRetryBudget();
      expect(b.take('a|b'), isTrue);
      expect(b.take('a|b'), isTrue);
      expect(b.take('a|b'), isFalse, reason: 'then the normal rejection');
      expect(b.take('c'), isTrue);
    });
  });

  group('eligibleSpendAmount («المبلغ المؤهل»)', () {
    test('receipt 42: company total 720 but only 320 counts', () {
      final rule = _rule('r1', names: [_barName, _premiumName], barcodes: [_bar, _premium]);
      final lines = [
        _line(_premiumName, 160, 2),
        _line('سويس فيرو بار شيكو', 100, 4),
      ];
      final eligible = eligibleSpendAmount(products: lines, rules: [rule]);
      expect(eligible, 320);
      expect(eligible! < rule.effectiveMinSpend, isTrue, reason: 'the row is red');
      expect(lines.fold<double>(0, (s, l) => s + l.actualLineSpend), 720);
    });

    test('no spend rule: no row', () {
      final qty = PromotionalRuleItem.fromMap({
        'id': 'q',
        'ruleTitle': 'كمية',
        'triggerProduct': 'x',
        'conditionType': 'by_quantity',
        'minQuantity': 2,
        'rewardValue': 'هدية',
      });
      expect(eligibleSpendAmount(products: [_line(_barName, 100, 1)], rules: [qty]), isNull);
    });
  });

  group('ReceiptNearMiss.meetsAnyThreshold', () {
    test('company total over the threshold', () {
      final ev = EventModel.fromFirestoreMap('e1', {
        'eventName': 'مهرجان',
        'promotionalRules': [
          _rule('r1', names: [_barName], barcodes: [_bar]).toMap(),
        ],
      });
      expect(ReceiptNearMiss.meetsAnyThreshold(total: 720, campaigns: [ev]), isTrue);
      expect(ReceiptNearMiss.meetsAnyThreshold(total: 320, campaigns: [ev]), isFalse);
    });
  });

  group('CompanyCatalogCache (TAG-149)', () {
    setUp(CompanyCatalogCache.clearForTest);

    test('one budget for the whole load, not one per step', () async {
      final cache = CompanyCatalogCache(
        readVersion: (_) async {
          await Future<void>.delayed(const Duration(milliseconds: 150));
          return 1;
        },
        fetch: (_) async {
          await Future<void>.delayed(const Duration(milliseconds: 150));
          return [_p(1)];
        },
        timeout: const Duration(milliseconds: 200),
      );
      final watch = Stopwatch()..start();
      final r = await cache.load('acme');
      watch.stop();
      expect(r.status, 'timeout');
      expect(watch.elapsedMilliseconds, lessThan(350));
    });

    test('permission retry is skipped when the budget cannot hold it', () async {
      var fetches = 0;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => 1,
        fetch: (_) async {
          fetches++;
          throw StateError('permission-denied');
        },
        timeout: const Duration(milliseconds: 100),
        permissionRetryDelay: const Duration(milliseconds: 500),
      );
      final r = await cache.load('acme');
      expect(r.status, 'error');
      expect(fetches, 1);
    });

    test('timeout with an older copy in memory returns it as stale', () async {
      var version = 1;
      var slow = false;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => version,
        fetch: (_) {
          if (slow) return Completer<List<CompanyProductItem>>().future;
          return Future.value([_p(1), _p(2)]);
        },
        timeout: const Duration(milliseconds: 50),
      );
      expect((await cache.load('acme')).status, 'ok');
      version = 2;
      slow = true;
      final r = await cache.load('acme');
      expect(r.status, 'stale');
      expect(r.hasItems, isTrue);
      expect(r.items.length, 2);
      expect(r.toDiagnostics()['error'], 'timeout');
      expect(r.version, 'acme@1');
      expect(CompanyCatalogCache.peek('acme').length, 2);
    });

    test('meta read hanging uses the stale copy too', () async {
      var hang = false;
      final cache = CompanyCatalogCache(
        readVersion: (_) => hang ? Completer<int?>().future : Future.value(1),
        fetch: (_) async {
          if (hang) await Completer<void>().future;
          return [_p(1)];
        },
        timeout: const Duration(milliseconds: 50),
      );
      await cache.load('acme');
      hang = true;
      final r = await cache.load('acme');
      expect(r.status, 'stale');
      expect(r.items.single.barcode, _p(1).barcode);
    });
  });

  group('AIR-92 name rules (أ/ب/ج)', () {
    test('(أ) one long vowel more or less, also in 3-letter words', () {
      expect(CatalogBarcodeFill.vowelApart('فيرو', 'فرو'), isTrue);
      expect(CatalogBarcodeFill.vowelApart('فرو', 'فيرو'), isTrue);
      expect(CatalogBarcodeFill.nameMatches('سويس فيرو بار شيكو', _barName), isTrue);
    });

    test('(ب) و for ي or back, also before a cut', () {
      expect(CatalogBarcodeFill.vowelApart('شوكو', 'شيكو'), isTrue);
      // Receipt 41 line.
      expect(CatalogBarcodeFill.nameMatches('سويس فرو بار شوكو', _barName), isTrue);
    });

    test('negative: any other letter never changes', () {
      for (final pair in [
        ['بار', 'نار'],
        ['فرو', 'فول'],
        ['فرو', 'فو'],
        ['بون', 'بان'],
        ['كرز', 'كريز1'],
      ]) {
        expect(CatalogBarcodeFill.vowelApart(pair[0], pair[1]), isFalse, reason: pair.join('/'));
      }
      expect(CatalogBarcodeFill.nameMatches('سويس نار شيكو', 'سويس بار شيكولاته'), isFalse);
      expect(CatalogBarcodeFill.nameMatches('سويس فول بار', _barName), isFalse);
      // Still one differing word per line: فيرو and شوكو together is two.
      expect(CatalogBarcodeFill.nameMatches('سويس فيرو بار شوكو', _barName), isFalse);
      // One word only.
      expect(CatalogBarcodeFill.nameMatches('فيرو', 'فرو'), isFalse);
    });

    test('(ج) check digit: the misread is invalid, the real code valid', () {
      expect(CatalogBarcodeFill.hasValidCheckDigit('6224010203659'), isFalse);
      expect(CatalogBarcodeFill.hasValidCheckDigit(_premium), isTrue);
      expect(CatalogBarcodeFill.hasValidCheckDigit(_bar), isTrue);
      expect(CatalogBarcodeFill.hasValidCheckDigit('96385074'), isTrue); // EAN-8
      expect(CatalogBarcodeFill.hasValidCheckDigit('036000291452'), isTrue); // UPC-A
      expect(CatalogBarcodeFill.hasValidCheckDigit('12345'), isFalse);
    });

    test('vowel rules never touch the first word', () {
      // فول/فيل as first word (vowel insertion) must not match.
      expect(CatalogBarcodeFill.nameMatches('فيل سوداني', 'فول سوداني 250جم'), isFalse);
      expect(CatalogBarcodeFill.nameMatches('فرو بار', 'فيرو بار شيكولاته'), isFalse);
    });

    test('(ج) one digit apart only, same length', () {
      expect(CatalogBarcodeFill.oneDigitApart('6224010203659', _premium), isTrue);
      expect(CatalogBarcodeFill.oneDigitApart('6224010203658', _premium), isFalse);
      expect(CatalogBarcodeFill.oneDigitApart('622401020565', _premium), isFalse);
      expect(CatalogBarcodeFill.oneDigitApart(_premium, _premium), isFalse);
    });

    final rule = _rule('r1', names: [_barName, _premiumName], barcodes: [_bar, _premium]);
    final catalog = CampaignRuleCatalog.fromRules([rule]).items!;

    test('receipt 42 (720) is accepted with the rule list as catalog', () async {
      final lines = [
        _line(_premiumName, 160, 2),
        _line('سويس فيرو بار شيكو', 100, 4),
      ];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: lines, catalog: catalog, rules: [rule]);
      expect(out[1].barcode, _bar);
      expect(eligibleSpendAmount(products: out, rules: [rule]), 720);
    });

    test('receipt 41 (600) and receipt 39 with a one-digit misread (580)', () async {
      final r41 = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: [_line('سويس فرو بار شوكو', 100, 6)], catalog: catalog, rules: [rule]);
      expect(r41.single.barcode, _bar);
      expect(eligibleSpendAmount(products: r41, rules: [rule]), 600);

      final r39 = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: [
          _line('سويس فيرو بريميوم', 160, 3, barcode: '6224010203659'),
          _line('سويس فرو بار شيكو', 100, 1, barcode: _bar),
        ],
        catalog: catalog,
        rules: [rule],
      );
      expect(r39[0].barcode, _premium);
      expect(r39[0].barcodeSource, kBarcodeSourceCatalogDigitFix);
      expect(r39[0].name, 'سويس فيرو بريميوم', reason: 'the name is never changed');
      expect(r39[0].barcodeRead, '6224010203659', reason: 'the printed code is kept');
      expect(r39[0].toJson()['barcodeRead'], '6224010203659');
      expect(eligibleSpendAmount(products: r39, rules: [rule]), 580);
    });

    test('(ج) negative: a valid printed code (two digits off) is never changed', () async {
      // In GS1 two valid codes always differ in two digits or more, so a
      // valid printed barcode can never be "one digit off" a valid one.
      const sibling = '6224010205642';
      expect(CatalogBarcodeFill.hasValidCheckDigit(sibling), isTrue);
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: [_line('سويس فيرو بريميوم', 160, 1, barcode: sibling)],
        catalog: catalog,
        rules: [rule],
      );
      expect(out.single.barcode, sibling);
      expect(out.single.barcodeSource, isEmpty);
    });

    test('(ج) negative: a list barcode with an invalid check digit (internal code) is never used', () async {
      const internal = '6224010205650'; // invalid check digit
      const printed = '6224010205651'; // invalid too, one digit off
      expect(CatalogBarcodeFill.hasValidCheckDigit(internal), isFalse);
      expect(CatalogBarcodeFill.hasValidCheckDigit(printed), isFalse);
      final internalRule = _rule('r9', names: [_premiumName], barcodes: [internal]);
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: [_line('سويس فيرو بريميوم', 160, 1, barcode: printed)],
        catalog: const [CatalogProductRef(name: _premiumName, barcode: internal)],
        rules: [internalRule],
      );
      expect(out.single.barcode, printed);
      expect(out.single.barcodeSource, isEmpty);
    });

    test('(ج) negative: a short name or two digits off is never corrected', () async {
      final short = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: [_line('سويس فرو بار', 100, 1, barcode: '6224010205902')],
        catalog: catalog,
        rules: [rule],
      );
      expect(short.single.barcode, '6224010205902');
      final twoOff = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: [_line(_premiumName, 160, 1, barcode: '6224010203658')],
        catalog: catalog,
        rules: [rule],
      );
      expect(twoOff.single.barcode, '6224010203658');
    });
  });
}
