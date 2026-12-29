// TAG-255: a refusal shows which receipt it is: its number and branch, the
// same values saved on the refused receipt.
import 'dart:io';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/utils/receipt_branch_resolver.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/scanned_receipt_details.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const branch = 'فرع الابراهيمية (الإسكندرية)';
const number = '205/5/225/291226';

final event = EventModel.fromFirestoreMap('ev', {
  'eventName': 'مهرجان',
  'branchIds': ['fathalla_225', 'fathalla_211'],
  'branchNames': [branch, 'فرع سموحة (الإسكندرية)'],
});

AiReceiptAnalysisResult scan({String no = number, String at = 'الابراهيمية'}) =>
    AiReceiptAnalysisResult.fromJson({
      'receiptNumber': no,
      'branchDetected': at,
    });

List<String> values(AiReceiptAnalysisResult r, {bool ar = true}) => [
  for (final d in scannedReceiptDetails(r, event: event, isAr: ar)) d.value,
];

void main() {
  // The real font: the test font is much wider than Cairo.
  setUpAll(() async {
    final font = File(
      'assets/fonts/cairo/Cairo-Variable.ttf',
    ).readAsBytesSync();
    await (FontLoader(
      'Cairo',
    )..addFont(Future.value(ByteData.sublistView(font)))).load();
  });

  test('number and campaign branch name, as saved on the receipt', () {
    final r = scan();
    expect(values(r), [number, branch]);
    final saved = ReceiptBranchResolver.firestoreFields(
      event,
      detectedName: r.branchDetected,
      receiptNumber: r.receiptNumber,
    );
    expect(values(r).last, saved['branch_detected']);
  });

  test('a branch outside the campaign keeps the name that was read', () {
    expect(values(scan(no: '1/2/999/291226', at: 'فرع طنطا')), [
      '1/2/999/291226',
      'فرع طنطا',
    ]);
  });

  test('one value missing says so; both missing shows nothing', () {
    expect(values(scan(no: 'UNKNOWN')), ['مش واضح في الصورة', branch]);
    expect(values(scan(no: '7366', at: '')), ['7366', 'مش واضح في الصورة']);
    expect(values(scan(no: '7366', at: 'Unknown'), ar: false), [
      '7366',
      'Not clear in the photo',
    ]);
    expect(values(scan(no: '', at: '')), isEmpty);
  });

  for (final ar in [true, false]) {
    for (final size in const [Size(360, 640), Size(360, 740)]) {
      testWidgets('visible without scrolling, $size ${ar ? 'ar' : 'en'}', (
        tester,
      ) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        // Two receipts in one photo on the common height; one on the smallest.
        final shown = size.height > 700
            ? '109/5/210/271226 + 110/5/210/271226'
            : number;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(fontFamily: 'Cairo'),
            home: Scaffold(
              body: ReceiptIssueDialog(
                kind: ReceiptIssueKind.promoNotMet,
                isArabic: ar,
                subtitleOverride: ar
                    ? 'أصناف العرض في الفاتورة بـ 310 ج.م، والمطلوب 345 ج.م.'
                    : 'Offer items on this receipt total 310 EGP; 345 EGP is needed.',
                details: scannedReceiptDetails(
                  scan(no: shown),
                  event: event,
                  isAr: ar,
                ),
                chips: const [ReceiptCheckChip('السلسلة', 'Chain', true)],
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        final no = find.text(shown);
        expect(tester.widget<Text>(no).textDirection, TextDirection.ltr);
        final button = tester.getRect(
          find.byWidgetPredicate((w) => w is FilledButton),
        );
        final chip = tester.getRect(find.byType(Chip));
        for (final f in [no, find.text(branch)]) {
          expect(tester.getRect(f).bottom, lessThan(button.top));
          expect(tester.getRect(f).bottom, lessThan(chip.top));
        }
        expect(button.bottom, lessThanOrEqualTo(size.height));
      });
    }
  }
}
