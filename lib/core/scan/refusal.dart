/// Why a read receipt is refused, and the message the rep reads. The app and
/// the server's scan share it: the server sends the message with its answer
/// (`issue`), so a new reason or another wording needs no new app (TAG-307).
library;

import '../../features/admin/domain/promotional_rule.dart';
import 'condition_kind.dart';
import 'eligible_amount.dart';
import 'promotional_rule_matcher.dart';
import 'receipt_lines.dart';

enum ReceiptIssueAction { retake, tryAgain, close, resume, playRemaining, reloadPage }

class RefusalText {
  /// By language: ar, en and hi. Plain text; a button is named by its word in
  /// the app (RepLabel).
  final Map<String, String> title;
  final Map<String, String> hint;
  final ReceiptIssueAction action;
  const RefusalText({required this.title, required this.hint, required this.action});

  /// `issue` in the answer of the server's scan. [code] may be one the app
  /// does not know.
  Map<String, dynamic> toJson(String code) =>
      {'code': code, 'title': title, 'hint': hint, 'action': action.name};
}

/// The app's own copy as well (receiptIssueSpecs), for its own scan and for an
/// answer without texts.
const Map<ReceiptIssueKind, RefusalText> refusalTexts = {
  ReceiptIssueKind.notReceipt: RefusalText(
    title: {'ar': 'الصورة ليست بون كاشير', 'en': 'Not a cashier receipt', 'hi': 'यह कैशियर की रसीद नहीं है'},
    hint: {'ar': 'صوّر بون الكاشير المطبوع من الماكينة.', 'en': 'Photograph the printed cashier (POS) receipt.', 'hi': 'कैशियर मशीन से छपी रसीद की फोटो खींचें।'},
    action: ReceiptIssueAction.retake,
  ),
  ReceiptIssueKind.unreadable: RefusalText(
    title: {'ar': 'الصورة غير واضحة', 'en': 'Photo is not clear', 'hi': 'फोटो साफ़ नहीं है'},
    hint: {'ar': 'صوّر مرة أخرى في إضاءة جيدة وبدون اهتزاز.', 'en': 'Retake in good light and hold the phone steady.', 'hi': 'अच्छी रोशनी में, फोन को स्थिर रखकर फिर से फोटो खींचें।'},
    action: ReceiptIssueAction.retake,
  ),
  ReceiptIssueKind.incomplete: RefusalText(
    title: {'ar': 'الفاتورة غير كاملة في الصورة', 'en': 'Receipt is cut off', 'hi': 'फोटो में रसीद पूरी नहीं है'},
    hint: {'ar': 'اظهر الفاتورة كاملة من الأعلى للأسفل (أو صوّرها على جزأين).', 'en': 'Show the whole receipt top to bottom (or shoot it in two parts).', 'hi': 'ऊपर से नीचे तक पूरी रसीद दिखाएँ (या दो हिस्सों में फोटो खींचें)।'},
    action: ReceiptIssueAction.retake,
  ),
  ReceiptIssueKind.handwritten: RefusalText(
    title: {'ar': 'فاتورة مكتوبة بخط اليد', 'en': 'Handwritten receipt', 'hi': 'हाथ से लिखी रसीद'},
    hint: {'ar': 'المقبول فقط بون الكاشير المطبوع.', 'en': 'Only printed cashier receipts are accepted.', 'hi': 'केवल कैशियर मशीन से छपी रसीद स्वीकार होती है।'},
    action: ReceiptIssueAction.retake,
  ),
  ReceiptIssueKind.tampered: RefusalText(
    title: {'ar': 'يوجد تعديل أو شطب في الفاتورة', 'en': 'Receipt looks edited', 'hi': 'रसीद में बदलाव या काट-छाँट है'},
    hint: {'ar': 'استخدم الفاتورة الأصلية بدون أي تعديل.', 'en': 'Use the original receipt without any edits.', 'hi': 'बिना किसी बदलाव वाली असली रसीद का इस्तेमाल करें।'},
    action: ReceiptIssueAction.retake,
  ),
  ReceiptIssueKind.screenCapture: RefusalText(
    title: {'ar': 'الصورة ملتقطة من شاشة', 'en': 'Photo taken of a screen', 'hi': 'फोटो किसी स्क्रीन से ली गई है'},
    hint: {'ar': 'صوّر الفاتورة الورقية الأصلية مباشرة.', 'en': 'Photograph the original paper receipt.', 'hi': 'असली कागज़ी रसीद की सीधे फोटो खींचें।'},
    action: ReceiptIssueAction.retake,
  ),
  ReceiptIssueKind.wrongChain: RefusalText(
    title: {'ar': 'الفاتورة من سلسلة غير مشاركة', 'en': 'Store chain not in this offer', 'hi': 'यह स्टोर चेन ऑफ़र में शामिल नहीं है'},
    hint: {'ar': 'العرض صالح فقط في السلاسل المحددة بالحملة.', 'en': 'The offer is valid only at the campaign\'s store chains.', 'hi': 'ऑफ़र केवल अभियान की तय स्टोर चेन में मान्य है।'},
    action: ReceiptIssueAction.close,
  ),
  ReceiptIssueKind.wrongBranch: RefusalText(
    title: {'ar': 'الفرع غير مشارك في العرض', 'en': 'Branch not in this offer', 'hi': 'यह शाखा ऑफ़र में शामिल नहीं है'},
    hint: {'ar': 'تأكد أن الفاتورة من أحد الفروع المعتمدة.', 'en': 'Make sure the receipt is from an approved branch.', 'hi': 'जाँच लें कि रसीद किसी शामिल शाखा की है।'},
    action: ReceiptIssueAction.close,
  ),
  ReceiptIssueKind.outOfDate: RefusalText(
    title: {'ar': 'تاريخ الفاتورة خارج فترة العرض', 'en': 'Receipt date is outside the offer', 'hi': 'रसीद की तारीख ऑफ़र की अवधि से बाहर है'},
    hint: {'ar': 'المقبول فقط الفواتير خلال فترة الحملة.', 'en': 'Only receipts dated within the campaign are accepted.', 'hi': 'केवल अभियान की अवधि की रसीदें स्वीकार होती हैं।'},
    action: ReceiptIssueAction.close,
  ),
  ReceiptIssueKind.noProducts: RefusalText(
    title: {'ar': 'لا توجد منتجات العرض في الفاتورة', 'en': 'No offer products on the receipt', 'hi': 'रसीद में ऑफ़र के उत्पाद नहीं हैं'},
    hint: {'ar': 'تأكد أن الفاتورة تحتوي منتجات الشركة المشاركة.', 'en': 'Check the receipt contains the brand\'s products.', 'hi': 'जाँच लें कि रसीद में कंपनी के शामिल उत्पाद हैं।'},
    action: ReceiptIssueAction.retake,
  ),
  ReceiptIssueKind.belowMinimum: RefusalText(
    title: {'ar': 'قيمة المشتريات أقل من المطلوب', 'en': 'Purchase is below the minimum', 'hi': 'खरीदारी न्यूनतम राशि से कम है'},
    hint: {'ar': 'يحتاج العميل لإضافة منتجات حتى يصل للحد الأدنى.', 'en': 'The customer needs to buy more to reach the minimum.', 'hi': 'न्यूनतम राशि तक पहुँचने के लिए ग्राहक को और उत्पाद लेने होंगे।'},
    action: ReceiptIssueAction.close,
  ),
  ReceiptIssueKind.promoNotMet: RefusalText(
    title: {'ar': 'شروط العرض غير مكتملة', 'en': 'Offer conditions not met', 'hi': 'ऑफ़र की शर्तें पूरी नहीं हुईं'},
    hint: {'ar': 'راجع الأصناف والكميات المطلوبة للعرض.', 'en': 'Check the required items and quantities.', 'hi': 'ऑफ़र के लिए ज़रूरी उत्पाद और मात्रा जाँचें।'},
    action: ReceiptIssueAction.close,
  ),
};

