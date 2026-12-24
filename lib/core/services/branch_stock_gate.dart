import '../../features/admin/domain/event_model.dart';

/// TAG-152: gift-stock gate for the rep's "فحص" (scan) button.
///
/// * Before the AI reading: block the scan when the campaign has no gift
///   stock left at all (no AI call, no wheel). The receipt's branch is only
///   known after the AI reads it, so the per-branch block runs then.
/// * After the AI reading, before anything is saved or played: block when
///   the receipt's branch has no stock, and cap the chances to the units the
///   branch still holds.
///
/// Every check reads the live campaign document already in memory, so it adds
/// no network read and no delay to the scan.
class BranchStockGate {
  BranchStockGate._();

  static const String noStockMessage =
      'الفرع مفيهوش رصيد هدايا وبرجاء إدخال رصيد';

  /// Units the receipt branch may still draw from, or null when the campaign
  /// tracks no stock (legacy campaign without allocated prizes).
  ///
  /// TAG-183: with [chancesByRule] (a wheel receipt's met rules) only the
  /// gifts of those rules count, never another tier's.
  static int? remainingFor(
    EventModel? event, [
    String? branch,
    Map<PromotionalRuleItem, int> chancesByRule = const {},
  ]) => event?.remainingUnitsForRules(chancesByRule, branch);

  /// True when the scan must stop before the AI reading: every campaign that
  /// could take the receipt tracks stock and has none left. A legacy
  /// campaign (no stock rows) never blocks.
  static bool blocksBeforeScan(Iterable<EventModel> events) {
    final list = events.toList();
    if (list.isEmpty) return false;
    for (final e in list) {
      final units = e.remainingUnitsForBranch();
      if (units == null || units > 0) return false;
    }
    return true;
  }

  /// True when the receipt branch has no stock left (after the AI reading).
  static bool blocksBranch(
    EventModel? event,
    String? branch, [
    Map<PromotionalRuleItem, int> chancesByRule = const {},
  ]) {
    final units = remainingFor(event, branch, chancesByRule);
    return units != null && units <= 0;
  }

  /// TAG-191: the gifts of the met rules ran out while [branch] still holds
  /// gifts of other rules. False without a branch name, where the stock of
  /// every branch would be added up.
  static bool onlyOfferIsOut(
    EventModel? event,
    String branch,
    Map<PromotionalRuleItem, int> chancesByRule,
  ) =>
      branch.trim().isNotEmpty &&
      blocksBranch(event, branch, chancesByRule) &&
      !blocksBranch(event, branch);

  /// Chances the customer gets once stock is counted, and how many were
  /// cancelled because the branch holds fewer units than the receipt earned.
  static ChanceCap capChances(int earned, int? remainingUnits) {
    if (remainingUnits == null || earned <= remainingUnits) {
      return ChanceCap(granted: earned, cancelled: 0);
    }
    final granted = remainingUnits < 0 ? 0 : remainingUnits;
    return ChanceCap(granted: granted, cancelled: earned - granted);
  }
}

class ChanceCap {
  final int granted;
  final int cancelled;
  const ChanceCap({required this.granted, required this.cancelled});
}
