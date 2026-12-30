/// TAG-271: a receipt that was read and saved before the customer came back
/// to play. Pure Dart. The server checks everything again on each claim.
library;

import 'dart:math' as math;

import '../../../core/services/ai_receipt_service.dart';
import '../../../core/services/receipt_deduplication_helper.dart';

/// Chances left on the saved receipt [d], with the gifts it already gave, or
/// null when there is nothing left to play. The same rule as the server's
/// partialResumeInfo (functions/receipt_duplicate_check.js).
({int left, List<String> won})? repChancesLeft(Map<String, dynamic> d) {
  if (d['status'] != 'accepted' || d['is_valid'] == false) return null;
  if ('${d['claim_status'] ?? ''}'.trim().isNotEmpty) return null;
  int whole(Object? v) => v is num && v.isFinite ? v.floor() : 0;
  final earned = whole(d['chances_earned']);
  final gifts = d['claimed_gifts'] is List ? d['claimed_gifts'] as List : const [];
  if (d['game_played'] != true && gifts.isEmpty) {
    if (d['claimedAt'] != null || earned < 1) return null;
    return (left: earned, won: const []);
  }
  // A direct gift hands out its whole award at once.
  if (!const {'wheel', 'scratch', 'chooseGift'}.contains(d['game_type'])) return null;
  var given = 0;
  for (final g in gifts) {
    given += math.max(1, whole(g is Map ? g['quantity'] : null));
  }
  final left = math.min(whole(d['remaining_chances']), earned - given);
  final won = [
    if (d['prizes_won'] is List)
      for (final p in d['prizes_won'] as List)
        if ('$p'.trim().isNotEmpty) '$p'.trim(),
  ];
  if (given < 1 || left < 1 || won.length != given) return null;
  return (left: left, won: won);
}

/// What the game needs to know, as if the receipt was just found again.
ReceiptDuplicateCheckResult repResumeOf(
  String id,
  Map<String, dynamic> d,
  ({int left, List<String> won}) chances,
) => ReceiptDuplicateCheckResult(
  isDuplicate: true,
  receiptNumber: '${d['receipt_number'] ?? ''}',
  resumable: true,
  resumeReceiptId: id,
  resumeChances: chances.left,
  resumeBranchId: d['branch_id'] as String?,
  resumeBranchName: (d['canonical_branch'] ?? d['branch_detected']) as String?,
  resumeGiftsWon: chances.won,
);

/// The reading saved on the receipt.
AiReceiptAnalysisResult repResultOf(Map<String, dynamic> d) {
  String text(String key) => '${d[key] ?? ''}';
  final chances = d['chances_earned'];
  return AiReceiptAnalysisResult(
    isValid: true,
    receiptNumber: text('receipt_number'),
    targetCompanyTotal: (d['target_company_total'] as num? ?? 0).toDouble(),
    receiptDate: text('receipt_date'),
    extractedProducts: [
      for (final p in d['extracted_products'] as List? ?? const [])
        if (p is Map) ExtractedProductItem.fromJson(Map<String, dynamic>.from(p)),
    ],
    storeChainDetected: text('store_chain_detected'),
    branchDetected: text('branch_detected'),
    isBranchMatched: true,
    message: '',
    unfulfilledConditions: const [],
    durationMs: 0,
    durationSeconds: 0,
    kpiRating: '',
    kpiColorHex: '',
    chancesEarned: chances is num ? chances.floor() : 1,
    matchedRuleId: text('matched_rule_id'),
    matchedRuleIds: const [],
    matchedRuleTitle: '',
    matchedRewardValue: text('matched_reward_value'),
    matchedRewardAmount: 0,
    matchedRewardType: '',
    isHandwritten: false,
  );
}
