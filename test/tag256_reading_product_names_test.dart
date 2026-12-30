// TAG-256: the reading is told one name per product; spellings only match.
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/services/campaign_rule_catalog.dart';
import 'package:al_mraay/core/services/reading_product_names.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

PromotionalRuleItem _rule(
  List<String> names,
  List<String> barcodes, {
  Map<String, dynamic>? extra,
}) =>
    PromotionalRuleItem.fromMap({
      'id': 'r',
      'ruleTitle': 'x',
      'triggerProduct': 'x',
      'conditionType': 'by_spend',
      'minSpend': 350,
      'matchBrandWords': false,
      'allowMultipliers': true,
      'rewardType': 'game_spin',
      'rewardValue': 'x',
      'selectedProductNames': names,
      'selectedBarcodes': barcodes,
      ...?extra,
    });

/// The instruction text as it was before TAG-256.
String _oldText(List<String> names, String company) => names.length <= 120
    ? 'تنبيه خاص بالمنتجات المشروطة بالعرض: المنتجات المشمولة في هذا العرض هي: [${names.join("، ")}]. يجب أن تحتوي الفاتورة على واحد أو أكثر من هذه المنتجات المحددة، ويتم احتساب إجمالي (targetCompanyTotal) بناءً على أسعار منتجات شركة "$company" المشمولة بالعرض.'
    : 'تنبيه خاص بالمنتجات المشروطة بالعرض: العرض يشمل ${names.length} صنفاً معتمداً لشركة "$company" (مثل: ${names.take(40).join("، ")}... إلخ). ابحث عن كافة أصناف وعلامات شركة "$company" بالفاتورة واحسب إجمالي (targetCompanyTotal) بناءً على المنتجات التابعة للشركة.';

