import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/branch_names.dart';
import '../../../../core/utils/receipt_date_window.dart';
import 'linked_gift_cleanup.dart';
import 'playable_chances.dart';
import 'campaign_branding.dart';
import 'allocated_prize.dart';
import 'promotional_rule.dart';
import 'promotional_rule.dart' as rule;
import '../../../core/scan/scan_offer.dart';

export 'allocated_prize.dart';
export 'promotional_rule.dart';

part 'rep_stock.dart';

class EventModel implements ScanOffer {
  final String id;
  final String eventName;
  final String targetCompany;
  final String companySlug;
  final String companyLogoUrl;

  /// TAG-169: brand colour of the wheel page as `#RRGGBB`; empty = app colour.
  final String brandColor;

  /// TAG-169: logos shown under the wheel of this campaign only.
  final List<String> wheelLogoUrls;

  /// TAG-323: the agency that runs the campaign, shown to branch marketing;
  /// empty = not written.
  final String agencyName;
  final double minimumSpend;
  final List<String> requiredProducts;
  final String customPrompt;
  final String welcomeTitle;
  final String welcomeMessage;
  final String termsAndConditions;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isActive;

  /// TAG-18: an admin turned the campaign off from the dashboard switch, so the
  /// daily auto-activate leaves it off. Read-only here: only the switch writes it
  /// (never the create/edit save).
  final bool pausedManually;
  final DateTime? createdAt;

  /// Independent control toggles for Promoter, Agency Operations, and Brand Executive Portals
  final bool isPromoterActive;
  final bool isAgencyActive;
  final bool isManagerActive;

  /// The raw natural language promotional idea typed by admin
  final String promotionalIdea;

  /// Human-readable structured Arabic/English summary produced by AI assistant
  final String aiValidationSummary;

  /// List of structured promotional rules parsed by AI
  final List<PromotionalRuleItem> promotionalRules;

  /// The type of game to show after receipt validation.
  /// Values: 'wheel' (عجلة الحظ), 'scratch' (امسح واربح), 'mysteryBox' (الصندوق الغامض), 'directGift' (هدية فورية مباشرة), 'chooseGift' (اختر هديتك - شبكة الاختيارات)
  final String gameType;

  /// Prizes allocated to this specific campaign/branch from the company's master inventory.
  final List<AllocatedPrize> allocatedPrizes;

  /// TAG-277: set only when [allocatedPrizes] holds the rows of some branches
  /// and not of all (the rep app). Never written back.
  final RepStock? repStock;

  /// Target Retail Chain / Hypermarket Organization (e.g. أسواق فتح الله, كارفور, سبينس, سعودي)
  final String retailChainId;
  final String retailChainName;

  /// Target Branches under the Retail Chain (e.g. ['فرع سموحة', 'فرع الهانوفيل'])
  final List<String> branchIds;
  final List<String> branchNames;
  final bool isAllBranches;

  /// Whether to grant multiple draw/spin chances when the customer spends multiples of the minimum spend or buys multiples of products.
  final bool allowMultipleChances;

  /// Multiplier Basis: 'quantity' (بناءً على كمية المنتجات), 'spend' (بناءً على قيمة الشراء), or 'both' (كلاهما معاً).
  final String multiplierBasis;

  /// Maximum draw chances / gifts allowed per single receipt (0 = unlimited / no cap).
  final int maxChancesPerReceipt;

  /// `exclusive`: the highest tier reached, then the remainder buys the highest
  /// lower tier once. The top tier is multiplied only when Smart Multipliers
  /// is on; with it off the ladder is that tier plus one remainder tier.
  /// `consuming` keeps spending each tier's threshold down the ladder.
  /// Missing or unknown values stay `exclusive`.
  final String spendLadderMode;

  static String normalizeSpendLadderMode(dynamic raw) => rule.normalizeSpendLadderMode(raw);

  /// Whether entering voucher card serial numbers is strictly mandatory for promoters upon gift claim (false = optional by default).
  final bool requireVoucherSerials;

  /// Voucher serial entry mode on gift handover: 'required' | 'optional' | 'hidden'.
  /// Backward compatible: missing value derives from [requireVoucherSerials].
  final String voucherSerialMode;

  static String resolveVoucherSerialMode(Map<String, dynamic> data) {
    final raw = (data['voucherSerialMode'] ?? data['voucher_serial_mode'])?.toString().trim().toLowerCase();
    if (raw == 'required' || raw == 'optional' || raw == 'hidden') return raw!;
    final legacy = data['requireVoucherSerials'] == true || data['require_voucher_serials'] == true;
    return legacy ? 'required' : 'optional';
  }

  /// Whether to allow complementary / multi-receipt spend aggregation for this campaign (strictly false by default - AIR-61).
  final bool allowComplementaryReceipts;

  /// Whether to automatically send celebratory WhatsApp greeting messages to winning shoppers upon gift handover (true by default).
  final bool enableWhatsAppWinnerNotification;

  /// Tier 2 (Optional Campaign-Level Override): Whether this specific campaign uses custom Agency Operations credentials instead of inheriting Company-Level credentials.
  final bool hasCustomAgencyCredentials;
  final String customAgencyUsername;
  final String customAgencyPassword;
  final int customAgencyCredentialVersion;

  /// TAG-38: bumped by every stock-allocation write (campaign edit, branch
  /// balances, settlement), never by a claim. Read only: the server sets it.
  final int stockRev;

  /// TAG-62: where requiredProducts / customPrompt live (inline on this
  /// document or in events/{id}/content). Read with CampaignContentRepository.
  final CampaignContentInfo contentInfo;

  /// Number of target products, also when the list is not loaded yet.
  int get requiredProductsCount => contentInfo.productsInline
      ? requiredProducts.length
      : (contentInfo.productsCount ?? requiredProducts.length);

  EventModel({
    required this.id,
    required this.eventName,
    required this.targetCompany,
    this.companySlug = '',
    this.companyLogoUrl = '',
    this.brandColor = '',
    this.wheelLogoUrls = const [],
    this.agencyName = '',
    required this.minimumSpend,
    this.requiredProducts = const [],
    this.customPrompt = '',
    this.welcomeTitle = '',
    this.welcomeMessage = '',
    this.termsAndConditions = '',
    this.startDate,
    this.endDate,
    this.isActive = true,
    this.pausedManually = false,
    this.createdAt,
    this.isPromoterActive = true,
    this.isAgencyActive = true,
    this.isManagerActive = true,
    this.promotionalIdea = '',
    this.aiValidationSummary = '',
    this.promotionalRules = const [],
    this.gameType = 'wheel',
    this.allocatedPrizes = const [],
    this.repStock,
    this.retailChainId = '',
    this.retailChainName = '',
    this.branchIds = const [],
    this.branchNames = const [],
    this.isAllBranches = true,
    this.allowMultipleChances = false,
    this.multiplierBasis = 'both',
    this.maxChancesPerReceipt = 0,
    this.spendLadderMode = 'exclusive',
    this.requireVoucherSerials = false,
    this.voucherSerialMode = 'optional',
    this.allowComplementaryReceipts = false,
    this.enableWhatsAppWinnerNotification = true,
    this.hasCustomAgencyCredentials = false,
    this.customAgencyUsername = '',
    this.customAgencyPassword = '',
    this.customAgencyCredentialVersion = 1,
    this.stockRev = 0,
    this.contentInfo = const CampaignContentInfo(),
  });

