import 'dart:async';

import 'dart:io';

import 'package:al_mraay/core/services/branch_stock_gate.dart';
import 'package:al_mraay/core/services/receipt_deduplication_helper.dart';
import 'package:al_mraay/core/utils/receipt_branch_resolver.dart';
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
        'resume': {
          'chancesEarned': 2,
          'branchId': 'fathalla_243',
          'branchName': 'فرع طنطا',
        },
      });
      expect(r, isNotNull);
      expect(r!.receiptId, 'rcpt_E_145_1_243_211226');
      expect(r.chances, 2);
      expect(r.branchId, 'fathalla_243');
      expect(r.branchName, 'فرع طنطا');
    });

    test('older server (no resumable) -> null, today\'s locked flow', () {
      expect(
        ReceiptDeduplicationHelper.parseResume({
          'duplicate': true,
          'locked': true,
        }),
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
      expect(
        ReceiptDeduplicationHelper.isSaveAckLost(TimeoutException('x')),
        isTrue,
      );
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
          Exception(
            '[cloud_firestore/permission-denied] Missing or insufficient permissions',
          ),
        ),
        isFalse,
      );
      expect(
        ReceiptDeduplicationHelper.isSaveAckLost(StateError('bug')),
        isFalse,
      );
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
      expect(
        find.text('الفاتورة دي اتقبلت قبل كده والعميل لسه ما لعبش'),
        findsOneWidget,
      );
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

  group('resume keeps the saved receipt (review 2d8166d2)', () {
    test('saved branch: id and name from the receipt doc', () {
      final b = ReceiptBranchResolver.saved('fathalla_243', 'فرع طنطا');
      expect(b, isNotNull);
      expect(b!.id, 'fathalla_243');
      expect(b.name, 'فرع طنطا');
      expect(ReceiptBranchResolver.saved('', 'فرع طنطا')!.id, isNull);
      expect(ReceiptBranchResolver.saved(null, '  '), isNull);
    });

    test('stock cap and its notice use the saved chances', () {
      final cap = BranchStockGate.capChances(2, 1);
      expect(cap.granted, 1);
      expect(cap.cancelled, 1);
    });

    // The scan flow is one 300-line method in a 4k-line screen with
    // Firebase calls, so these guards pin the TAG-163 branches in source.
    final src = File(
      'lib/features/client_portal/presentation/client_receipt_upload_screen.dart',
    ).readAsStringSync().replaceAll(RegExp(r'\s+'), ' ');

    test('second-read rejection gates are skipped on resume', () {
      expect(
        src.contains(
          'if (resumeFrom == null && minSpendGate > 0 && totalValue < minSpendGate)',
        ),
        isTrue,
      );
      expect(
        src.contains(
          'if (resumeFrom == null && _activeEvent!.promotionalRules.isNotEmpty && matchedRulesList.isEmpty)',
        ),
        isTrue,
      );
    });

    test('no harvest or price ingest on resume', () {
      expect(
        RegExp(
          r'if \(_canHarvestCatalog && resumeFrom == null\)',
        ).allMatches(src).length,
        greaterThanOrEqualTo(2),
      );
    });

    test('stock gate and game routing use the saved branch and chances', () {
      expect(
        src.contains(
          'ReceiptBranchResolver.saved( resumeFrom.resumeBranchId, resumeFrom.resumeBranchName, )',
        ),
        isTrue,
      );
      expect(src.contains('final stockBranch = savedBranch ??'), isTrue);
      expect(src.contains('final branchResolution = savedBranch ??'), isTrue);
      expect(
        src.contains(
          'BranchStockGate.capChances( resumeFrom?.resumeChances ?? bundleChances,',
        ),
        isTrue,
      );
      expect(src.contains('final int totalChances = giftsWon.length + playCap.granted;'), isTrue);
    });
  });
}
