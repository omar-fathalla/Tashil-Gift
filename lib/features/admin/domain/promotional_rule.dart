/// One offer rule of a campaign and its gifts. Part of event_model.dart, in
/// its own file without Firebase so the scan can run on the server (TAG-273).
library;

import 'allocated_prize.dart';

/// Represents a specific quantity of an inventory gift allocated to a promotional rule
class LinkedGiftAllocation {
  final String giftId;
  final String giftName;
  final int quantity; // e.g. 2 of 50 EGP card, 1 of 25 EGP card
  final double unitValue; // 50.0
  final String giftType; // 'voucher' | 'product'
  final String? imageUrl;

  LinkedGiftAllocation({
    required this.giftId,
    required this.giftName,
    this.quantity = 1,
    this.unitValue = 0.0,
    this.giftType = 'product',
    this.imageUrl,
  });

  bool get isVoucher {
    if (giftType == 'voucher') return true;
    if (giftType == 'product') return false;
    final clean = giftName.toLowerCase();
    return unitValue > 0 &&
        (clean.contains('فواتشر') ||
            clean.contains('فوتشر') ||
            clean.contains('قسيمة') ||
            clean.contains('قسائم') ||
            clean.contains('كارت مشتريات') ||
            clean.contains('كوبون') ||
            clean.contains('voucher') ||
            clean.contains('coupon'));
  }
  double get totalMonetaryValue => isVoucher ? (unitValue * quantity) : 0.0;