  /// 2.0.162: the end day is inclusive in Cairo time; the campaign closes at
  /// Cairo 00:00 of the following day, whatever the device timezone.
  bool get isExpired => isCampaignExpired(endDate);

  /// 2.0.162: opens at Cairo 00:00 of the start day.
  bool get isNotStartedYet => isCampaignNotStarted(startDate);

  bool get isWithinValidDates {
    if (!isActive) return false;
    if (isNotStartedYet) return false;
    if (isExpired) return false;
    return true;
  }

  bool get isQuantityMultiplier => multiplierBasis == 'quantity' || multiplierBasis == 'both';
  bool get isSpendMultiplier => multiplierBasis == 'spend' || multiplierBasis == 'both';

  /// Granular portal access status helpers
  bool get canPromoterAccess => isActive && isPromoterActive && !isExpired && !isNotStartedYet;
  bool get canAgencyAccess => isActive && isAgencyActive;
  bool get canManagerAccess => isManagerActive;

  /// Formatted branches display for UI chips & summaries
  String get branchesDisplaySummary {
    if (retailChainName.isEmpty) return 'غير محدد';
    if (isAllBranches || branchNames.isEmpty) return '$retailChainName (جميع الفروع)';
    if (branchNames.length == 1) return '$retailChainName - ${branchNames.first}';
    return '$retailChainName (${branchNames.length} فروع: ${branchNames.join('، ')})';
  }

  /// The campaign has stock numbers (a legacy campaign has none).
  bool get tracksStock => repStock?.tracksStock ?? allocatedPrizes.isNotEmpty;

  /// The gifts of the whole campaign, for their names, types and values. Only
  /// [allocatedPrizes] says what is left.
  List<AllocatedPrize> get stockGifts => repStock?.gifts ?? allocatedPrizes;

  /// How many gifts all branches were given for this campaign, or null when it
  /// tracks no stock or that is not known (TAG-365). Same as `giftUnits` in
  /// functions/rep_view.js.
  int? get giftUnits {
    final stock = repStock;
    if (stock != null) return stock.giftUnits;
    if (allocatedPrizes.isEmpty) return null;
    final strict = strictBranchStock;
    return allocatedPrizes
        .where((p) => !(strict && p.isGeneral) && !isRemovedBranchRow(p))
        .fold<int>(0, (n, p) => n + (p.allocatedQuantity > 0 ? p.allocatedQuantity : 0));
  }

  /// The branches that have a stock row.
  Iterable<StockBranch> get stockBranches =>
      repStock?.stockBranches ??
      allocatedPrizes.where((p) => !p.isGeneral).map((p) => (id: p.branchId.trim(), name: p.branchName.trim()));

  /// TAG-277: the branches with stock rows that [branch] names and that were
  /// not loaded. A branch with no stock row anywhere is not missing: it has
  /// nothing.
  List<StockBranch> missingBranches(String branch) {
    final stock = repStock;
    if (stock == null || !stock.strict) return const [];
    final missing = [
      for (final s in stock.stockBranches)
        if (!stock.loaded.any((l) => _sameBranch(s, l)))
          AllocatedPrize(
            giftId: '',
            name: '',
            allocatedQuantity: 0,
            remainingQuantity: 0,
            branchId: s.id,
            branchName: s.name,
          ),
    ];
    if (missing.isEmpty) return const [];
    return [for (final p in _rowsOf(missing, branch.trim())) (id: p.branchId, name: p.branchName)];
  }

  static bool _sameBranch(StockBranch a, StockBranch b) => BranchNames.isSameBranch(
        rowBranchId: a.id,
        rowBranchName: a.name,
        branchId: b.id,
        branchName: b.name,
      );

  /// TAG-277: false when stock rows of [branch] were not loaded, so nothing
  /// here may say what it has left and the server decides. No branch means all
  /// of them.
  bool coversBranch(String? branch) {
    final stock = repStock;
    if (stock == null || !stock.strict) return true;
    final b = (branch ?? '').trim();
    return b.isNotEmpty && missingBranches(b).isEmpty;
  }

  /// This campaign with the stock numbers of [other], a newer read of it. What
  /// a scan worked out on the rules stays.
  EventModel withStockOf(EventModel other) => other.repStock == null
      ? this
      : copyWith(allocatedPrizes: other.allocatedPrizes, repStock: other.repStock);

  /// Returns only prizes that still have remaining stock (> 0) for the given [branch] (branchId or branchName).
  /// Resolves any branch query (branchId, branchName, store code, normalized token)
  /// against event.branchIds, event.branchNames, and allocatedPrizes to discover all synonyms.
  Set<String> resolveBranchAliases(String branchQuery) {
    final query = branchQuery.trim();
    if (query.isEmpty) return const {};

    final aliases = <String>{query.toLowerCase()};
    final normQuery = BranchNames.normalizeBranchToken(query);
    if (normQuery.isNotEmpty) aliases.add(normQuery.toLowerCase());

    // 1. Cross-reference with event.branchIds and event.branchNames
    for (int i = 0; i < branchIds.length; i++) {
      final bId = branchIds[i].trim().toLowerCase();
      final bName = i < branchNames.length ? branchNames[i].trim() : '';
      final bNameNorm = BranchNames.normalizeBranchToken(bName).toLowerCase();

      final matchesId = bId == query.toLowerCase() ||
          (query.contains('_') && bId.endsWith(query.toLowerCase())) ||
          (bId.contains('_') && query == bId.split('_').last);
      final matchesName = bName.toLowerCase() == query.toLowerCase() ||
          (bNameNorm.isNotEmpty && bNameNorm == normQuery.toLowerCase()) ||
          BranchNames.matchesBranchName(bName, query);

      if (matchesId || matchesName) {
        if (bId.isNotEmpty) aliases.add(bId);
        if (bName.isNotEmpty) {
          aliases.add(bName.toLowerCase());
          if (bNameNorm.isNotEmpty) aliases.add(bNameNorm);
        }
      }
    }

    // 2. Cross-reference with the branches of the stock rows
    for (final p in stockBranches) {
      final pId = p.id.toLowerCase();
      final pName = p.name;
      final pNameNorm = BranchNames.normalizeBranchToken(pName).toLowerCase();

      final matchesId = pId.isNotEmpty &&
          (pId == query.toLowerCase() || (pId.contains('_') && query == pId.split('_').last));
      final matchesName = pName.isNotEmpty &&
          (pName.toLowerCase() == query.toLowerCase() ||
              (pNameNorm.isNotEmpty && pNameNorm == normQuery.toLowerCase()) ||
              BranchNames.matchesBranchName(pName, query));

      if (matchesId || matchesName) {
        if (pId.isNotEmpty) aliases.add(pId);
        if (pName.isNotEmpty) {
          aliases.add(pName.toLowerCase());
          if (pNameNorm.isNotEmpty) aliases.add(pNameNorm);
        }
      }
    }

    return aliases;
  }