void main() {
  final data = jsonDecode(File('test/fixtures/tag256_long_rule_list.json').readAsStringSync())
      as Map<String, dynamic>;
  final entries = [
    for (final e in data['entries'] as List) (barcode: e[0] as String, name: e[1] as String),
  ];
  final saada = _rule(
    [for (final e in entries) e.name],
    [for (final e in entries) e.barcode],
  );
  final allNames = [for (final e in entries) e.name];

  group('the real campaign list (249 names, 109 products)', () {
    final names = ReadingProductNames.of(allNames, [saada]);
    final text = names.condition('مهرجان');

    test('every one of the 109 products is told to the reading once', () {
      for (final b in (data['catalogBarcodes'] as List).cast<String>()) {
        final told = [
          for (final e in entries)
            if (e.barcode == b && names.forReading.contains(e.name)) e.name,
        ];
        expect(told, hasLength(1), reason: b);
        expect(told.single, entries.firstWhere((e) => e.barcode == b).name);
        expect(text, contains(told.single));
      }
      // 109 products, two of them sold under a second barcode.
      expect(names.forReading, hasLength(111));
      expect(names.sentCount, 111);
      // The open sentence, as for any long list: the reading still returns the
      // lines that are not in the offer.
      expect(text, contains('العرض يشمل 111 صنفاً'));
      expect(text, contains('ابحث عن كافة أصناف وعلامات'));
      expect(text, isNot(contains('يجب أن تحتوي الفاتورة على واحد')));
    });

    test('no added spelling and no bare number is told to the reading', () {
      final first = <String, String>{};
      for (final e in entries) {
        first.putIfAbsent(e.barcode, () => e.name);
      }
      final spellings = [
        for (final e in entries)
          if (first[e.barcode] != e.name) e.name,
      ];
      expect(spellings, hasLength(136));
      for (final s in spellings) {
        expect(names.forReading, isNot(contains(s)));
      }
      expect(names.forReading.where((n) => RegExp(r'^\d+$').hasMatch(n)), isEmpty);
    });

    test('company detection still gets all 249 names', () {
      expect(names.all, allNames);
      const spelling = 'باونتي مالتيزرز';
      final r = AiReceiptAnalysisResult.fromJson(
        {
          'extractedProducts': [
            {'name': 'zz $spelling', 'price': 10, 'quantity': 1},
          ],
        },
        targetCompany: 'مهرجان',
        targetBrands: ReadingProductNames.of(
          ['x', spelling],
          [_rule(['باونتى منتشيرز', spelling], ['1', '1'])],
        ).all,
      );
      expect(r.extractedProducts.single.isTargetCompany, isTrue);
    });

    test('every listed name and spelling still counts, no unlisted product does', () async {
      final catalog = CampaignRuleCatalog.fromRules([saada]).items!;
      Future<bool> counts(String name) async {
        final filled = await PromotionalRuleMatcher.fillMissingBarcodes(
          products: [
            ExtractedProductItem(
              name: name,
              price: 400,
              originalPrice: 500,
              quantity: 1,
              isTargetCompany: true,
            ),
          ],
          catalog: catalog,
          rules: [saada],
        );
        return PromotionalRuleMatcher.matchAllWithMultipliers(
          extractedProducts: filled,
          promotionalRules: [saada],
        ).isNotEmpty;
      }

      final missed = [for (final n in allNames) if (!await counts(n)) n];
      expect(missed, isEmpty);
      final wrong = [
        for (final n in (data['unlisted'] as List).cast<String>())
          if (await counts(n)) n,
      ];
      expect(wrong, isEmpty);
      var caught = 0;
      for (final n in (data['misread'] as List).cast<String>()) {
        if (await counts(n)) caught++;
      }
      // Misread names the matching recovers by itself: 40 of 248 on dev 9690249
      // too, the change must not lower it.
      expect(caught, greaterThanOrEqualTo(40));
    }, timeout: const Timeout(Duration(minutes: 2)));
  });

  group('other campaigns', () {
    List<String> n(int count) => [for (var i = 0; i < count; i++) 'صنف $i'];
    List<String> b(int count) => [for (var i = 0; i < count; i++) '62$i'];

    test('91 names without repeats: the text is unchanged, letter by letter', () {
      final r = ReadingProductNames.of(n(91), [_rule(n(91), b(91))]);
      expect(r.condition('ش'), _oldText(n(91), 'ش'));
    });

    test('a short list with spellings keeps its sentence, without them', () {
      final r = ReadingProductNames.of(const [], [_rule(['أ', 'ب', 'بب'], ['1', '2', '2'])]);
      expect(r.condition('ش'), _oldText(['أ', 'ب'], 'ش'));
    });

    test('121 names: the same sentence as before, with all of them', () {
      final r = ReadingProductNames.of(n(121), [_rule(n(121), b(121))]);
      expect(r.condition('ش'), contains('العرض يشمل 121 صنفاً'));
      for (final name in n(121)) {
        expect(r.condition('ش'), contains(name));
      }
    });

    test('300 products are all told, 301 give the first 40 as before', () {
      expect(ReadingProductNames.of(n(300), [_rule(n(300), b(300))]).sentCount, 300);
      final r = ReadingProductNames.of(n(301), [_rule(n(301), b(301))]);
      expect(r.sentCount, 40);
      expect(r.condition('ش'), _oldText(n(301), 'ش'));
    });

    test('no products and no rules: the general sentence', () {
      expect(ReadingProductNames.of(const [], const []).condition('ش'), startsWith('ابحث عن كافة'));
    });

    test('names and barcodes that do not line up: all names are told', () {
      final names = ['أ', 'ب', 'ج'];
      final r = ReadingProductNames.of(const [], [_rule(names, ['1', '1'])]);
      expect(r.forReading, names);
      final gap = ReadingProductNames.of(const [], [_rule(names, ['1', '', '1'])]);
      expect(gap.forReading, names);
    });

    test('a set-backed rule gives its brand words only', () {
      final r = ReadingProductNames.of(const [], [
        _rule(const [], const [], extra: {
          'productSetVersion': 1,
          'productSetCount': 5000,
          'productSetHash': 'h',
          'productSetBrandHints': ['كنور'],
        }),
      ]);
      expect(r.forReading.length, lessThan(5));
      expect(r.all, r.forReading);
    });

    test('brand-word rules drop repeats; brands and campaign products stay', () {
      final r = ReadingProductNames.of(
        ['منتج الحملة'],
        [
          _rule(['لوكس', 'لوكسس'], ['1', '1'],
              extra: {'matchBrandWords': true, 'requiredBrands': ['Lux']}),
        ],
      );
      expect(r.forReading, ['منتج الحملة', 'لوكس', 'Lux']);
      expect(r.withoutSpellings(['منتج الحملة', 'لوكس', 'لوكسس']), ['منتج الحملة', 'لوكس']);
    });

    test('a spelling in one rule that is a product name in another stays', () {
      final r = ReadingProductNames.of(const [], [
        _rule(['أ', 'ب'], ['1', '1']),
        _rule(['ب'], ['2']),
      ]);
      expect(r.forReading, ['أ', 'ب']);
    });
  });
}
