// TAG-170 (AIR-98): receipt 175/6/211/231226 («مهرجان السعاده», 23/12/2026) had
// «توينكز شوكولاتة سو». The campaign lists «توينكز شكولاتة سوبر 10ج», but the
// till cut the last word to two letters and the read added a «و», so the line
// got no barcode and a qualifying receipt was refused.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogProductRef _p(String name, String barcode) => CatalogProductRef(name: name, barcode: barcode);

final _twinkies = _p('توينكز شكولاتة سوبر 10ج', '6223000557013');
final _catalog = [
  _twinkies,
  _p('توينكز كريم 10ج', '6223000557020'),
  _p('جلاكسى شوكولاته كراميل 40جم', '6221134005578'),
];

List<String> _pick(String line, {List<CatalogProductRef>? catalog, bool extended = true}) =>
    CatalogBarcodeFill.candidates(line, catalog ?? _catalog, extended: extended, includeNoBarcode: true);

bool _matches(String line, String name) => CatalogBarcodeFill.cutWithVowelSlip(line, name);

void main() {
  group('accepted', () {
    test('both reads of the receipt line name the product', () {
      expect(_pick('توينكز شوكولاتة سو'), ['6223000557013']);
      expect(_pick('توينكز شيكولاتة سو'), ['6223000557013']);
    });

    test('a product with no barcode', () {
      expect(_pick('كنور صوص الدمي جل', catalog: [_p('كنور صوص الديمي جلاس', '')]), ['name:كنور صوص الديمي جلاس']);
    });

    test('two catalog rows with the same barcode are one candidate', () {
      expect(_pick('توينكز شوكولاتة سو', catalog: [_twinkies, _p('توينكز شكولاتة سوبر', '6223000557013')]), [
        '6223000557013',
      ]);
    });
  });

  group('refused', () {
    test('another product of the brand, or another cut', () {
      expect(_pick('توينكز سوبر كريم'), isEmpty);
      expect(_pick('توينكز فانيليا سو'), isEmpty);
      expect(_pick('توينكز شوكولاتة كر'), isEmpty);
    });

    test('a one-letter cut', () {
      expect(_pick('جلاكسى شيكولاته ك'), isEmpty);
      expect(_matches('جلاكسى شيكولاته ك', 'جلاكسى شوكولاته كراميل 40جم'), isFalse);
      expect(_matches('جلاكسى شيكولاته كر', 'جلاكسى شوكولاته كراميل 40جم'), isTrue);
    });

    test('a vowel slip in two words, or in the first word', () {
      expect(_matches('توينكز شوكولاتة فانيلا سو', 'توينكز شكولاتة فانيليا سوبر'), isFalse);
      expect(_matches('توينكز شكولاتة فانيلا سو', 'توينكز شكولاتة فانيليا سوبر'), isTrue);
      expect(_matches('تونكز شكولاتة سو', 'توينكز شكولاتة سوبر 10ج'), isFalse);
    });

    test('a vowel slip in a word under 5 letters, or with a digit', () {
      expect(_matches('توينكز بسكويت كيك سو', 'توينكز بسكويت كك سوبر'), isFalse);
      expect(_matches('توينكز بسكويت 1000جيم سو', 'توينكز بسكويت 1000جم سوبر'), isFalse);
    });

    test('a slip that is not a vowel, or a line shorter than the till cut', () {
      expect(_matches('توينكز شكولاتن سو', 'توينكز شكولاتة سوبر'), isFalse);
      expect(_matches('جوي فانيلا سو', 'جوي فانيليا سوبر'), isFalse);
    });

    test('numbers glued to letters are not split for this rule', () {
      expect(_matches('توينكز شوكولاتة10ج سو', 'توينكز شكولاتة 10ج سوبر'), isFalse);
    });

    test('two products: two barcodes, or a barcode and a no-barcode one', () {
      expect(_pick('توينكز شوكولاتة سو', catalog: [_twinkies, _p('توينكز شكولاتة سوفت 10ج', '6223000557037')]), isEmpty);
      expect(_pick('توينكز شوكولاتة سو', catalog: [_twinkies, _p('توينكز شكولاتة سوفت 10ج', '')]), isEmpty);
    });
  });

  group('matching order: exact words, then the vowel word, then the cut', () {
    test('the slip never takes a word another line word equals', () {
      // «فانيليا» is exact later in the line; only one is in the catalog name.
      expect(_matches('توينكز فانيلا فانيليا سو', 'توينكز فانيليا سوبر'), isFalse);
      expect(_matches('توينكز فانيلا فانيليا سو', 'توينكز فانيليا فانيليا سوبر'), isTrue);
    });

    test('another word order still matches', () {
      expect(_matches('توينكز شوكولاتة سو', 'سوبر توينكز شكولاتة'), isTrue);
    });

    test('the slip word and the cut word are never the same catalog word', () {
      expect(_matches('توينكز بسكويت شوكولاتة شك', 'توينكز بسكويت شكولاتة'), isFalse);
      expect(_matches('توينكز بسكويت شوكولاتة شك', 'توينكز بسكويت شكولاتة شكولاتة'), isTrue);
    });
  });

  group('only for a line that names nothing otherwise', () {
    test('a line with candidates by the older rules keeps exactly those', () {
      final other = _p('توينكز شوكولاتة سوفت', '6223000557044');
      expect(_matches('توينكز شوكولاتة سو', _twinkies.name), isTrue);
      expect(_pick('توينكز شوكولاتة سو', catalog: [_twinkies, other]), ['6223000557044']);
    });

    test('off unless extended is asked (digit fix, target-company check)', () {
      expect(_pick('توينكز شوكولاتة سو', extended: false), isEmpty);
      expect(CatalogBarcodeFill.nameMatches('توينكز شوكولاتة سو', _twinkies.name, extended: true), isFalse);
    });
  });

  group('fillMissingBarcodes', () {
    PromotionalRuleItem rule(List<CatalogProductRef> items) => PromotionalRuleItem(
      id: 'rule_2',
      ruleTitle: 'اشتري ب 350',
      triggerProduct: 'أصناف',
      conditionType: 'by_spend',
      minSpend: 350,
      matchBrandWords: false,
      selectedProductNames: [for (final c in items) c.name],
      selectedBarcodes: [for (final c in items) c.barcode],
      rewardValue: 'هدية',
    );
    Future<ExtractedProductItem> fill(List<CatalogProductRef> catalog) async =>
        (await PromotionalRuleMatcher.fillMissingBarcodes(
          products: [ExtractedProductItem(name: 'توينكز شوكولاتة سو', price: 105, quantity: 1, isTargetCompany: true)],
          rules: [rule(catalog)],
          catalog: catalog,
        )).single;

    test('the line gets the listed barcode', () async {
      final line = await fill(_catalog);
      expect(line.barcode, '6223000557013');
      expect(line.barcodeSource, kBarcodeSourceCatalogFill);
      expect(line.name, 'توينكز شوكولاتة سو');
    });

    // TAG-204 (AIR-103): this rule still names neither, but the close guess that
    // runs after it does when both are in the same rules.
    test('two products in the same rule are a close guess', () async {
      final soft = _p('توينكز شكولاتة سوفت 10ج', '6223000557037');
      expect((await fill([_twinkies, soft])).barcodeSource, kBarcodeSourceCatalogGuess);
      expect((await fill([_twinkies, _p('توينكز شكولاتة سوفت 10ج', '')])).barcodeSource, kBarcodeSourceCatalogGuess);
    });
  });
}