  /// TAG-156: the branch id that [branchQuery] names, or '' when it names no
  /// single branch. An id is returned as is; a name is resolved against the
  /// campaign's branch list, then against the stock rows.
  String branchIdOf(String branchQuery) {
    final q = branchQuery.trim();
    if (q.isEmpty) return '';
    final ql = q.toLowerCase();
    for (final id in branchIds) {
      if (id.trim().toLowerCase() == ql) return id.trim();
    }
    for (final p in stockBranches) {
      if (p.id.toLowerCase() == ql) return p.id;
    }
    final fromList = BranchNames.branchIdForName(q, branchNames, branchIds);
    if (fromList.isNotEmpty) return fromList;
    final rowNames = {
      for (final p in stockBranches)
        if (p.name.isNotEmpty && p.id.isNotEmpty) p.name,
    };
    final hit = BranchNames.resolveBranchName(q, rowNames);
    if (hit == null) return '';
    final ids = {
      for (final p in stockBranches)
        if (p.name == hit && p.id.isNotEmpty) p.id,
    };
    return ids.length == 1 ? ids.first : '';
  }

  /// TAG-156: true when stock row [p] belongs to [branch]. When the branch
  /// resolves to an id and the row has one, only the ids are compared, so a
  /// row never serves another branch with a similar name (سموحة / سموحة ميني).
  bool rowIsBranch(AllocatedPrize p, String branch, [Set<String>? aliases, String? resolvedId]) {
    final b = branch.trim();
    if (b.isEmpty) return true;
    final id = resolvedId ?? branchIdOf(b);
    if (id.isNotEmpty && p.branchId.trim().isNotEmpty) {
      return p.branchId.trim().toLowerCase() == id.toLowerCase();
    }
    for (final alias in aliases ?? resolveBranchAliases(b)) {
      if (p.matchesBranch(alias)) return true;
    }
    return false;
  }

  /// The stock [rows] of each of [branches], by [rowIsBranch]. TAG-257: what a
  /// branch name resolves to is worked out once per branch, not once per row;
  /// with 37 branches and 350 rows that froze the page for seconds.
  Map<String, List<AllocatedPrize>> rowsByBranch(Iterable<AllocatedPrize> rows, Iterable<String> branches) {
    final own = [for (final p in rows) if (!p.isGeneral) p];
    return {
      for (final b in branches) b: _rowsOf(own, b),
    };
  }

  List<AllocatedPrize> _rowsOf(List<AllocatedPrize> rows, String branch) {
    final id = branchIdOf(branch);
    // Names are only compared when an id is missing.
    late final aliases = resolveBranchAliases(branch);
    return [
      for (final p in rows)
        if (rowIsBranch(p, branch, id.isEmpty || p.branchId.trim().isEmpty ? aliases : const {}, id)) p,
    ];
  }

  /// Returns allocated prizes that still have remaining stock (remainingQuantity > 0),
  /// strictly filtered for [branch] if specified.
  ///
  /// - If [branch] is provided and the campaign has allocations specifically for this branch,
  ///   it strictly returns those branch allocations where remainingQuantity > 0.
  /// - If no branch allocations match [branch], it checks general allocations (unassigned to any specific branch).
  /// - If [branch] is null or empty, it returns all allocated prizes with remainingQuantity > 0.
  /// TAG-152: as soon as ANY stock row belongs to a branch, every branch
  /// draws only from its own rows. General (branchless) rows never back a
  /// branch, and a branch without rows has no stock. Campaigns whose rows are
  /// all general (the "all branches" pool) keep that pool.
  bool get strictBranchStock => repStock?.strict ?? allocatedPrizes.any((p) => !p.isGeneral);

  /// TAG-210: a stock row of a branch that was taken out of the campaign's
  /// branch list. Saving a campaign never touches its stock rows (TAG-155), so
  /// they stay after the branch is gone. Always false without an own list.
  bool isRemovedBranchRow(AllocatedPrize p) {
    if (isAllBranches || p.isGeneral || branchNames.every((n) => n.trim().isEmpty)) return false;
    for (var i = 0; i < branchNames.length; i++) {
      if (BranchNames.isSameBranch(
        rowBranchId: p.branchId,
        rowBranchName: p.branchName,
        branchId: i < branchIds.length ? branchIds[i] : '',
        branchName: branchNames[i],
      )) {
        return false;
      }
    }
    return true;
  }

  List<AllocatedPrize> availablePrizesForBranch([String? branch]) {
    if (!tracksStock) return const [];

    final strict = strictBranchStock;
    final targetBranch = (branch ?? '').trim();
    if (!coversBranch(targetBranch)) {
      // TAG-277: what is left there is not known. Every gift of the campaign
      // may be offered, and the server hands out only what the branch has.
      return targetBranch.isEmpty && !repStock!.anyStockLeft
          ? const []
          : [for (final g in repStock!.gifts) g.copyWith(remainingQuantity: 1)];
    }
    if (targetBranch.isEmpty) {
      return allocatedPrizes
          .where((p) => p.remainingQuantity > 0 && !(strict && p.isGeneral))
          .toList();
    }

    final aliases = resolveBranchAliases(targetBranch);
    final targetId = branchIdOf(targetBranch);

    // 1. Check for specific allocations matching this branch or any of its aliases
    final branchSpecific = allocatedPrizes.where((p) {
      if (p.branchId.trim().isEmpty && p.branchName.trim().isEmpty) return false;
      return rowIsBranch(p, targetBranch, aliases, targetId);
    }).toList();

    if (branchSpecific.isNotEmpty || strict) {
      // Strictly enforce remainingQuantity > 0 for this specific branch.
      // TAG-152: in strict mode a branch without rows gets nothing.
      return branchSpecific.where((p) => p.remainingQuantity > 0).toList();
    }

    // 2. Check for general allocations (accessible across all branches)
    final generalAllocations = allocatedPrizes.where((p) =>
        p.branchId.trim().isEmpty && p.branchName.trim().isEmpty).toList();

    if (generalAllocations.isNotEmpty) {
      return generalAllocations.where((p) => p.remainingQuantity > 0).toList();
    }

    return const [];
  }

