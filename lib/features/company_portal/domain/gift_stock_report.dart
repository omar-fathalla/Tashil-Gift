import 'package:cloud_firestore/cloud_firestore.dart';

import '../../admin/domain/company_gift_model.dart';
import '../../admin/domain/event_model.dart';
import 'given_gifts.dart';
import 'portal_branch_filter.dart';
import 'receipt_gift.dart';
import 'removed_branches.dart';
import 'unique_branch_names.dart';
import 'voucher_text.dart';


/// Data structure representing aggregated prize stock metrics across events & branches
class AggregatedGiftStock {
  final String giftId;
  final String giftName;
  final String sku;
  final int totalAllocated;
  final int totalClaimed;
  final int totalRemaining;
  final Map<String, int> branchRemainingMap; // branchName -> remaining
  final Map<String, int> branchAllocatedMap; // branchName -> allocated
  final List<String> eventNames;
  final String giftType;
  final double unitValue;

  AggregatedGiftStock({
    required this.giftId,
    required this.giftName,
    this.sku = '',
    required this.totalAllocated,
    required this.totalClaimed,
    required this.totalRemaining,
    required this.branchRemainingMap,
    required this.branchAllocatedMap,
    required this.eventNames,
    this.giftType = 'product',
    this.unitValue = 0.0,
  });

  bool get isVoucher {
    if (giftType == 'voucher') return true;
    if (giftType == 'product') return false;
    final clean = giftName.toLowerCase();
    return unitValue > 0 &&
        (clean.contains('فواتشر') ||
            clean.contains('فاوتشر') ||
            clean.contains('فوتشر') ||
            clean.contains('قسيمة') ||
            clean.contains('قسائم') ||
            clean.contains('كارت مشتريات') ||
            clean.contains('كوبون') ||
            clean.contains('voucher') ||
            clean.contains('coupon'));
  }

  double get totalMonetaryBudget => isVoucher ? (totalAllocated * unitValue) : 0.0;
  double get claimedMonetaryValue => isVoucher ? (totalClaimed * unitValue) : 0.0;
  double get remainingMonetaryValue => isVoucher ? (totalRemaining * unitValue) : 0.0;

  double get depletionRate => totalAllocated > 0
      ? (totalClaimed / totalAllocated).clamp(0.0, 1.0)
      : 0.0;

  bool get isOutOfStock => totalRemaining <= 0;
  bool get isLowStock => !isOutOfStock && (totalRemaining <= 5 || (totalAllocated > 0 && totalRemaining / totalAllocated < 0.20));
  bool get isHealthy => !isOutOfStock && !isLowStock;
}

/// What the gift stock page shows.
typedef GiftStockNumbers<T> = ({
  /// The company's campaigns, whatever the picked branch is.
  List<EventModel> allEvents,

  /// The campaigns on the page, cut to the picked branch.
  List<EventModel> filteredEvents,
  List<T> receipts,

  /// Every gift of the company, with a gift that has no stock too.
  List<AggregatedGiftStock> gifts,
  /// Every branch of the company's campaigns, for the branch picker.
  Set<String> branches,

  /// The branches of the campaigns and the branch on the page.
  int coveredBranches,
  bool branchMissing,
  bool sharedStock,
  int unknownBranch,
  int unknownBranchAccepted,
  CompanyGiftModel? Function(AllocatedPrize prize) masterOf,
  ClaimedGifts claimedOf,
});

typedef ClaimedGifts = int Function(
  String giftId,
  String giftName,
  int rawClaimed,
  String branchName,
  String branchId,
  EventModel event,
  double unitValue,
  bool isVoucher,
);

