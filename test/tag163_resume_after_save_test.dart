import 'dart:async';

import 'package:al_mraay/core/services/receipt_deduplication_helper.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('parseResume', () {
    test('resumable server answer -> receipt id, chances, branch', () {
      final r = ReceiptDeduplicationHelper.parseResume({
        'duplicate': true,
        'locked': true,
        'resumable': true,
        'receiptId': 'rcpt_E_145_1_243_211226',
        'resume': {'chancesEarned': 2, 'branchId': 'fathalla_243', 'branchName': 'فرع طنطا'},
      });
      expect(r, isNotNull);
      expect(r!.receiptId, 'rcpt_E_145_1_243_211226');
      expect(r.chances, 2);
      expect(r.branchId, 'fathalla_243');
      expect(r.branchName, 'فرع طنطا');
    });

    test('older server (no resumable) -> null, today\'s locked flow', () {
      expect(
        ReceiptDeduplicationHelper.parseResume({'duplicate': true, 'locked': true}),
        isNull,
      );
    });

    test('missing id or zero chances -> null', () {
      expect(
        ReceiptDeduplicationHelper.parseResume({
          'resumable': true,
          'resume': {'chancesEarned': 2},
        }),
        isNull,
      );
      expect(
        ReceiptDeduplicationHelper.parseResume({
          'resumable': true,
          'receiptId': 'x',
          'resume': {'chancesEarned': 0},
        }),
        isNull,
      );
    });
  });

  group('isSaveAckLost', () {
    test('timeouts and lost replies may hide a landed write', () {
      expect(ReceiptDeduplicationHelper.isSaveAckLost(TimeoutException('x')), isTrue);
      expect(
        ReceiptDeduplicationHelper.isSaveAckLost(
          Exception('[cloud_firestore/deadline-exceeded] Deadline expired'),
        ),
        isTrue,
      );
      expect(
        ReceiptDeduplicationHelper.isSaveAckLost(
          Exception('[cloud_firestore/unavailable] The service is unavailable'),
        ),
        isTrue,
      );
    });

    test('a denied write or a bug is not a lost reply', () {
      expect(
        ReceiptDeduplicationHelper.isSaveAckLost(
          Exception('[cloud_firestore/permission-denied] Missing or insufficient permissions'),
        ),
        isFalse,
      );
      expect(ReceiptDeduplicationHelper.isSaveAckLost(StateError('bug')), isFalse);
    });
  });

  group('resume dialog', () {
    Future<void> open(WidgetTester tester, VoidCallback onPrimary) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showReceiptIssueDialog(
                  context: context,
                  kind: ReceiptIssueKind.resumeClaim,
                  isArabic: true,
                  onPrimary: onPrimary,
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('«كمّل اللعب» continues', (tester) async {
      var go = false;
      await open(tester, () => go = true);
      expect(find.text('الفاتورة دي اتقبلت قبل كده والعميل لسه ما لعبش'), findsOneWidget);
      await tester.tap(find.text('كمّل اللعب'));
      await tester.pumpAndSettle();
      expect(go, isTrue);
    });

    testWidgets('«إغلاق» does not continue', (tester) async {
      var go = false;
      await open(tester, () => go = true);
      await tester.tap(find.text('إغلاق'));
      await tester.pumpAndSettle();
      expect(go, isFalse);
    });
  });
}
