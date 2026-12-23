// TAG-179: a refused receipt never keeps the «accepted» text of the reading,
// and «no offer products» never shows when some offer items were counted.
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

// The text the reading wrote on dev receipt 8442.
const _accepted =
    'الفاتورة صالحة واستوفت الحد الأدنى للإنفاق (1454.50 ج.م من أصل 1400 ج.م) والفرع معتمد.';
const _short = 'إجمالي منتجات الشركة 1308 ج.م، أقل من الحد الأدنى المطلوب 1400 ج.م.';

AiReceiptAnalysisResult _result({
  bool valid = false,
  double total = 1308,
  bool branch = true,
  List<String> conditions = const [],
}) =>
    AiReceiptAnalysisResult.fromJson({
      'isValid': valid,
      'receiptNumber': '1',
      'isThermalPosReceipt': true,
      'extractedProducts': const <dynamic>[],
    }).copyWith(
      isValid: valid,
      targetCompanyTotal: total,
      isBranchMatched: branch,
      message: _accepted,
      unfulfilledConditions: conditions,
    );

AiReceiptAnalysisResult _fix(
  AiReceiptAnalysisResult r, {
  double minimum = 1400,
  bool rules = false,
}) =>
    AiReceiptService.withSpendShortfallReason(r, minimumSpend: minimum, hasRules: rules);

ReceiptIssueKind _kind({
  required double? eligible,
  double minimum = 345,
  bool hasProducts = true,
  bool? chainMet = true,
  bool branch = true,
  bool? dateMet = true,
  bool thermal = true,
  String reason = 'إجمالي منتجات العرض 120 ج.م لم يصل للحد الأدنى',
}) =>
    kindForInvalidReceipt(
      isHandwritten: false,
      isTampered: false,
      isScreenCapture: false,
      isThermalPosReceipt: thermal,
      message: '',
      reasons: [reason],
      hasProducts: hasProducts,
      chainMet: chainMet,
      isBranchMatched: branch,
      dateMet: dateMet,
      minimumSpend: minimum,
      targetCompanyTotal: 1153.5,
      eligible: eligible,
    );

void main() {
  group('the reason of a receipt refused on its final total', () {
    test('no rules: message and conditions carry the final amounts', () {
      final r = _fix(_result());
      expect(r.isValid, isFalse);
      expect(r.message, _short);
      expect(r.unfulfilledConditions, [_short]);
      // The near-miss check reads it as a spend reason.
      expect(onlySpendReasons(r.unfulfilledConditions), isTrue);
      expect(classifyConditionText(_short), ReceiptIssueKind.belowMinimum);
    });

    test('piastres are kept, whole amounts have none', () {
      expect(_fix(_result(total: 1308.5)).message, contains('1308.50 ج.م'));
      expect(_fix(_result()).message, isNot(contains('.00')));
    });

    test('with rules only the message changes, the screen builds the reasons', () {
      final r = _fix(_result(), rules: true);
      expect(r.message, _short);
      expect(r.unfulfilledConditions, isEmpty);
    });

    test('accepted, enough, another branch, or a real reason: untouched', () {
      final reason = ['الفرع غير معتمد'];
      for (final r in [
        _result(valid: true),
        _result(total: 1400),
        _result(branch: false),
        _result(conditions: reason),
      ]) {
        expect(identical(_fix(r), r), isTrue);
      }
      final noMinimum = _result();
      expect(identical(_fix(noMinimum, minimum: 0), noMinimum), isTrue);
    });
  });

  group('the title when some offer items were counted', () {
    test('120 of 345 is below the minimum, not «no offer products»', () {
      final k = _kind(eligible: 120);
      expect(k, ReceiptIssueKind.belowMinimum);
      expect(receiptIssueSpecs[k]!.action, ReceiptIssueAction.close);
      expect(showsUncountedItems(k, catalogFailed: false), isTrue);
    });

    test('nothing counted, or an unknown amount, stays «no offer products»', () {
      expect(_kind(eligible: 0), ReceiptIssueKind.noProducts);
      expect(_kind(eligible: null), ReceiptIssueKind.noProducts);
      expect(_kind(eligible: 120, hasProducts: false), ReceiptIssueKind.noProducts);
      expect(_kind(eligible: 345), ReceiptIssueKind.noProducts);
    });

    test('chain, branch, date and photo reasons still come first', () {
      expect(_kind(eligible: 120, chainMet: false), ReceiptIssueKind.wrongChain);
      expect(_kind(eligible: 120, branch: false), ReceiptIssueKind.wrongBranch);
      expect(_kind(eligible: 120, dateMet: false), ReceiptIssueKind.outOfDate);
      expect(_kind(eligible: 120, thermal: false), ReceiptIssueKind.notReceipt);
      expect(_kind(eligible: 120, reason: 'صورة الفاتورة غير واضحة'), ReceiptIssueKind.unreadable);
    });
  });
}
