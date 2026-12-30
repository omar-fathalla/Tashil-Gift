import '../../admin/domain/company_gift_model.dart';
import '../../admin/domain/event_model.dart';
import 'portal_branch_filter.dart';
import 'receipt_gift.dart';
import 'removed_branches.dart';
import 'unique_branch_names.dart';
import 'voucher_text.dart';

/// Data structure representing a single voucher denomination (e.g. 25 EGP, 50 EGP)
class VoucherDenominationStats {
  final double denomination;
  final String label;
  int allocatedCount = 0;
  int claimedCount = 0;
  int remainingCount = 0;
  int masterTotalCount = 0;
  int masterAvailableCount = 0;

  final Map<String, int> branchAllocatedMap = {};
  final Map<String, int> branchClaimedMap = {};
  final Map<String, int> branchRemainingMap = {};

  VoucherDenominationStats({
    required this.denomination,
    required this.label,
    this.allocatedCount = 0,
    this.claimedCount = 0,
    this.remainingCount = 0,
    this.masterTotalCount = 0,
    this.masterAvailableCount = 0,
    Map<String, int>? branchAllocatedMap,
    Map<String, int>? branchClaimedMap,
    Map<String, int>? branchRemainingMap,
  }) {
    if (branchAllocatedMap != null) this.branchAllocatedMap.addAll(branchAllocatedMap);
    if (branchClaimedMap != null) this.branchClaimedMap.addAll(branchClaimedMap);
    if (branchRemainingMap != null) this.branchRemainingMap.addAll(branchRemainingMap);
  }

  double get totalBudget => allocatedCount * denomination;
  double get claimedValue => claimedCount * denomination;
  double get remainingValue => remainingCount * denomination;
  double get masterTotalBudget => masterTotalCount * denomination;
  double get masterAvailableBudget => masterAvailableCount * denomination;

  double get depletionRate => allocatedCount > 0
      ? (claimedCount / allocatedCount).clamp(0.0, 1.0)
      : 0.0;
}

/// Aggregated Voucher Metrics across active filters (all branches or single branch, all events or single event)
class AggregatedVoucherMetrics {
  final int totalUnitsAllocated;
  final int totalUnitsClaimed;
  final int totalUnitsRemaining;
  final double totalBudgetEgp;
  final double totalClaimedEgp;
  final double totalRemainingEgp;
  final List<VoucherDenominationStats> denominations;
  final Map<String, Map<double, VoucherDenominationStats>> branchDenominationsMap;
  final Map<String, int> branchTotalVoucherUnits;
  final Map<String, double> branchTotalVoucherBudget;
  final Map<String, int> branchClaimedVoucherUnits;
  final Map<String, int> branchRemainingVoucherUnits;

  AggregatedVoucherMetrics({
    required this.totalUnitsAllocated,
    required this.totalUnitsClaimed,
    required this.totalUnitsRemaining,
    required this.totalBudgetEgp,
    required this.totalClaimedEgp,
    required this.totalRemainingEgp,
    required this.denominations,
    required this.branchDenominationsMap,
    required this.branchTotalVoucherUnits,
    required this.branchTotalVoucherBudget,
    required this.branchClaimedVoucherUnits,
    required this.branchRemainingVoucherUnits,
  });

  double get depletionRate => totalBudgetEgp > 0
      ? (totalClaimedEgp / totalBudgetEgp).clamp(0.0, 1.0)
      : (totalUnitsAllocated > 0
          ? (totalUnitsClaimed / totalUnitsAllocated).clamp(0.0, 1.0)
          : 0.0);
}

/// What the vouchers page shows.
typedef VoucherNumbers<T> = ({
  List<EventModel> companyEvents,
  List<T> txDocs,
  Set<String> distinctBranches,
  AggregatedVoucherMetrics metrics,
  bool branchMissing,
  bool sharedStock,
  int unknownBranch,
  int unknownBranchAccepted,
});

