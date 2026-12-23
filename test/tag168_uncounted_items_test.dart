// TAG-168: the items a refusal did not count show in the dialog itself: the
// two most expensive ones and one summary line, however many there are.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/utils/receipt_scan_checks.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

ExtractedProductItem line(String name, double price,
        {String bc = '', bool company = true}) =>
    ExtractedProductItem(
        name: name,
        price: price,
        quantity: 1,
        isTargetCompany: company,
        barcode: bc);

PromotionalRuleItem rule(
  String id, {
  String type = 'by_spend',
  List<String> barcodes = const [],
  List<String> names = const [],
  List<String> brands = const [],
  bool? matchBrandWords = false,
  ProductScope? scope,
  BrandFallback? fallback,
}) =>
    PromotionalRuleItem(
      id: id,
      ruleTitle: id,
      triggerProduct: '',
      minQuantity: 1,
      conditionType: type,
      minSpend: type == 'by_quantity' ? 0 : 350,
      discountTolerance: type == 'by_quantity' ? 0 : 5,
      matchMode: type == 'combo_spend' ? 'AND' : 'OR',
      matchBrandWords: matchBrandWords,
      requiredBrands: brands,
      selectedBarcodes: barcodes,
      selectedProductNames: names,
      productScope: scope,
      brandFallback: fallback,
      rewardType: 'voucher',
      rewardValue: '50',
      rewardAmount: 50,
    );

final spend = rule('spend', barcodes: ['111'], names: ['ام اند امز سوداني']);

UncountedItems? uncounted(
  List<ExtractedProductItem> products,
  List<PromotionalRuleItem> rules, {
  bool catalogFailed = false,
}) =>
    UncountedItems.of(
        products: products, ruleGroups: [rules], catalogFailed: catalogFailed);

List<String> names(UncountedItems? u) =>
    [for (final i in u?.items ?? const <UncountedItem>[]) i.name];

/// The refused «مهرجان السعاده» receipt: 662.50 for the company, 212 eligible.
final saada = [
  line('ام اند امز سوداني', 97),
  line('فريرو روشيه كولكشن', 450.5),
  line('مكفتيز ميني بسكوي', 115, bc: '111'),
];

Future<void> pumpDialog(
  WidgetTester tester, {
  required UncountedItems? items,
  List<String> reasons = const ['سبب الرفض'],
  bool isArabic = true,
  String? subtitle,
}) async {
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: ReceiptIssueDialog(
        kind: ReceiptIssueKind.promoNotMet,
        isArabic: isArabic,
        extraReasons: reasons,
        uncounted: items,
        currency: isArabic ? 'ج.م' : 'EGP',
        subtitleOverride: subtitle,
      ),
    ),
  ));
}

