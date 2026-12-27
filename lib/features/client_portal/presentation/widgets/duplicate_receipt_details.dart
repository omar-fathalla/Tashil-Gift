import 'package:flutter/material.dart';

import '../../../../core/services/receipt_deduplication_helper.dart';
import 'receipt_issue_dialog.dart';

/// 731.0 -> «731», 620.456 -> «620.46».
String _money(num value) {
  final cents = (value * 100).round();
  return cents % 100 == 0
      ? '${cents ~/ 100}'
      : (cents / 100).toStringAsFixed(2);
}

/// TAG-226: how many gifts this receipt earned and gave, or null when the
/// server did not say.
String? _giftsText(ReceiptDuplicateCheckResult dup, {required bool isAr}) {
  final earned = dup.existingGiftsEarned, given = dup.existingGiftsGiven;
  if (earned == null || given == null || earned <= 0 || given < 0) return null;
  if (given > earned) return isAr ? 'اتصرف $given' : '$given given';
  if (earned == 1) {
    if (given == 1) return isAr ? 'هدية واحدة، واتصرفت' : 'One gift, given';
    return isAr ? 'هدية واحدة، لسه ما اتصرفتش' : 'One gift, not given yet';
  }
  return isAr ? 'اتصرف $given من $earned' : '$given of $earned given';
}

/// TAG-226: what to do when the phone that uploaded the receipt can still go
/// on with it (TAG-163 / TAG-211), or null.
String? otherDeviceHint(ReceiptDuplicateCheckResult dup, {required bool isAr}) {
  return switch (dup.startedOnOtherDevice) {
    null => null,
    false =>
      isAr
          ? 'العميل لسه ما لعبش. ارفع الفاتورة من نفس الموبايل اللي رفعها أول مرة وكمّل اللعب.'
          : 'The customer has not played yet. Upload the receipt from the phone that uploaded it first, and continue there.',
    true =>
      isAr
          ? 'لسه فيه هدية ما اتصرفتش. ارفع الفاتورة من نفس الموبايل اللي رفعها أول مرة وكمّل اللعب.'
          : 'One gift has not been given yet. Upload the receipt from the phone that uploaded it first, and continue there.',
  };
}

/// The rows of the «already uploaded» message (no personal data).
List<ReceiptIssueDetail> duplicateReceiptDetails(
  ReceiptDuplicateCheckResult dup, {
  required bool isAr,
  required String currency,
}) {
  String date(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (d == null) return iso ?? '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}  ${two(d.hour)}:${two(d.minute)}';
  }

  String gift(String v) =>
      RegExp(r'^\d+(\.\d+)?$').hasMatch(v) ? '$v $currency' : v;
  bool has(String? v) => (v ?? '').isNotEmpty;

  final total = dup.existingTotal, counted = dup.existingCountedTotal;
  // Some of the company's items are not in the campaign: say which amount
  // the gifts were counted on.
  final split =
      total != null && counted != null && _money(total) != _money(counted);
  final gifts = _giftsText(dup, isAr: isAr);

  return [
    if (dup.receiptNumber.isNotEmpty)
      ReceiptIssueDetail(
        Icons.tag_rounded,
        'رقم الفاتورة',
        'Receipt no.',
        dup.receiptNumber,
      ),
    if (has(dup.existingApprovedAt))
      ReceiptIssueDetail(
        Icons.verified_user_rounded,
        'تاريخ الاعتماد',
        'Approved on',
        date(dup.existingApprovedAt),
      ),
    if (total != null)
      ReceiptIssueDetail(
        Icons.payments_rounded,
        split ? 'إجمالي أصناف الشركة' : 'الإجمالي',
        split ? 'Company items' : 'Total',
        '${_money(total)} $currency',
      ),
    if (split)
      ReceiptIssueDetail(
        Icons.fact_check_rounded,
        'المحسوب من أصناف الحملة',
        'Counted for the campaign',
        '${_money(counted)} $currency',
      ),
    if (gifts != null)
      ReceiptIssueDetail(Icons.redeem_rounded, 'الهدايا', 'Gifts', gifts),
    if (has(dup.existingClaimedAt) && dup.existingGiftsGiven != 0)
      ReceiptIssueDetail(
        Icons.event_available_rounded,
        'تاريخ الصرف',
        'Redeemed on',
        date(dup.existingClaimedAt),
      ),
    if (has(dup.existingCampaignName))
      ReceiptIssueDetail(
        Icons.campaign_rounded,
        'الحملة',
        'Campaign',
        dup.existingCampaignName!,
      ),
    if (has(dup.existingPrizeWon))
      ReceiptIssueDetail(
        Icons.card_giftcard_rounded,
        'الهدية / القسيمة',
        'Gift / voucher',
        gift(dup.existingPrizeWon!),
      ),
    if (has(dup.existingBranch))
      ReceiptIssueDetail(
        Icons.storefront_rounded,
        'الفرع',
        'Branch',
        dup.existingBranch!,
      ),
    if (has(dup.existingUploadedAt))
      ReceiptIssueDetail(
        Icons.schedule_rounded,
        'وقت الرفع السابق',
        'Uploaded at',
        date(dup.existingUploadedAt),
      ),
    if (has(dup.existingStatus))
      ReceiptIssueDetail(
        Icons.verified_rounded,
        'حالة الفاتورة',
        'Status',
        receiptStatusLabel(dup.existingStatus!, isAr: isAr),
      ),
  ];
}
