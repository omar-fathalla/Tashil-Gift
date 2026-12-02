// TAG-126 (AIR-91): a receipt line read with no barcode and a cut or
// misspelled name gets its catalog barcode before the offer rules judge the
// receipt, only when that is safe.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/core/services/product_set_membership.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _gardenaHazelnut = '8000380152704';
const _gardenaName = 'لواكر جاردينا بسكويت ويفر بالبندق 125جم';

ExtractedProductItem _line(String name, double price, {String barcode = '', bool target = true}) =>
    ExtractedProductItem(name: name, price: price, quantity: 1, isTargetCompany: target, barcode: barcode);

PromotionalRuleItem _rule(String id, List<String> barcodes, {double minSpend = 500, List<String> names = const []}) =>
    PromotionalRuleItem.fromMap({
      'id': id,
      'ruleTitle': 'اشتري ب $minSpend من الاصناف المختارة',
      'triggerProduct': 'الاصناف المختارة',
      'conditionType': 'by_spend',
      'minSpend': minSpend,
      'minQuantity': 1,
      'selectedBarcodes': barcodes,
      'selectedProductNames': names,
      'matchBrandWords': false,
      'rewardType': 'voucher',
      'rewardValue': '50',
      'rewardAmount': 50,
    });

bool _eligible(List<ExtractedProductItem> lines, List<PromotionalRuleItem> rules) =>
    PromotionalRuleMatcher.matchAllWithMultipliers(
      extractedProducts: lines,
      promotionalRules: rules,
      allowCampaignMultipliers: false,
      capSpendToAiTotal: false,
      spendLadderMode: 'exclusive',
    ).isNotEmpty;