void main() {
  group('which items', () {
    test('the real receipt: only the Collection, with its price', () {
      final u = uncounted(saada, [spend])!;
      expect(names(u), ['فريرو روشيه كولكشن']);
      expect(UncountedItems.amountText(u.items.single.amount), '450.50');
      expect(u.afterVisible, isEmpty);
    });

    test('most expensive first, receipt order on a tie', () {
      final u = uncounted([
        line('ا', 10),
        line('ب', 30),
        line('ج', 20),
        line('د', 30),
      ], [spend]);
      expect(names(u), ['ب', 'د', 'ج', 'ا']);
    });

    test('repeated lines add up by barcode, or by name without one', () {
      final u = uncounted([
        line('شوكولاتة أحمد', 10),
        line('شوكولاته احمد', 15),
        line('Cola 1L', 5, bc: '999'),
        line('COLA 1 LTR', 7, bc: '999'),
        line('Snack Bar', 1),
        line('snack bar', 2),
      ], [spend])!;
      expect(names(u), ['شوكولاتة أحمد', 'Cola 1L', 'Snack Bar']);
      expect([for (final i in u.items) i.amount], [25, 12, 3]);
    });

    test('other companies and free lines never show', () {
      expect(
        uncounted([line('بيبسي', 20, company: false), line('هدية', 0)], [spend]),
        isNull,
      );
    });

    test('nothing when all are counted, rules are missing, or no spend rule',
        () {
      expect(uncounted([line('x', 97, bc: '111')], [spend]), isNull);
      expect(
        UncountedItems.of(
            products: saada, ruleGroups: const [], catalogFailed: false),
        isNull,
      );
      expect(
        uncounted(saada, [rule('q', type: 'by_quantity', barcodes: ['5'])]),
        isNull,
      );
    });

    test('nothing after a failed catalog load, whatever the refusal', () {
      expect(uncounted(saada, [spend], catalogFailed: true), isNull);
      for (final k in ReceiptIssueKind.values) {
        expect(showsUncountedItems(k, catalogFailed: true), isFalse);
      }
    });

    test('in «all offers», an item one campaign counts is not listed', () {
      final u = UncountedItems.of(
        products: saada,
        ruleGroups: [
          [spend],
          [rule('other', names: ['فريرو روشيه كولكشن'])],
        ],
        catalogFailed: false,
      );
      expect(u, isNull);
    });
  });

  group('an item another kind of rule accepts is not listed', () {
    final item = [line('كادبوري ديري ميلك', 60, bc: '777')];
    test('control: no other rule, so it is listed', () {
      expect(uncounted(item, [spend]), isNotNull);
    });
    final accepting = {
      'quantity by barcode':
          rule('q', type: 'by_quantity', barcodes: ['777']),
      'quantity by name':
          rule('q', type: 'by_quantity', names: ['كادبوري ديري ميلك']),
      'quantity by brand words': rule('q',
          type: 'by_quantity', brands: ['كادبوري'], matchBrandWords: null),
      'quantity by brand fallback': rule('q',
          type: 'by_quantity',
          barcodes: ['5'],
          fallback: const BrandFallback(brandWords: ['كادبوري'])),
      'quantity by product scope': rule('q',
          type: 'by_quantity',
          scope: const ProductScope(
              excludeRuleIds: ['spend'], brandWords: ['كادبوري'])),
      'combo by brand': rule('c',
          type: 'combo_spend',
          brands: ['كادبوري', 'اوريو'],
          matchBrandWords: null),
    };
    accepting.forEach((label, other) {
      test(label, () => expect(uncounted(item, [spend, other]), isNull));
    });
  });

  group('company-wide spend rule that is not list-only', () {
    // No barcode on the line: the company flag would let the rule take it.
    final item = [line('فريرو روشيه كولكشن', 450.5)];
    final wide = rule('كل منتجات الشركة',
        barcodes: ['111'],
        names: ['ام اند امز سوداني'],
        matchBrandWords: null);

    test('a line outside its items is listed, as in the eligible amount', () {
      expect(PromotionalRuleMatcher.isCompanyWideSpendRule(wide), isTrue);
      expect(wide.listOnlyMatching, isFalse);
      expect(wide.hasProductScope, isFalse);
      expect(eligibleSpendAmount(products: item, rules: [wide]), 0);
      expect(names(uncounted(item, [wide])), ['فريرو روشيه كولكشن']);
    });

    test('one of its items is not listed', () {
      expect(uncounted([line('ام اند امز سوداني', 100)], [wide]), isNull);
    });

    test('a rule with no items or brands covers every company line', () {
      final open = rule('كل منتجات الشركة', matchBrandWords: null);
      expect(uncounted(item, [open]), isNull);
    });
  });

  group('which refusals', () {
    test('only the ones about the offer items or amount', () {
      expect(
        ReceiptIssueKind.values
            .where((k) => showsUncountedItems(k, catalogFailed: false))
            .toSet(),
        {
          ReceiptIssueKind.promoNotMet,
          ReceiptIssueKind.multiNoMatch,
          ReceiptIssueKind.belowMinimum,
          ReceiptIssueKind.noProducts,
        },
      );
    });

    String? hint({
      ReceiptIssueKind kind = ReceiptIssueKind.promoNotMet,
      double? eligible = 212,
      double minimum = 345,
      bool none = false,
      bool ar = true,
    }) =>
        eligibleShortfallHint(
          kind: kind,
          uncounted: none ? null : uncounted(saada, [spend]),
          eligible: eligible,
          minimumSpend: minimum,
          isArabic: ar,
          currency: ar ? 'ج.م' : 'EGP',
        );

    test('the hint has the real amounts', () {
      expect(hint(), 'أصناف العرض في الفاتورة بـ 212 ج.م، والمطلوب 345 ج.م.');
      expect(hint(ar: false),
          'Offer items on the receipt: 212 EGP. Required: 345 EGP.');
    });

    test('belowMinimum shows them too (TAG-179)', () {
      expect(hint(kind: ReceiptIssueKind.belowMinimum), hint());
    });

    test('the general text stays when the amount is not the reason', () {
      expect(hint(kind: ReceiptIssueKind.noProducts), isNull);
      expect(hint(eligible: null), isNull);
      expect(hint(eligible: 345), isNull);
      expect(hint(minimum: 0), isNull);
      expect(hint(none: true), isNull);
    });
  });

  group('summary line', () {
    String? text(int n, {bool ar = true}) => UncountedItems.summaryText(
          [for (var i = 0; i < n; i++) const UncountedItem('x', 10)],
          isArabic: ar,
          currency: ar ? 'ج.م' : 'EGP',
        );
    test('Arabic and English counts', () {
      expect(text(0), isNull);
      expect(text(1), 'وكمان صنف واحد بـ 10 ج.م');
      expect(text(2), 'وكمان صنفين بـ 20 ج.م');
      expect(text(4), 'وكمان 4 أصناف بـ 40 ج.م');
      expect(text(14), 'وكمان 14 صنف بـ 140 ج.م');
      expect(text(1, ar: false), 'And 1 more item: 10 EGP');
      expect(text(4, ar: false), 'And 4 more items: 40 EGP');
    });
  });

  group('dialog', () {
    testWidgets('16 items: 2 and a summary, then 10 and a summary in details',
        (tester) async {
      // Prices 1..16, so «صنف 16» is the most expensive.
      final u = uncounted(
          [for (var i = 1; i <= 16; i++) line('صنف $i', i.toDouble())],
          [spend]);
      await pumpDialog(tester, items: u);
      expect(find.text('صنف 16'), findsOneWidget);
      expect(find.text('صنف 15'), findsOneWidget);
      expect(find.text('صنف 14'), findsNothing);
      expect(find.text('وكمان 14 صنف بـ 105 ج.م'), findsOneWidget);
      expect(
        tester.getTopLeft(find.byKey(const Key('receipt_issue_uncounted'))).dy,
        lessThan(tester.getTopLeft(find.text('التفاصيل')).dy),
      );

      await tester.ensureVisible(find.text('التفاصيل'));
      await tester.tap(find.text('التفاصيل'));
      await tester.pumpAndSettle();
      expect(find.text('سبب الرفض'), findsOneWidget);
      for (var i = 5; i <= 16; i++) {
        expect(find.text('صنف $i'), findsOneWidget, reason: 'once: $i');
      }
      expect(find.text('صنف 4'), findsNothing);
      expect(find.text('وكمان 4 أصناف بـ 10 ج.م'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('one item: no summary; none: no block', (tester) async {
      await pumpDialog(tester, items: uncounted(saada, [spend]));
      expect(find.text('فريرو روشيه كولكشن'), findsOneWidget);
      expect(find.text('450.50 ج.م'), findsOneWidget);
      expect(find.textContaining('وكمان'), findsNothing);

      await pumpDialog(tester, items: null);
      expect(find.byKey(const Key('receipt_issue_uncounted')), findsNothing);
      expect(find.text('التفاصيل'), findsOneWidget);
    });

    for (final ar in [true, false]) {
      testWidgets('long names fit 360 px (${ar ? 'ar' : 'en'})',
          (tester) async {
        final name = ar
            ? 'شوكولاتة فريرو روشيه كولكشن بالبندق علبة هدايا كبيرة جدا ' * 4
            : 'Ferrero Rocher Collection hazelnut extra large gift box ' * 4;
        await pumpDialog(
          tester,
          isArabic: ar,
          items: uncounted([
            for (var i = 0; i < 16; i++) line('$i $name', 123456.75 + i),
          ], [spend]),
        );
        expect(find.text(ar ? '123471.75 ج.م' : '123471.75 EGP'),
            findsOneWidget);
        await tester.ensureVisible(find.text(ar ? 'التفاصيل' : 'Details'));
        await tester.tap(find.text(ar ? 'التفاصيل' : 'Details'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      });
    }
  });
}
