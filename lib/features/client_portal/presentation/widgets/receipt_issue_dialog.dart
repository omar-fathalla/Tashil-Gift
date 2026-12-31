import 'dart:async';
import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/localization/rep_label.dart';
import '../../../../core/scan/refusal.dart';
import '../../../../core/services/receipt_save_failure.dart' show isLostConnectionOnIphone;
import '../../../../core/widgets/rep_app_scope.dart';
import '../../../../core/utils/receipt_scan_checks.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../games/presentation/widgets/chances_card.dart';
import '../../domain/refusal_titles.dart';

export '../../../../core/scan/refusal.dart' show ReceiptIssueAction, kindForInvalidReceipt;
export '../../domain/refusal_titles.dart';

/// TAG-392: a label of this window: [ar], or [en] and its Hindi for [lang] 'hi'.
String _label(String lang, String ar, String en) => switch (lang) {
      'ar' => ar,
      'hi' => AppStrings.issueLabelsHi[en] ?? en,
      _ => en,
    };

class ReceiptIssueSpec {
  final IconData icon;
  final String titleAr;
  final String titleEn;
  final String hintAr;
  final String hintEn;
  final ReceiptIssueAction action;
  const ReceiptIssueSpec(this.icon, this.titleAr, this.titleEn, this.hintAr, this.hintEn, this.action);

  /// The shared text of a refusal (TAG-307).
  ReceiptIssueSpec.refusal(this.icon, ReceiptIssueKind kind)
      : titleAr = refusalTexts[kind]!.title['ar']!,
        titleEn = refusalTexts[kind]!.title['en']!,
        hintAr = refusalTexts[kind]!.hint['ar']!,
        hintEn = refusalTexts[kind]!.hint['en']!,
        action = refusalTexts[kind]!.action;
}