void main() {
  group('CatalogBarcodeFill.nameMatches', () {
    test('cut and misspelled names reach the catalog product', () {
      for (final read in ['لواكر جاردينيا بسك', 'لواكر جاردينيا بسكويت', 'لواكر جاردينا بسكوت', 'لواكر جاردينا بسكويت ويفر']) {
        expect(CatalogBarcodeFill.nameMatches(read, _gardenaName), isTrue, reason: read);
      }
      // Two misspelled words (جاردينيا and بسكوت) are one too many.
      expect(CatalogBarcodeFill.nameMatches('لواكر جاردينيا بسكوت', _gardenaName), isFalse);
    });

    test('letters are unified only (أ/إ/آ، ة/ه، ى/ي)', () {
      expect(CatalogBarcodeFill.nameMatches('شوكولاته أوريو', 'شوكولاتة اوريو 38جم'), isTrue);
      expect(CatalogBarcodeFill.nameMatches('حلاوه المصرى', 'حلاوة المصري 500جم'), isTrue);
    });

    test('unsafe names never match', () {
      // One word only.
      expect(CatalogBarcodeFill.nameMatches('بسكويت', _gardenaName), isFalse);
      // Another brand.
      expect(CatalogBarcodeFill.nameMatches('بسكوتي جاردينا بسك', _gardenaName), isFalse);
      expect(CatalogBarcodeFill.nameMatches('لوكر جاردينيا بسك', _gardenaName), isFalse,
          reason: 'two misspelled words');
      // Numbers must match exactly.
      expect(CatalogBarcodeFill.nameMatches('لواكر جاردينا 250جم', _gardenaName), isFalse);
      // The first word cannot be a cut word.
      expect(CatalogBarcodeFill.nameMatches('لوا جاردينا', _gardenaName), isFalse);
      // A cut word needs 3 letters.
      expect(CatalogBarcodeFill.nameMatches('لواكر جاردينا بس', _gardenaName), isFalse);
    });

    test('Arabic-Indic digits are numbers and must match exactly', () {
      expect(CatalogBarcodeFill.nameMatches('لواكر جاردينا ١٢٥جم', _gardenaName), isTrue);
      expect(CatalogBarcodeFill.nameMatches('لواكر جاردينا ١٢٠جم', _gardenaName), isFalse);
      expect(CatalogBarcodeFill.candidates('لواكر جاردينا ١٢٠جم', const [
        CatalogProductRef(name: _gardenaName, barcode: _gardenaHazelnut),
      ]), isEmpty);
    });

    test('oneLetterApart', () {
      expect(CatalogBarcodeFill.oneLetterApart('جاردينيا', 'جاردينا'), isTrue);
      expect(CatalogBarcodeFill.oneLetterApart('بسكوت', 'بسكويت'), isTrue);
      expect(CatalogBarcodeFill.oneLetterApart('كادبري', 'كدبوري'), isFalse);
      expect(CatalogBarcodeFill.oneLetterApart('ابc', 'ابd'), isFalse, reason: 'under 4 letters');
    });
  });

  group('fillMissingBarcodes', () {
    final catalog = [
      const CatalogProductRef(name: _gardenaName, barcode: _gardenaHazelnut),
      const CatalogProductRef(name: 'كادبوري ديري ميلك 38جم', barcode: '6221000000001'),
    ];

    test('the rejected receipt 6/9/211/021226 line is filled and counts', () async {
      final rules = [_rule('sweets', [_gardenaHazelnut, '6221000000001'])];
      final lines = [_line('لواكر جاردينيا بسك', 987)];
      expect(_eligible(lines, rules), isFalse, reason: 'strict TAG-102 matching without a barcode');

      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: rules);
      expect(out.single.barcode, _gardenaHazelnut);
      expect(out.single.name, 'لواكر جاردينيا بسك', reason: 'the name is never changed');
      expect(out.single.barcodeSource, kBarcodeSourceCatalogFill);
      expect(out.single.toJson()['barcodeSource'], 'catalog_fill');
      expect(_eligible(out, rules), isTrue);
    });

    test('a line with a barcode is never changed', () async {
      final rules = [_rule('sweets', [_gardenaHazelnut])];
      final lines = [_line('لواكر جاردينيا بسك', 600, barcode: '1234567890123')];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: rules);
      expect(identical(out, lines), isTrue);
    });

    test('another brand is never filled', () async {
      final rules = [_rule('sweets', [_gardenaHazelnut])];
      final lines = [_line('بسكوتي جاردينا بسك', 600), _line('شيبسي طماطم', 20)];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: rules);
      expect(identical(out, lines), isTrue);
      expect(_eligible(out, rules), isFalse);
    });

    test('a candidate listed in no rule is not filled', () async {
      final rules = [_rule('other', ['6221000000001'])];
      final lines = [_line('لواكر جاردينيا بسك', 600)];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: rules);
      expect(identical(out, lines), isTrue);
    });

    test('several candidates in the same rules: filled with the smallest barcode', () async {
      final wide = [
        ...catalog,
        const CatalogProductRef(name: 'لواكر جاردينا بسكويت ويفر بالشوكولاتة 125جم', barcode: '8000380152711'),
        const CatalogProductRef(name: 'لواكر جاردينا بسكويت ويفر بالليمون 125جم', barcode: '8000380152698'),
      ];
      final rules = [_rule('sweets', ['8000380152711', _gardenaHazelnut, '8000380152698'])];
      final lines = [_line('لواكر جاردينيا بسك', 600)];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: wide, rules: rules);
      expect(out.single.barcode, '8000380152698');
      expect(_eligible(out, rules), isTrue);
    });

    test('several candidates in different rules: not filled', () async {
      final wide = [
        ...catalog,
        const CatalogProductRef(name: 'لواكر جاردينا بسكويت ويفر بالشوكولاتة 125جم', barcode: '8000380152711'),
      ];
      final rules = [
        _rule('a', [_gardenaHazelnut]),
        _rule('b', ['8000380152711']),
      ];
      final lines = [_line('لواكر جاردينيا بسك', 600)];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: wide, rules: rules);
      expect(identical(out, lines), isTrue);
    });

    test('two products with the same name and different barcodes are two candidates', () async {
      final dup = [
        const CatalogProductRef(name: _gardenaName, barcode: _gardenaHazelnut),
        const CatalogProductRef(name: _gardenaName, barcode: '8000380152799'),
      ];
      // Only one of them is in the rule: different rule sets -> not filled.
      final rules = [_rule('sweets', [_gardenaHazelnut])];
      final lines = [_line('لواكر جاردينيا بسك', 600)];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: dup, rules: rules);
      expect(identical(out, lines), isTrue);
    });

    test('no catalog or no listing rule: nothing changes', () async {
      final lines = [_line('لواكر جاردينيا بسك', 600)];
      expect(identical(await PromotionalRuleMatcher.fillMissingBarcodes(
          products: lines, catalog: const [], rules: [_rule('s', [_gardenaHazelnut])]), lines), isTrue);
      // A company-wide rule with no listed items (TAG-67) or a brand rule
      // (TAG-86) does not depend on the barcode: untouched.
      final companyWide = PromotionalRuleItem.fromMap({
        'id': 'cw',
        'ruleTitle': 'اشتري ب 200 جنيه من منتجات الشركة',
        'triggerProduct': 'منتجات الشركة',
        'conditionType': 'by_spend',
        'minSpend': 200,
        'rewardValue': '50',
      });
      final brand = PromotionalRuleItem.fromMap({
        'id': 'br',
        'ruleTitle': 'كنور',
        'triggerProduct': 'كنور',
        'conditionType': 'by_spend',
        'minSpend': 200,
        'requiredBrands': ['كنور'],
        'rewardValue': '50',
      });
      expect(identical(await PromotionalRuleMatcher.fillMissingBarcodes(
          products: lines, catalog: catalog, rules: [companyWide, brand]), lines), isTrue);
    });

    test('more than 30 candidates: not filled', () async {
      final many = [
        for (int i = 0; i < 31; i++)
          CatalogProductRef(name: 'لواكر جاردينا بسكويت ويفر طعم $i', barcode: '80003801${(10000 + i)}'),
      ];
      final rules = [_rule('sweets', [for (final c in many) c.barcode])];
      final lines = [_line('لواكر جاردينيا بسك', 600)];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: many, rules: rules);
      expect(identical(out, lines), isTrue);
    });

    test('never takes a line out of a company-wide rule it already counted in', () async {
      // A company-wide spend rule (brand words allowed, so the company-spend
      // bypass applies) that lists barcodes, but not the filled one. The line
      // read with no barcode counts there today; filling it would push it
      // outside that rule's catalog.
      final companyWide = PromotionalRuleItem.fromMap({
        'id': 'cw',
        'ruleTitle': 'اشتري ب 200 جنيه من منتجات الشركة',
        'triggerProduct': 'منتجات الشركة',
        'conditionType': 'by_spend',
        'minSpend': 200,
        'selectedBarcodes': ['6221000000001'],
        'rewardValue': '50',
      });
      final rules = [companyWide, _rule('sweets', [_gardenaHazelnut])];
      final lines = [_line('لواكر جاردينيا بسك', 600)];
      final matched = PromotionalRuleMatcher.matchAllWithMultipliers(
        extractedProducts: lines,
        promotionalRules: rules,
        allowCampaignMultipliers: false,
        capSpendToAiTotal: false,
        spendLadderMode: 'exclusive',
      );
      expect(matched.map((m) => m.rule.id), contains('cw'), reason: 'counts through the company-spend bypass today');
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: rules);
      expect(identical(out, lines), isTrue, reason: 'filling would push it outside the cw catalog');
      expect(_eligible(out, rules), isTrue);
    });

    Set<String> matchedIds(List<ExtractedProductItem> lines, List<PromotionalRuleItem> rules) =>
        PromotionalRuleMatcher.matchAllWithMultipliers(
          extractedProducts: lines,
          promotionalRules: rules,
          allowCampaignMultipliers: false,
          capSpendToAiTotal: false,
          spendLadderMode: 'exclusive',
        ).map((m) => m.rule.id).toSet();

    test('guard: a line the model flagged as not a company product is judged as the final match sees it', () async {
      final companyWide = PromotionalRuleItem.fromMap({
        'id': 'cw',
        'ruleTitle': 'اشتري ب 200 جنيه من منتجات الشركة',
        'triggerProduct': 'منتجات الشركة',
        'conditionType': 'by_spend',
        'minSpend': 200,
        'selectedBarcodes': ['6221000000001'],
        'rewardValue': '50',
      });
      final rules = [companyWide, _rule('sweets', [_gardenaHazelnut])];
      final lines = [_line('لواكر جاردينيا بسك', 600, target: false)];
      // The enrichment flags it before the final match, so it counts in cw.
      expect(matchedIds([lines.single.copyWith(isTargetCompany: true)], rules), contains('cw'));
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: rules);
      expect(identical(out, lines), isTrue);
    });

    test('guard: a brand-words rule (pre TAG-102) keeps every line it counted', () async {
      final brandRule = PromotionalRuleItem.fromMap({
        'id': 'br',
        'ruleTitle': 'اشتري ب 300 من لواكر',
        'triggerProduct': 'لواكر',
        'conditionType': 'by_spend',
        'minSpend': 300,
        'requiredBrands': ['لواكر'],
        'selectedBarcodes': ['8000380199999'],
        'rewardValue': '50',
      });
      final rules = [brandRule, _rule('sweets', [_gardenaHazelnut])];
      for (final target in [true, false]) {
        final lines = [_line('لواكر جاردينيا بسك', 600, target: target)];
        final before = matchedIds([lines.single.copyWith(isTargetCompany: true)], rules);
        final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: rules);
        final after = matchedIds(out, rules);
        for (final id in before) {
          expect(after, contains(id), reason: 'target=$target lost $id');
        }
      }
    });

    group('set-backed rule (events/{id}/products)', () {
      final setRule = PromotionalRuleItem.fromMap({
        'id': 'sweets',
        'ruleTitle': 'قسم الحلويات',
        'triggerProduct': 'قسم الحلويات',
        'conditionType': 'by_spend',
        'minSpend': 500,
        'matchBrandWords': false,
        'rewardValue': '50',
        'productSetVersion': 'ps1',
        'productSetCount': 2728,
        'productSetBarcodeCount': 2728,
        'productSetNameCount': 0,
        'productSetHash': 'h',
        'productSetBrandHints': ['لواكر'],
      }, eventId: 'ev1');
      tearDown(() => ProductSetMembership.loader = (e, l) async => throw Exception('reset'));

      test('membership is read for the candidate barcodes', () async {
        List<Map<String, String>>? asked;
        ProductSetMembership.loader = (eventId, lines) async {
          asked = lines;
          return {
            ProductSetMembership.key('sweets', 'ps1'): ProductSetMembers(
              barcodes: [for (final l in lines) if (l['barcode'] == _gardenaHazelnut) _gardenaHazelnut],
            ),
          };
        };
        final lines = [_line('لواكر جاردينيا بسك', 987)];
        final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: [setRule]);
        expect(asked!.map((l) => l['barcode']), contains(_gardenaHazelnut));
        expect(out.single.barcode, _gardenaHazelnut);
      });

      test('membership cannot be read: nothing is filled', () async {
        ProductSetMembership.loader = (eventId, lines) async => throw Exception('offline');
        // A barcode no earlier test asked for (the loader is memoized per lines).
        const other = [CatalogProductRef(name: _gardenaName, barcode: '8000380152705')];
        final lines = [_line('لواكر جاردينيا بسكويت', 987)];
        final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: other, rules: [setRule]);
        expect(identical(out, lines), isTrue);
      });
    });
  });
}
