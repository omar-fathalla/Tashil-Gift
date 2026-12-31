// TAG-392: the refusal window has no Arabic for a rep who reads English or
// Hindi, and its labels are Hindi when the message is.
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/utils/receipt_scan_checks.dart';
import 'package:al_mraay/core/widgets/rep_app_scope.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

final arabic = RegExp('[\u0600-\u06FF]');

void main() {
  const saved = [
    'الفاتورة من فرع غير مشارك في الحملة',
    'إجمالي أصناف الحملة 212 ج.م أقل من الحد الأدنى 345 ج.م',
    '"كلوبر تاجا نوشى" 60 EGP: not counted, it does not match an offer item.',
  ];

  test('saved Arabic reasons: known kind translated, the rest left out, item names stay', () {
    for (final lang in ['en', 'hi']) {
      final s = AppStrings(lang);
      final shown = shownRefusalReasons(s, saved);
      expect(shown, [s.repLogWrongBranch, saved.last], reason: lang);
    }
  });

  testWidgets('the window in the three languages', (tester) async {
    tester.view.physicalSize = const Size(720, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    Future<List<String>> texts(String lang) async {
      final strings = AppStrings(lang);
      await tester.pumpWidget(MaterialApp(
        key: ValueKey(lang),
        builder: (_, child) => RepAppScope(child: child!),
        home: Scaffold(
          body: ReceiptIssueDialog(
            kind: ReceiptIssueKind.promoNotMet,
            isArabic: lang == 'ar',
            lang: lang,
            titleOverride: 'T',
            subtitleOverride: 'S',
            currency: 'EGP',
            errorCode: 'E1',
            chips: [
              const ReceiptCheckChip('السلسلة', 'Chain', true),
              const ReceiptCheckChip('التاريخ', 'Date', true, value: '31/12/2026'),
              const ReceiptCheckChip('المنتجات', 'Products', true),
              ...spendCheckChips(companyTotal: 60, eligible: 60, minimumSpend: 200, currency: 'EGP'),
            ],
            details: [
              const ReceiptIssueDetail(Icons.tag, 'رقم الفاتورة', 'Receipt no.', '603'),
              ReceiptIssueDetail(Icons.store, 'الفرع', 'Branch', lang == 'ar' ? 'مش واضح في الصورة' : 'Not clear in the photo'),
            ],
            uncounted: UncountedItems([for (var i = 0; i < 14; i++) UncountedItem(i == 0 ? '' : 'Item $i', 10)]),
            extraReasons: lang == 'ar' ? saved : shownRefusalReasons(strings, saved.take(2).toList()),
          ),
        ),
      ));
      await tester.tap(find.text({'ar': 'التفاصيل', 'en': 'Details', 'hi': 'विवरण'}[lang]!));
      await tester.pumpAndSettle();
      return [for (final t in tester.widgetList<Text>(find.byType(Text))) t.data ?? t.textSpan!.toPlainText()];
    }

    final en = await texts('en');
    expect(en.where(arabic.hasMatch), isEmpty);
    expect(en, containsAll(['Branch', 'Date: 31/12/2026', 'Min. spend: 60/200 EGP', 'And 12 more items: 120 EGP']));

    final hi = await texts('hi');
    expect(hi.where(arabic.hasMatch), isEmpty);
    final english = hi.where((t) => RegExp('[A-Za-z]{2,}').hasMatch(t.replaceAll(RegExp(r'EGP|Item \d+|E1'), '')));
    expect(english, isEmpty);
    expect(hi, containsAll(['शाखा', 'फ़ोटो में साफ़ नहीं है', 'न्यूनतम राशि: 60/200 EGP', 'और 12 उत्पाद: 120 EGP']));

    final ar = await texts('ar');
    expect(ar, containsAll(['الفرع', 'التاريخ: 31/12/2026', 'الحد الأدنى: 60/200 EGP', 'أصناف ما اتحسبتش في العرض', 'صنف اسمه مش واضح']));
  });
}
