import 'package:cloud_firestore/cloud_firestore.dart';

import '../../admin/domain/campaign_stock_integrity.dart';
import '../../../core/services/company_gifts_service.dart';
import '../../admin/domain/company_gift_model.dart';
import '../../admin/domain/event_model.dart';
import 'branch_claim_tally.dart';
import 'branch_columns.dart';
import 'campaign_stock_settlement_model.dart';
import 'portal_branch_filter.dart';
import 'receipt_gift.dart';
import 'removed_branches.dart';

/// One gift in one branch of one campaign; no campaign when receipts were
/// saved without one.
typedef StockCell = ({
  String eventId,
  String branchName,
  String giftKey,
  int allocated,
  int claimed,
  int? storedRemaining,
});

typedef BranchStock = ({
  List<EventModel> events,
  bool isCombined,
  bool branchMissing,
  bool sharedStock,
  int unknownBranch,
  int unknownBranchAccepted,
  List<String> allBranches,
  Map<String, String> branchIdByName,
  List<CompanyGiftModel> effectiveGifts,
  List<StockCell> cells,
});

/// The numbers of the balances page: every branch and gift with its quota and
/// what was handed out in the running week. The web portal and the product
/// company's phone screens (TAG-326) both read them from here.
abstract final class BranchStockReport {
  /// TAG-156: stock row [p] belongs to the screen branch [branchName] /
  /// [branchId]: same id when both have one, else the same name.
  static bool rowIsBranch(AllocatedPrize p, String branchName, String branchId) {
    if (p.branchName.trim().isEmpty && p.branchId.trim().isEmpty) return false;
    return CompanyGiftsService.isSameBranch(
      rowBranchId: p.branchId,
      rowBranchName: p.branchName,
      branchId: branchId,
      branchName: branchName,
    );
  }