/// The numbers of the vouchers page: per value and per branch. The web portal
/// and the product company's phone screens (TAG-326) both read them from here.
abstract final class VoucherReport {
  static bool isVoucherText(String text) {
    final clean = text.toLowerCase().trim();
    return clean.contains('قسيمة') ||
        clean.contains('قسائم') ||
        clean.contains('فوتشر') ||
        clean.contains('فواتشر') ||
        clean.contains('فاوتشر') ||
        clean.contains('voucher') ||
        clean.contains('كوبون') ||
        clean.contains('coupon') ||
        clean.contains('مشتريات') ||
        clean.contains('shopping');
  }

  static double denominationOf(String giftName, double rawUnitValue) =>
      rawUnitValue > 0 ? rawUnitValue : VoucherText.valueIn(giftName);

  static CompanyGiftModel? masterGiftOf(AllocatedPrize prize, List<CompanyGiftModel> masterGifts) {
    if (masterGifts.isEmpty) return null;

    if (prize.giftId.isNotEmpty) {
      final byId = masterGifts.where((g) => g.id == prize.giftId);
      if (byId.isNotEmpty) return byId.first;
    }

    final pName = prize.name.trim().toLowerCase();
    final byName = masterGifts.where((g) => g.giftName.trim().toLowerCase() == pName);
    if (byName.isNotEmpty) return byName.first;

    final pType = prize.giftType.trim().toLowerCase();
    final pUnitVal = prize.unitValue;
    if (pType == 'voucher' || prize.isVoucher) {
      final byVal = masterGifts.where((g) =>
          (g.giftType == 'voucher' || g.isVoucher) &&
          ((g.unitValue - pUnitVal).abs() < 0.01 || denominationOf(g.giftName, g.unitValue) == pUnitVal));
      if (byVal.isNotEmpty) return byVal.first;
    }

    return null;
  }

  /// How many vouchers of one kind a receipt gave.
  ///
  /// The receipt can name its gift in several fields; only the first one that
  /// is filled counts, so one voucher is never counted twice. `voucher_value`
  /// counts only when no other field names a voucher of any value (TAG-197).
  static int receiptVoucherCount(
    Map<String, dynamic> data, {
    required String giftName,
    required double denomination,
  }) {
    final target = giftName.trim().toLowerCase();

    bool isVoucher(String name, {bool voucher = false}) =>
        voucher || isVoucherText(name);

    int count(String rawName, {num? unitValue, bool voucher = false, num? quantity}) {
      final name = rawName.trim().toLowerCase();
      if (!isVoucher(name, voucher: voucher)) return 0;
      final value = denominationOf(name, unitValue?.toDouble() ?? 0.0);
      final same = value > 0 && denomination > 0
          ? (value - denomination).abs() < 0.01
          : name.isNotEmpty && name == target;
      return same ? (quantity ?? 1).toInt() : 0;
    }

    List<ReceiptGift> read(Object? raw) =>
        [for (final g in ((raw as List?) ?? const []).whereType<Map>()) ReceiptGift.fromMap(g)];
    int countGifts(List<ReceiptGift> gifts) {
      var n = 0;
      for (final g in gifts) {
        n += count(g.name, unitValue: g.unitValue, voucher: g.isVoucher, quantity: g.quantity);
      }
      return n;
    }

    final claimed = read(data['claimed_gifts']);
    final linked = read(data['linkedGifts'] ?? data['linked_gifts']);
    final won = [for (final p in (data['prizes_won'] as List?) ?? const []) '$p'.trim()]..removeWhere((p) => p.isEmpty);
    final single = (data['prize_won'] ?? data['prizeName'] ?? '').toString().trim();

    final anyVoucher = [...claimed, ...linked].any((g) => isVoucher(g.name, voucher: g.isVoucher)) ||
        [...won, single].any(isVoucher);
    if (!anyVoucher) {
      final value = ((data['voucher_value'] ?? data['voucherValue']) as num?)?.toDouble() ?? 0.0;
      return value > 0 && (value - denomination).abs() < 0.01 ? 1 : 0;
    }
    if (claimed.isNotEmpty) return countGifts(claimed);
    if (linked.isNotEmpty) return countGifts(linked);
    if (won.isNotEmpty) return won.fold(0, (n, p) => n + count(p));
    return count(single);
  }