  /// TAG-152: gift units left for [branch] (sum of remainingQuantity of the
  /// rows that branch may draw from), or null when the campaign tracks no
  /// stock (legacy campaign without allocatedPrizes) or the branch's rows were
  /// not loaded (TAG-277). A campaign that is out everywhere gives 0 for no
  /// branch either way.
  int? remainingUnitsForBranch([String? branch]) {
    if (!tracksStock) return null;
    if (!coversBranch(branch)) {
      return (branch ?? '').trim().isEmpty && !repStock!.anyStockLeft ? 0 : null;
    }
    return availablePrizesForBranch(branch)
        .fold<int>(0, (total, p) => total + (p.remainingQuantity > 0 ? p.remainingQuantity : 0));
  }

  /// TAG-183: the rule the receipt met decides which gifts it may win: more
  /// than one rule, and at least one links gifts. The server applies the same
  /// test (ruleGiftBook in functions/security_functions.js).
  bool get giftsDependOnRule =>
      promotionalRules.length > 1 && promotionalRules.any((r) => _giftsOfRule(r).isNotEmpty);

  /// Gifts a rule hands out: linked gifts and reward options.
  static List<AllocatedPrize> _giftsOfRule(PromotionalRuleItem rule) => [
        for (final g in [...rule.linkedGifts, ...rule.rewardOptions.map((o) => o.toAllocation())])
          if (g.giftId.trim().isNotEmpty || g.giftName.trim().isNotEmpty)
            AllocatedPrize(
              giftId: g.giftId.trim(),
              name: g.giftName.trim(),
              allocatedQuantity: 0,
              remainingQuantity: 0,
              giftType: g.giftType,
              unitValue: g.unitValue,
            ),
      ];

  /// The stock rows of [rows] that belong to [rules]: by gift id, else by the
  /// full name when no rule links the row's own id. A rule that links no gift
  /// holds the rows no rule links.
  List<AllocatedPrize> _rowsOfRules(Iterable<AllocatedPrize> rows, List<PromotionalRuleItem> rules) {
    final linkedIds = {
      for (final r in promotionalRules)
        for (final g in _giftsOfRule(r))
          if (g.giftId.isNotEmpty) g.giftId,
    };
    bool links(PromotionalRuleItem rule, AllocatedPrize row) {
      final id = row.giftId.trim();
      final name = LinkedGiftCleanup.normalizeName(row.name);
      return _giftsOfRule(rule).any((g) =>
          (id.isNotEmpty && g.giftId == id) ||
          (name.isNotEmpty && LinkedGiftCleanup.normalizeName(g.name) == name && !linkedIds.contains(id)));
    }

    return [
      for (final row in rows)
        if (rules.any((r) => _giftsOfRule(r).isNotEmpty ? links(r, row) : !promotionalRules.any((o) => links(o, row))))
          row,
    ];
  }

  /// TAG-183: chances the branch can really pay for. [chancesByRule] is how
  /// many chances each met rule gave; a rule only counts the units of its own
  /// gifts, and a row two rules share is counted once (TAG-185). Same as
  /// [remainingUnitsForBranch] when the rule doesn't matter.
  int? remainingUnitsForRules(Map<PromotionalRuleItem, int> chancesByRule, [String? branch]) {
    final all = remainingUnitsForBranch(branch);
    if (all == null || chancesByRule.isEmpty || !giftsDependOnRule) return all;
    final rows = availablePrizesForBranch(branch);
    final slots = <List<int>>[];
    chancesByRule.forEach((rule, chances) {
      final own = [
        for (var i = 0; i < rows.length; i++)
          if (_rowsOfRules([rows[i]], [rule]).isNotEmpty) i,
      ];
      // More chances than units in the branch can never be played.
      for (var c = 0; c < chances && c < all; c++) {
        slots.add(own);
      }
    });
    return playableChances(slots, [for (final p in rows) p.remainingQuantity]);
  }

  /// Returns clean prize names for display in games (strictly available ones with remainingQuantity > 0 for [branch]).
  List<String> availablePrizeNamesForBranch([String? branch]) {
    final available = availablePrizesForBranch(branch);
    if (available.isNotEmpty) {
      final seen = <String>{};
      final List<String> distinct = [];
      for (final p in available) {
        final name = wheelLabelOf(p);
        if (name.isNotEmpty && seen.add(name)) {
          distinct.add(name);
        }
      }
      return distinct;
    }

    // Only if NO allocated prizes are configured for the entire campaign (legacy/promotional-only campaign),
    // fallback to promotional rules reward values.
    if (!tracksStock && promotionalRules.isNotEmpty) {
      return promotionalRules
          .map((r) => r.rewardValue.isNotEmpty ? r.rewardValue : r.linkedGiftsSummary)
          .where((n) => n.trim().isNotEmpty)
          .map((n) => n.trim())
          .toSet()
          .toList();
    }

    return const [];
  }