final Map<ReceiptIssueKind, ReceiptIssueSpec> receiptIssueSpecs = {
  ReceiptIssueKind.noImage: const ReceiptIssueSpec(Icons.add_a_photo_rounded, 'أضف صورة الفاتورة أولاً', 'Add a receipt photo first',
      'صوّر الفاتورة أو اخترها من المعرض ثم اضغط فحص.', 'Take or pick a receipt photo, then tap Scan.', ReceiptIssueAction.close),
  ReceiptIssueKind.campaignUnavailable: const ReceiptIssueSpec(Icons.event_busy_rounded, 'الحملة غير متاحة', 'Campaign unavailable',
      'افتح رابط الحملة من جديد أو تواصل مع المشرف.', 'Reopen the campaign link or contact your supervisor.', ReceiptIssueAction.close),
  ReceiptIssueKind.campaignEnded: const ReceiptIssueSpec(Icons.event_busy_rounded, 'انتهت الحملة', 'Campaign has ended',
      'لا يمكن قبول فواتير جديدة لهذه الحملة.', 'New receipts can no longer be accepted.', ReceiptIssueAction.close),
  ReceiptIssueKind.campaignNotStarted: const ReceiptIssueSpec(Icons.schedule_rounded, 'الحملة لم تبدأ بعد', 'Campaign not started yet',
      'أعد المحاولة عند بدء الحملة.', 'Try again once the campaign starts.', ReceiptIssueAction.close),
  // TAG-152: the branch (or the whole campaign) has no gift stock left.
  ReceiptIssueKind.branchNoStock: const ReceiptIssueSpec(Icons.inventory_2_rounded, 'الفرع مفيهوش رصيد هدايا', 'This branch has no gift stock',
      'برجاء إدخال رصيد هدايا للفرع، وبعدها افحص الفاتورة تاني.', 'Please add gift stock for this branch, then scan the receipt again.', ReceiptIssueAction.close),
  ReceiptIssueKind.notReceipt: ReceiptIssueSpec.refusal(Icons.receipt_long_rounded, ReceiptIssueKind.notReceipt),
  ReceiptIssueKind.unreadable: ReceiptIssueSpec.refusal(Icons.blur_on_rounded, ReceiptIssueKind.unreadable),
  ReceiptIssueKind.incomplete: ReceiptIssueSpec.refusal(Icons.crop_free_rounded, ReceiptIssueKind.incomplete),
  ReceiptIssueKind.handwritten: ReceiptIssueSpec.refusal(Icons.edit_note_rounded, ReceiptIssueKind.handwritten),
  ReceiptIssueKind.tampered: ReceiptIssueSpec.refusal(Icons.gpp_maybe_rounded, ReceiptIssueKind.tampered),
  ReceiptIssueKind.screenCapture: ReceiptIssueSpec.refusal(Icons.phone_android_rounded, ReceiptIssueKind.screenCapture),
  ReceiptIssueKind.wrongChain: ReceiptIssueSpec.refusal(Icons.storefront_rounded, ReceiptIssueKind.wrongChain),
  ReceiptIssueKind.wrongBranch: ReceiptIssueSpec.refusal(Icons.location_off_rounded, ReceiptIssueKind.wrongBranch),
  ReceiptIssueKind.outOfDate: ReceiptIssueSpec.refusal(Icons.event_rounded, ReceiptIssueKind.outOfDate),
  ReceiptIssueKind.noProducts: ReceiptIssueSpec.refusal(Icons.remove_shopping_cart_rounded, ReceiptIssueKind.noProducts),
  ReceiptIssueKind.belowMinimum: ReceiptIssueSpec.refusal(Icons.price_check_rounded, ReceiptIssueKind.belowMinimum),
  ReceiptIssueKind.nearMissRetake: const ReceiptIssueSpec(Icons.photo_camera_rounded, 'صوّر الفاتورة تاني مفرودة وفي نور كويس', 'Retake the receipt flat and in good light',
      'الإجمالي قريب جداً من المطلوب، وممكن يكون سعر اتقرا غلط. افرد الفاتورة كويس وصوّرها من فوق في نور حلو، وخلي سطور منتجات العرض واضحة.', 'The total is very close to the minimum; a price may have been misread. Flatten the receipt and shoot it straight in good light.', ReceiptIssueAction.retake),
  ReceiptIssueKind.catalogRetry: const ReceiptIssueSpec(Icons.refresh_rounded, 'أصناف العرض ما اتحمّلتش، دوس حاول مرة أخرى', 'Offer products did not load, tap Try again',
      'الفاتورة فيها منتجات الشركة بقيمة كافية، بس أصناف العرض ما اتحمّلتش كلها. دوس "حاول مرة أخرى" عشان نفحص نفس الصورة تاني.', 'The receipt has enough company products, but the offer products did not fully load. Tap "Try again" to scan the same photo again.', ReceiptIssueAction.tryAgain),
  ReceiptIssueKind.promoNotMet: ReceiptIssueSpec.refusal(Icons.inventory_2_outlined, ReceiptIssueKind.promoNotMet),
  ReceiptIssueKind.multiNoMatch: const ReceiptIssueSpec(Icons.layers_clear_rounded, 'الفاتورة لا تطابق أي عرض', 'Receipt matches no offer',
      'راجع شروط عروض الشركة.', 'Review the company\'s offer conditions.', ReceiptIssueAction.close),
  ReceiptIssueKind.alreadyRedeemed: const ReceiptIssueSpec(Icons.verified_rounded, 'الفاتورة دي اترفعت واتقبلت قبل كده', 'Receipt already uploaded and accepted',
      'لا يمكن استخدام نفس الفاتورة مرتين. استخدم فاتورة جديدة.', 'A receipt can be used only once. Use a new receipt.', ReceiptIssueAction.close),
  // TAG-163: this rep's own accepted receipt was saved but never played.
  ReceiptIssueKind.resumeClaim: const ReceiptIssueSpec(Icons.play_circle_rounded, 'الفاتورة دي اتقبلت قبل كده والعميل لسه ما لعبش', 'Receipt already accepted, not played yet',
      'الحفظ وصل قبل كده بس الرد اتأخر. دوس "كمّل اللعب" علشان العميل ياخد فرصه.', 'It was saved earlier but the reply was lost. Tap "Continue" so the customer gets their chances.', ReceiptIssueAction.resume),
  // TAG-211: this device's own receipt, played in part.
  ReceiptIssueKind.resumePartial: const ReceiptIssueSpec(Icons.redeem_rounded, 'الفاتورة دي كسبت قبل كده، ولسه ليها فرصة تانية', 'This receipt already won, and still has a chance left',
      'دوس "العب الفرصة الباقية" علشان العميل ياخد باقي حقه. الهدية اللي فاتت مش هتتكرر.', 'Tap "Play the remaining chance". The earlier gift is not given again.', ReceiptIssueAction.playRemaining),
  ReceiptIssueKind.permission: const ReceiptIssueSpec(Icons.lock_outline_rounded, 'تعذّر حفظ الفاتورة', 'Could not save the receipt',
      'أعد فتح رابط الحملة ثم حاول مرة أخرى.', 'Reopen the campaign link and try again.', ReceiptIssueAction.tryAgain),
  ReceiptIssueKind.timeout: const ReceiptIssueSpec(Icons.hourglass_bottom_rounded, 'الفحص اتأخر، دوس حاول مرة أخرى', 'The scan took too long',
      'دوس "حاول مرة أخرى" لإعادة الفحص.', 'Tap "Try again" to scan again.', ReceiptIssueAction.tryAgain),
  ReceiptIssueKind.network: const ReceiptIssueSpec(Icons.wifi_off_rounded, 'لا يوجد اتصال بالإنترنت', 'No internet connection',
      'تأكد من الإنترنت ثم حاول مرة أخرى.', 'Check your connection and try again.', ReceiptIssueAction.tryAgain),
  ReceiptIssueKind.aiUnavailable: const ReceiptIssueSpec(Icons.cloud_off_rounded, 'خدمة الفحص غير متاحة الآن', 'Scanning service is unavailable',
      'انتظر دقيقة ثم حاول مرة أخرى.', 'Wait a minute and try again.', ReceiptIssueAction.tryAgain),
  ReceiptIssueKind.aiBilling: const ReceiptIssueSpec(Icons.cloud_off_rounded, 'خدمة الفحص متوقفة مؤقتاً', 'Scanning is paused',
      'تواصل مع المشرف لإعادة تفعيل الخدمة.', 'Contact your supervisor to restore the service.', ReceiptIssueAction.close),
  ReceiptIssueKind.rateLimit: const ReceiptIssueSpec(Icons.hourglass_top_rounded, 'محاولات كثيرة في وقت قصير', 'Too many attempts',
      'انتظر دقيقة ثم حاول مرة أخرى.', 'Wait a minute, then try again.', ReceiptIssueAction.tryAgain),
  ReceiptIssueKind.appCheck: const ReceiptIssueSpec(Icons.shield_outlined, 'تعذّر التحقق من الجهاز', 'Device check failed',
      'دوس "حدّث الصفحة"، وبعدها صوّر الفاتورة تاني. اسم العميل ورقمه هيفضلوا مكتوبين.', 'Tap "Refresh page", then take the receipt photo again. The customer name and phone stay filled in.', ReceiptIssueAction.reloadPage),
  // TAG-240: the Android app; its texts come from AppStrings (Hindi too).
  ReceiptIssueKind.appCheckApp: const ReceiptIssueSpec(Icons.shield_outlined, 'تعذّر التحقق من الجهاز', 'Device check failed',
      'تأكد من الإنترنت ثم حاول مرة أخرى.', 'Check your connection and try again.', ReceiptIssueAction.tryAgain),
  ReceiptIssueKind.generic: const ReceiptIssueSpec(Icons.error_outline_rounded, 'حدث خطأ غير متوقع', 'Something went wrong',
      'حاول مرة أخرى، وإن تكرر تواصل مع المشرف.', 'Try again; if it repeats, contact your supervisor.', ReceiptIssueAction.tryAgain),
};

