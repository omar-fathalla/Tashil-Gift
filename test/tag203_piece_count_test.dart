// TAG-203 (AIR-102): receipt 43/1/226 («مهرجان السعاده», 26/12/2026) had
// «اونيرو كوكيز 2 ق». The campaign lists «اونيرو كوكيز 2 قطعة» in two flavours,
// but the till shortens «قطعة» to «ق», so the line was not counted.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

CatalogProductRef _p(String name, String barcode) => CatalogProductRef(name: name, barcode: barcode);

const _line = 'اونيرو كوكيز 2 ق';
final _choco = _p('اونيرو كوكيز 2 قطعة - شوكولاتة', '6223000559932');
final _vanilla = _p('اونيرو كوكيز 2 قطعة - فانيليا', '6223000559963');
final _catalog = [_choco, _vanilla, _p('توينكز شكولاتة سوبر 10ج', '6223000557013')];

List<String> _pick(String line, {List<CatalogProductRef>? catalog, bool extended = true}) =>
    CatalogBarcodeFill.candidates(line, catalog ?? _catalog, extended: extended, includeNoBarcode: true);

bool _matches(String line, String name) => CatalogBarcodeFill.pieceCountMatches(line, name);

void main() {
  group('accepted', () {
    test('the receipt line names both flavours, spaced or glued', () {
      expect(_pick(_line), ['6223000559932', '6223000559963']);
      expect(_pick('اونيرو كوكيز 2ق'), ['6223000559932', '6223000559963']);
      expect(_pick('اونيرو كوكيز ٢ ق'), ['6223000559932', '6223000559963']);
    });

    test('«قطع», glued or not, and a flavour on the line', () {
      expect(_matches('ترايدنت لبان 7 ق', 'ترايدنت لبان فراوله 7 قطع'), isTrue);
      expect(_matches('اونيرو شوكولافا 3 ق', 'اونيرو شوكولافا شكولاته بيضا 3قطع'), isTrue);
      expect(_pick('اونيرو كوكيز 2 ق فانيليا'), ['6223000559963']);
    });
  });

  group('refused', () {
    test('another number', () {
      expect(_pick('اونيرو كوكيز 9 ق'), isEmpty);
      expect(_pick('اونيرو كوكيز 12 ق'), isEmpty);
      expect(_pick('اونيرو كوكيز 20ق'), isEmpty);
      expect(_matches(_line, 'اونيرو كوكيز 12 قطعة'), isFalse);
      expect(_matches('اونيرو كوكيز 12 ق', 'اونيرو كوكيز 1 2 قطعة'), isFalse);
    });

    test('the number belongs to something else in the catalog name', () {
      expect(_matches(_line, 'اونيرو كوكيز 2 جم 9 قطعة'), isFalse);
      expect(_matches(_line, 'اونيرو كوكيز قطعة 2'), isFalse);
    });

    test('«ق» is not another word that starts with it', () {
      expect(_matches(_line, 'اونيرو كوكيز 2 قرفة'), isFalse);
      expect(_matches(_line, 'اونيرو كوكيز 2 قرش'), isFalse);
      expect(_matches('اونيرو كوكيز ق', _choco.name), isFalse);
      expect(_matches('اونيرو كوكيز 2 ك', _choco.name), isFalse);
    });

    test('any other difference in the words', () {
      expect(_pick('اونيرو كوكي 2 ق'), isEmpty);
      expect(_pick('اونيرو كوكيس 2 ق'), isEmpty);
      expect(_pick('اونيرو بيكس 2 ق'), isEmpty);
      expect(_pick('اونيرو كوكيز 2 ق كراميل'), isEmpty);
    });

    test('an offer pack is not a plain count', () {
      const offer = 'اوريو بسكويت بطعم الشوكولاتة 8+2 قطع 80 جم';
      expect(_matches('اوريو بسكويت 2ق', offer), isFalse);
      expect(_matches('اوريو بسكويت 2ق+', offer), isFalse);
      expect(_matches('اوريو بسكويت 8+2ق', offer), isTrue);
      expect(_matches('اوريو بسكويت 5+2ق', offer), isFalse);
      // «3ق +» is a cut offer («3ق + 1 مجانا»), not the pack of 3.
      expect(_matches('اوريو بسكويت 3ق +', 'بسكويت اوريو شوكولاته 3 قطع 26.25جم'), isFalse);
      expect(_matches('اوريو بسكويت 3ق', 'بسكويت اوريو شوكولاته 3 قطع 26.25جم'), isTrue);
    });

    test('a brand and a count name no product', () {
      expect(_pick('اونيرو 2 ق'), isEmpty);
    });
  });

  group('only for a line that names nothing otherwise', () {
    test('a line with candidates by the older rules keeps exactly those', () {
      final other = _p('اونيرو كوكيز كراميل 2ق', '6223000559970');
      expect(_pick('اونيرو كوكيز 2ق', catalog: [..._catalog, other]), ['6223000559970']);
    });

    test('off unless extended is asked (digit fix, target-company check)', () {
      expect(_pick(_line, extended: false), isEmpty);
      expect(CatalogBarcodeFill.nameMatches(_line, _choco.name, extended: true), isFalse);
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
    Future<ExtractedProductItem> fill(List<CatalogProductRef> listed) async =>
        (await PromotionalRuleMatcher.fillMissingBarcodes(
          products: [ExtractedProductItem(name: _line, price: 20, quantity: 2, isTargetCompany: true)],
          rules: [rule(listed)],
          catalog: _catalog,
        )).single;

    test('both flavours in the campaign: the line gets a listed barcode', () async {
      final line = await fill([_choco, _vanilla]);
      expect(line.barcode, '6223000559932');
      expect(line.barcodeSource, kBarcodeSourceCatalogFill);
      expect(line.name, _line);
    });

    test('only one flavour in the campaign: nothing is guessed', () async {
      expect((await fill([_choco])).barcode, isEmpty);
    });
  });
}