  /// Filters candidate gifts (e.g. from promotional rules) strictly against remaining stock for [branch].
  /// Any item with remainingQuantity <= 0 in this branch is strictly excluded.
  List<String> filterGiftsByBranchStock({
    required List<String> candidateGifts,
    List<PromotionalRuleItem> appliedRules = const [],
    String? branch,
  }) {
    // If the campaign has no inventory management configured, return raw candidates
    if (!tracksStock) {
      return candidateGifts.where((g) => g.trim().isNotEmpty).toSet().toList();
    }

    if (appliedRules.isNotEmpty && giftsDependOnRule) {
      // TAG-183: only the met rules' own gifts. Empty means "no stock".
      return {
        for (final p in _rowsOfRules(availablePrizesForBranch(branch), appliedRules)) wheelLabelOf(p),
      }.where((n) => n.isNotEmpty).toList();
    }

    final inStockPrizeNames = availablePrizeNamesForBranch(branch);
    final targetBranch = (branch ?? '').trim();
    final aliases = resolveBranchAliases(targetBranch);
    final targetId = branchIdOf(targetBranch);

    // Find all allocations relevant to this branch (general ones only when
    // the campaign is not strict, TAG-152).
    final strict = strictBranchStock;
    final relevantAllocations = !coversBranch(targetBranch) ? availablePrizesForBranch(targetBranch) : allocatedPrizes.where((p) {
      if (strict && p.isGeneral) return false;
      if (targetBranch.isEmpty) return true;
      if (p.isGeneral) return true;
      return rowIsBranch(p, targetBranch, aliases, targetId);
    }).toList();

    if (candidateGifts.isEmpty) {
      return inStockPrizeNames;
    }

    final List<String> validCandidates = [];
    for (final candidate in candidateGifts) {
      final cleanCandidate = candidate.trim();
      if (cleanCandidate.isEmpty) continue;

      // Find if this candidate matches an allocation
      final matchedAlloc = relevantAllocations.where((p) {
        final pName = p.name.trim().toLowerCase();
        final cName = cleanCandidate.toLowerCase();
        return pName == cName || pName.contains(cName) || cName.contains(pName);
      }).firstOrNull;

      if (matchedAlloc != null) {
        if (matchedAlloc.remainingQuantity > 0) {
          validCandidates.add(cleanCandidate);
        }
      } else {
        // If not explicitly tracked, but matches an in-stock prize name, keep it
        final matchesInStock = inStockPrizeNames.any((p) {
          final pLow = p.toLowerCase();
          final cLow = cleanCandidate.toLowerCase();
          return pLow == cLow || pLow.contains(cLow) || cLow.contains(pLow);
        });
        if (matchesInStock) {
          validCandidates.add(cleanCandidate);
        }
      }
    }

    if (validCandidates.isNotEmpty) {
      return validCandidates.toSet().toList();
    }

    // Fallback: If candidate gifts were all out of stock in this branch,
    // return whatever in-stock prizes are available in this branch.
    return inStockPrizeNames;
  }

  /// TAG-154: the slices the wheel shows for [branch].
  ///
  /// In a strict campaign (stock per branch) the wheel shows every gift
  /// allocated to the branch, even one whose stock ran out, so the wheel looks
  /// the same to every customer. The server only lands on gifts that still
  /// have stock. When the campaign's rules link gifts, only those gifts show.
  /// Other campaigns keep [shownGifts] as they are.
  List<String> wheelGiftNamesForBranch({
    required List<String> shownGifts,
    List<PromotionalRuleItem> appliedRules = const [],
    String? branch,
  }) {
    final shown = <String>[];
    final seen = <String>{};
    for (final g in shownGifts) {
      final t = g.trim();
      if (t.isNotEmpty && seen.add(t)) shown.add(t);
    }
    if (!tracksStock || !strictBranchStock) return shown;

    final aliases = resolveBranchAliases((branch ?? '').trim());
    final targetId = branchIdOf((branch ?? '').trim());
    final branchRows = !coversBranch(branch) ? stockGifts : allocatedPrizes.where((p) {
      if (p.isGeneral) return false;
      return rowIsBranch(p, (branch ?? '').trim(), aliases, targetId);
    }).toList();
    if (branchRows.isEmpty) return shown;
    if (appliedRules.isNotEmpty && giftsDependOnRule) {
      // TAG-183: a gift of another spend tier is neither shown nor sent.
      return {
        for (final p in _rowsOfRules(branchRows, appliedRules)) wheelLabelOf(p),
      }.where((n) => n.isNotEmpty).toList();
    }

    final linkedIds = <String>{};
    final linkedNames = <String>{};
    for (final rule in promotionalRules) {
      for (final g in rule.linkedGifts) {
        if (g.giftId.trim().isNotEmpty) linkedIds.add(g.giftId.trim());
        final n = LinkedGiftCleanup.normalizeName(g.giftName);
        if (n.isNotEmpty) linkedNames.add(n);
      }
      for (final o in rule.rewardOptions) {
        if (o.giftId.trim().isNotEmpty) linkedIds.add(o.giftId.trim());
        final n = LinkedGiftCleanup.normalizeName(o.giftName.isNotEmpty ? o.giftName : o.label);
        if (n.isNotEmpty) linkedNames.add(n);
      }
    }
    bool linked(AllocatedPrize p) {
      if (linkedIds.isEmpty && linkedNames.isEmpty) return true;
      if (p.giftId.trim().isNotEmpty && linkedIds.contains(p.giftId.trim())) return true;
      final name = LinkedGiftCleanup.normalizeName(p.name);
      if (name.isEmpty) return false;
      return linkedNames.any((n) => n == name || n.contains(name) || name.contains(n));
    }

    final result = <String>[...shown];
    final resultNorm = shown.map(LinkedGiftCleanup.normalizeName).toSet();
    for (final p in branchRows) {
      if (!linked(p)) continue;
      final label = wheelLabelOf(p);
      final norm = LinkedGiftCleanup.normalizeName(label);
      final rowNorm = LinkedGiftCleanup.normalizeName(p.name);
      final alreadyShown = resultNorm.any((s) =>
          s == norm ||
          (!p.isVoucher && rowNorm.isNotEmpty && (s == rowNorm || s.contains(rowNorm) || rowNorm.contains(s))));
      if (alreadyShown || label.isEmpty) continue;
      result.add(label);
      resultNorm.add(norm);
    }
    return result;
  }

  /// TAG-182: gifts the wheel shows on top of [drawNames], so every branch
  /// shows all the gifts of the rules the receipt met, also ones that ran out,
  /// belong to other branches or have no stock row yet.
  ///
  /// These are for display only and must never be sent as spin candidates.
  /// [appliedRules] empty means the caller does not know them: then only a
  /// campaign with a single rule that links gifts gets additions, so a gift of
  /// another spend tier is never added.
  List<String> extraWheelGiftNames({
    required List<String> drawNames,
    List<PromotionalRuleItem> appliedRules = const [],
    String? branch,
  }) {
    if (!tracksStock) return const [];

    List<AllocatedPrize> giftsOf(PromotionalRuleItem rule) =>
        _giftsOfRule(rule).where((g) => g.name.isNotEmpty).toList();

    final linking = promotionalRules.where((r) => giftsOf(r).isNotEmpty).toList();
    final List<AllocatedPrize> wanted;
    if (linking.isEmpty) {
      wanted = stockGifts;
    } else if (appliedRules.isNotEmpty) {
      wanted = appliedRules.expand(giftsOf).toList();
    } else {
      wanted = linking.length == 1 ? giftsOf(linking.first) : const [];
    }

    final target = (branch ?? '').trim();
    final aliases = resolveBranchAliases(target);
    final targetId = branchIdOf(target);
    String norm(String s) => LinkedGiftCleanup.normalizeName(s);

    // A slice stands for one gift, so two vouchers that share a name but not
    // a value both show.
    final free = drawNames.map(norm).toSet();
    final all = {...free};
    final done = <String>{};
    final extra = <String>[];
    for (final gift in wanted) {
      final id = gift.giftId.trim();
      if (!done.add(id.isNotEmpty ? id : 'name:${norm(wheelLabelOf(gift))}')) continue;
      bool sameGift(AllocatedPrize p) {
        final rowId = p.giftId.trim();
        return id.isNotEmpty && rowId.isNotEmpty ? rowId == id : norm(p.name) == norm(gift.name);
      }

      final rows = stockGifts.where(sameGift).toList();
      final own = target.isEmpty
          ? null
          : allocatedPrizes
              .where((p) => sameGift(p) && !p.isGeneral && rowIsBranch(p, target, aliases, targetId))
              .firstOrNull;
      final label = wheelLabelOf(own ?? rows.firstOrNull ?? gift);
      final names = {
        norm(label),
        for (final p in [gift, ...rows]) ...[norm(wheelLabelOf(p)), norm(p.name)],
      };
      final shownAs = names.where(free.contains).firstOrNull;
      if (shownAs != null) {
        free.remove(shownAs);
        continue;
      }
      if (label.isNotEmpty && all.add(norm(label))) extra.add(label);
    }
    return extra;
  }