  LinkedGiftAllocation copyWith({
    String? giftId,
    String? giftName,
    int? quantity,
    double? unitValue,
    String? giftType,
    String? imageUrl,
  }) {
    return LinkedGiftAllocation(
      giftId: giftId ?? this.giftId,
      giftName: giftName ?? this.giftName,
      quantity: quantity ?? this.quantity,
      unitValue: unitValue ?? this.unitValue,
      giftType: giftType ?? this.giftType,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  /// TAG-139: a rule's linked gift saved without its type or value (older
  /// editors, the dev seed) reads back as a 0-value 'product', so a voucher
  /// card was claimed with isVoucher false, unitValue 0 and no serial field.
  /// The campaign's own stock row with the same giftId is the truth: when the
  /// linked gift has no value, take the type and value from it. A gift with a
  /// value, or with no stock row, is kept as is.
  static List<LinkedGiftAllocation> fillFromAllocatedPrizes(
    List<LinkedGiftAllocation> gifts,
    List<AllocatedPrize> prizes,
  ) {
    if (gifts.isEmpty || prizes.isEmpty) return gifts;
    return gifts.map((g) {
      if (g.unitValue > 0 || g.giftId.isEmpty) return g;
      AllocatedPrize? row;
      for (final p in prizes) {
        if (p.giftId == g.giftId) {
          row = p;
          break;
        }
      }
      if (row == null) return g;
      final type = row.isVoucher ? 'voucher' : row.giftType;
      if (type == g.giftType && row.unitValue <= 0) return g;
      return g.copyWith(giftType: type, unitValue: row.unitValue > 0 ? row.unitValue : g.unitValue);
    }).toList();
  }

  factory LinkedGiftAllocation.fromMap(Map<String, dynamic> data) {
    return LinkedGiftAllocation(
      giftId: data['giftId']?.toString() ?? '',
      giftName: data['giftName']?.toString() ?? '',
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
      unitValue: (data['unitValue'] as num?)?.toDouble() ?? 0.0,
      giftType: data['giftType']?.toString() ?? 'product',
      imageUrl: (data['imageUrl'] as String?)?.isNotEmpty == true ? (data['imageUrl'] as String) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'giftId': giftId,
      'giftName': giftName,
      'quantity': quantity,
      'unitValue': unitValue,
      'giftType': giftType,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
    };
  }
}

/// One selectable reward the customer may pick for a rule ("خيارات المكافأة").
/// Either a voucher with a value, or a gift linked from company inventory.
class RewardOption {
  final String id;
  final String kind; // 'voucher' | 'gift'
  final String label;
  final double voucherAmount;
  final String giftId;
  final String giftName;
  final String giftType; // inventory gift type: 'voucher' | 'product'
  final double unitValue;
  final String? imageUrl;
  /// Units handed out when this option is chosen (e.g. 2 chocolates). Default 1.
  final int quantity;

  const RewardOption({
    required this.id,
    this.kind = 'voucher',
    this.label = '',
    this.voucherAmount = 0.0,
    this.giftId = '',
    this.giftName = '',
    this.giftType = 'product',
    this.unitValue = 0.0,
    this.imageUrl,
    this.quantity = 1,
  });

  int get unitsPerChoice => quantity < 1 ? 1 : quantity;

  /// Same option with a different unit count (clamped to >= 1).
  RewardOption withQuantity(int q) => RewardOption(
        id: id,
        kind: kind,
        label: label,
        voucherAmount: voucherAmount,
        giftId: giftId,
        giftName: giftName,
        giftType: giftType,
        unitValue: unitValue,
        imageUrl: imageUrl,
        quantity: q < 1 ? 1 : q,
      );

  bool get isVoucher => kind == 'voucher' || giftType == 'voucher';

  /// Monetary value of one unit of this option (voucher amount, or voucher gift value).
  double get monetaryValue {
    if (kind == 'voucher') return voucherAmount > 0 ? voucherAmount : unitValue;
    return giftType == 'voucher' ? unitValue : 0.0;
  }

  String get displayLabel {
    if (label.trim().isNotEmpty) return label.trim();
    if (kind == 'gift' && giftName.trim().isNotEmpty) {
      return unitsPerChoice > 1 ? '$unitsPerChoice × ${giftName.trim()}' : giftName.trim();
    }
    final v = monetaryValue;
    final vText = v == v.roundToDouble() ? v.toInt().toString() : v.toString();
    return 'قسيمة شراء $vText جنيه';
  }

  /// Converts the chosen option into the allocation used by the claim/stock path.
  LinkedGiftAllocation toAllocation({int multiplier = 1}) {
    final q = (multiplier < 1 ? 1 : multiplier) * unitsPerChoice;
    return LinkedGiftAllocation(
      giftId: giftId,
      giftName: kind == 'gift' && giftName.trim().isNotEmpty ? giftName.trim() : displayLabel,
      quantity: q,
      unitValue: kind == 'voucher' ? monetaryValue : unitValue,
      giftType: isVoucher ? 'voucher' : 'product',
      imageUrl: imageUrl,
    );
  }

  factory RewardOption.fromMap(Map<String, dynamic> data) {
    final kind = data['kind']?.toString() == 'gift' ? 'gift' : 'voucher';
    final img = data['imageUrl']?.toString();
    return RewardOption(
      id: data['id']?.toString() ?? '',
      kind: kind,
      label: data['label']?.toString() ?? '',
      voucherAmount: (data['voucherAmount'] as num?)?.toDouble() ?? 0.0,
      giftId: data['giftId']?.toString() ?? '',
      giftName: data['giftName']?.toString() ?? '',
      giftType: data['giftType']?.toString() ?? (kind == 'voucher' ? 'voucher' : 'product'),
      unitValue: (data['unitValue'] as num?)?.toDouble() ?? 0.0,
      imageUrl: (img != null && img.isNotEmpty) ? img : null,
      quantity: (data['quantity'] as num?)?.toInt() ?? 1,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'kind': kind,
      if (label.trim().isNotEmpty) 'label': label.trim(),
      if (kind == 'voucher') 'voucherAmount': voucherAmount,
      if (giftId.isNotEmpty) 'giftId': giftId,
      if (giftName.isNotEmpty) 'giftName': giftName,
      'giftType': giftType,
      if (unitValue > 0) 'unitValue': unitValue,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
      if (unitsPerChoice > 1) 'quantity': unitsPerChoice,
    };
  }

  /// Compact record stored on the receipt when the customer picks this option.
  Map<String, dynamic> toChosenRecord({String ruleId = '', String ruleTitle = '', int quantity = 1}) {
    return {
      'optionId': id,
      'kind': kind,
      'label': displayLabel,
      'value': monetaryValue,
      if (giftId.isNotEmpty) 'giftId': giftId,
      if (ruleId.isNotEmpty) 'ruleId': ruleId,
      if (ruleTitle.isNotEmpty) 'ruleTitle': ruleTitle,
      'quantity': (quantity < 1 ? 1 : quantity) * unitsPerChoice,
      if (unitsPerChoice > 1) 'unitsPerChoice': unitsPerChoice,
    };
  }
}

/// Represents a structured promotional rule/offer condition (e.g. "Buy 1 Axe/Rexona spray -> Get 50 EGP voucher" or "Buy >= 100 EGP of Signal + Closeup -> Get 25 EGP voucher")
/// TAG-101 (TAG-99 phase 2): the inline summary of a rule whose product
/// lists live in `events/{id}/products` (written by the server callable
/// `saveCampaignProductSet`). Field names match functions/product_set.js.
class ProductSetSummary {
  final String version;
  final int count;
  final int barcodeCount;
  final int nameCount;
  final String hash;
  final List<String> coveredBrandTokens;
  final List<String> brandHints;
  final bool mentionsRollOn;
  final List<String> brandsInNames;

  /// TAG-308: the items' correct names (up to 300), put here by the server for
  /// its own scan only. Never on the campaign document.
  final List<String> readingNames;

  /// Campaign doc id the summary was read from (in memory only).
  final String eventId;

  const ProductSetSummary({
    required this.version,
    this.count = 0,
    this.barcodeCount = 0,
    this.nameCount = 0,
    this.hash = '',
    this.coveredBrandTokens = const [],
    this.brandHints = const [],
    this.mentionsRollOn = false,
    this.brandsInNames = const [],
    this.readingNames = const [],
    this.eventId = '',
  });

  static ProductSetSummary? fromRuleMap(Map<String, dynamic> data, {String eventId = ''}) {
    final version = data['productSetVersion']?.toString().trim() ?? '';
    if (version.isEmpty) return null;
    List<String> strings(Object? v) =>
        (v as List?)?.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList() ?? const [];
    return ProductSetSummary(
      version: version,
      count: (data['productSetCount'] as num?)?.toInt() ?? 0,
      barcodeCount: (data['productSetBarcodeCount'] as num?)?.toInt() ?? 0,
      nameCount: (data['productSetNameCount'] as num?)?.toInt() ?? 0,
      hash: data['productSetHash']?.toString() ?? '',
      coveredBrandTokens: strings(data['productSetCoveredBrandTokens']),
      brandHints: strings(data['productSetBrandHints']),
      mentionsRollOn: data['productSetMentionsRollOn'] == true,
      brandsInNames: strings(data['productSetBrandsInNames']),
      readingNames: strings(data['productSetReadingNames']),
      eventId: eventId,
    );
  }

  Map<String, dynamic> toRuleFields() => {
        'productSetVersion': version,
        'productSetCount': count,
        'productSetBarcodeCount': barcodeCount,
        'productSetNameCount': nameCount,
        'productSetHash': hash,
        'productSetCoveredBrandTokens': coveredBrandTokens,
        'productSetBrandHints': brandHints,
        'productSetMentionsRollOn': mentionsRollOn,
        'productSetBrandsInNames': brandsInNames,
        'hasItemScope': count > 0,
      };
}

/// TAG-128: a spend rule that covers every product of the company except
/// the items of other rules ("any Unilever product except the special offer's
/// items"). Mirrors functions/product_scope.js. When set it decides the rule's
/// membership everywhere; the rule's lists stay only for older app versions.
class ProductScope {
  static const String allCompanyExcept = 'all_company_except';

  final String type;
  final List<String> excludeRuleIds;
  final List<String> brandWords;

  const ProductScope({
    this.type = allCompanyExcept,
    this.excludeRuleIds = const [],
    this.brandWords = const [],
  });

  bool get isAllCompanyExcept => type == allCompanyExcept;

  static List<String> _clean(dynamic raw) => raw is List
      ? raw.map((v) => v?.toString().trim() ?? '').where((v) => v.isNotEmpty).toList()
      : const [];

  /// Null when [raw] is not a map (no scope on the rule).
  static ProductScope? fromRaw(dynamic raw) {
    if (raw is! Map) return null;
    return ProductScope(
      type: raw['type']?.toString() ?? '',
      excludeRuleIds: _clean(raw['excludeRuleIds']),
      brandWords: _clean(raw['brandWords']),
    );
  }

  Map<String, dynamic> toMap() => {
        'type': type,
        'excludeRuleIds': excludeRuleIds,
        'brandWords': brandWords,
      };
}

/// TAG-159: the third way a line counts for a spend rule. A line that the
/// rule's barcodes and exact names did not match still counts when it is a
/// company line (`isTargetCompany`) whose name holds one of [brandWords] as a
/// whole word, and names no other company's brand. Mirrors
/// `brandFallbackMember` in functions/product_scope.js. Older app versions
/// ignore the field and keep the list-only behaviour.
class BrandFallback {
  final List<String> brandWords;

  const BrandFallback({this.brandWords = const []});

  /// Null when [raw] is not a map (no fallback on the rule).
  static BrandFallback? fromRaw(dynamic raw) {
    if (raw is! Map) return null;
    return BrandFallback(brandWords: ProductScope._clean(raw['brandWords']));
  }

  Map<String, dynamic> toMap() => {'brandWords': brandWords};
}

class PromotionalRuleItem {
  final String id;
  final String ruleTitle;
  final String triggerProduct;
  final int minQuantity;
  final String conditionType; // 'by_quantity' | 'by_spend' | 'combo_spend'
  final double minSpend; // e.g. 100.0, 150.0, 200.0 if conditionType is by_spend or combo_spend
  final double? maxSpend; // Optional upper limit for spend range (e.g. 139.99 or 140.0)
  final double discountTolerance; // Optional discount tolerance in EGP (e.g. 5.0 EGP allows 95 EGP on 100 EGP rule)
  final String matchMode; // 'OR' | 'AND' (for combo bundles, 'AND' requires presence of all required brands/items)
  final List<String> requiredBrands; // e.g. ['سيجنال', 'كلوس اب'] or ['Signal', 'Closeup']
  final List<String> selectedProductIds; // Specific company_products IDs selected from catalog
  final List<String> selectedBarcodes; // Specific company_products barcodes selected from catalog
  final List<String> selectedProductNames; // Specific company_products names selected from catalog
  final String rewardType; // 'voucher' | 'free_product' | 'game_spin'
  final String rewardValue; // e.g. 'قسيمة مشتريات 50 ج.م' or 'كلير 90 مل هدية'
  final double rewardAmount; // 50.0 if voucher
  final bool allowMultipliers; // true if buying multiples gives multiple rewards
  final String? linkedGiftId; // ID of the linked CompanyGiftModel from inventory (legacy/fallback)
  final String? linkedGiftName; // Friendly display name of the linked gift (legacy/fallback)
  final List<LinkedGiftAllocation> linkedGifts; // Multiple allocated gifts/vouchers for this rule
  final String? gameType; // Specific delivery game: 'directGift' | 'scratch' | 'wheel' | 'chooseGift' | null (inherit from event)
  final List<RewardOption> rewardOptions; // Optional: customer picks exactly one (empty = legacy single reward)
  /// TAG-101: set when the rule's products live in events/{id}/products. The
  /// in-memory lists then hold only what was loaded for this use: the members
  /// one receipt's lines hit (ProductSetMembership), or the whole set in the
  /// editor. [toMap] never writes the lists of such a rule.
  final ProductSetSummary? productSet;
  /// TAG-102: whether [requiredBrands] (and a short trigger word) count a
  /// product that is not in the rule's own list. false: a rule that lists
  /// products matches by barcode, then the exact catalog name, only. null
  /// (rules saved before TAG-102): today's behaviour, brand words count.
  final bool? matchBrandWords;
  /// TAG-128: «every company product except rule X». Null on every rule saved
  /// before TAG-128, which then runs exactly as before.
  final ProductScope? productScope;
  /// TAG-159: barcode, then exact name, then the brand. Null on every rule
  /// saved before TAG-159, which then runs exactly as before.
  final BrandFallback? brandFallback;

  PromotionalRuleItem({
    required this.id,
    required this.ruleTitle,
    required this.triggerProduct,
    this.minQuantity = 1,
    this.conditionType = 'by_quantity',
    this.minSpend = 0.0,
    this.maxSpend,
    this.discountTolerance = 0.0,
    this.matchMode = 'OR',
    this.requiredBrands = const [],
    this.selectedProductIds = const [],
    this.selectedBarcodes = const [],
    this.selectedProductNames = const [],
    this.rewardType = 'free_product',
    required this.rewardValue,
    this.rewardAmount = 0.0,
    this.allowMultipliers = true,
    this.linkedGiftId,
    this.linkedGiftName,
    this.linkedGifts = const [],
    this.gameType,
    this.rewardOptions = const [],
    this.productSet,
    this.matchBrandWords,
    this.productScope,
    this.brandFallback,
  });

  /// TAG-102: the rule names products and must match only those products
  /// (barcode, then exact catalog name): no brand word, no company flag.
  /// TAG-128: a rule with a [productScope] is never list-only (the scope
  /// decides first; the lists are the fallback for older app versions).
  bool get listOnlyMatching => productScope == null && matchBrandWords == false && hasListedItems;

  /// TAG-128: membership comes from [productScope].
  bool get hasProductScope => productScope != null;

  /// TAG-159: the rule counts company lines by brand when the barcode and the
  /// exact name did not match.
  bool get hasBrandFallback => brandFallback != null;

  bool get isSetBacked => productSet != null;

  /// Barcodes in the whole product set (not only the loaded members).
  int get listedBarcodeCount =>
      productSet?.barcodeCount ?? selectedBarcodes.where((b) => b.trim().isNotEmpty).length;

  /// Names in the whole product set (not only the loaded members).
  int get listedNameCount =>
      productSet?.nameCount ?? selectedProductNames.where((n) => n.trim().isNotEmpty).length;

  /// The rule names products (barcodes or names), wherever they are stored.
  bool get hasListedItems => listedBarcodeCount > 0 || listedNameCount > 0;

  /// True when the customer must choose one of several rewards for this rule.
  bool get hasRewardChoice => rewardOptions.length > 1;

  bool get hasLinkedGifts => linkedGifts.isNotEmpty || (linkedGiftId != null && linkedGiftId!.isNotEmpty);

  /// Whether this rule is evaluated based on total monetary spend (e.g. >= 100 EGP) rather than piece count
  bool get isSpendBased =>
      conditionType == 'by_spend' ||
      conditionType == 'combo_spend' ||
      (conditionType != 'by_quantity' && minSpend > 0);

  /// Whether this rule defines a bounded spend range (e.g. 95 to 139 EGP)
  bool get hasSpendRange => isSpendBased && maxSpend != null && maxSpend! > minSpend;

  /// Effective minimum spend taking discount tolerance into account
  double get effectiveMinSpend =>
      isSpendBased ? (minSpend - discountTolerance).clamp(0.0, double.infinity) : 0.0;

  /// Whether this rule requires multiple brands or products together (e.g. Signal + Closeup combo)
  bool get isCombo => conditionType == 'combo_spend' || (matchMode == 'AND' && requiredBrands.length > 1);

  /// Returns total monetary value of linked vouchers
  double get totalVoucherValue {
    if (linkedGifts.isNotEmpty) {
      return linkedGifts.where((g) => g.isVoucher).fold(0.0, (total, g) => total + g.totalMonetaryValue);
    }
    return rewardAmount;
  }

  /// Formatted summary of linked gifts (e.g. "2 × فواتشر 50 جنيه + 1 × فواتشر 25 جنيه")
  String get linkedGiftsSummary {
    if (linkedGifts.isEmpty) {
      return linkedGiftName ?? '';
    }
    return linkedGifts.map((g) => g.quantity > 1 ? '${g.quantity} × ${g.giftName}' : g.giftName).join(' + ');
  }

  /// TAG-131: listed items wherever they are stored (ids, barcodes, names or
  /// the product set), for display only.
  int get listedItemCount {
    final ids = selectedProductIds.where((id) => id.trim().isNotEmpty).length;
    final b = listedBarcodeCount;
    final n = listedNameCount;
    return [ids, b, n].reduce((a, c) => a > c ? a : c);
  }

  /// TAG-131: the reward to show. A rule written outside the editor (the dev
  /// seed, a script, an older campaign) may have no [rewardValue]; its linked
  /// gifts are the reward then. Empty only when the rule names no reward.
  String get displayReward {
    if (rewardValue.trim().isNotEmpty) return rewardValue;
    final gifts = linkedGiftsSummary.trim();
    if (gifts.isNotEmpty) return gifts;
    return rewardOptions.map((o) => o.label).where((l) => l.trim().isNotEmpty).join(' / ');
  }

  /// TAG-131: the products a condition names when there is no trigger text:
  /// the listed count, else the TAG-134 fallback «منتجات العرض».
  String get _listedProductsPlain {
    final count = listedItemCount;
    if (count > 0) {
      final items = count == 1
          ? 'صنف واحد'
          : count == 2
              ? 'صنفين'
              : (count <= 10 ? '$count أصناف' : '$count صنف');
      return '$items من الكتالوج';
    }
    return 'منتجات العرض';
  }

  /// The products a condition names, never «[]».
  String get _conditionProductsText =>
      triggerProduct.trim().isNotEmpty ? '[$triggerProduct]' : _listedProductsPlain;

  /// Combo brands, else the trigger text, else the listed products.
  String get _comboProductsText => requiredBrands.isNotEmpty
      ? requiredBrands.join(' و ')
      : (triggerProduct.trim().isNotEmpty ? triggerProduct : _listedProductsPlain);

  /// Human-readable summary of the condition
  String get conditionSummaryText {
    // TAG-134 / TAG-131: a rule saved with only listed barcodes/names (no
    // free-text product) used to show «[]».
    final productText = _conditionProductsText;
    final spendInt = minSpend == minSpend.roundToDouble() ? minSpend.toInt() : minSpend;
    final toleranceText = discountTolerance > 0 ? ' (سماحية خصومات ${discountTolerance.toInt()} ج.م)' : '';
    if (hasSpendRange) {
      final maxSpendInt = maxSpend == maxSpend!.roundToDouble() ? maxSpend!.toInt() : maxSpend;
      if (isCombo) {
        final brandsList = _comboProductsText;
        return 'شراء بقيمة من $spendInt إلى $maxSpendInt ج.م من ($brandsList معاً)$toleranceText';
      } else {
        return 'شراء بقيمة من $spendInt إلى $maxSpendInt ج.م من $productText$toleranceText';
      }
    }
    if (isCombo) {
      final brandsList = _comboProductsText;
      return 'شراء بقيمة $spendInt ج.م أو أكثر من ($brandsList معاً)$toleranceText';
    } else if (isSpendBased) {
      return 'شراء بقيمة $spendInt ج.م أو أكثر من $productText$toleranceText';
    } else {
      return 'شراء كمية ($minQuantity) قطعة أو أكثر من $productText';
    }
  }

  /// [eventId]: the campaign the rule was read from; a set-backed rule needs
  /// it to load its members (never stored on the rule).
  factory PromotionalRuleItem.fromMap(Map<String, dynamic> data, {String eventId = ''}) {
    List<LinkedGiftAllocation> parsedLinkedGifts = [];
    if (data['linkedGifts'] is List) {
      parsedLinkedGifts = (data['linkedGifts'] as List)
          .map((e) => LinkedGiftAllocation.fromMap(Map<String, dynamic>.from(e as Map)))
          .where((g) => g.giftId.isNotEmpty)
          .toList();
    }

    final rawGiftId = data['linkedGiftId']?.toString();
    final rawGiftName = data['linkedGiftName']?.toString();

    // Backward compatibility: if linkedGifts is empty but linkedGiftId is present
    if (parsedLinkedGifts.isEmpty && rawGiftId != null && rawGiftId.isNotEmpty) {
      parsedLinkedGifts.add(LinkedGiftAllocation(
        giftId: rawGiftId,
        giftName: rawGiftName ?? '',
        quantity: 1,
        unitValue: (data['rewardAmount'] as num?)?.toDouble() ?? 0.0,
        giftType: data['rewardType']?.toString() ?? 'product',
      ));
    }

    final parsedRequiredBrands = (data['requiredBrands'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];

    final parsedSelectedProductIds = (data['selectedProductIds'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];

    final parsedSelectedBarcodes = (data['selectedBarcodes'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];

    final parsedSelectedProductNames = (data['selectedProductNames'] as List?)
            ?.map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList() ??
        [];

    final condType = data['conditionType']?.toString() ?? 'by_quantity';
    final rawMinSpend = (data['minSpend'] as num?)?.toDouble() ?? 0.0;
    final effectiveMinSpend = condType == 'by_quantity' ? 0.0 : rawMinSpend;
    final effectiveMaxSpend = condType == 'by_quantity' ? null : (data['maxSpend'] as num?)?.toDouble();
    final effectiveDiscountTolerance = condType == 'by_quantity' ? 0.0 : ((data['discountTolerance'] as num?)?.toDouble() ?? 0.0);

    final parsedRewardOptions = (data['rewardOptions'] is List)
        ? (data['rewardOptions'] as List)
            .whereType<Map>()
            .map((e) => RewardOption.fromMap(Map<String, dynamic>.from(e)))
            .where((o) => o.kind == 'gift' ? (o.giftId.isNotEmpty || o.giftName.isNotEmpty) : o.monetaryValue > 0 || o.label.isNotEmpty)
            .toList()
        : <RewardOption>[];

    return PromotionalRuleItem(
      id: data['id']?.toString() ?? '',
      ruleTitle: data['ruleTitle']?.toString() ?? '',
      triggerProduct: data['triggerProduct']?.toString() ?? '',
      minQuantity: (data['minQuantity'] as num?)?.toInt() ?? 1,
      conditionType: condType,
      minSpend: effectiveMinSpend,
      maxSpend: effectiveMaxSpend,
      discountTolerance: effectiveDiscountTolerance,
      matchMode: data['matchMode']?.toString() ?? 'OR',
      requiredBrands: parsedRequiredBrands,
      selectedProductIds: parsedSelectedProductIds,
      selectedBarcodes: parsedSelectedBarcodes,
      selectedProductNames: parsedSelectedProductNames,
      rewardType: data['rewardType']?.toString() ?? 'free_product',
      rewardValue: data['rewardValue']?.toString() ?? '',
      rewardAmount: (data['rewardAmount'] as num?)?.toDouble() ?? 0.0,
      allowMultipliers: data['allowMultipliers'] != false,
      linkedGiftId: rawGiftId,
      linkedGiftName: rawGiftName,
      linkedGifts: parsedLinkedGifts,
      gameType: data['gameType']?.toString(),
      rewardOptions: parsedRewardOptions,
      productSet: ProductSetSummary.fromRuleMap(data, eventId: eventId),
      matchBrandWords: data['matchBrandWords'] is bool ? data['matchBrandWords'] as bool : null,
      productScope: ProductScope.fromRaw(data['productScope']),
      brandFallback: BrandFallback.fromRaw(data['brandFallback']),
    );
  }

  Map<String, dynamic> toMap() {
    final effectiveGiftId = linkedGifts.isNotEmpty ? linkedGifts.first.giftId : (linkedGiftId ?? '');
    final effectiveGiftName = linkedGifts.isNotEmpty ? linkedGiftsSummary : (linkedGiftName ?? '');

    return {
      'id': id,
      'ruleTitle': ruleTitle,
      'triggerProduct': triggerProduct,
      'minQuantity': minQuantity,
      'conditionType': conditionType,
      'minSpend': conditionType == 'by_quantity' ? 0.0 : minSpend,
      if (conditionType != 'by_quantity' && maxSpend != null && maxSpend! > 0) 'maxSpend': maxSpend,
      if (conditionType != 'by_quantity' && discountTolerance > 0) 'discountTolerance': discountTolerance,
      'matchMode': matchMode,
      if (requiredBrands.isNotEmpty) 'requiredBrands': requiredBrands,
      // TAG-101: a set-backed rule stores the summary, never the lists.
      if (productSet != null) ...productSet!.toRuleFields(),
      if (productSet == null && selectedProductIds.isNotEmpty) 'selectedProductIds': selectedProductIds,
      if (productSet == null && selectedBarcodes.isNotEmpty) 'selectedBarcodes': selectedBarcodes,
      if (productSet == null && selectedProductNames.isNotEmpty) 'selectedProductNames': selectedProductNames,
      'rewardType': rewardType,
      'rewardValue': rewardValue,
      'rewardAmount': rewardAmount,
      'allowMultipliers': allowMultipliers,
      if (effectiveGiftId.isNotEmpty) 'linkedGiftId': effectiveGiftId,
      if (effectiveGiftName.isNotEmpty) 'linkedGiftName': effectiveGiftName,
      if (linkedGifts.isNotEmpty) 'linkedGifts': linkedGifts.map((g) => g.toMap()).toList(),
      if (gameType != null && gameType!.isNotEmpty) 'gameType': gameType,
      if (rewardOptions.isNotEmpty) 'rewardOptions': rewardOptions.map((o) => o.toMap()).toList(),
      if (matchBrandWords != null) 'matchBrandWords': matchBrandWords,
      if (productScope != null) 'productScope': productScope!.toMap(),
      if (brandFallback != null) 'brandFallback': brandFallback!.toMap(),
    };
  }

  PromotionalRuleItem copyWith({
    String? id,
    String? ruleTitle,
    String? triggerProduct,
    int? minQuantity,
    String? conditionType,
    double? minSpend,
    double? maxSpend,
    double? discountTolerance,
    String? matchMode,
    List<String>? requiredBrands,
    List<String>? selectedProductIds,
    List<String>? selectedBarcodes,
    List<String>? selectedProductNames,
    String? rewardType,
    String? rewardValue,
    double? rewardAmount,
    bool? allowMultipliers,
    String? linkedGiftId,
    String? linkedGiftName,
    List<LinkedGiftAllocation>? linkedGifts,
    String? gameType,
    List<RewardOption>? rewardOptions,
    ProductSetSummary? productSet,
    bool clearProductSet = false,
    bool? matchBrandWords,
    ProductScope? productScope,
    bool clearProductScope = false,
    BrandFallback? brandFallback,
    bool clearBrandFallback = false,
  }) {
    return PromotionalRuleItem(
      id: id ?? this.id,
      ruleTitle: ruleTitle ?? this.ruleTitle,
      triggerProduct: triggerProduct ?? this.triggerProduct,
      minQuantity: minQuantity ?? this.minQuantity,
      conditionType: conditionType ?? this.conditionType,
      minSpend: minSpend ?? this.minSpend,
      maxSpend: maxSpend ?? this.maxSpend,
      discountTolerance: discountTolerance ?? this.discountTolerance,
      matchMode: matchMode ?? this.matchMode,
      requiredBrands: requiredBrands ?? this.requiredBrands,
      selectedProductIds: selectedProductIds ?? this.selectedProductIds,
      selectedBarcodes: selectedBarcodes ?? this.selectedBarcodes,
      selectedProductNames: selectedProductNames ?? this.selectedProductNames,
      rewardType: rewardType ?? this.rewardType,
      rewardValue: rewardValue ?? this.rewardValue,
      rewardAmount: rewardAmount ?? this.rewardAmount,
      allowMultipliers: allowMultipliers ?? this.allowMultipliers,
      linkedGiftId: linkedGiftId ?? this.linkedGiftId,
      linkedGiftName: linkedGiftName ?? this.linkedGiftName,
      linkedGifts: linkedGifts ?? this.linkedGifts,
      gameType: gameType ?? this.gameType,
      rewardOptions: rewardOptions ?? this.rewardOptions,
      productSet: clearProductSet ? null : (productSet ?? this.productSet),
      matchBrandWords: matchBrandWords ?? this.matchBrandWords,
      productScope: clearProductScope ? null : (productScope ?? this.productScope),
      brandFallback: clearBrandFallback ? null : (brandFallback ?? this.brandFallback),
    );
  }
}

/// `consuming`, or `exclusive` for anything else (missing included).
String normalizeSpendLadderMode(dynamic raw) {
  final value = raw?.toString().trim().toLowerCase();
  if (value == 'consuming') return 'consuming';
  return 'exclusive';
}