/// TAG-231: the device check failed again after a page reload.
String deviceCheckRepeatedHint({required bool isArabic}) => isArabic
    ? 'الصفحة اتحدّثت ولسه التحقق مش بيتم. جرّب نت تاني (باقة الموبايل بدل الواي فاي)، وبعدها دوس "حدّث الصفحة" وصوّر الفاتورة تاني.'
    : 'The page was refreshed and the check still fails. Try another connection (mobile data instead of Wi-Fi), then tap "Refresh page" and take the photo again.';

/// TAG-293: [error] as text without its stack trace. On the phone a Firebase
/// error prints its stack after the message, and words in the stack (such as
/// "timeout") used to pick the wrong kind. The web text stays as it was.
@visibleForTesting
String receiptErrorText(Object error, {bool web = kIsWeb}) {
  if (web) return '$error';
  if (error is FirebaseException) {
    return '[${error.plugin}/${error.code}] ${error.message}';
  }
  return '$error'.split(RegExp(r'\n\s*#0\s')).first;
}

/// Maps any exception (Firebase, network, AI) to a rep-friendly kind.
ReceiptIssueKind classifyReceiptException(Object error) {
  if (isLostConnectionOnIphone(error)) return ReceiptIssueKind.network;
  final text = receiptErrorText(error);
  final s = text.toLowerCase();
  bool has(List<String> k) => k.any(s.contains);
  if (has(['app-check', 'app check', 'appcheck', 'app_check'])) return ReceiptIssueKind.appCheck;
  if (has(['resource-exhausted', 'resource_exhausted', 'rate limit', '429', 'too many'])) return ReceiptIssueKind.rateLimit;
  if (has(['billing', 'prepayment', 'credits are depleted', 'quota'])) return ReceiptIssueKind.aiBilling;
  // 2.0.151+212: a timeout is not a network failure; it gets its own message.
  if (error is TimeoutException || has(['timeoutexception', 'deadline-exceeded', 'deadline_exceeded', 'timeout', 'timed out'])) {
    return ReceiptIssueKind.timeout;
  }
  // TAG-243: in the app, a call that never left the phone has this exact text
  // (the plugin's own; the server's `unavailable` always says why).
  if (!kIsWeb && RegExp(r'\[firebase_functions/unavailable\] UNAVAILABLE\s*$').hasMatch(text)) {
    return ReceiptIssueKind.network;
  }
  if (has(['network', 'failed to fetch', 'xmlhttprequest', 'socket', 'connection', 'offline', 'unavailable'])) {
    return s.contains('unavailable') && !has(['network', 'fetch', 'offline', 'connection']) ? ReceiptIssueKind.aiUnavailable : ReceiptIssueKind.network;
  }
  if (has(['permission-denied', 'permission_denied', 'insufficient permissions', 'unauthenticated'])) return ReceiptIssueKind.permission;
  if (has(['ai_service_error', 'geminigenerate', 'gemini', 'generative', 'internal', 'firebase_functions', '500', '503'])) return ReceiptIssueKind.aiUnavailable;
  return ReceiptIssueKind.generic;
}