  /// Slice text for an allocation row: the gift name, plus the value for a
  /// voucher whose name doesn't already carry it. The server builds the same
  /// text when it reports the picked gift (TAG-154).
  static String wheelLabelOf(AllocatedPrize p) => AllocatedPrize.wheelLabelOf(p);

  /// Returns only prizes that still have remaining stock.
  List<AllocatedPrize> get availablePrizes => availablePrizesForBranch(null);

  /// Returns prize names for display in games (only available ones with remainingQuantity > 0, deduplicated).
  List<String> get availablePrizeNames => availablePrizeNamesForBranch(null);

  /// Calculates the number of lottery/game chances earned based on the receipt spend.
  int calculateChancesEarned(double targetCompanySpend) {
    if (minimumSpend > 0 && targetCompanySpend < minimumSpend) return 0;
    if (!allowMultipleChances || !isSpendMultiplier || minimumSpend <= 0) return 1;
    final int computed = (targetCompanySpend / minimumSpend).floor();
    if (maxChancesPerReceipt > 0 && computed > maxChancesPerReceipt) {
      return maxChancesPerReceipt;
    }
    return computed > 0 ? computed : 1;
  }

  /// Calculates the number of rewards / chances earned based on purchased product quantity.
  int calculateQuantityMultiplier({required int matchedQuantity, required int minQuantityPerReward}) {
    if (!allowMultipleChances || !isQuantityMultiplier || minQuantityPerReward <= 0) return 1;
    final int computed = (matchedQuantity / minQuantityPerReward).floor();
    if (maxChancesPerReceipt > 0 && computed > maxChancesPerReceipt) {
      return maxChancesPerReceipt;
    }
    return computed > 0 ? computed : 1;
  }

  factory EventModel.fromFirestore(DocumentSnapshot doc) {
    return EventModel.fromFirestoreMap(
      doc.id,
      (doc.data() as Map<String, dynamic>?) ?? {},
    );
  }