/// The numbers of the gift stock page: allocated, handed out and left, per
/// gift. The web portal and the product company's phone screens (TAG-326) both
/// read them from here, so they can never differ.
abstract final class GiftStockReport {
  static String normalizeKey(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9')
        .replaceAll('\u0640', '')
        // `\w` is ASCII only: the Arabic letters must be named to be kept.
        .replaceAll(RegExp(r'[^\w\s\u0621-\u064A\u066E-\u06D3]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static double denominationOf(String name, double rawUnitValue, {String giftType = 'product'}) {
    // If explicitly product and name has no voucher words, denomination is strictly 0.0
    if (giftType == 'product' && !VoucherText.isVoucher(name)) return 0.0;

    // If unit value is explicitly passed and item is a voucher
    if (rawUnitValue > 0 && (giftType == 'voucher' || VoucherText.isVoucher(name))) {
      return rawUnitValue;
    }

    // Only extract denomination from text if it is explicitly a voucher text
    if (!VoucherText.isVoucher(name)) return 0.0;

    return VoucherText.valueIn(name);
  }

  static CompanyGiftModel? masterGiftOf(
    AllocatedPrize prize,
    List<CompanyGiftModel> masterGifts,
  ) {
    if (masterGifts.isEmpty) return null;

    // 1. Direct ID Match
    if (prize.giftId.isNotEmpty) {
      final direct = masterGifts.where((mg) => mg.id == prize.giftId).firstOrNull;
      if (direct != null) return direct;
    }

    final pNameNorm = normalizeKey(prize.name);
    final pIsVoucher = prize.giftType == 'voucher' || prize.isVoucher || VoucherText.isVoucher(prize.name);
    final pDenom = denominationOf(prize.name, prize.unitValue, giftType: prize.giftType);

    // 2. Exact Normalized Name Match
    final exactName = pNameNorm.isEmpty
        ? null
        : masterGifts.where((mg) => normalizeKey(mg.giftName) == pNameNorm).firstOrNull;
    if (exactName != null) return exactName;

    // 3. For Vouchers: Match by EXACT denomination & voucher status
    if (pIsVoucher && pDenom > 0) {
      final denomMatch = masterGifts.where((mg) {
        final mgIsVoucher = mg.giftType == 'voucher' || mg.isVoucher || VoucherText.isVoucher(mg.giftName);
        if (!mgIsVoucher) return false;
        final mgDenom = denominationOf(mg.giftName, mg.unitValue, giftType: mg.giftType);
        return mgDenom == pDenom;
      }).firstOrNull;
      if (denomMatch != null) return denomMatch;
    }

    // 4. For Physical Products: Match by normalized name and ensure volume numbers don't conflict
    if (!pIsVoucher) {
      final productMatch = masterGifts.where((mg) {
        final mgIsVoucher = mg.giftType == 'voucher' || mg.isVoucher || VoucherText.isVoucher(mg.giftName);
        if (mgIsVoucher) return false;
        final mgNameNorm = normalizeKey(mg.giftName);
        if (mgNameNorm == pNameNorm) return true;
        // Verify numbers/volumes (e.g., 250 ml vs 90 ml) do not conflict
        final pNums = RegExp(r'\d+').allMatches(pNameNorm).map((m) => m.group(0)).toList();
        final mgNums = RegExp(r'\d+').allMatches(mgNameNorm).map((m) => m.group(0)).toList();
        if (pNums.isNotEmpty && mgNums.isNotEmpty && pNums.first != mgNums.first) {
          return false;
        }
        return (mgNameNorm.isNotEmpty && pNameNorm.isNotEmpty &&
            (mgNameNorm.contains(pNameNorm) || pNameNorm.contains(mgNameNorm)));
      }).firstOrNull;
      if (productMatch != null) return productMatch;
    }

    return null;
  }

  static bool matches(AllocatedPrize prize, ReceiptGift gift) {
    if (gift.id.isNotEmpty && gift.id.toLowerCase() == prize.giftId.trim().toLowerCase()) {
      return true;
    }

    final gName = gift.name;
    final normG = normalizeKey(gName);
    final normP = normalizeKey(prize.name);

    if (normG.isNotEmpty && normG == normP) {
      return true;
    }

    final cgIsVoucher = gift.isVoucher || VoucherText.isVoucher(gName);
    final cgVal = cgIsVoucher ? denominationOf(gName, gift.unitValue, giftType: 'voucher') : gift.unitValue;

    // Strict voucher denomination matching
    if (prize.isVoucher && cgIsVoucher && prize.unitValue > 0 && cgVal > 0) {
      if (prize.unitValue.toInt() == cgVal.toInt()) {
        return true;
      }
    }

    // The same brand under two spellings, only at the same size.
    bool sameBrand(List<String> names) => names.any(normP.contains) && names.any(normG.contains);
    if (sameBrand(const ['كلير', 'clear']) || sameBrand(const ['تريزيمي', 'تريزمي', 'tresemme'])) {
      String size(String s) => RegExp(r'\d+').allMatches(s).map((m) => m.group(0)).join('x');
      return size(normP).isNotEmpty && size(normP) == size(normG);
    }

    return false;
  }

  /// The receipts of this company or of one of its [events].
  static List<QueryDocumentSnapshot> receiptsOf(
    List<QueryDocumentSnapshot> docs, {
    required String slug,
    required List<EventModel> events,
  }) {
    final companyEventIds = events.map((e) => e.id).toSet();
    final targetCompAr = events.isNotEmpty ? events.first.targetCompany.trim() : '';
    return docs.where((doc) {
      final data = doc.data() as Map<String, dynamic>? ?? {};
      final tSlug = (data['companySlug'] ?? data['company_slug'] ?? '').toString().trim();
      if (slug.isNotEmpty && tSlug.isNotEmpty && tSlug.toLowerCase() == slug.toLowerCase()) {
        return true;
      }
      final tComp = (data['targetCompany'] ?? data['target_company'] ?? '').toString().trim();
      if (targetCompAr.isNotEmpty && tComp.isNotEmpty && tComp == targetCompAr) {
        return true;
      }
      final tEventId = (data['campaignId'] ?? data['event_id'] ?? data['campaign_id'] ?? '').toString().trim();
      if (tEventId.isNotEmpty && companyEventIds.contains(tEventId)) {
        return true;
      }
      return false;
    }).toList();
  }

  /// [dataOf] reads one of [transactionDocs]: a receipt, or a ready total shaped
  /// like one (`DailySummaryRow.asReceipt`).
  static GiftStockNumbers<T> compute<T>({
    required List<EventModel> companyEvents,
    required List<CompanyGiftModel> masterGifts,
    required List<T> transactionDocs,
    required Map<String, dynamic> Function(T doc) dataOf,
    required String? eventId,
    required PortalBranchFilter? portalBranch,
    required PortalBranchIndex? sharedIndex,
    required bool isAr,
    String? selectedBranch,
  }) {
    // TAG-195: the branch comes from the shared index, never from part of a name.
    final branchIndex = sharedIndex ?? PortalBranchIndex.build(companyEvents);
    if (portalBranch == null) companyEvents = withUniqueBranchNames(companyEvents);
    companyEvents = withoutEmptyRemovedBranches(
      companyEvents,
      transactionDocs.map(dataOf),
    );
    // 1. Filter events if specific event selected
    List<EventModel> filteredEvents = companyEvents;
    if (eventId != null && eventId.isNotEmpty) {
      filteredEvents =
          companyEvents.where((e) => e.id == eventId).toList();
    }
    final allCompanyEvents = companyEvents;
    final bool branchMissing = PortalBranchFilter.missingIn(portalBranch, filteredEvents);
    final bool sharedStock = portalBranch != null && filteredEvents.any(PortalBranchFilter.sharesStock);
    var unknownBranch = 0, unknownBranchAccepted = 0;
    if (portalBranch != null) {
      // The portal's branch replaces this screen's own branch filter.
      selectedBranch = null;
      final shownEvents = filteredEvents;
      final split = portalBranch.splitBy(transactionDocs.where((d) {
        final data = dataOf(d);
        final id = (data['campaignId'] ?? data['event_id'] ?? data['campaign_id'] ?? '').toString().trim();
        return id.isEmpty || shownEvents.any((e) => e.id == id);
      }), dataOf);
      transactionDocs = split.mine;
      unknownBranch = split.unknown;
      unknownBranchAccepted = split.unknownAccepted;
      filteredEvents = filteredEvents.where(portalBranch.hasBranch).map(portalBranch.narrow).toList();
      companyEvents = companyEvents.where(portalBranch.hasBranch).map(portalBranch.narrow).toList();
    }

    // 2. Build verified live claimed reconciliation function
    final given = GivenGifts(
      transactionDocs.map(dataOf),
      branchOf: portalBranch != null ? null : branchIndex.branchOf,
      matches: matches,
    );

    int getReconciledClaimed(
      String giftId,
      String giftName,
      int rawClaimed,
      String branchName,
      String branchId,
      EventModel event,
      double unitValue,
      bool isVoucher,
    ) {
      final txClaimed = given.countFor(
        event,
        AllocatedPrize(
          name: giftName,
          giftId: giftId,
          allocatedQuantity: 1,
          remainingQuantity: 1,
          unitValue: unitValue,
          giftType: (isVoucher || VoucherText.isVoucher(giftName)) ? 'voucher' : 'product',
          branchName: branchName,
          branchId: branchId,
        ),
      );
      return rawClaimed > txClaimed ? rawClaimed : txClaimed;
    }

    // Each stock row's master gift, looked up once per build.
    final masterByRow = Map<AllocatedPrize, CompanyGiftModel?>.identity();
    CompanyGiftModel? masterOf(AllocatedPrize prize) =>
        masterByRow.putIfAbsent(prize, () => masterGiftOf(prize, masterGifts));

    // 3. The branch picker lists the branches of all the campaigns; the card
    // counts those of the campaigns and the branch on the page (TAG-389).
    Set<String> branchesOf(List<EventModel> events) => {
          for (final event in events) ...[
            ...event.branchNames.map((n) => n.trim()),
            ...event.allocatedPrizes.map((p) => p.branchName.trim()),
          ],
        }..remove('');
    final distinctBranches = branchesOf(companyEvents);
    final shownBranches = branchesOf(filteredEvents);
    final int coveredBranches;
    if (selectedBranch != null && selectedBranch.isNotEmpty) {
      coveredBranches = shownBranches.contains(selectedBranch) ? 1 : 0;
    } else {
      coveredBranches = shownBranches.isNotEmpty
          ? shownBranches.length
          : (filteredEvents.isNotEmpty ? filteredEvents.length : 1);
    }

    // 4. Aggregate all prizes across filtered events & branches
    final Map<String, AggregatedGiftStock> aggregatedMap = {};

    // 4a. Initialize from master gifts so every company gift is present seamlessly
    for (final mg in masterGifts) {
      final key = mg.id.isNotEmpty ? mg.id : normalizeKey(mg.giftName);
      aggregatedMap[key] = AggregatedGiftStock(
        giftId: mg.id,
        giftName: mg.giftName,
        sku: mg.id,
        totalAllocated: 0,
        totalClaimed: 0,
        totalRemaining: 0,
        branchRemainingMap: {},
        branchAllocatedMap: {},
        eventNames: [],
        giftType: mg.giftType,
        unitValue: mg.unitValue,
      );
    }

    for (final event in filteredEvents) {
      for (final prize in event.allocatedPrizes) {
        // If master company gifts are present, ignore deleted/orphaned gifts
        final matchingMasterGift = masterOf(prize);
        if (masterGifts.isNotEmpty && matchingMasterGift == null) {
          continue; // Skip deleted/orphaned gift
        }

        // If branch filter is applied, skip prizes not in that branch
        if (selectedBranch != null && selectedBranch.isNotEmpty) {
          final prizeBranch = prize.branchName.trim();
          if (prizeBranch.isNotEmpty && prizeBranch != selectedBranch) {
            continue;
          }
        }

        final canonicalGiftName = matchingMasterGift?.giftName ?? prize.name.trim();
        final canonicalGiftId = matchingMasterGift?.id ?? (prize.giftId.isNotEmpty ? prize.giftId : canonicalGiftName);
        final canonicalGiftType = matchingMasterGift?.giftType ?? prize.giftType;
        final rawVal = canonicalGiftType == 'voucher' ? (matchingMasterGift?.unitValue ?? prize.unitValue) : 0.0;
        final canonicalUnitValue = denominationOf(
          canonicalGiftName,
          rawVal,
          giftType: canonicalGiftType,
        );
        final key = canonicalGiftId.isNotEmpty ? canonicalGiftId : normalizeKey(canonicalGiftName);
        final branchKey = prize.branchName.isNotEmpty
            ? prize.branchName.trim()
            : (prize.branchId.isNotEmpty ? prize.branchId : (isAr ? 'الفرع الرئيسي' : 'Main Branch'));

        final branchAllocated = prize.allocatedQuantity;
        final rawBranchRemaining = prize.remainingQuantity.clamp(0, prize.allocatedQuantity);
        final rawBranchClaimed = (prize.allocatedQuantity - rawBranchRemaining).clamp(0, prize.allocatedQuantity);
        final txBranchClaimed = getReconciledClaimed(
          canonicalGiftId,
          canonicalGiftName,
          rawBranchClaimed,
          prize.branchName,
          prize.branchId,
          event,
          canonicalUnitValue,
          canonicalGiftType == 'voucher',
        );
        // Never above the allocation, so allocated = claimed + remaining. Receipts
        // of a wave that was already settled can add up to more.
        final branchClaimed = txBranchClaimed.clamp(rawBranchClaimed, prize.allocatedQuantity);
        final branchRemaining = (prize.allocatedQuantity - branchClaimed).clamp(0, prize.allocatedQuantity);

        final existing = aggregatedMap[key];
        if (existing == null) {
          final branchRem = branchKey.isNotEmpty ? <String, int>{branchKey: branchRemaining} : <String, int>{};
          final branchAlloc = branchKey.isNotEmpty ? <String, int>{branchKey: branchAllocated} : <String, int>{};

          aggregatedMap[key] = AggregatedGiftStock(
            giftId: canonicalGiftId,
            giftName: canonicalGiftName,
            sku: canonicalGiftId,
            totalAllocated: branchAllocated,
            totalClaimed: branchClaimed,
            totalRemaining: branchRemaining,
            branchRemainingMap: branchRem,
            branchAllocatedMap: branchAlloc,
            eventNames: branchAllocated > 0 ? [event.eventName] : [],
            giftType: canonicalGiftType,
            unitValue: canonicalUnitValue,
          );
        } else {
          final newAllocated = existing.totalAllocated + branchAllocated;
          final newClaimed = existing.totalClaimed + branchClaimed;
          final newRemaining = existing.totalRemaining + branchRemaining;

          if (branchKey.isNotEmpty && branchAllocated > 0) {
            existing.branchRemainingMap[branchKey] =
                (existing.branchRemainingMap[branchKey] ?? 0) + branchRemaining;
            existing.branchAllocatedMap[branchKey] =
                (existing.branchAllocatedMap[branchKey] ?? 0) + branchAllocated;
          }

          if (!existing.eventNames.contains(event.eventName) && branchAllocated > 0) {
            existing.eventNames.add(event.eventName);
          }

          aggregatedMap[key] = AggregatedGiftStock(
            giftId: existing.giftId,
            giftName: existing.giftName,
            sku: existing.sku,
            totalAllocated: newAllocated,
            totalClaimed: newClaimed,
            totalRemaining: newRemaining,
            branchRemainingMap: existing.branchRemainingMap,
            branchAllocatedMap: existing.branchAllocatedMap,
            eventNames: existing.eventNames,
            giftType: existing.giftType,
            unitValue: existing.unitValue,
          );
        }
      }
    }

    return (
      allEvents: allCompanyEvents,
      filteredEvents: filteredEvents,
      receipts: transactionDocs,
      gifts: aggregatedMap.values.toList(),
      branches: distinctBranches,
      coveredBranches: coveredBranches,
      branchMissing: branchMissing,
      sharedStock: sharedStock,
      unknownBranch: unknownBranch,
      unknownBranchAccepted: unknownBranchAccepted,
      masterOf: masterOf,
      claimedOf: getReconciledClaimed,
    );
  }
}