  /// [dataOf] reads one of [txDocs]: a receipt, or a ready total shaped like one
  /// (`DailySummaryRow.asReceipt`).
  static VoucherNumbers<T> compute<T>({
    required String? eventId,
    required PortalBranchFilter? portalBranch,
    required PortalBranchIndex? sharedIndex,
    String? selectedBranch,
    required List<EventModel> companyEvents,
    required List<CompanyGiftModel> masterGifts,
    required List<T> txDocs,
    required Map<String, dynamic> Function(T doc) dataOf,
    required bool isAr,
  }) {
    // TAG-195: the branch comes from the shared index, never from part of a name.
    final branchIndex = sharedIndex ?? PortalBranchIndex.build(companyEvents);
    // Before the campaign filter, so a branch keeps its name in every campaign.
    if (portalBranch == null) companyEvents = withUniqueBranchNames(companyEvents);
    companyEvents = withoutEmptyRemovedBranches(
      companyEvents,
      txDocs.map(dataOf),
    );
    var filteredEvents = companyEvents.where((e) {
      if (eventId == null || eventId.isEmpty) return true;
      return e.id == eventId;
    }).toList();
    final bool branchMissing = PortalBranchFilter.missingIn(portalBranch, filteredEvents);
    final bool sharedStock = portalBranch != null && filteredEvents.any(PortalBranchFilter.sharesStock);
    var unknownBranch = 0, unknownBranchAccepted = 0;
    if (portalBranch != null) {
      final split = portalBranch.splitBy(txDocs.where((d) {
        final data = dataOf(d);
        final id = (data['campaignId'] ?? data['event_id'] ?? data['eventId'] ?? '').toString();
        return id.isEmpty || filteredEvents.any((e) => e.id == id);
      }), dataOf);
      txDocs = split.mine;
      unknownBranch = split.unknown;
      unknownBranchAccepted = split.unknownAccepted;
      filteredEvents = filteredEvents.where(portalBranch.hasBranch).map(portalBranch.narrow).toList();
    }

    // Extract all distinct branches across the company's events
    final Set<String> distinctBranches = {};
    for (final ev in companyEvents) {
      for (final p in ev.allocatedPrizes) {
        if (p.branchName.trim().isNotEmpty) {
          distinctBranches.add(p.branchName.trim());
        }
      }
      for (final b in ev.branchNames) {
        if (b.trim().isNotEmpty) {
          distinctBranches.add(b.trim());
        }
      }
    }
    if (portalBranch != null) {
      distinctBranches
        ..clear()
        ..add(portalBranch.branch.name);
    }

    final receipts = [
      for (final d in txDocs)
        if (dataOf(d) case final data when ReceiptGift.wasGiven(data)) data,
    ];
    final receiptBranches = portalBranch != null ? const [] : [for (final r in receipts) branchIndex.branchOf(r)];

    int getReconciledClaimed(
      String giftName,
      int rawClaimed,
      String branchName,
      String branchId,
      EventModel event,
      double unitValue,
    ) {
      int count = 0;
      for (var i = 0; i < receipts.length; i++) {
        final data = receipts[i];
        final txEventId = (data['campaignId'] ?? data['event_id'] ?? data['eventId'] ?? '').toString();
        if (txEventId.isNotEmpty && txEventId != event.id) continue;
        if (portalBranch == null &&
            !PortalBranchIndex.isRowReceipt(
              receiptBranches[i],
              event,
              rowBranchId: branchId,
              rowBranchName: branchName,
            )) {
          continue;
        }
        count += receiptVoucherCount(data, giftName: giftName, denomination: unitValue);
      }
      return count > rawClaimed ? count : rawClaimed;
    }

    final voucherMetrics = _metrics(
      filteredEvents: filteredEvents,
      masterGifts: masterGifts,
      selectedBranch: selectedBranch,
      getReconciledClaimed: getReconciledClaimed,
      isAr: isAr,
    );

    return (
      companyEvents: companyEvents,
      txDocs: txDocs,
      distinctBranches: distinctBranches,
      metrics: voucherMetrics,
      branchMissing: branchMissing,
      sharedStock: sharedStock,
      unknownBranch: unknownBranch,
      unknownBranchAccepted: unknownBranchAccepted,
    );
  }