class ReceiptCheckChip {
  final String labelAr;
  final String labelEn;
  final bool met;
  final String? value;
  const ReceiptCheckChip(this.labelAr, this.labelEn, this.met, {this.value});
}

/// TAG-149/TAG-160: the spend chips of the rejection dialog. «الحد الأدنى»
/// compares the company total; «المبلغ المؤهل» (when [eligible] is known)
/// what the offer counts, so a short offer is never shown all green.
/// English digits.
List<ReceiptCheckChip> spendCheckChips({
  required double companyTotal,
  required double? eligible,
  required double minimumSpend,
  required String currency,
}) {
  if (minimumSpend <= 0) return const [];
  String num(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
  return [
    ReceiptCheckChip(
      'الحد الأدنى',
      'Min. spend',
      companyTotal >= minimumSpend,
      value: '${num(companyTotal)}/${num(minimumSpend)} $currency',
    ),
    if (eligible != null)
      ReceiptCheckChip(
        'المبلغ المؤهل',
        'Eligible amount',
        eligible >= minimumSpend,
        value: '${num(eligible)}/${num(minimumSpend)} $currency',
      ),
  ];
}

/// TAG-168: the refusals that are about the offer's items or amount, the only
/// ones that show the items that were not counted.
const Set<ReceiptIssueKind> uncountedItemsKinds = {
  ReceiptIssueKind.promoNotMet,
  ReceiptIssueKind.multiNoMatch,
  ReceiptIssueKind.belowMinimum,
  ReceiptIssueKind.noProducts,
};

/// TAG-168: [kind] shows the uncounted items in the dialog itself. Never after
/// a failed catalog load: the offer items are not known then.
bool showsUncountedItems(ReceiptIssueKind kind, {required bool catalogFailed}) =>
    !catalogFailed && uncountedItemsKinds.contains(kind);

/// TAG-168/TAG-179: the promoNotMet and belowMinimum hint with the real amounts instead of the general
/// text. Null (keep the general text) when the eligible amount is unknown or
/// is not what fell short, or when every item was counted.
String? eligibleShortfallHint({
  required ReceiptIssueKind kind,
  required UncountedItems? uncounted,
  required double? eligible,
  required double minimumSpend,
  required bool isArabic,
  required String currency,
  bool isHindi = false,
}) {
  if ((kind != ReceiptIssueKind.promoNotMet &&
          kind != ReceiptIssueKind.belowMinimum) ||
      uncounted == null ||
      eligible == null ||
      eligible >= minimumSpend) {
    return null;
  }
  final got = UncountedItems.amountText(eligible);
  final need = UncountedItems.amountText(minimumSpend);
  if (isHindi) return 'रसीद में ऑफ़र के उत्पाद: $got $currency। ज़रूरी राशि: $need $currency।';
  return isArabic
      ? 'أصناف العرض في الفاتورة بـ $got $currency، والمطلوب $need $currency.'
      : 'Offer items on the receipt: $got $currency. Required: $need $currency.';
}

class ReceiptIssueDetail {
  final IconData icon;
  final String labelAr;
  final String labelEn;
  final String value;
  /// TAG-255: keep a receipt number («a + b» too) left to right in Arabic.
  final bool valueLtr;
  const ReceiptIssueDetail(this.icon, this.labelAr, this.labelEn, this.value, {this.valueLtr = false});
}

/// Shows the unified issue dialog. [onPrimary] runs after the dialog closes
/// (e.g. clear photos to retake, or retry the scan).
Future<void> showReceiptIssueDialog({
  required BuildContext context,
  required ReceiptIssueKind kind,
  required bool isArabic,
  List<ReceiptCheckChip> chips = const [],
  List<ReceiptIssueDetail> details = const [],
  List<String> extraReasons = const [],
  UncountedItems? uncounted,
  String currency = '',
  String? titleOverride,
  String? subtitleOverride,
  ReceiptIssueAction? action,
  String? lang,
  String? errorCode,
  ({List<String> won, int left, AppStrings strings})? chances,
  VoidCallback? onPrimary,
  VoidCallback? onKeep,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => ReceiptIssueDialog(
      kind: kind,
      isArabic: isArabic,
      chips: chips,
      details: details,
      extraReasons: extraReasons,
      uncounted: uncounted,
      currency: currency,
      titleOverride: titleOverride,
      subtitleOverride: subtitleOverride,
      action: action,
      lang: lang,
      errorCode: errorCode,
      chances: chances,
      onPrimary: onPrimary,
      onKeep: onKeep,
    ),
  );
}

class ReceiptIssueDialog extends StatelessWidget {
  final ReceiptIssueKind kind;
  final bool isArabic;
  final List<ReceiptCheckChip> chips;
  final List<ReceiptIssueDetail> details;
  final List<String> extraReasons;
  /// TAG-168: company items no offer rule accepted.
  final UncountedItems? uncounted;
  final String currency;
  final String? titleOverride;
  final String? subtitleOverride;

  /// TAG-307: the server's button for its own message, and the language of
  /// that message; the buttons follow it.
  final ReceiptIssueAction? action;
  final String? lang;
  /// 2.0.148: raw error code shown small under the hint (for support).
  final String? errorCode;

  /// TAG-278, the rep app: the chances card of a receipt played in part.
  final ({List<String> won, int left, AppStrings strings})? chances;
  final VoidCallback? onPrimary;

  /// TAG-374, the rep app: keep the receipt on the phone and send it later.
  final VoidCallback? onKeep;

  const ReceiptIssueDialog({
    super.key,
    required this.kind,
    required this.isArabic,
    this.chips = const [],
    this.details = const [],
    this.extraReasons = const [],
    this.uncounted,
    this.currency = '',
    this.titleOverride,
    this.subtitleOverride,
    this.action,
    this.lang,
    this.errorCode,
    this.chances,
    this.onPrimary,
    this.onKeep,
  });

  /// TAG-281: the texts name a button; the app's button is shorter.
  static String _appWords(BuildContext context, String text) => !RepAppScope.of(context)
      ? text
      : text
          .replaceAll('حاول مرة أخرى', RepLabel.retry.ar)
          .replaceAll('العب الفرصة الباقية', RepLabel.playOn.ar)
          .replaceAll('Play the remaining chance', RepLabel.playOn.en)
          .replaceAll('"Continue"', '"${RepLabel.playOn.en}"');

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final spec = receiptIssueSpecs[kind]!;
    final ar = isArabic;
    final action = this.action ?? spec.action;
    // The app's own message is Arabic or English only: its buttons follow it, so
    // a Hindi phone does not read "Keep playing" above a Hindi button.
    final lang = this.lang ?? (ar ? 'ar' : 'en');
    final isDup = kind == ReceiptIssueKind.alreadyRedeemed ||
        kind == ReceiptIssueKind.resumeClaim ||
        kind == ReceiptIssueKind.resumePartial;
    final accent = isDup ? cs.tertiary : cs.error;
    final accentBg = isDup ? cs.tertiaryContainer : cs.errorContainer;
    final font = GoogleFonts.cairo;
    final moreUncounted = uncounted?.more ?? const <UncountedItem>[];
    final actionLabel = switch (action) {
      ReceiptIssueAction.retake => RepLabel.retake.or(context, ar ? 'إعادة التصوير' : 'Retake photo', lang: lang),
      ReceiptIssueAction.tryAgain => RepLabel.retry.or(context, ar ? 'حاول مرة أخرى' : 'Try again', lang: lang),
      ReceiptIssueAction.close => RepLabel.understood.or(context, ar ? 'فهمت' : 'Got it', lang: lang),
      ReceiptIssueAction.resume => RepLabel.playOn.or(context, ar ? 'كمّل اللعب' : 'Continue', lang: lang),
      ReceiptIssueAction.playRemaining => RepLabel.playOn.or(context, ar ? 'العب الفرصة الباقية' : 'Play the remaining chance', lang: lang),
      ReceiptIssueAction.reloadPage => RepLabel.reload.or(context, ar ? 'حدّث الصفحة' : 'Refresh page', lang: lang),
    };
    final actionIcon = switch (action) {
      ReceiptIssueAction.retake => Icons.photo_camera_rounded,
      ReceiptIssueAction.tryAgain => Icons.refresh_rounded,
      ReceiptIssueAction.close => Icons.check_rounded,
      ReceiptIssueAction.resume => Icons.play_arrow_rounded,
      ReceiptIssueAction.playRemaining => Icons.play_arrow_rounded,
      ReceiptIssueAction.reloadPage => Icons.refresh_rounded,
    };

    return Directionality(
      textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
      child: Dialog(
        insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          // The buttons stay on screen whatever the length of the message: on a
          // phone the rep must not have to scroll to find them (TAG-226).
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 4),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 72,
                          height: 72,
                          decoration: BoxDecoration(color: accentBg, shape: BoxShape.circle),
                          child: Icon(spec.icon, size: 36, color: accent),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        titleOverride ?? _appWords(context, ar ? spec.titleAr : spec.titleEn),
                        textAlign: TextAlign.center,
                        style: font(fontSize: 20, fontWeight: FontWeight.w800, color: cs.onSurface, height: 1.3),
                      ),
                      if (chances case final c?) ...[
                        const SizedBox(height: 16),
                        ChancesCard(strings: c.strings, won: c.won, left: c.left),
                      ],
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(color: cs.surfaceContainerHigh, borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.lightbulb_outline_rounded, size: 20, color: cs.primary),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                subtitleOverride ?? _appWords(context, ar ? spec.hintAr : spec.hintEn),
                                style: font(fontSize: 14, color: cs.onSurfaceVariant, height: 1.5),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (errorCode != null && errorCode!.trim().isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(
                          '${_label(lang, 'رمز الخطأ', 'Error code')}: ${errorCode!.trim()}',
                          key: const Key('receipt_issue_error_code'),
                          textAlign: TextAlign.center,
                          style: font(fontSize: 11, color: cs.outline),
                        ),
                      ],
                      if (details.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: cs.outlineVariant),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            children: [
                              for (var i = 0; i < details.length; i++) ...[
                                if (i > 0) Divider(height: 1, color: cs.outlineVariant),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  child: Row(
                                    children: [
                                      Icon(details[i].icon, size: 18, color: cs.primary),
                                      const SizedBox(width: 10),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(maxWidth: 160),
                                        child: Text(_label(lang, details[i].labelAr, details[i].labelEn),
                                            style: font(fontSize: 13, color: cs.onSurfaceVariant)),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          _label(lang, details[i].value, details[i].value),
                                          textDirection: details[i].valueLtr ? TextDirection.ltr : null,
                                          textAlign: details[i].valueLtr && ar ? TextAlign.start : TextAlign.end,
                                          style: font(fontSize: 14, fontWeight: FontWeight.w700, color: cs.onSurface),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                      if (chips.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          alignment: WrapAlignment.center,
                          children: [
                            for (final c in chips)
                              Chip(
                                avatar: Icon(c.met ? Icons.check_circle_rounded : Icons.cancel_rounded,
                                    size: 18, color: c.met ? cs.primary : cs.error),
                                label: Text(
                                  [_label(lang, c.labelAr, c.labelEn), ?c.value].join(': '),
                                  style: font(fontSize: 12.5, fontWeight: FontWeight.w600,
                                      color: c.met ? cs.onSecondaryContainer : cs.onErrorContainer),
                                ),
                                backgroundColor: c.met ? cs.secondaryContainer : cs.errorContainer,
                                side: BorderSide.none,
                                shape: const StadiumBorder(),
                                visualDensity: VisualDensity.compact,
                              ),
                          ],
                        ),
                      ],
                      if (uncounted != null) ...[
                        const SizedBox(height: 16),
                        _UncountedItemsBlock(items: uncounted!, lang: lang, currency: currency),
                      ],
                      if (extraReasons.isNotEmpty || moreUncounted.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Theme(
                          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                          child: ExpansionTile(
                            tilePadding: const EdgeInsets.symmetric(horizontal: 4),
                            childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                            title: Text(_label(lang, 'التفاصيل', 'Details'),
                                style: font(fontSize: 13, fontWeight: FontWeight.w600, color: cs.onSurfaceVariant)),
                            children: [
                              for (final r in extraReasons.take(5))
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 6),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('•  ', style: font(color: cs.onSurfaceVariant)),
                                      Expanded(child: Text(r, style: font(fontSize: 12.5, color: cs.onSurfaceVariant, height: 1.5))),
                                    ],
                                  ),
                                ),
                              if (moreUncounted.isNotEmpty)
                                _MoreUncountedItems(items: uncounted!, lang: lang, currency: currency),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        if (action != ReceiptIssueAction.close) onPrimary?.call();
                      },
                      icon: Icon(actionIcon),
                      label: Text(actionLabel, style: font(fontSize: 16, fontWeight: FontWeight.w700)),
                    ),
                    if (onKeep case final keep?) ...[
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                          shape: const StadiumBorder(),
                        ),
                        onPressed: () {
                          Navigator.of(context).pop();
                          keep();
                        },
                        icon: const Icon(Icons.save_alt_rounded),
                        label: Text(switch (lang) { 'ar' => RepLabel.keep.ar, 'hi' => RepLabel.keep.hi, _ => RepLabel.keep.en }, style: font(fontWeight: FontWeight.w700)),
                      ),
                    ],
                    if (action != ReceiptIssueAction.close) ...[
                      const SizedBox(height: 6),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: Text(RepLabel.close.or(context, ar ? 'إغلاق' : 'Close', lang: lang), style: font(fontWeight: FontWeight.w600)),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


/// TAG-168: the most expensive uncounted items, visible without opening
/// «التفاصيل». The app can't tell "not in the campaign" from "the printed name
/// was not matched", so the text says the items were not found there.
class _UncountedItemsBlock extends StatelessWidget {
  final UncountedItems items;
  final String lang;
  final String currency;
  const _UncountedItemsBlock({required this.items, required this.lang, required this.currency});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rest = UncountedItems.summaryText(items.afterVisible, isArabic: lang == 'ar', isHindi: lang == 'hi', currency: currency);
    return Container(
      key: const Key('receipt_issue_uncounted'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: cs.outlineVariant),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _label(lang, 'أصناف ما اتحسبتش في العرض', 'Items not counted in the offer'),
            style: GoogleFonts.cairo(textStyle: tt.titleSmall, color: cs.onSurface),
          ),
          const SizedBox(height: 8),
          for (final item in items.visible)
            _UncountedItemRow(item: item, lang: lang, currency: currency),
          if (rest != null)
            Text(rest, style: GoogleFonts.cairo(textStyle: tt.bodyMedium, color: cs.onSurfaceVariant)),
          const SizedBox(height: 8),
          Text(
            _label(
              lang,
              'مش لاقيينها ضمن أصناف الحملة. لو صنف منهم موجود في العرض، بلّغ المشرف.',
              'We could not find them among the campaign items. If one is part of the offer, tell your supervisor.',
            ),
            style: GoogleFonts.cairo(textStyle: tt.bodySmall, color: cs.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

/// TAG-168: the next uncounted items, under «التفاصيل».
class _MoreUncountedItems extends StatelessWidget {
  final UncountedItems items;
  final String lang;
  final String currency;
  const _MoreUncountedItems({required this.items, required this.lang, required this.currency});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rest = UncountedItems.summaryText(items.afterMore, isArabic: lang == 'ar', isHindi: lang == 'hi', currency: currency);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 8),
        Text(
          _label(lang, 'باقي الأصناف اللي ما اتحسبتش', 'Other items not counted'),
          style: GoogleFonts.cairo(textStyle: tt.labelLarge, color: cs.onSurfaceVariant),
        ),
        const SizedBox(height: 8),
        for (final item in items.more)
          _UncountedItemRow(item: item, lang: lang, currency: currency),
        if (rest != null)
          Text(rest, style: GoogleFonts.cairo(textStyle: tt.bodyMedium, color: cs.onSurfaceVariant)),
      ],
    );
  }
}

class _UncountedItemRow extends StatelessWidget {
  final UncountedItem item;
  final String lang;
  final String currency;
  const _UncountedItemRow({required this.item, required this.lang, required this.currency});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final style = GoogleFonts.cairo(textStyle: Theme.of(context).textTheme.bodyMedium, color: cs.onSurface);
    final name = item.name.isEmpty ? _label(lang, 'صنف اسمه مش واضح', 'Unreadable item') : item.name;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: Text(name, maxLines: 2, overflow: TextOverflow.ellipsis, style: style)),
          const SizedBox(width: 16),
          Text(
            '${UncountedItems.amountText(item.amount)} $currency',
            style: style.copyWith(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}