  /// [chainBranches] are the branches of an all-branches campaign's chain, by
  /// its `retailChainId`; a chain that is not there yet is asked for with
  /// [needChain]. [keepNames] keeps the branches of an opened settlement.
  static BranchStock compute({
    required List<EventModel> events,
    required List<CompanyGiftModel> masterGifts,
    required List<DocumentSnapshot> txDocs,
    required List<CampaignStockSettlementModel> settlements,
    required bool isAr,
    required PortalBranchFilter? portalBranch,
    Set<String> keepNames = const {},
    Map<String, List<MapEntry<String, String>>> chainBranches = const {},
    void Function(String retailChainId)? needChain,
  }) {
    // TAG-210: a branch taken out of the campaign leaves with its empty rows.
    events = withoutEmptyRemovedBranches(
      events,
      txDocs.map((d) => d.data() as Map<String, dynamic>),
      keepNames: keepNames,
    );
    final bool branchMissing = PortalBranchFilter.missingIn(portalBranch, events);
    final bool sharedStock = portalBranch != null && events.any(PortalBranchFilter.sharesStock);
    // The gift columns stay the campaign's, also where this branch has none.
    final EventModel? singleCampaign = events.length == 1 ? events.first : null;
    var unknownBranch = 0, unknownBranchAccepted = 0;
    if (portalBranch != null) events = [for (final e in events) if (portalBranch.hasBranch(e)) portalBranch.narrow(e)];
    final isCombined = portalBranch != null || events.length > 1;

    // 1. Gather all unique canonical branches, each with its branch id
    // (TAG-156: rows and receipts are matched to a branch by id).
    final columns = BranchColumns();
    for (final event in events) {
      for (var i = 0; i < event.branchNames.length; i++) {
        columns.add(event.branchNames[i], i < event.branchIds.length ? event.branchIds[i] : '');
      }
      // All-branches campaigns list every branch of their chain, so a branch
      // that has no row yet can still be given stock.
      if (event.isAllBranches || event.branchNames.isEmpty) {
        needChain?.call(event.retailChainId);
        for (final b in chainBranches[event.retailChainId.trim()] ?? const <MapEntry<String, String>>[]) {
          columns.add(b.value, b.key);
        }
      }
    }
    for (final event in events) {
      for (final prize in event.allocatedPrizes) {
        columns.add(prize.branchName, prize.branchId);
      }
    }
    final allBranches = columns.names;
    final branchIdByName = columns.idByName;

    if (allBranches.isEmpty) {
      allBranches.add(isAr ? 'كافة الفروع / عام' : 'All Branches');
    }

    // TAG-187: each campaign's active wave starts at its own latest settlement.
    final cutoffs = CampaignStockSettlementModel.cutoffsByCampaign(settlements);
    // A receipt saved without a campaign follows the latest settlement shown.
    final DateTime? latestCutoff =
        cutoffs.isEmpty ? null : cutoffs.values.reduce((a, b) => a.isAfter(b) ? a : b);

    // Determine effective gifts for the selected campaign vs all campaigns
    final List<CompanyGiftModel> effectiveGifts;
    if (singleCampaign != null) {
      final singleEvent = singleCampaign;
      final campaignGiftKeys = <String>{};
      for (final p in singleEvent.allocatedPrizes) {
        if (p.giftId.isNotEmpty) campaignGiftKeys.add(p.giftId.toLowerCase().trim());
        if (p.name.isNotEmpty) campaignGiftKeys.add(p.name.toLowerCase().trim());
      }
      for (final r in singleEvent.promotionalRules) {
        if (r.linkedGiftId != null && r.linkedGiftId!.isNotEmpty) {
          campaignGiftKeys.add(r.linkedGiftId!.toLowerCase().trim());
        }
        for (final lg in r.linkedGifts) {
          if (lg.giftId.isNotEmpty) campaignGiftKeys.add(lg.giftId.toLowerCase().trim());
          if (lg.giftName.isNotEmpty) campaignGiftKeys.add(lg.giftName.toLowerCase().trim());
        }
        // Tier reward options are what the claim actually draws from.
        for (final o in r.rewardOptions) {
          if (o.giftId.isNotEmpty) campaignGiftKeys.add(o.giftId.toLowerCase().trim());
          if (o.giftName.isNotEmpty) campaignGiftKeys.add(o.giftName.toLowerCase().trim());
        }
      }

      if (campaignGiftKeys.isNotEmpty) {
        final matched = masterGifts.where((g) {
          final gId = g.id.toLowerCase().trim();
          final gName = g.giftName.toLowerCase().trim();
          return campaignGiftKeys.contains(gId) || campaignGiftKeys.contains(gName);
        }).toList();

        effectiveGifts = matched.isNotEmpty ? matched : masterGifts;
      } else {
        effectiveGifts = masterGifts;
      }
    } else {
      effectiveGifts = masterGifts;
    }

    // Claims per campaign and branch: campaign id -> branchName -> tally. A
    // receipt saved without a campaign belongs to the campaign shown; in the
    // combined view it goes under '' and is counted once.
    final Map<String, Map<String, BranchClaimTally>> claimTallies = {};
    for (final doc in txDocs) {
      final data = doc.data() as Map<String, dynamic>;
      final docCampId = CampaignStockSettlementModel.campaignIdOf(data);

      // Strictly isolate transactions to the active campaign when scoped
      if (singleCampaign != null) {
        final targetCampId = singleCampaign.id;
        if (docCampId.isNotEmpty && docCampId != targetCampId) {
          continue; // Belongs to another campaign of the same brand
        }
      }

      // Filter out transactions created on or before their campaign's settlement
      final DateTime? activeWaveCutoff = docCampId.isEmpty ? latestCutoff : cutoffs[docCampId];
      if (activeWaveCutoff != null) {
        DateTime? docDate;
        if (data['timestamp'] is Timestamp) {
          docDate = (data['timestamp'] as Timestamp).toDate();
        } else if (data['created_at'] is Timestamp) {
          docDate = (data['created_at'] as Timestamp).toDate();
        } else if (data['createdAt'] is Timestamp) {
          docDate = (data['createdAt'] as Timestamp).toDate();
        } else if (data['timestamp'] is String) {
          docDate = DateTime.tryParse(data['timestamp']);
        }
        if (docDate != null && !docDate.isAfter(activeWaveCutoff)) {
          // This receipt belongs to an archived previous settlement wave, skip it for the active wave
          continue;
        }
      }

      final String? matchedBranch;
      if (portalBranch != null) {
        final receiptBranch = portalBranch.index.branchOf(data);
        if (receiptBranch == null) {
          unknownBranch++;
          if (data['status'] == 'accepted' || data['is_valid'] == true) unknownBranchAccepted++;
        }
        if (receiptBranch == null || !receiptBranch.isSame(portalBranch.branch)) continue;
        matchedBranch = portalBranch.branch.name;
      } else {
        final rawBranch = (data['canonical_branch'] ?? data['branch_detected'] ?? data['branch_name'] ?? data['branchName'] ?? data['branch'] ?? '').toString().trim();
        final rawBranchId = (data['branch_id'] ?? data['branchId'] ?? '').toString().trim();
        if (rawBranch.isEmpty && rawBranchId.isEmpty) continue;

        // TAG-156: the receipt's branch id first, then the one branch whose
        // name the receipt names. No partial name match.
        matchedBranch = columns.shownNameOf(id: rawBranchId, name: rawBranch);
      }
      if (matchedBranch == null) continue;

      final branchTally = claimTallies
          .putIfAbsent(isCombined ? docCampId : events.firstOrNull?.id ?? '', () => {})
          .putIfAbsent(matchedBranch, () => BranchClaimTally());

      void addGift(Map<dynamic, dynamic> map) {
        final gift = ReceiptGift.fromMap(map);
        branchTally.addEntry(
          giftId: gift.id,
          giftName: gift.name,
          qty: gift.quantity,
          isVoucher: gift.isVoucher,
          unitValue: gift.unitValue,
        );
      }

      // 1. claimed_gifts
      final claimedGifts = (data['claimed_gifts'] as List?) ?? [];
      if (claimedGifts.isNotEmpty) {
        for (final cg in claimedGifts) {
          if (cg is Map) {
            addGift(cg);
          }
        }
      } else {
        // 2. linkedGifts
        final linked = (data['linkedGifts'] ?? data['linked_gifts'] as List?) ?? [];
        if (linked.isNotEmpty) {
          for (final lg in linked) {
            if (lg is Map) {
              addGift(lg);
            }
          }
        }

        // 3. prizes_won (List)
        final prizesWon = (data['prizes_won'] as List?) ?? [];
        for (final p in prizesWon) {
          final pName = p.toString().trim().toLowerCase();
          if (pName.isNotEmpty) {
            branchTally.addLegacyKey(pName, 1);
          }
        }

        // 4. prize_won (String)
        final prizeWon = (data['prize_won'] ?? data['prizeName'] ?? '').toString().trim().toLowerCase();
        if (prizeWon.isNotEmpty && prizeWon != 'null' && prizeWon != 'لم يفز') {
          branchTally.addLegacyKey(prizeWon, 1);
        }

        // 5. voucher_value
        final vVal = (data['voucher_value'] ?? data['voucherValue'] as num?)?.toDouble() ?? 0.0;
        if (vVal > 0) {
          final vKey = 'voucher_${vVal.toInt()}';
          branchTally.addLegacyKey(vKey, 1);
        }
      }
    }

    final knownGiftIds = {for (final g in effectiveGifts) if (g.id.trim().isNotEmpty) g.id};
    final knownGiftNames = {for (final g in effectiveGifts) if (g.giftName.trim().isNotEmpty) g.giftName};

    final voucherGiftByValue = <double, String>{};
    for (final g in effectiveGifts) {
      if (g.isVoucher && g.unitValue > 0) {
        voucherGiftByValue.putIfAbsent(g.unitValue, () => g.id.trim().isNotEmpty ? g.id : g.giftName);
      }
    }

    // Each claimed gift counts once: by giftId, or by name for entries
    // saved without one (older app versions).
    int claimedOf(String campaignId, String branchName, CompanyGiftModel gift) =>
        claimTallies[campaignId]?[branchName]?.claimedFor(
          giftId: gift.id,
          giftName: gift.giftName,
          isVoucher: gift.isVoucher,
          unitValue: gift.unitValue,
          knownGiftIds: knownGiftIds,
          knownGiftNames: knownGiftNames,
          voucherGiftByValue: voucherGiftByValue,
        ) ??
        0;

    final cells = <StockCell>[];
    for (final event in events) {
      for (final branchName in allBranches) {
        final branchId = branchIdByName[branchName] ?? '';
        final isGeneral = branchName == (isAr ? 'كافة الفروع / عام' : 'All Branches');
        // The branch's rows are the same for every gift.
        final rows = [
          for (final p in event.allocatedPrizes)
            if (rowIsBranch(p, branchName, branchId) || (isGeneral && p.branchName.trim().isEmpty)) p,
        ];
        for (final gift in effectiveGifts) {
          final normGiftName = gift.giftName.trim().toLowerCase();
          final normGiftId = gift.id.trim().toLowerCase();
          final matchedPrize = rows
              .where((p) =>
                  p.name.trim().toLowerCase() == normGiftName ||
                  (normGiftId.isNotEmpty && p.giftId.trim().toLowerCase() == normGiftId))
              .firstOrNull;
          cells.add((
            eventId: event.id,
            branchName: branchName,
            giftKey: gift.id.isNotEmpty ? gift.id : gift.giftName,
            allocated: matchedPrize?.allocatedQuantity ?? 0,
            claimed: claimedOf(event.id, branchName, gift),
            storedRemaining: CampaignStockIntegrity.storedRemaining(
              prizes: rows,
              giftId: gift.id,
              giftName: gift.giftName,
              branchMatches: (_) => true,
            ),
          ));
        }
      }
    }
    if (isCombined) {
      for (final branchName in allBranches) {
        for (final gift in effectiveGifts) {
          final unassigned = claimedOf('', branchName, gift);
          if (unassigned == 0) continue;
          cells.add((
            eventId: '',
            branchName: branchName,
            giftKey: gift.id.isNotEmpty ? gift.id : gift.giftName,
            allocated: 0,
            claimed: unassigned,
            storedRemaining: null,
          ));
        }
      }
    }

    return (
      events: events,
      isCombined: isCombined,
      branchMissing: branchMissing,
      sharedStock: sharedStock,
      unknownBranch: unknownBranch,
      unknownBranchAccepted: unknownBranchAccepted,
      allBranches: allBranches,
      branchIdByName: branchIdByName,
      effectiveGifts: effectiveGifts,
      cells: cells,
    );
  }
}
