// TAG-158 (AIR-95): receipt 174/5/268/191226 («مهرجان ادكو», 20/12/2026,
// 367 EGP of Edku products) was rejected with 0 eligible:
// * «فيبا 3 كجم 1 رواي» names «فيبا 3 كجم 1 روابي», a campaign product with
//   no barcode in the catalog, so the fill skipped it;
// * «كوريل 1كجم 2*1 + م» has a space where the catalog glues «1كجم2», and its
//   cut last word «م» sat on a line 16 long once «*» and «+» were dropped.
// The rules are general: no product name is written in the code.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _viva = 'فيبا 3 كجم 1 روابي';
const _coreil = 'كوريل 1كجم2*1 + مبيض1050جم عرض';
const _coreilBarcode = '6223004149153';

ExtractedProductItem _line(String name, double price, {String barcode = ''}) =>
    ExtractedProductItem(name: name, price: price, quantity: 1, isTargetCompany: true, barcode: barcode);

PromotionalRuleItem _rule(
  String id, {
  List<String> barcodes = const [],
  List<String> names = const [],
  double minSpend = 340,
}) =>
    PromotionalRuleItem.fromMap({
      'id': id,
      'ruleTitle': 'اشتري ب $minSpend من منتجات ادكو',
      'triggerProduct': 'منتجات ادكو',
      'conditionType': 'by_spend',
      'minSpend': minSpend,
      'discountTolerance': 10,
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

bool _matches(String line, String catalog) => CatalogBarcodeFill.nameMatches(line, catalog, extended: true);

void main() {
  group('CatalogBarcodeFill.nameMatches (TAG-158)', () {
    test('a misspelled last word still names the product', () {
      expect(_matches('فيبا 3 كجم 1 رواي', _viva), isTrue);
      expect(_matches('فيبا 3 كجم 1 رواعى', _viva), isTrue);
    });

    test('a number glued to the unit before it, and a cut last word', () {
      expect(_matches('كوريل 1كجم 2*1 + م', _coreil), isTrue);
      expect(_matches('كوريل 1كجم2*1 + م', _coreil), isTrue);
      expect(_matches('كوريل 1كجم 2*1', _coreil), isTrue);
    });

    test('different numbers never match', () {
      expect(_matches('كوريل 1كجم 3*1', _coreil), isFalse);
      expect(_matches('كوريل 1كجم 3*1 + م', _coreil), isFalse);
      expect(_matches('كوريل 2كجم 2*1 + م', _coreil), isFalse);
    });

    test('a really short line is not a till cut', () {
      expect(_matches('شوكو م', 'شوكو ميني'), isFalse);
      expect(_matches('شوكو 1 م', 'شوكو 1 ميني'), isFalse);
    });

    test('printed length keeps symbols; glued numbers split only before a number', () {
      expect(CatalogBarcodeFill.printedLength('كوريل 1كجم 2*1 + م'), 18);
      expect(CatalogBarcodeFill.normalize('كوريل 1كجم 2*1 + م').length, 16);
      expect(CatalogBarcodeFill.splitGluedNumbers(['1كجم2', 'مبيض1050جم', '200جم', '6ق']),
          ['1كجم', '2', 'مبيض', '1050جم', '200جم', '6ق']);
    });
  });

  group('CatalogBarcodeFill.candidates (TAG-158)', () {
    const catalog = [
      CatalogProductRef(name: _viva, barcode: ''),
      CatalogProductRef(name: _coreil, barcode: _coreilBarcode),
    ];

    test('a product with no barcode is a candidate only when asked for', () {
      expect(CatalogBarcodeFill.candidates('فيبا 3 كجم 1 رواي', catalog), isEmpty);
      expect(
        CatalogBarcodeFill.candidates('فيبا 3 كجم 1 رواي', catalog, includeNoBarcode: true),
        ['$kNoBarcodeCandidatePrefix$_viva'],
      );
      expect(CatalogBarcodeFill.noBarcodeName('$kNoBarcodeCandidatePrefix$_viva'), _viva);
      expect(CatalogBarcodeFill.noBarcodeName(_coreilBarcode), isNull);
    });

    test('the coreil line gets its barcode', () {
      expect(CatalogBarcodeFill.candidates('كوريل 1كجم 2*1 + م', catalog), isEmpty, reason: 'extended rules only when asked');
      expect(CatalogBarcodeFill.candidates('كوريل 1كجم 2*1 + م', catalog, extended: true), [_coreilBarcode]);
    });

    test('a line with candidates by the older rules keeps exactly those', () {
      const glued = [
        CatalogProductRef(name: 'كلوريل كلاسيك مبيض 1050جم', barcode: '6221000000011'),
        CatalogProductRef(name: 'كلوريل1050جم مبيض عرض', barcode: '6221000000004'),
      ];
      expect(CatalogBarcodeFill.candidates('كلوريل 1050جم مبيض', glued, extended: true), ['6221000000011']);
      expect(CatalogBarcodeFill.nameMatches('كوريل 1كجم 2*1 + م', _coreil), isFalse, reason: 'TAG-153 answer unchanged');
    });
  });

  group('fillMissingBarcodes (TAG-158)', () {
    const catalog = [
      CatalogProductRef(name: _viva, barcode: ''),
      CatalogProductRef(name: _coreil, barcode: _coreilBarcode),
      CatalogProductRef(name: 'فيبا 3 كجم 1 ليمون', barcode: ''),
    ];

    test('receipt 174/5/268/191226: both lines count, 367 of 340', () async {
      final rules = [
        _rule('edku', barcodes: const [_coreilBarcode], names: const [_viva, _coreil]),
      ];
      final lines = [_line('فيبا 3 كجم 1 رواي', 315), _line('كوريل 1كجم 2*1 + م', 52)];
      expect(_eligible(lines, rules), isFalse);

      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: rules);
      expect(out[0].name, _viva, reason: 'a product with no barcode is known by its catalog name');
      expect(out[0].nameRead, 'فيبا 3 كجم 1 رواي');
      expect(out[0].barcode, isEmpty);
      expect(out[0].barcodeSource, kBarcodeSourceCatalogNameFill);
      expect(out[0].toJson()['nameRead'], 'فيبا 3 كجم 1 رواي');
      expect(out[1].barcode, _coreilBarcode);
      expect(out[1].name, 'كوريل 1كجم 2*1 + م', reason: 'a barcode fill keeps the name');
      expect(out[1].barcodeSource, kBarcodeSourceCatalogFill);
      expect(_eligible(out, rules), isTrue);
    });

    test('a product with no barcode outside the campaign list never counts', () async {
      final rules = [_rule('edku', barcodes: const [_coreilBarcode], names: const [_coreil])];
      final lines = [_line('فيبا 3 كجم 1 رواي', 315)];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: catalog, rules: rules);
      expect(identical(out, lines), isTrue);
      expect(_eligible(out, rules), isFalse);
    });

    test('a barcode candidate keeps priority over a no-barcode one', () async {
      const both = [
        CatalogProductRef(name: 'فيبا 3 كجم 1 روابي', barcode: ''),
        CatalogProductRef(name: 'فيبا 3 كجم 1 روابى', barcode: '6221000000097'),
      ];
      final rules = [
        _rule('edku', barcodes: const ['6221000000097'], names: const ['فيبا 3 كجم 1 روابي', 'فيبا 3 كجم 1 روابى']),
      ];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(
        products: [_line('فيبا 3 كجم 1 رواي', 315)],
        catalog: both,
        rules: rules,
      );
      expect(out.single.barcode, '6221000000097');
      expect(out.single.name, 'فيبا 3 كجم 1 رواي');
      expect(out.single.barcodeSource, kBarcodeSourceCatalogFill);
    });

    test('two no-barcode candidates in different rules: no fill', () async {
      const twins = [
        CatalogProductRef(name: 'فيبا 3 كجم 1 روابي', barcode: ''),
        CatalogProductRef(name: 'فيبا 3 كجم 1 رواني', barcode: ''),
      ];
      final rules = [
        _rule('a', names: const ['فيبا 3 كجم 1 روابي']),
        _rule('b', names: const ['فيبا 3 كجم 1 رواني']),
      ];
      final lines = [_line('فيبا 3 كجم 1 رواي', 315)];
      final out = await PromotionalRuleMatcher.fillMissingBarcodes(products: lines, catalog: twins, rules: rules);
      expect(identical(out, lines), isTrue);
    });
  });
}
