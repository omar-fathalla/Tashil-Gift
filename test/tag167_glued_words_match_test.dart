// TAG-167 (AIR-97): receipt 19/4/215/231226 («مهرجان السعاده», 23/12/2026) had
// «فريروروشيه شيكولا» (290) printed with the two brand words glued. The
// catalog has «فريرو روشيه ...», so the line got no barcode and did not count.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _ferrero100 = CatalogProductRef(name: 'فريرو روشيه شيكولاته 8ق 100جم', barcode: '8000500192801');
const _ferrero200 = CatalogProductRef(name: 'فريرو روشيه شيكولاته بالبندق 200 جم t16', barcode: '8000500037874');
const _ferrero300 = CatalogProductRef(name: 'فيريرو روشية شيكولاته 300 جم', barcode: '8000500009673');
const _mcMini = CatalogProductRef(name: 'مكفتيزبسكويت مينى قرفة و التفاح وقطع زبيب45جم', barcode: '6222024106733');
const _mcWheat = CatalogProductRef(name: 'مكفتيز مينى بسكويت قمح 60جم', barcode: '6222024104876');
const _celebrations = CatalogProductRef(name: 'سيليبريشن شير باج مشكل 163جم', barcode: '5000159609746');
const _catalog = [_ferrero100, _ferrero200, _ferrero300, _mcMini, _mcWheat, _celebrations];

List<String> _pick(String line, {List<CatalogProductRef> catalog = _catalog, bool extended = true}) =>
    CatalogBarcodeFill.candidates(line, catalog, extended: extended, includeNoBarcode: true);

void main() {
  group('the till glued two catalog words', () {
    test('the glued line names both Ferrero products written the same way', () {
      expect(_pick('فريروروشيه شيكولا'), ['8000500037874', '8000500192801']);
    });

    test('a product that is not in the list is never matched', () {
      expect(_pick('فريروروشيه كولكشن'), isEmpty);
    });

    test('the glued brand alone, or with a number only, names no product', () {
      expect(_pick('فريروروشيه'), isEmpty);
      expect(_pick('فريروروشيه 100'), isEmpty);
      expect(_pick('فريروروشيه 100جم'), isEmpty);
    });

    test('no letter slip next to a glued word, and none inside it', () {
      expect(_pick('فريروروشيه شيكالاته'), isEmpty);
      expect(_pick('فريروروشبه شيكولا'), isEmpty);
      expect(_pick('فريروروشيه شي'), isEmpty, reason: 'a one/two-letter cut is not enough');
    });

    test('numbers still match exactly, with or without the unit', () {
      expect(_pick('فريروروشيه شيكولاته 200'), ['8000500037874']);
      expect(_pick('فريروروشيه شيكولاته 250'), isEmpty);
    });

    test('words that are not neighbours, or shorter than 4 letters, are not glued', () {
      expect(_pick('فريروشيكولاته روشيه'), isEmpty);
      expect(_pick('شيرباج مشكل'), isEmpty);
    });
  });

  group('the catalog glued two words of the line', () {
    test('«مكفتيز بسكويت مينى» names «مكفتيزبسكويت مينى ...»', () {
      expect(_pick('مكفتيز بسكويت مينى', catalog: const [_mcMini]), ['6222024106733']);
    });

    test('the two words alone do not', () {
      expect(_pick('مكفتيز بسكويت', catalog: const [_mcMini]), isEmpty);
      expect(_pick('مكفتيز بسكويت 45', catalog: const [_mcMini]), isEmpty);
    });
  });

  group('only for a line that names nothing otherwise', () {
    test('a line with candidates by the older rules keeps exactly those', () {
      // «مكفتيز مينى بسكويت قمح» matches by the usual rules; the glued catalog
      // name must not be added.
      expect(CatalogBarcodeFill.gluedWordsMatch('مكفتيز بسكويت مينى', _mcMini.name), isTrue);
      expect(_pick('مكفتيز بسكويت مينى'), ['6222024104876']);
      expect(_pick('مكفتيز بسكويت مينى'), _pick('مكفتيز بسكويت مينى', extended: false));
    });

    test('a line with candidates by the TAG-158 extended rules keeps them too', () {
      const coreil = CatalogProductRef(name: 'كوريل 1كجم2*1 + مبيض1050جم عرض', barcode: '6223004149153');
      expect(_pick('كوريل 1كجم 2*1 + م', catalog: const [coreil, _ferrero100]), ['6223004149153']);
    });

    test('off unless extended is asked (digit fix, target-company check)', () {
      expect(_pick('فريروروشيه شيكولا', extended: false), isEmpty);
      expect(CatalogBarcodeFill.nameMatches('فريروروشيه شيكولا', _ferrero100.name, extended: true), isFalse);
    });
  });

  test('the glued line gets a listed barcode and counts in the spend rule', () async {
    final rule = PromotionalRuleItem(
      id: 'rule_2',
      ruleTitle: 'اشتري ب 350',
      triggerProduct: '3 أصناف',
      conditionType: 'by_spend',
      minSpend: 350,
      matchBrandWords: false,
      selectedProductNames: [for (final c in _catalog) c.name],
      selectedBarcodes: [for (final c in _catalog) c.barcode],
      rewardValue: 'هدية',
    );
    final filled = await PromotionalRuleMatcher.fillMissingBarcodes(
      products: [
        ExtractedProductItem(name: 'فريروروشيه شيكولا', price: 290, quantity: 1, isTargetCompany: true),
        ExtractedProductItem(name: 'فريروروشيه كولكشن', price: 450.5, quantity: 1, isTargetCompany: true),
      ],
      rules: [rule],
      catalog: _catalog,
    );
    expect(filled.first.barcode, '8000500037874');
    expect(filled.first.barcodeSource, kBarcodeSourceCatalogFill);
    expect(filled.last.barcode, isEmpty);
  });
}