  factory EventModel.fromFirestoreMap(String id, Map<String, dynamic> data) {
    return EventModel(
      id: id,
      eventName: data['eventName'] ?? '',
      targetCompany: data['targetCompany'] ?? '',
      companySlug: data['companySlug'] ?? '',
      companyLogoUrl: data['companyLogoUrl'] ?? data['logoUrl'] ?? '',
      brandColor: CampaignBranding.normalizeColor(data['brandColor']),
      wheelLogoUrls: CampaignBranding.normalizeLogos(data['wheelLogoUrls']),
      agencyName: cleanAgencyName(data['agencyName']),
      minimumSpend: (data['minimumSpend'] as num?)?.toDouble() ?? 0.0,
      requiredProducts: List<String>.from(data['requiredProducts'] ?? []),
      customPrompt: data['customPrompt'] ?? '',
      welcomeTitle: data['welcomeTitle'] ?? '',
      welcomeMessage: data['welcomeMessage'] ?? '',
      termsAndConditions: data['termsAndConditions'] ?? '',
      startDate: data['startDate'] is Timestamp
          ? (data['startDate'] as Timestamp).toDate()
          : data['startDate'] is DateTime
              ? data['startDate'] as DateTime
              : null,
      endDate: data['endDate'] is Timestamp
          ? (data['endDate'] as Timestamp).toDate()
          : data['endDate'] is DateTime
              ? data['endDate'] as DateTime
              : null,
      isActive: data['isActive'] ?? true,
      pausedManually: data['pausedManually'] == true,
      createdAt: data['createdAt'] is Timestamp
          ? (data['createdAt'] as Timestamp).toDate()
          : data['createdAt'] is DateTime
              ? data['createdAt'] as DateTime
              : null,
      isPromoterActive: data['isPromoterActive'] ?? (data['isActive'] ?? true),
      isAgencyActive: data['isAgencyActive'] ?? (data['isActive'] ?? true),
      isManagerActive: data['isManagerActive'] ?? (data['isActive'] ?? true),
      promotionalIdea: data['promotionalIdea']?.toString() ?? '',
      aiValidationSummary: data['aiValidationSummary']?.toString() ?? '',
      promotionalRules: (data['promotionalRules'] as List<dynamic>?)
              ?.map((e) => PromotionalRuleItem.fromMap(
                    Map<String, dynamic>.from(e as Map),
                    eventId: id,
                  ))
              .toList() ??
          [],
      gameType: data['gameType'] ?? 'wheel',
      allocatedPrizes: _deduplicatePrizes((data['allocatedPrizes'] as List<dynamic>?)
              ?.map((e) => AllocatedPrize.fromMap(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          []),
      repStock: RepStock.fromEventData(data),
      retailChainId: (data['retailChainId'] ?? '').toString(),
      retailChainName: (data['retailChainName'] ?? '').toString(),
      branchIds: _deduplicateStrings(List<String>.from(data['branchIds'] ?? [])),
      branchNames: _deduplicateStrings(List<String>.from(data['branchNames'] ?? [])),
      isAllBranches: data['isAllBranches'] ?? true,
      allowMultipleChances: data['allowMultipleChances'] == true,
      multiplierBasis: (data['multiplierBasis'] ?? 'both').toString(),
      maxChancesPerReceipt: (data['maxChancesPerReceipt'] as num?)?.toInt() ?? 0,
      spendLadderMode: EventModel.normalizeSpendLadderMode(data['spendLadderMode'] ?? data['spend_ladder_mode']),
      requireVoucherSerials: EventModel.resolveVoucherSerialMode(data) == 'required',
      voucherSerialMode: EventModel.resolveVoucherSerialMode(data),
      allowComplementaryReceipts: data['allowComplementaryReceipts'] == true || data['allow_complementary_receipts'] == true,
      enableWhatsAppWinnerNotification: data['enableWhatsAppWinnerNotification'] != false && data['enable_whatsapp_winner_notification'] != false,
      hasCustomAgencyCredentials: data['hasCustomAgencyCredentials'] == true,
      customAgencyUsername: (data['customAgencyUsername'] ?? '').toString(),
      customAgencyPassword: (data['customAgencyPassword'] ?? '').toString(),
      customAgencyCredentialVersion: (data['customAgencyCredentialVersion'] as num?)?.toInt() ?? 1,
      stockRev: (data['stockRev'] as num?)?.toInt() ?? 0,
      contentInfo: CampaignContentInfo.fromEventData(data),
    );
  }

  static List<String> _deduplicateStrings(List<String> list) {
    final seen = <String>{};
    final result = <String>[];
    for (final item in list) {
      final trimmed = item.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        result.add(trimmed);
      }
    }
    return result;
  }

  static List<AllocatedPrize> _deduplicatePrizes(List<AllocatedPrize> list) {
    final seenKeys = <String>{};
    final result = <AllocatedPrize>[];
    for (final prize in list) {
      final bKey = prize.branchId.isNotEmpty ? prize.branchId : prize.branchName.trim().toLowerCase();
      final gKey = prize.giftId.isNotEmpty ? prize.giftId : prize.name.trim().toLowerCase();
      final key = '${bKey}_$gKey';
      if (seenKeys.add(key)) {
        result.add(prize);
      }
    }
    return result;
  }

  /// MAX_AGENCY_NAME in functions/campaign_edit_save.js, counted the same way.
  static const int maxAgencyNameLength = 80;

  static String cleanAgencyName(Object? value) =>
      value is String ? value.replaceAll(RegExp(r'\s+'), ' ').trim() : '';

  static bool isAgencyNameTooLong(String? value) =>
      cleanAgencyName(value).runes.length > maxAgencyNameLength;

  /// Firestore keys the campaign editor is allowed to overwrite.
  /// An edit copies every other persisted field from the campaign being
  /// edited, so a control this screen does not show cannot be reset.
  static const Set<String> campaignEditorOwnedFields = {
    'eventName',
    'targetCompany',
    'companySlug',
    'companyLogoUrl',
    'brandColor',
    'wheelLogoUrls',
    'agencyName',
    'minimumSpend',
    'requiredProducts',
    'customPrompt',
    'welcomeTitle',
    'welcomeMessage',
    'termsAndConditions',
    'startDate',
    'endDate',
    'gameType',
    'allocatedPrizes',
    'retailChainId',
    'retailChainName',
    'branchIds',
    'branchNames',
    'isAllBranches',
    'allowMultipleChances',
    'multiplierBasis',
    'maxChancesPerReceipt',
    'promotionalIdea',
    'aiValidationSummary',
    'promotionalRules',
    'requireVoucherSerials',
    'voucherSerialMode',
    'allowComplementaryReceipts',
    'enableWhatsAppWinnerNotification',
  };

  /// TAG-70: written by the `setPortalCredentials` callable only. Read for
  /// display ([fromFirestore]); never in [toFirestore] / [toEditFirestore],
  /// and the server refuses an edit that sends any of them.
  static const Set<String> portalCredentialFields = {
    'hasCustomAgencyCredentials',
    'customAgencyUsername',
    'customAgencyPassword',
    'customAgencyCredentialVersion',
  };

  /// Create payload. [createdAt] is a server timestamp when the model has none.
  Map<String, dynamic> toFirestore() {
    return {
      'eventName': eventName,
      'targetCompany': targetCompany,
      'companySlug': companySlug,
      'companyLogoUrl': companyLogoUrl,
      'brandColor': brandColor,
      'wheelLogoUrls': wheelLogoUrls,
      'agencyName': agencyName,
      'minimumSpend': minimumSpend,
      'requiredProducts': requiredProducts,
      'customPrompt': customPrompt,
      'welcomeTitle': welcomeTitle,
      'welcomeMessage': welcomeMessage,
      'termsAndConditions': termsAndConditions,
      'startDate': startDate != null ? Timestamp.fromDate(startDate!) : null,
      'endDate': endDate != null ? Timestamp.fromDate(endDate!) : null,
      'isActive': isActive,
      'createdAt': createdAt != null ? Timestamp.fromDate(createdAt!) : FieldValue.serverTimestamp(),
      'isPromoterActive': isPromoterActive,
      'isAgencyActive': isAgencyActive,
      'isManagerActive': isManagerActive,
      'promotionalIdea': promotionalIdea,
      'aiValidationSummary': aiValidationSummary,
      'promotionalRules': promotionalRules.map((r) => r.toMap()).toList(),
      'gameType': gameType,
      'allocatedPrizes': _deduplicatePrizes(allocatedPrizes).map((p) => p.toMap()).toList(),
      'retailChainId': retailChainId,
      'retailChainName': retailChainName,
      'branchIds': _deduplicateStrings(branchIds),
      'branchNames': _deduplicateStrings(branchNames),
      'isAllBranches': isAllBranches,
      'allowMultipleChances': allowMultipleChances,
      'multiplierBasis': multiplierBasis,
      'maxChancesPerReceipt': maxChancesPerReceipt,
      'spendLadderMode': spendLadderMode,
      'requireVoucherSerials': voucherSerialMode == 'required',
      'voucherSerialMode': voucherSerialMode,
      'allowComplementaryReceipts': allowComplementaryReceipts,
      'enableWhatsAppWinnerNotification': enableWhatsAppWinnerNotification,
    };
  }

  /// Edit payload. Form-owned keys come from this draft. Every other field,
  /// including [spendLadderMode] and the portal toggles, stays as stored on
  /// [existing]. [createdAt] is omitted so an edit cannot move the campaign
  /// in createdAt ordering. [updatedAt] and [updatedBy] record the write.
  Map<String, dynamic> toEditFirestore({
    required EventModel existing,
    required String updatedBy,
  }) {
    final payload = existing.toFirestore()..remove('createdAt');
    final edited = toFirestore()..remove('createdAt');
    for (final key in campaignEditorOwnedFields) {
      if (edited.containsKey(key)) payload[key] = edited[key];
    }
    payload.remove('createdAt');
    payload['updatedAt'] = FieldValue.serverTimestamp();
    payload['updatedBy'] = updatedBy;
    return payload;
  }

  EventModel copyWith({
    String? id,
    String? eventName,
    String? targetCompany,
    String? companySlug,
    String? companyLogoUrl,
    String? brandColor,
    List<String>? wheelLogoUrls,
    String? agencyName,
    double? minimumSpend,
    List<String>? requiredProducts,
    String? customPrompt,
    String? welcomeTitle,
    String? welcomeMessage,
    String? termsAndConditions,
    DateTime? startDate,
    DateTime? endDate,
    bool? isActive,
    bool? pausedManually,
    DateTime? createdAt,
    bool? isPromoterActive,
    bool? isAgencyActive,
    bool? isManagerActive,
    String? promotionalIdea,
    String? aiValidationSummary,
    List<PromotionalRuleItem>? promotionalRules,
    String? gameType,
    List<AllocatedPrize>? allocatedPrizes,
    RepStock? repStock,
    String? retailChainId,
    String? retailChainName,
    List<String>? branchIds,
    List<String>? branchNames,
    bool? isAllBranches,
    bool? allowMultipleChances,
    String? multiplierBasis,
    int? maxChancesPerReceipt,
    String? spendLadderMode,
    bool? requireVoucherSerials,
    String? voucherSerialMode,
    bool? allowComplementaryReceipts,
    bool? enableWhatsAppWinnerNotification,
    bool? hasCustomAgencyCredentials,
    String? customAgencyUsername,
    String? customAgencyPassword,
    int? customAgencyCredentialVersion,
    int? stockRev,
    CampaignContentInfo? contentInfo,
  }) {
    return EventModel(
      id: id ?? this.id,
      eventName: eventName ?? this.eventName,
      targetCompany: targetCompany ?? this.targetCompany,
      companySlug: companySlug ?? this.companySlug,
      companyLogoUrl: companyLogoUrl ?? this.companyLogoUrl,
      brandColor: brandColor ?? this.brandColor,
      wheelLogoUrls: wheelLogoUrls ?? this.wheelLogoUrls,
      agencyName: agencyName ?? this.agencyName,
      minimumSpend: minimumSpend ?? this.minimumSpend,
      requiredProducts: requiredProducts ?? this.requiredProducts,
      customPrompt: customPrompt ?? this.customPrompt,
      welcomeTitle: welcomeTitle ?? this.welcomeTitle,
      welcomeMessage: welcomeMessage ?? this.welcomeMessage,
      termsAndConditions: termsAndConditions ?? this.termsAndConditions,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      isActive: isActive ?? this.isActive,
      pausedManually: pausedManually ?? this.pausedManually,
      createdAt: createdAt ?? this.createdAt,
      isPromoterActive: isPromoterActive ?? this.isPromoterActive,
      isAgencyActive: isAgencyActive ?? this.isAgencyActive,
      isManagerActive: isManagerActive ?? this.isManagerActive,
      promotionalIdea: promotionalIdea ?? this.promotionalIdea,
      aiValidationSummary: aiValidationSummary ?? this.aiValidationSummary,
      promotionalRules: promotionalRules ?? this.promotionalRules,
      gameType: gameType ?? this.gameType,
      allocatedPrizes: allocatedPrizes ?? this.allocatedPrizes,
      repStock: repStock ?? this.repStock,
      retailChainId: retailChainId ?? this.retailChainId,
      retailChainName: retailChainName ?? this.retailChainName,
      branchIds: branchIds ?? this.branchIds,
      branchNames: branchNames ?? this.branchNames,
      isAllBranches: isAllBranches ?? this.isAllBranches,
      allowMultipleChances: allowMultipleChances ?? this.allowMultipleChances,
      multiplierBasis: multiplierBasis ?? this.multiplierBasis,
      maxChancesPerReceipt: maxChancesPerReceipt ?? this.maxChancesPerReceipt,
      spendLadderMode: spendLadderMode ?? this.spendLadderMode,
      requireVoucherSerials: requireVoucherSerials ?? this.requireVoucherSerials,
      voucherSerialMode: voucherSerialMode ?? (requireVoucherSerials == null ? this.voucherSerialMode : (requireVoucherSerials ? 'required' : 'optional')),
      allowComplementaryReceipts: allowComplementaryReceipts ?? this.allowComplementaryReceipts,
      enableWhatsAppWinnerNotification: enableWhatsAppWinnerNotification ?? this.enableWhatsAppWinnerNotification,
      hasCustomAgencyCredentials: hasCustomAgencyCredentials ?? this.hasCustomAgencyCredentials,
      customAgencyUsername: customAgencyUsername ?? this.customAgencyUsername,
      customAgencyPassword: customAgencyPassword ?? this.customAgencyPassword,
      customAgencyCredentialVersion: customAgencyCredentialVersion ?? this.customAgencyCredentialVersion,
      stockRev: stockRev ?? this.stockRev,
      contentInfo: contentInfo ?? this.contentInfo,
    );
  }
}


/// TAG-62: where a campaign's product list and AI prompt are stored.
///
/// A key present on the campaign document always wins: older app versions
/// still edit `requiredProducts` / `customPrompt` there, so for a small
/// campaign (written in both places) the inline value is the current one.
/// Large campaigns have no inline keys; their content is read from
/// `events/{id}/content/products` (+ `products_N` chunks) and `.../prompt`.
class CampaignContentInfo {
  /// `hasExternalContent` on the campaign: content docs were written.
  final bool external;

