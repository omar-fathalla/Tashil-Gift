// TAG-130: claim one receipt in several campaigns, one server claim per campaign.
//
// The anonymous rep may only CREATE a receipt document (firestore.rules allow
// no update), and the claim callable needs the receipt id. So each campaign
// goes through: create the receipt once, without any claim field, then ask the
// server to claim it. A retry repeats only the step that did not finish.

import '../../../core/utils/error_handler.dart';

enum MultiCampaignClaimStage {
  /// Nothing written yet.
  pending,

  /// The receipt document exists; the server has not claimed it.
  receiptSaved,

  /// The server claimed it (or said it was already claimed).
  claimed,

  /// Consuming campaign: the receipt is saved and claimed later from it.
  deferred,
}

/// One campaign of a multi-campaign receipt.
class MultiCampaignClaimEntry {
  MultiCampaignClaimEntry({
    required this.campaignId,
    required this.campaignName,
    required this.receiptId,
    required this.consuming,
    required this.prizeSummary,
  });

  final String campaignId;
  final String campaignName;
  final String receiptId;
  final bool consuming;

  /// «campaign: prize» line for the celebration and the WhatsApp message.
  final String prizeSummary;

  MultiCampaignClaimStage stage = MultiCampaignClaimStage.pending;

  /// The last error of this campaign, cleared when a step succeeds.
  Object? error;

  bool get done =>
      stage == MultiCampaignClaimStage.claimed || stage == MultiCampaignClaimStage.deferred;
}

/// Claim fields the server writes. A non-consuming receipt must be created
/// without them, otherwise the server refuses the first claim as
/// `already_claimed`.
const Set<String> multiCampaignServerClaimFields = {
  'game_played',
  'claimed_gifts',
  'claim_status',
  'claimed_at',
  'prize_won',
  'claimedAt',
};

/// The receipt the rep creates. A non-consuming campaign loses every claim
/// field, wherever it came from (the AI metadata is spread into it too).
Map<String, dynamic> multiCampaignReceiptCreateData(
  Map<String, dynamic> data, {
  required bool consuming,
}) {
  final out = Map<String, dynamic>.from(data);
  if (!consuming) out.removeWhere((key, _) => multiCampaignServerClaimFields.contains(key));
  return out;
}

/// One `claimed_gifts` entry in the shape the server matches
/// (`giftId`/`giftName`, see grantedGiftEntries), with the gift's serials.
Map<String, dynamic> multiCampaignClaimedGift({
  required String giftId,
  required String giftName,
  required int quantity,
  required double? unitValue,
  required bool isVoucher,
  required List<String> voucherSerials,
}) =>
    {
      'giftId': giftId,
      'giftName': giftName,
      'quantity': quantity,
      'unitValue': unitValue,
      'isVoucher': isVoucher,
      'voucher_serials': voucherSerials,
    };

typedef CreateClaimReceipt = Future<void> Function(MultiCampaignClaimEntry entry);
typedef ClaimCampaignReceipt = Future<void> Function(MultiCampaignClaimEntry entry);

class MultiCampaignClaimRunner {
  MultiCampaignClaimRunner({
    required this.createReceipt,
    required this.claim,
    bool Function(Object error)? isAlreadyClaimed,
  }) : isAlreadyClaimed = isAlreadyClaimed ?? AppErrorHandler.isAlreadyClaimedError;

  final CreateClaimReceipt createReceipt;
  final ClaimCampaignReceipt claim;
  final bool Function(Object error) isAlreadyClaimed;

  /// Runs every unfinished campaign. A failure in one campaign does not stop
  /// the others. Returns true when every campaign is done.
  Future<bool> run(List<MultiCampaignClaimEntry> entries) async {
    for (final entry in entries) {
      if (entry.done) continue;

      if (entry.stage == MultiCampaignClaimStage.pending) {
        try {
          await createReceipt(entry);
          entry.stage = MultiCampaignClaimStage.receiptSaved;
          entry.error = null;
        } catch (e) {
          entry.error = e;
          continue;
        }
      }

      if (entry.consuming) {
        entry.stage = MultiCampaignClaimStage.deferred;
        continue;
      }

      try {
        await claim(entry);
        entry.stage = MultiCampaignClaimStage.claimed;
        entry.error = null;
      } catch (e) {
        if (isAlreadyClaimed(e)) {
          entry.stage = MultiCampaignClaimStage.claimed;
          entry.error = null;
        } else {
          entry.error = e;
        }
      }
    }
    return entries.every((e) => e.done);
  }

  /// True once any campaign wrote its receipt; the duplicate check must not
  /// run again then, because it would find this bundle's own receipts.
  static bool started(List<MultiCampaignClaimEntry> entries) =>
      entries.any((e) => e.stage != MultiCampaignClaimStage.pending);
}
