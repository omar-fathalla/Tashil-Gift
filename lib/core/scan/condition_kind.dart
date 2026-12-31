/// Every reason a receipt can fail for the rep, with a short bilingual
/// headline + "what to do" hint. Used for AI condition mismatches, duplicates
/// and technical errors so the rep never sees raw technical text.
enum ReceiptIssueKind {
  noImage,
  campaignUnavailable,
  campaignEnded,
  campaignNotStarted,
  branchNoStock,
  notReceipt,
  unreadable,
  incomplete,
  handwritten,
  tampered,
  screenCapture,
  wrongChain,
  wrongBranch,
  outOfDate,
  noProducts,
  belowMinimum,
  nearMissRetake,
  catalogRetry,
  promoNotMet,
  multiNoMatch,
  alreadyRedeemed,
  resumeClaim,
  resumePartial,
  permission,
  timeout,
  network,
  aiUnavailable,
  aiBilling,
  rateLimit,
  appCheck,
  appCheckApp,
  generic,
}

/// Maps a free-text AI/rule condition (Arabic or English) to a kind.
ReceiptIssueKind classifyConditionText(String text) {
  final s = text.toLowerCase();
  bool has(List<String> k) => k.any(s.contains);
  if (has(['خط اليد', 'يدوي', 'handwritten'])) return ReceiptIssueKind.handwritten;
  if (has(['شطب', 'تلاعب', 'tamper'])) return ReceiptIssueKind.tampered;
  if (has(['شاشة', 'screen'])) return ReceiptIssueKind.screenCapture;
  // TAG-125: «غير معتمد» alone is not a receipt-type word: the branch/chain
  // reason «السلسلة/الفرع غير معتمد في الحملة» must reach wrongBranch/Chain.
  if (has(['ليس بون', 'ليست فاتورة', 'نوع الإيصال غير معتمد', 'not a receipt'])) return ReceiptIssueKind.notReceipt;
  if (has(['غير واضح', 'مطموس', 'غير مقروء', 'باهت', 'blurry', 'unreadable'])) return ReceiptIssueKind.unreadable;
  if (has(['غير كامل', 'مقطوع', 'ناقص', 'كعب', 'incomplete'])) return ReceiptIssueKind.incomplete;
  if (has(['تاريخ', 'فترة', 'date'])) return ReceiptIssueKind.outOfDate;
  if (has(['فرع', 'branch'])) return ReceiptIssueKind.wrongBranch;
  if (has(['سلسلة', 'متجر', 'chain', 'store'])) return ReceiptIssueKind.wrongChain;
  if (has(['الحد الأدنى', 'حد أدنى', 'أقل من', 'minimum', 'إنفاق'])) return ReceiptIssueKind.belowMinimum;
  if (has(['منتجات', 'منتج', 'أصناف', 'products'])) return ReceiptIssueKind.noProducts;
  return ReceiptIssueKind.promoNotMet;
}

/// 2.0.171: true when every reason is about spend/products/offer totals only
/// (nothing about photo quality, branch, chain, date or fraud).
bool onlySpendReasons(List<String> reasons) {
  const ok = {
    ReceiptIssueKind.belowMinimum,
    ReceiptIssueKind.noProducts,
    ReceiptIssueKind.promoNotMet,
    ReceiptIssueKind.generic,
  };
  for (final r in reasons) {
    if (r.trim().isEmpty) continue;
    if (!ok.contains(classifyConditionText(r))) return false;
  }
  return true;
}
