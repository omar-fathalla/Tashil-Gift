// TAG-125: a real cashier receipt rejected for its branch must not be shown
// as «الصورة ليست بون كاشير».
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

/// The anti-fraud gate text written by AiReceiptService (exact).
const _gateText = 'المستند المرفق ليس بون كاشير إلكتروني معتمد';
const _branchReason = 'السلسلة/الفرع غير معتمد في الحملة';
const _productReason = 'لا يوجد منتج مؤهل تابع لشركة تجربة للشوكولاتة (DEV)';

ReceiptIssueKind _kind({
  bool handwritten = false,
  bool tampered = false,
  bool screen = false,
  bool thermal = true,
  String message = '',
  List<String> reasons = const [],
  bool hasProducts = false,
  bool? chainMet,
  bool branchMatched = false,
  bool? dateMet,
  double minimumSpend = 0,
  double total = 0,
}) =>
    kindForInvalidReceipt(
      isHandwritten: handwritten,
      isTampered: tampered,
      isScreenCapture: screen,
      isThermalPosReceipt: thermal,
      message: message,
      reasons: reasons,
      hasProducts: hasProducts,
      chainMet: chainMet,
      isBranchMatched: branchMatched,
      dateMet: dateMet,
      minimumSpend: minimumSpend,
      targetCompanyTotal: total,
    );

void main() {
  group('classifyConditionText (TAG-125)', () {
    test('branch / chain «غير معتمد» reasons are not «not a receipt»', () {
      expect(classifyConditionText(_branchReason), ReceiptIssueKind.wrongBranch);
      expect(classifyConditionText('فرع غير معتمد'), ReceiptIssueKind.wrongBranch);
      expect(classifyConditionText('سلسلة غير معتمدة'), ReceiptIssueKind.wrongChain);
      expect(
        classifyConditionText('الفاتورة صادرة من سلسلة/فرع غير معتمد (سلسلة KH GOMLA MARKET / فرع 418)'),
        ReceiptIssueKind.wrongBranch,
      );
    });

    test('the anti-fraud gate text is still «not a receipt»', () {
      expect(classifyConditionText(_gateText), ReceiptIssueKind.notReceipt);
      expect(classifyConditionText('not a receipt'), ReceiptIssueKind.notReceipt);
    });

    test('«مقروءة» (readable) is not «unreadable»; «غير مقروءة» is', () {
      expect(classifyConditionText('الفاتورة مقروءة بوضوح'), isNot(ReceiptIssueKind.unreadable));
      expect(classifyConditionText('الفاتورة غير مقروءة'), ReceiptIssueKind.unreadable);
      expect(classifyConditionText('صورة الفاتورة غير واضحة'), ReceiptIssueKind.unreadable);
    });

    test('«منتج» (singular) is noProducts', () {
      expect(classifyConditionText(_productReason), ReceiptIssueKind.noProducts);
    });

    test('onlySpendReasons stays false for branch/chain reasons (no near miss)', () {
      expect(onlySpendReasons([_branchReason]), isFalse);
      expect(onlySpendReasons(['سلسلة غير معتمدة']), isFalse);
      expect(onlySpendReasons([_productReason]), isTrue);
    });
  });

  group('kindForInvalidReceipt (TAG-125)', () {
    test('the 6 dev receipts: thermal, 0 products, both reason orders -> noProducts', () {
      for (final reasons in [
        [_branchReason, _productReason],
        [_productReason, _branchReason],
      ]) {
        expect(_kind(reasons: reasons, message: reasons.join(' • ')), ReceiptIssueKind.noProducts);
      }
    });

    test('products present, branch outside the campaign -> wrongBranch', () {
      expect(
        _kind(reasons: [_branchReason], hasProducts: true, total: 120),
        ReceiptIssueKind.wrongBranch,
      );
    });

    test('products present, wrong chain -> wrongChain', () {
      expect(
        _kind(reasons: ['سلسلة غير معتمدة'], hasProducts: true, chainMet: false, total: 120),
        ReceiptIssueKind.wrongChain,
      );
    });

    test('unaffected orders stay the same', () {
      expect(_kind(thermal: false, reasons: [_branchReason]), ReceiptIssueKind.notReceipt);
      expect(_kind(thermal: false, handwritten: true), ReceiptIssueKind.handwritten);
      expect(_kind(tampered: true), ReceiptIssueKind.tampered);
      expect(_kind(screen: true), ReceiptIssueKind.screenCapture);
      expect(_kind(reasons: [_gateText, _branchReason]), ReceiptIssueKind.notReceipt);
      expect(_kind(reasons: ['صورة الفاتورة غير واضحة']), ReceiptIssueKind.unreadable);
      expect(
        _kind(hasProducts: true, branchMatched: true, dateMet: false, total: 120),
        ReceiptIssueKind.outOfDate,
      );
      expect(
        _kind(hasProducts: true, branchMatched: true, minimumSpend: 200, total: 120),
        ReceiptIssueKind.belowMinimum,
      );
    });
  });
}