/// TAG-125: the rep-facing reason for an invalid receipt, in a fixed order.
/// Pure (no widget state): the screen passes the chain/date checks it
/// computed against the active campaign.
ReceiptIssueKind kindForInvalidReceipt({
  required bool isHandwritten,
  required bool isTampered,
  required bool isScreenCapture,
  required bool isThermalPosReceipt,
  required String message,
  required List<String> reasons,
  required bool hasProducts,
  required bool? chainMet,
  required bool isBranchMatched,
  required bool? dateMet,
  required double minimumSpend,
  required double targetCompanyTotal,
  double? eligible,
}) {
  if (isHandwritten) return ReceiptIssueKind.handwritten;
  if (isTampered) return ReceiptIssueKind.tampered;
  if (isScreenCapture) return ReceiptIssueKind.screenCapture;
  if (!isThermalPosReceipt) return ReceiptIssueKind.notReceipt;
  final fromText = classifyConditionText('$message ${reasons.join(' ')}');
  if (fromText == ReceiptIssueKind.unreadable ||
      fromText == ReceiptIssueKind.incomplete ||
      fromText == ReceiptIssueKind.notReceipt) {
    return fromText;
  }
  if (!hasProducts) return ReceiptIssueKind.noProducts;
  if (chainMet == false) return ReceiptIssueKind.wrongChain;
  if (!isBranchMatched) return ReceiptIssueKind.wrongBranch;
  if (dateMet == false) return ReceiptIssueKind.outOfDate;
  if (minimumSpend > 0 && targetCompanyTotal < minimumSpend) {
    return ReceiptIssueKind.belowMinimum;
  }
  final kind = reasons.isNotEmpty ? classifyConditionText(reasons.first) : fromText;
  // TAG-179: some offer items were counted, so «no offer products» is wrong:
  // the amount is what fell short.
  if (kind == ReceiptIssueKind.noProducts &&
      eligible != null &&
      eligible > 0 &&
      eligible < minimumSpend) {
    return ReceiptIssueKind.belowMinimum;
  }
  return kind;
}

