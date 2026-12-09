// TAG-130: claim one receipt in several campaigns, one server claim per campaign.
//
// The anonymous rep may only CREATE a receipt document (firestore.rules allow
// no update), and the claim callable needs the receipt id. So each campaign
// goes through: create the receipt once, without any claim field, then ask the
// server to claim it. A retry repeats only the step that did not finish.

import 'package:firebase_core/firebase_core.dart';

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

  /// TAG-136: a create was sent at least once. Its answer may have been lost,
  /// so the document may exist even while [stage] is still `pending`.
  bool createAttempted = false;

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

/// TAG-139: `claimed_at` the client writes, in UTC with a `Z` like the
/// server's `claimedAt` (it was the device's local time without a zone).
String claimTimestampUtc([DateTime? now]) => (now ?? DateTime.now()).toUtc().toIso8601String();

typedef CreateClaimReceipt = Future<void> Function(MultiCampaignClaimEntry entry);
typedef ClaimCampaignReceipt = Future<void> Function(MultiCampaignClaimEntry entry);

class MultiCampaignClaimRunner {
  MultiCampaignClaimRunner({
    required this.createReceipt,
    required this.claim,
    bool Function(Object error)? isAlreadyClaimed,
    String? Function(Object error)? errorCode,
  })  : isAlreadyClaimed = isAlreadyClaimed ?? AppErrorHandler.isAlreadyClaimedError,
        errorCode = errorCode ?? multiCampaignErrorCode;

  final CreateClaimReceipt createReceipt;
  final ClaimCampaignReceipt claim;
  final bool Function(Object error) isAlreadyClaimed;
  final String? Function(Object error) errorCode;

  /// Runs every unfinished campaign. A failure in one campaign does not stop
  /// the others. Returns true when every campaign is done.
  Future<bool> run(List<MultiCampaignClaimEntry> entries) async {
    for (final entry in entries) {
      if (entry.done) continue;

      if (entry.stage == MultiCampaignClaimStage.pending) {
        entry.createAttempted = true;
        try {
          await createReceipt(entry);
          entry.stage = MultiCampaignClaimStage.receiptSaved;
          entry.error = null;
        } catch (e) {
          entry.error = e;
          // TAG-136: the rep cannot update a receipt, so permission-denied on
          // a create usually means an earlier create reached the server and
          // its answer was lost. Go straight to the claim: the server checks
          // that the receipt is this rep's and this campaign's.
          if (entry.consuming || errorCode(e) != 'permission-denied') continue;
          await _claim(entry, createError: e);
          continue;
        }
      }

      if (entry.consuming) {
        entry.stage = MultiCampaignClaimStage.deferred;
        continue;
      }

      await _claim(entry);
    }
    return entries.every((e) => e.done);
  }

  Future<void> _claim(MultiCampaignClaimEntry entry, {Object? createError}) async {
    try {
      await claim(entry);
      entry.stage = MultiCampaignClaimStage.claimed;
      entry.error = null;
    } catch (e) {
      if (isAlreadyClaimed(e)) {
        entry.stage = MultiCampaignClaimStage.claimed;
        entry.error = null;
      } else if (createError != null && errorCode(e) == 'not-found') {
        // The receipt really is not there: the create was refused for its
        // data, so the create error is the real reason to show.
        entry.error = createError;
      } else {
        entry.error = e;
      }
    }
  }

  /// True once any campaign sent its create, even if the answer was lost; the
  /// duplicate check must not run again then, because it would find this
  /// bundle's own receipts. It already ran before the first create.
  static bool started(List<MultiCampaignClaimEntry> entries) =>
      entries.any((e) => e.createAttempted || e.stage != MultiCampaignClaimStage.pending);

  /// TAG-136: leaving now would leave a campaign unclaimed for this receipt.
  static bool leaveNeedsConfirm(List<MultiCampaignClaimEntry>? entries) =>
      entries != null && started(entries) && entries.any((e) => !e.done);
}

/// The Firebase error code (`permission-denied`, `not-found`...), or null.
String? multiCampaignErrorCode(Object error) => error is FirebaseException ? error.code : null;
