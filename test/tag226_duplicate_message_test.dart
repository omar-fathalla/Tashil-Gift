// TAG-226: the «already uploaded» message shows the counted amount and the
// gifts, and keeps today's rows when the server does not send them.
import 'package:al_mraay/core/services/receipt_deduplication_helper.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/duplicate_receipt_details.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

ReceiptDuplicateCheckResult answer(
  Map<String, dynamic> summary, {
  Map<String, dynamic> top = const {},
}) => ReceiptDeduplicationHelper.parseAnswer({
  'duplicate': true,
  'locked': true,
  'summary': {
    'total': 731,
    'status': 'claimed',
    'redeemedAt': '2026-12-27T10:00:00Z',
    ...summary,
  },
  ...top,
}, receiptNumber: '173/5/220/271226');

Future<void> show(
  WidgetTester tester,
  ReceiptDuplicateCheckResult dup, {
  bool isAr = true,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 1000);
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      home: ReceiptIssueDialog(
        kind: ReceiptIssueKind.alreadyRedeemed,
        isArabic: isAr,
        subtitleOverride: otherDeviceHint(dup, isAr: isAr),
        details: duplicateReceiptDetails(dup, isAr: isAr, currency: 'ج.م'),
      ),
    ),
  );
}

const real = {'countedTotal': 621, 'giftsEarned': 1, 'giftsGiven': 1};

void main() {
  setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

  testWidgets('counted amount and gifts, Arabic', (tester) async {
    await show(tester, answer(real));
    expect(find.text('إجمالي أصناف الشركة'), findsOneWidget);
    expect(find.text('731 ج.م'), findsOneWidget);
    expect(find.text('المحسوب من أصناف الحملة'), findsOneWidget);
    expect(find.text('621 ج.م'), findsOneWidget);
    expect(find.text('هدية واحدة، واتصرفت'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('counted amount and gifts, English', (tester) async {
    await show(tester, answer(real), isAr: false);
    expect(find.text('Counted for the campaign'), findsOneWidget);
    expect(find.text('One gift, given'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('older server: today\'s rows only', (tester) async {
    await show(tester, answer({'total': 731.4999999}));
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.text('731.50 ج.م'), findsOneWidget);
    expect(find.text('الهدايا'), findsNothing);
    expect(find.text('المحسوب من أصناف الحملة'), findsNothing);
    expect(find.text('تاريخ الصرف'), findsOneWidget);
  });

  testWidgets('same amount: one total row', (tester) async {
    await show(
      tester,
      answer({'countedTotal': 731.001, 'giftsEarned': 2, 'giftsGiven': 2}),
    );
    expect(find.text('الإجمالي'), findsOneWidget);
    expect(find.text('المحسوب من أصناف الحملة'), findsNothing);
    expect(find.text('اتصرف 2 من 2'), findsOneWidget);
  });

  for (final (size, scale) in const [
    (Size(360, 640), 1.0),
    (Size(390, 844), 1.0),
    (Size(360, 640), 1.4),
    (Size(640, 360), 1.0),
  ]) {
    for (final kind in const [
      ReceiptIssueKind.alreadyRedeemed,
      ReceiptIssueKind.resumePartial,
    ]) {
      testWidgets('buttons on screen without scrolling: $size x$scale $kind', (
        tester,
      ) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = size;
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpWidget(
          MaterialApp(
            home: Builder(
              builder: (context) => TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => ReceiptIssueDialog(
                    kind: kind,
                    isArabic: true,
                    details: duplicateReceiptDetails(
                      answer({
                        ...real,
                        'campaignName': 'مهرجان السعاده',
                        'giftValue': 'شنطه ظهر',
                        'branch': 'فرع الاختبار الأول',
                        'uploadedAt': '2026-12-27T10:00:00Z',
                        'approvedAt': '2026-12-27T10:00:00Z',
                      }),
                      isAr: true,
                      currency: 'ج.م',
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        );
        await tester.tap(find.text('open'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final button = tester.getRect(
          find.byWidgetPredicate((w) => w is FilledButton),
        );
        expect(button.bottom, lessThanOrEqualTo(size.height));
        expect(button.top, greaterThanOrEqualTo(0));
        await tester.tap(find.byWidgetPredicate((w) => w is FilledButton));
        await tester.pumpAndSettle();
        expect(find.byType(ReceiptIssueDialog), findsNothing);
      });
    }
  }

  testWidgets('one of two on another phone', (tester) async {
    await show(
      tester,
      answer(
        {'giftsEarned': 2, 'giftsGiven': 1},
        top: {
          'otherDevice': {'started': true},
        },
      ),
    );
    expect(find.text('اتصرف 1 من 2'), findsOneWidget);
    expect(find.textContaining('لسه فيه هدية ما اتصرفتش'), findsOneWidget);
  });

  testWidgets('never played, uploaded from another phone', (tester) async {
    await show(
      tester,
      answer(
        {'giftsEarned': 1, 'giftsGiven': 0, 'status': 'accepted'},
        top: {
          'otherDevice': {'started': false},
        },
      ),
    );
    expect(find.textContaining('العميل لسه ما لعبش'), findsOneWidget);
    expect(find.text('هدية واحدة، لسه ما اتصرفتش'), findsOneWidget);
    // It was never redeemed, so no redeem date.
    expect(find.text('تاريخ الصرف'), findsNothing);
  });

  test('fields that are not numbers are ignored', () {
    final r = answer({'countedTotal': '621', 'giftsEarned': 'x'});
    expect(r.existingCountedTotal, isNull);
    expect(r.existingGiftsEarned, isNull);
    expect(r.startedOnOtherDevice, isNull);
    expect(
      ReceiptDeduplicationHelper.parseAnswer({
        'duplicate': false,
      }, receiptNumber: '1').isDuplicate,
      isFalse,
    );
  });
}