  /// `contentVersion`: bumped on every content write (0 = never).
  final int version;

  /// `contentChunks`: number of `products_N` docs (0 = list inside `products`).
  final int chunks;

  /// `requiredProductsCount`, for lists that are not loaded yet.
  final int? productsCount;

  /// The model's requiredProducts / customPrompt hold the real values
  /// (the key was on the document, or the content was loaded).
  final bool productsInline;
  final bool promptInline;

  const CampaignContentInfo({
    this.external = false,
    this.version = 0,
    this.chunks = 0,
    this.productsCount,
    this.productsInline = true,
    this.promptInline = true,
  });

  factory CampaignContentInfo.fromEventData(Map<String, dynamic> data) => CampaignContentInfo(
        external: data['hasExternalContent'] == true,
        version: (data['contentVersion'] as num?)?.toInt() ?? 0,
        chunks: (data['contentChunks'] as num?)?.toInt() ?? 0,
        productsCount: (data['requiredProductsCount'] as num?)?.toInt(),
        productsInline: data.containsKey('requiredProducts'),
        promptInline: data.containsKey('customPrompt'),
      );

  /// Content has to be fetched before requiredProducts / customPrompt are used.
  bool get needsLoad => external && (!productsInline || !promptInline);

  /// After the content was loaded into the model.
  CampaignContentInfo loaded() => CampaignContentInfo(
        external: external,
        version: version,
        chunks: chunks,
        productsCount: productsCount,
      );
}