/// The refusal of a judged receipt as the rep page names it, or null when the
/// receipt is accepted. [ruleGroups] are the rules of each campaign of the
/// scan, [rules] those of the chosen one.
Map<String, dynamic>? refusalIssue(
  AiReceiptAnalysisResult r, {
  required List<PromotionalRuleItem> rules,
  required List<List<PromotionalRuleItem>> ruleGroups,
  required bool? chainMet,
  required bool? dateMet,
  required double minimumSpend,
}) {
  if (r.isValid) return null;
  final kind = kindForInvalidReceipt(
    isHandwritten: r.isHandwritten,
    isTampered: r.isTampered,
    isScreenCapture: r.isScreenCapture,
    isThermalPosReceipt: r.isThermalPosReceipt,
    message: r.message,
    reasons: refusalReasons(r, rules),
    hasProducts: r.extractedProducts.any((p) => p.isTargetCompany) || r.targetCompanyTotal > 0,
    chainMet: chainMet,
    isBranchMatched: r.isBranchMatched,
    dateMet: dateMet,
    minimumSpend: minimumSpend,
    targetCompanyTotal: r.targetCompanyTotal,
    eligible: eligibleSpendAmountForCampaigns(products: r.extractedProducts, ruleGroups: ruleGroups),
  );
  return refusalTexts[kind]?.toJson(kind.name);
}

/// The conditions a refused receipt failed, never empty texts (2.0.155).
List<String> refusalReasons(AiReceiptAnalysisResult r, List<PromotionalRuleItem> rules) => [
      for (final reason in r.unfulfilledConditions.isNotEmpty
          ? r.unfulfilledConditions
          : rules.isNotEmpty
              ? PromotionalRuleMatcher.getUnfulfilledPromotionReasons(result: r, promotionalRules: rules)
              : [r.message.trim().isNotEmpty ? r.message.trim() : 'الفاتورة غير مطابقة لشروط الحملة'])
        if (reason.trim().isNotEmpty) reason,
    ];
