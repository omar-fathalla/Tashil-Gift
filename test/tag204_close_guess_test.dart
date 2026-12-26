// TAG-204 (AIR-103): the close guess, the last step for a line no other rule
// names. Same cases as functions/test/tag204_close_guess.test.js.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final fixture = jsonDecode(File('test/fixtures/close_guess_parity.json').readAsStringSync()) as Map<String, dynamic>;
  final names = (fixture['catalog'] as List).cast<String>();
  final catalog = [
    for (int i = 0; i < names.length; i++) CatalogProductRef(name: names[i], barcode: '62230000000${10 + i}'),
  ];
  final vocabulary = CatalogVocabulary.of(names);

  group('shared cases', () {
    for (final c in (fixture['cases'] as List).cast<Map<String, dynamic>>()) {
      test('${c['line']}', () {
        final found = CatalogBarcodeFill.guesses(c['line'] as String, catalog, vocabulary: vocabulary);
        expect(found, [for (final i in c['expect'] as List) catalog[i as int].barcode]);
      });
    }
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
    Future<ExtractedProductItem> fill(String line, List<CatalogProductRef> listed, [List<CatalogProductRef>? all]) async =>
        (await PromotionalRuleMatcher.fillMissingBarcodes(
          products: [ExtractedProductItem(name: line, price: 50, quantity: 1, isTargetCompany: true)],
          rules: [rule(listed)],
          catalog: all ?? catalog,
        )).single;

    // The two receipts of 26/12/2026 (42/2/231 and 120/4/231) and the third
    // misread of that day (53/2/231).
    for (final (line, item) in [('توفيكس اكليرز توك', 6), ('ابو عوف بسكويت مع', 4), ('سنيكرز منتشيرز 15', 2), ('مي دى ام شوكولاته', 20), ('اونيرو كوكيز 2 ق 2', 17), ('سي دي ام شوكو لاته', 20)]) {
      test('«$line» takes the barcode, keeps its name and is marked', () async {
        final out = await fill(line, catalog);
        expect(out.barcode, catalog[item].barcode);
        expect(out.barcodeSource, kBarcodeSourceCatalogGuess);
        expect(out.name, line);
      });
    }

    test('a line an older rule names is not marked as a guess', () async {
      expect((await fill('مارس مينتشرز 150جم', catalog)).barcodeSource, kBarcodeSourceCatalogFill);
    });

    test('a guess outside the offer fills nothing', () async {
      final without = [
        for (final c in catalog)
          if (c.barcode != catalog[2].barcode) c,
      ];
      expect((await fill('سنيكرز منتشيرز 15', without)).barcode, isEmpty);
    });

    test('a guess that fits a product in the offer and one outside it fills nothing', () async {
      expect((await fill('مي دى ام شوكولاته', [catalog[20]])).barcode, isEmpty);
    });
  });

  test('an offer pack («3ق +») is never guessed as the plain pack', () {
    const pack = [CatalogProductRef(name: 'اوريو بسكويت شوكولاته 3 قطع 26.25جم', barcode: '6223000000201')];
    final words = CatalogVocabulary.of(names);
    expect(CatalogBarcodeFill.guesses('اوريو بسكوت 3ق', pack, vocabulary: words), ['6223000000201']);
    expect(CatalogBarcodeFill.guesses('اوريو بسكوت 3ق +', pack, vocabulary: words), isEmpty);
  });
}
