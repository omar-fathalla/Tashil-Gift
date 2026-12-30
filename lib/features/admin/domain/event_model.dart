import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../core/utils/branch_names.dart';
import '../../../../core/utils/receipt_date_window.dart';
import 'linked_gift_cleanup.dart';
import 'playable_chances.dart';
import 'campaign_branding.dart';

part 'rep_stock.dart';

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

/// Represents a single prize allocated to a campaign or specific branch from the company's master inventory.
class AllocatedPrize {
  final String giftId;
  final String name;
  final int allocatedQuantity;
  final int remainingQuantity;
  final String branchId;
  final String branchName;
  final String giftType; // 'product' | 'voucher'
  final double unitValue; // Denomination per card for vouchers (e.g. 25.0, 50.0, 100.0)
  final String? imageUrl;

  AllocatedPrize({
    required this.giftId,
    required this.name,
    required this.allocatedQuantity,
    required this.remainingQuantity,
    this.branchId = '',
    this.branchName = '',
    this.giftType = 'product',
    this.unitValue = 0.0,
    this.imageUrl,
  });

  /// A row with no branch id and no branch name ("all branches").
  bool get isGeneral => branchId.trim().isEmpty && branchName.trim().isEmpty;

  /// The stock row of a gift the customer won, for what the win message says
  /// about it (TAG-304): by id, else by the whole name as the game shows it.
  /// Null when no row matches, or when branches disagree on its type or value.
  static AllocatedPrize? rowOf(List<AllocatedPrize> rows, String prize, {String giftId = ''}) {
    final id = giftId.trim();
    final name = prize.trim();
    var found = id.isEmpty ? const <AllocatedPrize>[] : [for (final p in rows) if (p.giftId.trim() == id) p];
    if (found.isEmpty && name.isNotEmpty) {
      found = [
        for (final p in rows)
          if (p.name.trim() == name || EventModel.wheelLabelOf(p).trim() == name) p,
      ];
    }
    if (found.isEmpty) return null;
    final row = found.first;
    return found.every((p) => p.isVoucher == row.isVoucher && p.unitValue == row.unitValue) ? row : null;
  }

  bool get isVoucher {
    if (giftType == 'voucher') return true;
    if (giftType == 'product') return false;
    final clean = name.toLowerCase();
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

  /// Calculates how many physical voucher cards should be deducted/handed over for a given winning cash amount.
  /// Example: Winning 100 EGP with 50 EGP vouchers -> 2 cards.
  /// Example: Winning 100 EGP with 25 EGP vouchers -> 4 cards.
  int calculateVoucherUnitsForAmount(double targetAmount) {
    if (!isVoucher || unitValue <= 0) return 1;
    if (targetAmount <= 0) return 1;
    final units = (targetAmount / unitValue).ceil();
    return units > 0 ? units : 1;
  }

  AllocatedPrize copyWith({
    String? giftId,
    String? name,
    int? allocatedQuantity,
    int? remainingQuantity,
    String? branchId,
    String? branchName,
    String? giftType,
    double? unitValue,
    String? imageUrl,
  }) {
    return AllocatedPrize(
      giftId: giftId ?? this.giftId,
      name: name ?? this.name,
      allocatedQuantity: allocatedQuantity ?? this.allocatedQuantity,
      remainingQuantity: remainingQuantity ?? this.remainingQuantity,
      branchId: branchId ?? this.branchId,
      branchName: branchName ?? this.branchName,
      giftType: giftType ?? this.giftType,
      unitValue: unitValue ?? this.unitValue,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  factory AllocatedPrize.fromMap(Map<String, dynamic> data) {
    String rawName = (data['name'] as String? ?? '').trim();
    final cleanName = rawName.toLowerCase();
    final isExplicitVoucherName = cleanName.contains('فواتشر') ||
        cleanName.contains('فوتشر') ||
        cleanName.contains('قسيمة') ||
        cleanName.contains('قسائم') ||
        cleanName.contains('كارت مشتريات') ||
        cleanName.contains('كوبون') ||
        cleanName.contains('voucher') ||
        cleanName.contains('coupon');

    final declaredType = data['giftType'] as String?;
    final rawType = declaredType != null && declaredType.isNotEmpty
        ? declaredType
        : (isExplicitVoucherName ? 'voucher' : 'product');

    final rawUnitVal = (rawType == 'voucher' || isExplicitVoucherName)
        ? ((data['unitValue'] as num?)?.toDouble() ?? 0.0)
        : 0.0;
    final giftId = (data['giftId'] as String? ?? '').trim();

    // Self-healing: if name is empty, or is a raw Firestore ID (e.g. 20-character alphanumeric ID)
    final isRawId = rawName.isEmpty ||
        (rawName == giftId && RegExp(r'^[a-zA-Z0-9_-]{15,35}$').hasMatch(rawName)) ||
        RegExp(r'^[a-zA-Z0-9]{18,30}$').hasMatch(rawName);

    if (isRawId) {
      if (rawType == 'voucher' || rawUnitVal > 0) {
        final formattedVal = rawUnitVal == rawUnitVal.roundToDouble() ? rawUnitVal.toInt() : rawUnitVal;
        rawName = rawUnitVal > 0 ? 'فواتشر $formattedVal جنيه' : 'كارت فواتشر مشتريات';
      } else {
        rawName = 'هدية ترويجية مميزة';
      }
    }

    return AllocatedPrize(
      giftId: giftId,
      name: rawName,
      allocatedQuantity: (data['allocatedQuantity'] as num?)?.toInt() ?? 0,
      remainingQuantity: (data['remainingQuantity'] as num?)?.toInt() ?? 0,
      branchId: data['branchId'] ?? '',
      branchName: data['branchName'] ?? '',
      giftType: rawType,
      unitValue: rawUnitVal,
      imageUrl: (data['imageUrl'] as String?)?.isNotEmpty == true ? (data['imageUrl'] as String) : null,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'giftId': giftId,
      'name': name,
      'allocatedQuantity': allocatedQuantity,
      'remainingQuantity': remainingQuantity,
      'giftType': giftType,
      'unitValue': unitValue,
      if (branchId.isNotEmpty) 'branchId': branchId,
      if (branchName.isNotEmpty) 'branchName': branchName,
      if (imageUrl != null && imageUrl!.isNotEmpty) 'imageUrl': imageUrl,
    };
  }

  /// Checks whether this allocated prize is assigned to or compatible with [branch].
  /// Matches against branchId, branchName, and fuzzy normalized branch tokens.
  bool matchesBranch(String branch) {
    final b = branch.trim();
    if (b.isEmpty) return true;
    if (branchId.trim().isEmpty && branchName.trim().isEmpty) return true;
    if (branchId.trim().toLowerCase() == b.toLowerCase()) return true;
    if (branchName.trim().toLowerCase() == b.toLowerCase()) return true;
    return BranchNames.matchesBranchName(branchName, b) ||
        BranchNames.matchesBranchName(branchId, b);
  }
}

class EventModel {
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

  static String normalizeSpendLadderMode(dynamic raw) {
    final value = raw?.toString().trim().toLowerCase();
    if (value == 'consuming') return 'consuming';
    return 'exclusive';
  }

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
  static String wheelLabelOf(AllocatedPrize p) {
    String name = p.name.trim();
    if (p.isVoucher && p.unitValue > 0) {
      final val = p.unitValue == p.unitValue.roundToDouble() ? p.unitValue.toInt() : p.unitValue;
      if (!name.contains('$val')) {
        name = '$name ($val ج.م)';
      }
    }
    return name;
  }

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