  static AggregatedVoucherMetrics _metrics({
    required List<EventModel> filteredEvents,
    required List<CompanyGiftModel> masterGifts,
    required String? selectedBranch,
    required int Function(
      String giftName,
      int rawClaimed,
      String branchName,
      String branchId,
      EventModel event,
      double unitValue,
    ) getReconciledClaimed,
    required bool isAr,
  }) {
    final Map<double, VoucherDenominationStats> denominationMap = {};
    final Map<String, Map<double, VoucherDenominationStats>> branchDenominationsMap = {};
    final Map<String, int> branchTotalVoucherUnits = {};
    final Map<String, double> branchTotalVoucherBudget = {};
    final Map<String, int> branchClaimedVoucherUnits = {};
    final Map<String, int> branchRemainingVoucherUnits = {};

    int totalUnitsAllocated = 0;
    int totalUnitsClaimed = 0;
    int totalUnitsRemaining = 0;
    double totalBudgetEgp = 0.0;
    double totalClaimedEgp = 0.0;
    double totalRemainingEgp = 0.0;

    // 1. Discover all voucher denominations and master stock from master inventory
    for (final mg in masterGifts) {
      final isMgVoucher = mg.giftType == 'voucher' || mg.isVoucher || isVoucherText(mg.giftName);
      if (isMgVoucher) {
        final d = denominationOf(mg.giftName, mg.unitValue);
        if (d > 0) {
          final stats = denominationMap.putIfAbsent(
            d,
            () => VoucherDenominationStats(
              denomination: d,
              label: d == d.roundToDouble() ? '${d.toInt()} ج.م' : '$d ج.م',
            ),
          );
          stats.masterTotalCount += mg.totalQuantity;
          stats.masterAvailableCount += mg.availableQuantity;
        }
      }
    }

    // 2. Aggregate allocations, claims, remaining, and branch allocations from events
    for (final event in filteredEvents) {
      final hasBranchAllocations = event.allocatedPrizes.any((p) =>
          p.branchName.trim().isNotEmpty || p.branchId.trim().isNotEmpty);

      for (final prize in event.allocatedPrizes) {
        final matchingMasterGift = masterGiftOf(prize, masterGifts);
        if (masterGifts.isNotEmpty && matchingMasterGift == null) {
          continue;
        }

        final isVoucher = (matchingMasterGift?.giftType == 'voucher') ||
            (prize.giftType == 'voucher') ||
            (matchingMasterGift?.isVoucher == true) ||
            prize.isVoucher ||
            isVoucherText(prize.name) ||
            (matchingMasterGift != null && isVoucherText(matchingMasterGift.giftName));

        if (!isVoucher) continue;

        // If the campaign has branch-specific allocations, skip ghost/unassigned allocations
        // that have no branchName or branchId so they don't artificially inflate total cards
        if (hasBranchAllocations && prize.branchName.trim().isEmpty && prize.branchId.trim().isEmpty) {
          continue;
        }

        final rawVal = (matchingMasterGift?.giftType == 'voucher' ? matchingMasterGift?.unitValue : null) ??
            (prize.giftType == 'voucher' ? prize.unitValue : 0.0);
        final denom = denominationOf(
          matchingMasterGift?.giftName ?? prize.name,
          rawVal,
        );

        if (denom <= 0) continue;

        final branchKey = prize.branchName.isNotEmpty
            ? prize.branchName.trim()
            : (prize.branchId.isNotEmpty ? prize.branchId : (isAr ? 'الفرع الرئيسي' : 'Main Branch'));

        final branchAllocated = prize.allocatedQuantity;
        final rawBranchRemaining = prize.remainingQuantity.clamp(0, prize.allocatedQuantity);
        final rawBranchClaimed = (prize.allocatedQuantity - rawBranchRemaining).clamp(0, prize.allocatedQuantity);
        final txBranchClaimed = getReconciledClaimed(
          matchingMasterGift?.giftName ?? prize.name,
          rawBranchClaimed,
          prize.branchName,
          prize.branchId,
          event,
          denom,
        );
        // Never above the allocation, so allocated = claimed + remaining.
        final branchClaimed = txBranchClaimed.clamp(rawBranchClaimed, prize.allocatedQuantity);
        final branchRemaining = (prize.allocatedQuantity - branchClaimed).clamp(0, prize.allocatedQuantity);

        if (branchKey.isNotEmpty) {
          branchTotalVoucherUnits[branchKey] = (branchTotalVoucherUnits[branchKey] ?? 0) + branchAllocated;
          branchTotalVoucherBudget[branchKey] = (branchTotalVoucherBudget[branchKey] ?? 0.0) + (branchAllocated * denom);
          branchClaimedVoucherUnits[branchKey] = (branchClaimedVoucherUnits[branchKey] ?? 0) + branchClaimed;
          branchRemainingVoucherUnits[branchKey] = (branchRemainingVoucherUnits[branchKey] ?? 0) + branchRemaining;

          branchDenominationsMap.putIfAbsent(branchKey, () => {});
          final branchDenomStats = branchDenominationsMap[branchKey]!.putIfAbsent(
            denom,
            () => VoucherDenominationStats(
              denomination: denom,
              label: denom == denom.roundToDouble() ? '${denom.toInt()} ج.م' : '$denom ج.م',
            ),
          );
          branchDenomStats.allocatedCount += branchAllocated;
          branchDenomStats.claimedCount += branchClaimed;
          branchDenomStats.remainingCount += branchRemaining;
        }

        final denomStats = denominationMap.putIfAbsent(
          denom,
          () => VoucherDenominationStats(
            denomination: denom,
            label: denom == denom.roundToDouble() ? '${denom.toInt()} ج.م' : '$denom ج.م',
          ),
        );
        denomStats.allocatedCount += branchAllocated;
        denomStats.claimedCount += branchClaimed;
        denomStats.remainingCount += branchRemaining;
        if (branchKey.isNotEmpty) {
          denomStats.branchAllocatedMap[branchKey] = (denomStats.branchAllocatedMap[branchKey] ?? 0) + branchAllocated;
          denomStats.branchClaimedMap[branchKey] = (denomStats.branchClaimedMap[branchKey] ?? 0) + branchClaimed;
          denomStats.branchRemainingMap[branchKey] = (denomStats.branchRemainingMap[branchKey] ?? 0) + branchRemaining;
        }

        if (selectedBranch != null && selectedBranch.isNotEmpty) {
          if (prize.branchName.trim() != selectedBranch && prize.branchId.trim() != selectedBranch) {
            continue;
          }
        }

        totalUnitsAllocated += branchAllocated;
        totalUnitsClaimed += branchClaimed;
        totalUnitsRemaining += branchRemaining;

        totalBudgetEgp += (branchAllocated * denom);
        totalClaimedEgp += (branchClaimed * denom);
        totalRemainingEgp += (branchRemaining * denom);
      }
    }

    final sortedDenominations = denominationMap.values.toList()
      ..sort((a, b) => a.denomination.compareTo(b.denomination));

    return AggregatedVoucherMetrics(
      totalUnitsAllocated: totalUnitsAllocated,
      totalUnitsClaimed: totalUnitsClaimed,
      totalUnitsRemaining: totalUnitsRemaining,
      totalBudgetEgp: totalBudgetEgp,
      totalClaimedEgp: totalClaimedEgp,
      totalRemainingEgp: totalRemainingEgp,
      denominations: sortedDenominations,
      branchDenominationsMap: branchDenominationsMap,
      branchTotalVoucherUnits: branchTotalVoucherUnits,
      branchTotalVoucherBudget: branchTotalVoucherBudget,
      branchClaimedVoucherUnits: branchClaimedVoucherUnits,
      branchRemainingVoucherUnits: branchRemainingVoucherUnits,
    );
  }
}
