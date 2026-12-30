/// The campaign rules on a read receipt: names completed from the catalog,
/// rules met, chances. Moved unchanged out of ai_receipt_service.dart
/// (TAG-273); see receipt_lines.dart for what may be imported here.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:meta/meta.dart';

import '../../features/admin/domain/promotional_rule.dart';
import '../constants/known_brands.dart';
import '../services/catalog_barcode_fill.dart';
import '../utils/arabic_digits.dart';
import '../utils/barcode_match.dart';
import 'product_set_membership.dart';
import 'receipt_lines.dart';

/// Robust engine for resolving which promotional rule and gift/voucher is earned from receipt analysis.
class PromotionalRuleMatcher {
  /// Extracts all candidate brand names dynamically from promotional rules
  /// (from requiredBrands, selectedProductNames, triggerProduct, ruleTitle).
  static Set<String> _extractCampaignBrands(List<PromotionalRuleItem> rules) {
    final Set<String> brands = {};
    for (final rule in rules) {
      for (final b in rule.requiredBrands) {
        if (b.trim().isNotEmpty) brands.add(b.trim());
      }
      if (rule.triggerProduct.trim().isNotEmpty) {
        brands.add(rule.triggerProduct.trim());
      }
      if (rule.ruleTitle.trim().isNotEmpty) {
        brands.add(rule.ruleTitle.trim());
      }
      // TAG-101: a set-backed rule's first words come from its summary.
      final names = rule.isSetBacked ? rule.productSet!.brandHints : rule.selectedProductNames;
      for (final pName in names) {
        final words = pName.trim().split(' ');
        if (words.isNotEmpty && words.first.length >= 3) {
          brands.add(words.first);
        }
      }
    }
    return brands;
  }

  /// Resolves the winning promotional rule for an analyzed receipt.
  ///
  /// Priorities:
  /// 1. Direct matchedRuleId from AI analysis (if valid and found).
  /// 2. Direct matchedRuleTitle from AI analysis.
  /// 3. Direct matchedRewardValue from AI analysis.
  /// 4. Intelligent NLP tokenization and quantity-tiered matching on extracted products.
  /// 5. Single-rule campaign fallback (if the event only has 1 rule).
  ///
  /// Returns `null` if no rule conditions are satisfied (preventing false awards).
  static PromotionalRuleItem? match({
    AiReceiptAnalysisResult? result,
    String matchedRuleId = '',
    String matchedRuleTitle = '',
    String matchedRewardValue = '',
    List<ExtractedProductItem> extractedProducts = const [],
    required List<PromotionalRuleItem> promotionalRules,
  }) {
    if (promotionalRules.isEmpty) return null;

    final effectiveRuleId = (result != null && result.matchedRuleId.isNotEmpty)
        ? result.matchedRuleId
        : matchedRuleId;
    final effectiveRuleTitle =
        (result != null && result.matchedRuleTitle.isNotEmpty)
        ? result.matchedRuleTitle
        : matchedRuleTitle;
    final effectiveRewardValue =
        (result != null && result.matchedRewardValue.isNotEmpty)
        ? result.matchedRewardValue
        : matchedRewardValue;
    final effectiveProducts =
        (result != null && result.extractedProducts.isNotEmpty)
        ? result.extractedProducts
        : extractedProducts;

    // 1. Direct ID match from Gemini
    if (effectiveRuleId.trim().isNotEmpty) {
      final cleanId = effectiveRuleId.trim().toLowerCase();
      final match = promotionalRules
          .where((r) => r.id.trim().toLowerCase() == cleanId)
          .firstOrNull;
      if (match != null) return match;
    }

    // 2. Direct Title match from Gemini
    if (effectiveRuleTitle.trim().isNotEmpty) {
      final titleNorm = _normalize(effectiveRuleTitle);
      final match = promotionalRules
          .where((r) => _normalize(r.ruleTitle) == titleNorm)
          .firstOrNull;
      if (match != null) return match;
    }

    // 3. Direct Reward Value match from Gemini
    if (effectiveRewardValue.trim().isNotEmpty) {
      final rewardNorm = _normalize(effectiveRewardValue);
      final match = promotionalRules
          .where((r) => _normalize(r.rewardValue) == rewardNorm)
          .firstOrNull;
      if (match != null) return match;
    }

    // 4. Smart NLP token, spend-based, and quantity-tiered match on extractedProducts
    if (effectiveProducts.isNotEmpty) {
      final matchingRulesWithScores = <PromotionalRuleItem, int>{};
      final campaignBrands = _extractCampaignBrands(promotionalRules);

      for (final rule in promotionalRules) {
        if (rule.isSpendBased) {
          // Check combo requirement if applicable
          if (rule.isCombo && rule.requiredBrands.isNotEmpty) {
            final Set<String> foundBrands = {};
            for (final p in effectiveProducts) {
              final pNorm = _normalize(p.name);
              for (final rb in rule.requiredBrands) {
                final rbNorm = _normalize(rb);
                if (pNorm.contains(rbNorm)) {
                  foundBrands.add(rb);
                }
              }
            }
            if (!rule.requiredBrands.every((rb) => foundBrands.contains(rb))) {
              continue;
            }
          }

          double totalSpend = 0.0;
          int matchedItemCount = 0;
          for (final p in effectiveProducts) {
            if (_matchesProduct(p, rule.triggerProduct, rule, campaignBrands, promotionalRules)) {
              totalSpend += p.actualLineSpend;
              matchedItemCount++;
            }
          }

          if (matchedItemCount > 0 &&
              rule.minSpend > 0 &&
              totalSpend >= rule.minSpend) {
            // Weight minSpend heavily so higher spend tier beats lower spend tier
            final score = (rule.minSpend.toInt() * 100) + matchedItemCount;
            matchingRulesWithScores[rule] = score;
          }
        } else {
          int totalMatchedQty = 0;
          int matchedItemCount = 0;

          for (final p in effectiveProducts) {
            if (_matchesProduct(p, rule.triggerProduct, rule, campaignBrands, promotionalRules)) {
              totalMatchedQty += getEffectiveProductQuantity(p);
              matchedItemCount++;
            }
          }

          if (matchedItemCount > 0 && totalMatchedQty >= rule.minQuantity) {
            // Weight minQuantity heavily so 2-pcs tier beats 1-pc tier
            final score = (rule.minQuantity * 100) + matchedItemCount;
            matchingRulesWithScores[rule] = score;
          }
        }
      }

      if (matchingRulesWithScores.isNotEmpty) {
        final sorted = matchingRulesWithScores.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        return sorted.first.key;
      }
    }

    // 5. Spend-based fallback for company-wide spend promotions (e.g. spend >= 350 EGP on sponsor products)
    if (result != null && result.targetCompanyTotal > 0) {
      final eligibleSpendRules = promotionalRules
          .where((r) => r.isSpendBased && !r.isCombo && result.targetCompanyTotal >= r.effectiveMinSpend)
          .toList()
        ..sort((a, b) => b.effectiveMinSpend.compareTo(a.effectiveMinSpend));
      if (eligibleSpendRules.isNotEmpty) {
        return eligibleSpendRules.first;
      }
    }

    return null;
  }

  /// Evaluates the promotional rule, and deterministically calculates the quantity multiplier
  /// and total voucher monetary value when buying multiples of the trigger products.
  static MatchedPromotionalRuleResult? matchWithMultiplier({
    AiReceiptAnalysisResult? result,
    String matchedRuleId = '',
    String matchedRuleTitle = '',
    String matchedRewardValue = '',
    List<ExtractedProductItem> extractedProducts = const [],
    required List<PromotionalRuleItem> promotionalRules,
    bool allowCampaignMultipliers = true,
  }) {
    final matchedRule = match(
      result: result,
      matchedRuleId: matchedRuleId,
      matchedRuleTitle: matchedRuleTitle,
      matchedRewardValue: matchedRewardValue,
      extractedProducts: extractedProducts,
      promotionalRules: promotionalRules,
    );

    if (matchedRule == null) return null;

    final effectiveProducts =
        (result != null && result.extractedProducts.isNotEmpty)
        ? result.extractedProducts
        : extractedProducts;

    // Calculate total quantity & spend of trigger products purchased
    int totalTriggerQty = 0;
    double totalTriggerSpend = 0.0;
    final campaignBrands = _extractCampaignBrands(promotionalRules);
    if (effectiveProducts.isNotEmpty) {
      for (final p in effectiveProducts) {
        if (_matchesProduct(
          p,
          matchedRule.triggerProduct,
          matchedRule,
          campaignBrands,
          promotionalRules,
        )) {
          final qty = getEffectiveProductQuantity(p);
          totalTriggerQty += qty;
          totalTriggerSpend += p.actualLineSpend;
        }
      }
    } else if (result != null && result.targetCompanyTotal > 0 && matchedRule.isSpendBased) {
      totalTriggerSpend = result.targetCompanyTotal;
    }

    // Determine multiplier
    int multiplier = 1;
    if (matchedRule.isSpendBased) {
      final effectiveMin = matchedRule.effectiveMinSpend > 0
          ? matchedRule.effectiveMinSpend
          : matchedRule.minSpend;
      if (effectiveMin > 0 && totalTriggerSpend >= effectiveMin) {
        if (allowCampaignMultipliers) {
          final divisor = matchedRule.minSpend > 0 ? matchedRule.minSpend : effectiveMin;
          multiplier = divisor > 0 ? (totalTriggerSpend ~/ divisor) : 1;
          if (multiplier < 1) multiplier = 1;
        } else {
          multiplier = 1;
        }
      }
    } else {
      if (matchedRule.minQuantity > 0 &&
          totalTriggerQty >= matchedRule.minQuantity) {
        if (allowCampaignMultipliers) {
          multiplier = totalTriggerQty ~/ matchedRule.minQuantity;
          if (multiplier < 1) multiplier = 1;
        } else {
          multiplier = 1;
        }
      }
    }

    final double baseAmount = matchedRule.totalVoucherValue > 0
        ? matchedRule.totalVoucherValue
        : (matchedRule.rewardAmount > 0
              ? matchedRule.rewardAmount
              : (result?.matchedRewardAmount ?? 0.0));
    final double totalAmount = baseAmount * multiplier;

    final multipliedLinkedGifts = matchedRule.linkedGifts.map((g) {
      return g.copyWith(quantity: g.quantity * multiplier);
    }).toList();

    String prizeSummary;
    if (multiplier > 1) {
      if (matchedRule.rewardType == 'voucher' || baseAmount > 0) {
        final totalInt = totalAmount == totalAmount.roundToDouble()
            ? totalAmount.toInt()
            : totalAmount;
        prizeSummary =
            '$multiplier × ${matchedRule.rewardValue} (إجمالي $totalInt جنيه)';
      } else {
        prizeSummary = '$multiplier × ${matchedRule.rewardValue}';
      }
    } else {
      prizeSummary = matchedRule.rewardValue;
    }

    return MatchedPromotionalRuleResult(
      rule: matchedRule,
      multiplier: multiplier,
      totalTriggerQuantity: totalTriggerQty > 0
          ? totalTriggerQty
          : matchedRule.minQuantity,
      totalRewardAmount: totalAmount,
      formattedPrizeSummary: prizeSummary,
      multipliedLinkedGifts: multipliedLinkedGifts,
    );
  }

  /// Evaluates ALL promotional rules against the receipt products,
  /// grouping by unique trigger product family so higher tiers beat lower tiers,
  /// and different products purchased together in the same receipt ALL produce rewards!
  ///
  static ({List<MatchedPromotionalRuleResult> results, Set<int> indices})
      _matchConsumingSpendGroup({
    required List<PromotionalRuleItem> group,
    required List<ExtractedProductItem> products,
    required Map<int, int> remainingItemQuantities,
    required Set<String> campaignBrands,
    required List<PromotionalRuleItem> promotionalRules,
    required bool allowCampaignMultipliers,
  }) {
    final tiers = group.where((rule) => rule.isSpendBased).toList()
      ..sort((a, b) => b.effectiveMinSpend.compareTo(a.effectiveMinSpend));
    final indices = <int>{};
    final names = <String>[];
    final remainingSpendByIndex = <int, double>{};
    for (var i = 0; i < products.length; i++) {
      final remaining = remainingItemQuantities[i] ?? 0;
      if (remaining <= 0) continue;
      final product = products[i];
      final included = tiers.any((rule) =>
          hasExplicitSpendMembership(product, rule) &&
          _matchesProduct(
            product,
            rule.triggerProduct,
            rule,
            campaignBrands,
            promotionalRules,
            false,
          ));
      if (!included) continue;
      final totalQty = getEffectiveProductQuantity(product);
      final full = product.netEligibleLineSpend;
      remainingSpendByIndex[i] = totalQty > 0 ? full * (remaining / totalQty) : full;
      indices.add(i);
      names.add(product.name);
    }

    final results = <MatchedPromotionalRuleResult>[];
    final pool = remainingSpendByIndex.values.fold<double>(0, (sum, value) => sum + value);
    for (final rule in tiers) {
      final minimum = rule.minSpend > 0 ? rule.minSpend : rule.effectiveMinSpend;
      if (minimum <= 0) continue;
      final eligibleIndexes = <int>[];
      var eligible = 0.0;
      for (final entry in remainingSpendByIndex.entries) {
        if (entry.value <= 0) continue;
        final product = products[entry.key];
        final matchesTier = hasExplicitSpendMembership(product, rule) &&
            _matchesProduct(
              product,
              rule.triggerProduct,
              rule,
              campaignBrands,
              promotionalRules,
              false,
            );
        if (!matchesTier) continue;
        eligible += entry.value;
        eligibleIndexes.add(entry.key);
      }
      var count = allowCampaignMultipliers ? eligible ~/ minimum : 0;
      if (!allowCampaignMultipliers &&
          eligible + rule.discountTolerance >= minimum) {
        count = 1;
      } else if (allowCampaignMultipliers &&
          count < 1 &&
          rule.discountTolerance > 0 &&
          eligible + rule.discountTolerance >= minimum) {
        count = 1;
      }
      if (count < 1) continue;
      var toConsume = minimum * count;
      for (final index in eligibleIndexes) {
        if (toConsume <= 0) break;
        final left = remainingSpendByIndex[index] ?? 0;
        if (left <= 0) continue;
        final take = math.min(left, toConsume);
        remainingSpendByIndex[index] = left - take;
        toConsume -= take;
      }
      final baseAmount = rule.totalVoucherValue > 0
          ? rule.totalVoucherValue
          : (rule.rewardAmount > 0 ? rule.rewardAmount : 0.0);
      final gifts = rule.linkedGifts
          .map((gift) => gift.copyWith(quantity: gift.quantity * count))
          .toList();
      results.add(MatchedPromotionalRuleResult(
        rule: rule,
        multiplier: count,
        totalTriggerQuantity: count,
        totalRewardAmount: baseAmount * count,
        formattedPrizeSummary: _prizeSummary(rule, count, baseAmount),
        multipliedLinkedGifts: gifts,
        qualifyingProductNames: names,
        qualifyingSpend: pool,
      ));
      if (!allowCampaignMultipliers) break;
    }
    return (results: results, indices: indices);
  }

  /// [maxUnitsPerReceipt]: when non-null the campaign's per-receipt unit cap
  /// is enforced on the result (see [capMatchedRuleUnits]). A cap above 1 trims.
  /// A cap of 0 or 1 does not: an exclusive ladder keeps its top tier and one
  /// remainder tier, and other campaigns keep today's switch behaviour.
  static List<MatchedPromotionalRuleResult> matchAllWithMultipliers({
    AiReceiptAnalysisResult? result,
    List<ExtractedProductItem> extractedProducts = const [],
    required List<PromotionalRuleItem> promotionalRules,
    bool allowCampaignMultipliers = true,
    bool capSpendToAiTotal = true,
    int? maxUnitsPerReceipt,
    String spendLadderMode = 'exclusive',
  }) {
    List<MatchedPromotionalRuleResult> run(
      List<PromotionalRuleItem> rules, {
      Set<String>? generalAcceptedLines,
    }) =>
        _matchAllUncappedInScope(
          result: result,
          extractedProducts: extractedProducts,
          promotionalRules: rules,
          allowCampaignMultipliers: allowCampaignMultipliers,
          capSpendToAiTotal: capSpendToAiTotal,
          spendLadderMode: spendLadderMode,
          generalAcceptedLines: generalAcceptedLines,
        );
    // A cap of 1 is the old one-gift clamp. On an exclusive ladder it must not
    // drop the remainder tier; a cap set above 1 still trims, switch on or off.
    final int cap;
    if (maxUnitsPerReceipt == null) {
      cap = 0;
    } else {
      final bool ladder = normalizeSpendLadderMode(spendLadderMode) != 'consuming' &&
          hasExclusiveSpendLadder(promotionalRules);
      cap = ladder
          ? (maxUnitsPerReceipt > 1 ? maxUnitsPerReceipt : 0)
          : (allowCampaignMultipliers && maxUnitsPerReceipt > 0 ? maxUnitsPerReceipt : 0);
    }
    List<MatchedPromotionalRuleResult> capped(List<MatchedPromotionalRuleResult> m) => cap <= 0
        ? m
        : capMatchedRuleUnits(
            m,
            allowMultipleChances: true,
            maxChancesPerReceipt: cap,
          );
    // Each way of pricing is compared after the per-receipt cap (TAG-127), so
    // the way that wins is the one that pays most once trimmed. On a tie the
    // earlier way stays.
    var best = capped(run(promotionalRules));
    void consider(List<MatchedPromotionalRuleResult> m) {
      final c = capped(m);
      if (matchedValue(c) > matchedValue(best)) best = c;
    }

    // TAG-102: a line counts toward one offer only. When a special offer
    // holds a company line that a company-wide spend rule would also count,
    // the receipt gets whichever way pays the customer more.
    if (normalizeSpendLadderMode(spendLadderMode) != 'consuming') {
      final lines = (result != null && result.extractedProducts.isNotEmpty)
          ? result.extractedProducts
          : extractedProducts;
      final holding = specialRulesHoldingCompanyLines(lines, promotionalRules);
      if (holding.isNotEmpty) {
        consider(run(promotionalRules.where((r) => !holding.contains(r.id)).toList()));
      }
      // TAG-127: a narrow offer (its own list, «from the following items
      // only») also took lines outside its list that a company-wide spend rule
      // accepts by its brand words (an item missing from the lists, a carton
      // barcode). Two more ways are priced: the narrow offer kept to its own
      // list for those lines, and the campaign without the narrow offers that
      // hold them. The receipt keeps the way that pays the customer most, so
      // it never gets less than before.
      final accepted = linesAcceptedByGeneralSpendRule(lines, promotionalRules);
      if (accepted.isNotEmpty) {
        final narrow = narrowRulesHoldingGeneralLines(lines, promotionalRules, accepted);
        if (narrow.isNotEmpty) {
          consider(run(promotionalRules, generalAcceptedLines: accepted));
          consider(run(promotionalRules.where((r) => !narrow.contains(r.id)).toList()));
        }
      }
    }
    return best;
  }

  /// TAG-102: ids of the narrow spend rules (not company-wide) that hold, by
  /// their own match, a company line of [lines] while the campaign also has a
  /// company-wide spend rule that lists that line too (barcode or full name).
  static Set<String> specialRulesHoldingCompanyLines(
    List<ExtractedProductItem> lines,
    List<PromotionalRuleItem> rules,
  ) {
    bool spend(PromotionalRuleItem r) => !r.isCombo && (r.isSpendBased || r.conditionType == 'by_spend');
    final general = rules.where((r) => spend(r) && isCompanyWideSpendRule(r) && !r.listOnlyMatching).toList();
    if (general.isEmpty) return const {};
    final out = <String>{};
    for (final rule in rules) {
      if (!spend(rule) || general.contains(rule)) continue;
      // Only a line the general rule lists too (barcode or full name) is in
      // both offers; a line only the special offer lists stays with it.
      final holds = lines.any((line) =>
          line.isTargetCompany &&
          _matchesProduct(line, rule.triggerProduct, rule, null, rules, false) &&
          general.any((g) => g.hasProductScope
              ? productScopeMember(line, g, rules)
              : listedItemMatch(line, g)));
      if (holds) out.add(rule.id);
    }
    return out;
  }

  /// TAG-127: a spend rule that covers the whole company and matches by its
  /// brand words (not list-only). Its acceptance of a line is what keeps a
  /// narrow offer off that line.
  static bool _isGeneralBrandWordSpendRule(PromotionalRuleItem r) =>
      !r.isCombo &&
      (r.isSpendBased || r.conditionType == 'by_spend') &&
      isCompanyWideSpendRule(r) &&
      !r.listOnlyMatching;

  /// TAG-127: a spend offer with its own product list that does not cover the
  /// whole company (e.g. «300 -> 50 from the following items only»).
  static bool isNarrowListedSpendRule(PromotionalRuleItem r) =>
      !r.isCombo &&
      (r.isSpendBased || r.conditionType == 'by_spend') &&
      r.hasListedItems &&
      !isCompanyWideSpendRule(r);

  /// TAG-127: key of a receipt line for [linesAcceptedByGeneralSpendRule]:
  /// what decides a match (company flag, barcode, name), so a copy of the
  /// same line has the same key.
  static String generalLineKey(ExtractedProductItem p) =>
      '${p.isTargetCompany ? 1 : 0}|${p.barcode.trim()}|${_normalize(p.name)}';

  /// TAG-127: keys ([generalLineKey]) of the company lines of [lines] that a
  /// company-wide spend rule of [rules] accepts by its own list or brand
  /// words. The company flag alone (the spend bypass) does not count, so a
  /// company line with no barcode and no brand word is not in the set.
  static Set<String> linesAcceptedByGeneralSpendRule(
    List<ExtractedProductItem> lines,
    List<PromotionalRuleItem> rules,
  ) {
    final general = rules.where(_isGeneralBrandWordSpendRule).toList();
    if (general.isEmpty || !rules.any(isNarrowListedSpendRule)) return const {};
    final out = <String>{};
    for (final line in lines) {
      // Like the server's ladder pool, only a company line can move there.
      if (!line.isTargetCompany) continue;
      final key = generalLineKey(line);
      if (out.contains(key)) continue;
      if (general.any((g) => _matchesProduct(line, g.triggerProduct, g, null, rules, false))) {
        out.add(key);
      }
    }
    return out;
  }

  /// TAG-127: ids of the narrow offers ([isNarrowListedSpendRule]) that, by
  /// their own match, hold a line of [lines] outside their own list while a
  /// company-wide spend rule accepts it ([accepted]).
  static Set<String> narrowRulesHoldingGeneralLines(
    List<ExtractedProductItem> lines,
    List<PromotionalRuleItem> rules,
    Set<String> accepted,
  ) {
    final out = <String>{};
    for (final rule in rules) {
      if (!isNarrowListedSpendRule(rule)) continue;
      final holds = lines.any((line) =>
          accepted.contains(generalLineKey(line)) &&
          !listedItemMatch(line, rule) &&
          _matchesProduct(line, rule.triggerProduct, rule, null, rules, false));
      if (holds) out.add(rule.id);
    }
    return out;
  }

  /// TAG-127: while one way of pricing a receipt is computed, the keys of the
  /// lines a narrow offer may not take outside its own list. Null otherwise.
  /// The matcher is synchronous, so the value never leaks between receipts.
  static Set<String>? _generalAcceptedLineKeys;

  /// Total value of a match: each rule's unit value times its units.
  static double matchedValue(List<MatchedPromotionalRuleResult> matches) =>
      matches.fold<double>(0, (sum, m) => sum + _ruleUnitValue(m) * matchedRuleUnits(m));

  /// Number of gift units a matched rule hands over.
  /// Award units of one matched rule = its offer count (multiplier). A rule
  /// whose single offer hands over several pieces (e.g. 6 bags) still counts
  /// as ONE unit, so the cap never splits an offer.
  static int matchedRuleUnits(MatchedPromotionalRuleResult r) {
    return r.multiplier > 0 ? r.multiplier : 1;
  }

  static double _ruleUnitValue(MatchedPromotionalRuleResult r) {
    double best = 0;
    for (final g in r.rule.linkedGifts) {
      if (g.unitValue > best) best = g.unitValue;
    }
    for (final option in r.rule.rewardOptions) {
      if (option.monetaryValue > best) best = option.monetaryValue;
    }
    if (best > 0) return best;
    if (r.rule.rewardAmount > 0) return r.rule.rewardAmount;
    return r.rule.totalVoucherValue > 0 ? r.rule.totalVoucherValue : 0.0;
  }

  /// Barcode, catalog name, or an explicit brand token. A company flag alone
  /// is not membership, so an ambiguous OCR line cannot enter a consuming ladder.
  static bool hasExplicitSpendMembership(
    ExtractedProductItem product,
    PromotionalRuleItem rule, [
    List<PromotionalRuleItem>? rules,
  ]) {
    final barcode = product.barcode.trim();
    if (barcode.isNotEmpty && rule.selectedBarcodes.isNotEmpty) {
      if (rule.selectedBarcodes.any((b) => b.trim() == barcode)) return true;
      if (rule.selectedBarcodes.any((b) => barcodePrefixVariant(barcode, b))) {
        return true;
      }
    }
    final name = _normalize(product.name);
    if (name.isEmpty) return false;
    if (rule.selectedProductNames.any((sel) {
      final normalized = _normalize(sel);
      return normalized.isNotEmpty && normalized == name;
    })) {
      return true;
    }
    // TAG-159: the brand fallback is the third step.
    if (brandFallbackMember(product, rule, rules)) return true;
    // TAG-102: a list-only rule never matches by a brand word.
    if (rule.listOnlyMatching) return false;
    final brands = <String>[
      ...rule.requiredBrands,
      if (rule.triggerProduct.trim().isNotEmpty &&
          rule.triggerProduct.trim().split(RegExp(r'\s+')).length <= 3)
        rule.triggerProduct.trim(),
    ];
    for (final brand in brands) {
      final normalized = _normalize(brand);
      if (normalized.length >= 3 && name.contains(normalized)) return true;
    }
    return false;
  }

  /// Shown when a consuming campaign has no spend rule. A company flag is not
  /// a substitute, and no gift is awarded.
  static const String missingSpendRulesMessage =
      'تعذر احتساب الهدايا: حملة شرائح الإنفاق لا تحتوي على قاعدة إنفاق، ولا تُحتسب إشارة الشركة بديلاً عن ذلك.';

  /// Same predicate the server uses before it will open a consuming round.
  static bool isConsumingSpendRule(PromotionalRuleItem rule) =>
      rule.conditionType != 'by_quantity' && rule.minSpend > 0;

  /// Eligible net counts only explicit members. Invoice net counts every line
  /// after that line's own discount. Exclusive mode still uses the company flag.
  /// A consuming campaign with no spend rule has no eligible spend.
  static ({double eligibleNet, double invoiceNet}) spendTotals({
    required List<ExtractedProductItem> products,
    required List<PromotionalRuleItem> rules,
    required String spendLadderMode,
  }) {
    final invoiceNet = products.fold<double>(0, (sum, product) => sum + product.netEligibleLineSpend);
    final spendRules = rules.where(isConsumingSpendRule).toList();
    if (spendLadderMode == 'consuming' && spendRules.isEmpty) {
      return (eligibleNet: 0, invoiceNet: invoiceNet);
    }
    var eligible = 0.0;
    for (final product in products) {
      final member = spendLadderMode == 'consuming'
          ? spendRules.any((rule) => hasExplicitSpendMembership(product, rule))
          : product.isTargetCompany;
      if (member) eligible += product.netEligibleLineSpend;
    }
    return (eligibleNet: eligible, invoiceNet: invoiceNet);
  }

  static List<ExtractedProductItem> clearUnprovenCompanyFlags({
    required List<ExtractedProductItem> products,
    required List<PromotionalRuleItem> rules,
  }) {
    final spendRules = rules.where((rule) => rule.isSpendBased).toList();
    if (spendRules.isEmpty) return products;
    return [
      for (final product in products)
        if (product.isTargetCompany && !spendRules.any((rule) => hasExplicitSpendMembership(product, rule)))
          product.copyWith(isTargetCompany: false)
        else
          product,
    ];
  }

  static String _prizeSummary(PromotionalRuleItem rule, int count, double baseAmount) {
    if (count <= 1) return rule.rewardValue;
    if (rule.rewardType == 'voucher' || baseAmount > 0) {
      final totalAmount = baseAmount * count;
      final totalInt = totalAmount == totalAmount.roundToDouble() ? totalAmount.toInt() : totalAmount;
      return '$count × ${rule.rewardValue} (إجمالي $totalInt جنيه)';
    }
    return '$count × ${rule.rewardValue}';
  }

  /// Caps the total gift UNITS handed over for one receipt.
  /// Smart Multipliers ON => at most [maxChancesPerReceipt] units (0 = no cap);
  /// OFF => 1 unit. Highest-value gifts are kept first; lower-value rules are
  /// reduced or dropped. Order of the returned list follows unit value (desc).
  static List<MatchedPromotionalRuleResult> capMatchedRuleUnits(
    List<MatchedPromotionalRuleResult> matches, {
    required bool allowMultipleChances,
    int maxChancesPerReceipt = 0,
  }) {
    if (matches.isEmpty) return matches;
    // Switch OFF keeps the existing behaviour (each rule already limited to
    // one offer); the cross-rule cap applies only when multiple chances are ON.
    final int cap = allowMultipleChances && maxChancesPerReceipt > 0 ? maxChancesPerReceipt : 0;
    if (cap <= 0) return matches;
    final total = matches.fold<int>(0, (s, r) => s + matchedRuleUnits(r));
    if (total <= cap) return matches;

    final sorted = List<MatchedPromotionalRuleResult>.from(matches)
      ..sort((a, b) => _ruleUnitValue(b).compareTo(_ruleUnitValue(a)));
    final out = <MatchedPromotionalRuleResult>[];
    int remaining = cap;
    for (final r in sorted) {
      if (remaining <= 0) break;
      final units = matchedRuleUnits(r);
      if (units <= remaining) {
        out.add(r);
        remaining -= units;
        continue;
      }
      final rule = r.rule;
      final double baseAmount = rule.totalVoucherValue > 0
          ? rule.totalVoucherValue
          : (rule.rewardAmount > 0 ? rule.rewardAmount : 0.0);
      final int newCount = remaining;
      final List<LinkedGiftAllocation> gifts =
          rule.linkedGifts.map((g) => g.copyWith(quantity: g.quantity * newCount)).toList();
      out.add(MatchedPromotionalRuleResult(
        rule: rule,
        multiplier: newCount,
        totalTriggerQuantity: r.totalTriggerQuantity,
        totalRewardAmount: baseAmount * newCount,
        formattedPrizeSummary: _prizeSummary(rule, newCount, baseAmount),
        multipliedLinkedGifts: gifts,
        qualifyingProductNames: r.qualifyingProductNames,
        qualifyingSpend: r.qualifyingSpend,
      ));
      remaining -= newCount;
    }
    return out;
  }

  /// TAG-77: [_matchAllUncapped] with a per-scan memo. Inside a
  /// [PromotionalMatchScope] (one receipt scan) a call with exactly the same
  /// inputs returns a copy of the earlier answer instead of re-running the
  /// matcher. Outside a scope it always computes. The key holds every input
  /// the matcher reads: the identity of each rule object (so a combined
  /// multi-scan rule list and one campaign's list never share an entry), every
  /// field of every receipt line, the AI total and rule ids, and the flags.
  static List<MatchedPromotionalRuleResult> _matchAllUncappedInScope({
    AiReceiptAnalysisResult? result,
    List<ExtractedProductItem> extractedProducts = const [],
    required List<PromotionalRuleItem> promotionalRules,
    bool allowCampaignMultipliers = true,
    bool capSpendToAiTotal = true,
    String spendLadderMode = 'exclusive',
    Set<String>? generalAcceptedLines,
  }) {
    List<MatchedPromotionalRuleResult> compute() {
      final previous = _generalAcceptedLineKeys;
      _generalAcceptedLineKeys = generalAcceptedLines;
      try {
        return _matchAllUncapped(
          result: result,
          extractedProducts: extractedProducts,
          promotionalRules: promotionalRules,
          allowCampaignMultipliers: allowCampaignMultipliers,
          capSpendToAiTotal: capSpendToAiTotal,
          spendLadderMode: spendLadderMode,
        );
      } finally {
        _generalAcceptedLineKeys = previous;
      }
    }
    final scope = PromotionalMatchScope.current;
    if (scope == null || promotionalRules.isEmpty) return compute();
    final effectiveProducts =
        (result != null && result.extractedProducts.isNotEmpty)
        ? result.extractedProducts
        : extractedProducts;
    // The no-lines path reads more of the AI result and is cheap: no memo.
    if (effectiveProducts.isEmpty) return compute();
    final key = matchMemoKey(
      result: result,
      effectiveProducts: effectiveProducts,
      allowCampaignMultipliers: allowCampaignMultipliers,
      capSpendToAiTotal: capSpendToAiTotal,
      spendLadderMode: spendLadderMode,
      generalAcceptedLines: generalAcceptedLines,
    );
    return scope._lookup(key, promotionalRules, compute);
  }

  @visibleForTesting
  static String matchMemoKey({
    required AiReceiptAnalysisResult? result,
    required List<ExtractedProductItem> effectiveProducts,
    required bool allowCampaignMultipliers,
    required bool capSpendToAiTotal,
    required String spendLadderMode,
    Set<String>? generalAcceptedLines,
  }) {
    final b = StringBuffer()
      ..write(allowCampaignMultipliers ? 'M1' : 'M0')
      ..write(capSpendToAiTotal ? 'C1' : 'C0')
      ..write('|')
      ..write(spendLadderMode);
    // TAG-127: the guarded pricing is a different answer for the same lines.
    if (generalAcceptedLines != null) {
      b
        ..write('|G')
        ..write(jsonEncode((generalAcceptedLines.toList()..sort())));
    }
    if (result == null) {
      b.write('|R-');
    } else {
      b
        ..write('|R')
        ..write(result.targetCompanyTotal)
        ..write('|')
        ..write(jsonEncode(result.matchedRuleId))
        ..write(jsonEncode(result.matchedRuleIds));
    }
    for (final p in effectiveProducts) {
      b
        ..write('|P')
        ..write(jsonEncode(p.name))
        ..write(',')
        ..write(p.price)
        ..write(',')
        ..write(p.quantity)
        ..write(',')
        ..write(p.isTargetCompany ? 1 : 0)
        ..write(',')
        ..write(jsonEncode(p.barcode))
        ..write(',')
        ..write(p.originalPrice)
        ..write(',')
        ..write(p.discountAmount)
        ..write(',')
        ..write(p.discountPercent);
    }
    return b.toString();
  }

  static List<MatchedPromotionalRuleResult> _matchAllUncapped({
    AiReceiptAnalysisResult? result,
    List<ExtractedProductItem> extractedProducts = const [],
    required List<PromotionalRuleItem> promotionalRules,
    bool allowCampaignMultipliers = true,
    bool capSpendToAiTotal = true,
    String spendLadderMode = 'exclusive',
  }) {
    if (promotionalRules.isEmpty) return [];

    final effectiveProducts =
        (result != null && result.extractedProducts.isNotEmpty)
        ? result.extractedProducts
        : extractedProducts;

    // 1. Gather all rule IDs identified explicitly by AI
    final Set<String> aiMatchedRuleIds = {};
    if (result != null) {
      if (result.matchedRuleIds.isNotEmpty) {
        aiMatchedRuleIds.addAll(result.matchedRuleIds);
      }
      if (result.matchedRuleId.trim().isNotEmpty) {
        aiMatchedRuleIds.add(result.matchedRuleId.trim());
      }
    }

    if (effectiveProducts.isEmpty) {
      final single = matchWithMultiplier(
        result: result,
        promotionalRules: promotionalRules,
        allowCampaignMultipliers: allowCampaignMultipliers,
      );
      return single != null ? [single] : [];
    }

    // 1. Group rules by canonical product family tokens (to resolve and bundle tiers of the same product family)
    final Map<String, List<PromotionalRuleItem>> rulesByProductGroup = {};
    // Spend rules that share the exact same barcode set compete for the same
    // money, whatever their wording or detected brand family, so they must
    // always share one pool (highest-value gift first, remainder to lower).
    final Map<String, int> spendPoolCounts = {};
    for (final rule in promotionalRules) {
      final pk = _spendPoolKey(rule);
      if (pk != null) spendPoolCounts[pk] = (spendPoolCounts[pk] ?? 0) + 1;
    }
    for (final rule in promotionalRules) {
      final familyKey = _getProductGroupKey(rule);
      final poolKey = _spendPoolKey(rule);
      final bool sharedPool =
          poolKey != null && (spendPoolCounts[poolKey] ?? 0) > 1;
      // Known product families keep their grouping unless the rule shares an
      // identical barcode pool with other spend rules.
      final key = sharedPool
          ? poolKey
          : familyKey.contains('_family')
              ? familyKey
              : (poolKey ?? familyKey);
      rulesByProductGroup.putIfAbsent(key, () => []).add(rule);
    }

    final List<MatchedPromotionalRuleResult> allMatchedResults = [];
    final Set<String> matchedRuleIds = {};
    final campaignBrands = _extractCampaignBrands(promotionalRules);

    // Track remaining unconsumed quantities per product item to guarantee Zero Double-Multiplication Invariant
    final Map<int, int> remainingItemQuantities = {};
    for (int i = 0; i < effectiveProducts.length; i++) {
      remainingItemQuantities[i] = getEffectiveProductQuantity(
        effectiveProducts[i],
      );
    }

    for (final group in rulesByProductGroup.values) {
      final isSpendGroup = group.any((r) => r.isSpendBased);

      if (isSpendGroup && normalizeSpendLadderMode(spendLadderMode) == 'consuming') {
        final consumed = _matchConsumingSpendGroup(
          group: group,
          products: effectiveProducts,
          remainingItemQuantities: remainingItemQuantities,
          campaignBrands: campaignBrands,
          promotionalRules: promotionalRules,
          allowCampaignMultipliers: allowCampaignMultipliers,
        );
        allMatchedResults.addAll(consumed.results);
        for (final idx in consumed.indices) {
          remainingItemQuantities[idx] = 0;
        }
        continue;
      }

      if (isSpendGroup) {
        // Highest-value gift wins: rules on the same products are ranked by
        // gift value (known values first), then by spend tier. The spend is
        // handed out greedily: the best rule takes its share and only the
        // remainder can qualify lower tiers (never stacked on the same spend).
        final spendTierOrder = List<PromotionalRuleItem>.from(group)
          ..sort((a, b) => b.effectiveMinSpend.compareTo(a.effectiveMinSpend));
        // Exclusive spend tiers (general, all campaigns): when 2+ spend rules
        // share one pool they form a ladder. The receipt gets the highest tier
        // it reaches; a tier without maxSpend is implicitly capped by the next
        // tier's minSpend. Multipliers apply to the top tier only (e.g. 900 on
        // a 450 top tier = 2x top gift, and only when Smart Multipliers is ON).
        // The spend left after that tier's threshold then buys the highest
        // strictly lower tier it reaches, once (618 on 150/350/450 = 450 + 150),
        // whether or not Smart Multipliers is on. With it off the top tier is
        // not multiplied, so a ladder yields at most the top tier plus one
        // remainder tier. This is a single remainder step, never a cascade, so
        // the server bound in functions/exclusive_spend_ladder.js can mirror it.
        final bool isSpendLadder =
            group.where((r) => r.isSpendBased).length > 1;
        final sortedGroup = isSpendLadder
            ? (List<PromotionalRuleItem>.from(group)
              ..sort((a, b) {
                final c = b.effectiveMinSpend.compareTo(a.effectiveMinSpend);
                return c != 0 ? c : compareRulesByGiftValue(a, b);
              }))
            : (List<PromotionalRuleItem>.from(group)
              ..sort(compareRulesByGiftValue));
        double? remainingPoolSpend;
        final Set<int> poolConsumedIndices = {};
        double? ladderAwardedMinSpend;

        for (final rule in sortedGroup) {
          final awardedMin = ladderAwardedMinSpend;
          final bool isRemainderAward = awardedMin != null;
          if (awardedMin != null && rule.minSpend >= awardedMin) continue;
          // Check combo brand requirement (e.g. Signal AND Closeup together)
          if (rule.isCombo && rule.requiredBrands.isNotEmpty) {
            final Set<String> foundBrands = {};
            for (int i = 0; i < effectiveProducts.length; i++) {
              final p = effectiveProducts[i];
              final rem = remainingItemQuantities[i] ?? 0;
              if (rem > 0) {
                final pNorm = _normalize(p.name);
                for (final rb in rule.requiredBrands) {
                  final rbNorm = _normalize(rb);
                  final isBarcodeMatch =
                      p.barcode.isNotEmpty &&
                      rule.selectedBarcodes.contains(p.barcode.trim());
                  if (pNorm.contains(rbNorm) || isBarcodeMatch) {
                    // If matched by barcode or name contains brand root, register brand
                    if (pNorm.contains(rbNorm) ||
                        _getBrandRootsInText(pNorm, rule.requiredBrands).contains(rbNorm)) {
                      foundBrands.add(rb);
                    } else if (isBarcodeMatch) {
                      // Look up in rule's selectedProductNames for corresponding catalog brand
                      bool matchedCatalogBrand = false;
                      // TAG-101: set-backed rule -> the summary says which
                      // required brands its names contain.
                      if (rule.isSetBacked) {
                        if (rule.productSet!.brandsInNames.contains(rb)) {
                          foundBrands.add(rb);
                          matchedCatalogBrand = true;
                        }
                      } else {
                        for (final sel in rule.selectedProductNames) {
                          if (_normalize(sel).contains(rbNorm)) {
                            foundBrands.add(rb);
                            matchedCatalogBrand = true;
                            break;
                          }
                        }
                      }
                      if (!matchedCatalogBrand &&
                          (pNorm.contains('سيج') ||
                              pNorm.contains('كلوس') ||
                              rbNorm.length <= 4)) {
                        foundBrands.add(rb);
                      }
                    }
                  }
                }
              }
            }
            final hasAllRequiredBrands = rule.requiredBrands.every(
              (rb) => foundBrands.contains(rb),
            );
            if (!hasAllRequiredBrands) {
              continue;
            }
          }

          // Gather matching product indices and calculate total eligible spend
          final matchingProductIndices = <int>[];
          double totalEligibleSpend = 0.0;
          int totalMatchedQty = 0;

          for (int i = 0; i < effectiveProducts.length; i++) {
            final p = effectiveProducts[i];
            final remaining = remainingItemQuantities[i] ?? 0;
            if (remaining > 0 &&
                _matchesProduct(p, rule.triggerProduct, rule, campaignBrands, promotionalRules)) {
              final totalEffectiveQty = getEffectiveProductQuantity(p);
              final double actualFullItemSpend = p.actualLineSpend;
              final double itemSpend = totalEffectiveQty > 0
                  ? (actualFullItemSpend * (remaining / totalEffectiveQty))
                  : actualFullItemSpend;

              totalEligibleSpend += itemSpend;
              totalMatchedQty += remaining;
              matchingProductIndices.add(i);
            }
          }

          // Strict financial guard: total eligible spend on trigger products can never exceed
          // target company total spend on the receipt (AIR-37).
          if (capSpendToAiTotal &&
              result != null &&
              result.targetCompanyTotal > 0 &&
              totalEligibleSpend > result.targetCompanyTotal) {
            totalEligibleSpend = result.targetCompanyTotal;
          }

          // Spend already used by a higher-value rule of this pool is not available again.
          if (remainingPoolSpend != null && totalEligibleSpend > remainingPoolSpend) {
            totalEligibleSpend = remainingPoolSpend;
          }

          final isTopTierInGroup = spendTierOrder.first.id == rule.id;
          final bool isBoundedBracket = !isTopTierInGroup &&
              (isSpendLadder ||
                  (rule.hasSpendRange &&
                      (rule.maxSpend != null && rule.maxSpend! > rule.minSpend)));
          final effectiveMin = rule.effectiveMinSpend;
          final bool qualifiesMin =
              effectiveMin > 0 && totalEligibleSpend >= effectiveMin;
          // A remainder only has to reach the lower tier's threshold: its
          // maxSpend marks where the higher tier starts, and that tier is
          // already awarded.
          final bool qualifiesMax = isTopTierInGroup ||
              isRemainderAward ||
              rule.maxSpend == null ||
              rule.maxSpend! <= 0 ||
              rule.maxSpend! <= rule.minSpend ||
              totalEligibleSpend <= (rule.maxSpend! + rule.discountTolerance);

          if (qualifiesMin && qualifiesMax) {
            int count = 1;
            if (isRemainderAward || isBoundedBracket) {
              // Bounded middle bracket range (e.g. 95 to 139 EGP) qualifies as 1 bracket match
              count = 1;
            } else if (allowCampaignMultipliers) {
              final divisor = rule.minSpend > 0 ? rule.minSpend : effectiveMin;
              final effectiveSpendForMultiplier = totalEligibleSpend +
                  (rule.discountTolerance > 0 ? rule.discountTolerance : 0.0);
              count = divisor > 0 ? (effectiveSpendForMultiplier ~/ divisor) : 1;
              if (count < 1) count = 1;
            }

            // Spend used by this rule; the remainder stays available to lower tiers.
            final double threshold = rule.minSpend > 0 ? rule.minSpend : effectiveMin;
            final double usedSpend = isBoundedBracket && !isSpendLadder
                ? totalEligibleSpend
                : threshold * count;
            remainingPoolSpend = (totalEligibleSpend - usedSpend).clamp(0.0, double.infinity);
            poolConsumedIndices.addAll(matchingProductIndices);

            final double baseAmount = rule.totalVoucherValue > 0
                ? rule.totalVoucherValue
                : (rule.rewardAmount > 0 ? rule.rewardAmount : 0.0);
            final double totalAmount = baseAmount * count;

            final multipliedLinkedGifts = rule.linkedGifts.map((g) {
              return g.copyWith(quantity: g.quantity * count);
            }).toList();

            String prizeSummary;
            if (count > 1) {
              if (rule.rewardType == 'voucher' || baseAmount > 0) {
                final totalInt = totalAmount == totalAmount.roundToDouble()
                    ? totalAmount.toInt()
                    : totalAmount;
                prizeSummary =
                    '$count × ${rule.rewardValue} (إجمالي $totalInt جنيه)';
              } else {
                prizeSummary = '$count × ${rule.rewardValue}';
              }
            } else {
              prizeSummary = rule.rewardValue;
            }

            matchedRuleIds.add(rule.id);
            final matchingNames = <String>[];
            for (final idx in matchingProductIndices) {
              matchingNames.add(effectiveProducts[idx].name);
            }
            allMatchedResults.add(
              MatchedPromotionalRuleResult(
                rule: rule,
                multiplier: count,
                totalTriggerQuantity: totalMatchedQty,
                totalRewardAmount: totalAmount,
                formattedPrizeSummary: prizeSummary,
                multipliedLinkedGifts: multipliedLinkedGifts,
                qualifyingProductNames: matchingNames,
                qualifyingSpend: totalEligibleSpend,
              ),
            );

            if (isSpendLadder) {
              if (isRemainderAward) break;
              ladderAwardedMinSpend = rule.minSpend;
            }
            if (remainingPoolSpend <= 0) break;
          }
        }
        // Consume the pool's products once its rules are resolved (no reuse by other groups)
        for (final idx in poolConsumedIndices) {
          remainingItemQuantities[idx] = 0;
        }
      } else {
        // Quantity-based rules within the family (highest tier first: e.g. 2 pcs before 1 pc)
        final sortedGroup = List<PromotionalRuleItem>.from(group)
          ..sort((a, b) => b.minQuantity.compareTo(a.minQuantity));

        for (final rule in sortedGroup) {
          // Calculate available unconsumed quantity specifically matching this rule
          final matchingProductIndices = <int>[];
          int availableQtyForRule = 0;
          for (int i = 0; i < effectiveProducts.length; i++) {
            final p = effectiveProducts[i];
            final remaining = remainingItemQuantities[i] ?? 0;
            if (remaining > 0 &&
                _matchesProduct(p, rule.triggerProduct, rule, campaignBrands, promotionalRules)) {
              availableQtyForRule += remaining;
              matchingProductIndices.add(i);
            }
          }

          if (rule.minQuantity > 0 && availableQtyForRule >= rule.minQuantity) {
            int count = 1;
            if (allowCampaignMultipliers) {
              count = availableQtyForRule ~/ rule.minQuantity;
              if (count < 1) count = 1;
            }

            final int usedQty = count * rule.minQuantity;

            // Deduct consumed quantity strictly from the matching product items for this rule
            int qtyToDeduct = usedQty;
            for (final idx in matchingProductIndices) {
              if (qtyToDeduct <= 0) break;
              final curr = remainingItemQuantities[idx] ?? 0;
              final take = math.min(curr, qtyToDeduct);
              remainingItemQuantities[idx] = curr - take;
              qtyToDeduct -= take;
            }

            final double baseAmount = rule.totalVoucherValue > 0
                ? rule.totalVoucherValue
                : (rule.rewardAmount > 0 ? rule.rewardAmount : 0.0);
            final double totalAmount = baseAmount * count;

            final multipliedLinkedGifts = rule.linkedGifts.map((g) {
              return g.copyWith(quantity: g.quantity * count);
            }).toList();

            String prizeSummary;
            if (count > 1) {
              if (rule.rewardType == 'voucher' || baseAmount > 0) {
                final totalInt = totalAmount == totalAmount.roundToDouble()
                    ? totalAmount.toInt()
                    : totalAmount;
                prizeSummary =
                    '$count × ${rule.rewardValue} (إجمالي $totalInt جنيه)';
              } else {
                prizeSummary = '$count × ${rule.rewardValue}';
              }
            } else {
              prizeSummary = rule.rewardValue;
            }

            matchedRuleIds.add(rule.id);
            final matchingNames = <String>[];
            for (final idx in matchingProductIndices) {
              matchingNames.add(effectiveProducts[idx].name);
            }
            allMatchedResults.add(
              MatchedPromotionalRuleResult(
                rule: rule,
                multiplier: count,
                totalTriggerQuantity: usedQty,
                totalRewardAmount: totalAmount,
                formattedPrizeSummary: prizeSummary,
                multipliedLinkedGifts: multipliedLinkedGifts,
                qualifyingProductNames: matchingNames,
                qualifyingSpend: 0.0,
              ),
            );
          }
        }
      }
    }

    return allMatchedResults;
  }

  /// Analyzes why a receipt did not qualify for promotional rules and returns detailed human-readable reasons
  static List<String> getUnfulfilledPromotionReasons({
    AiReceiptAnalysisResult? result,
    List<ExtractedProductItem>? extractedProducts,
    required List<PromotionalRuleItem> promotionalRules,
    String spendLadderMode = 'exclusive',
  }) {
    if (promotionalRules.isEmpty) return [];

    final products =
        extractedProducts ??
        result?.extractedProducts ??
        const <ExtractedProductItem>[];

    // If receipt already matches any promotional rule, there are no unfulfilled reasons
    final matches = matchAllWithMultipliers(
      result: result,
      extractedProducts: products,
      spendLadderMode: spendLadderMode,
      promotionalRules: promotionalRules,
    );
    if (matches.isNotEmpty) return const [];

    if (products.isEmpty) {
      if (result != null && result.targetCompanyTotal > 0) {
        final minRuleSpend = promotionalRules
            .where((r) => r.isSpendBased)
            .map((r) => r.effectiveMinSpend)
            .fold<double>(double.infinity, math.min);
        if (minRuleSpend.isFinite && result.targetCompanyTotal < minRuleSpend) {
          return [
            'إجمالي مشتريات منتجات الشركة (${result.targetCompanyTotal.toInt()} ج.م) أقل من الحد الأدنى المطلوب للعرض (${minRuleSpend.toInt()} ج.م).',
          ];
        }
      }
      return [
        'الفاتورة لا تحتوي على أي من المنتجات المؤهلة لعروض الحملة الحالية.',
      ];
    }

    final reasons = <String>[];
    final campaignBrands = _extractCampaignBrands(promotionalRules);

    // Check spend-based and combo rules
    for (final rule in promotionalRules) {
      if (rule.isSpendBased) {
        if (rule.isCombo && rule.requiredBrands.isNotEmpty) {
          final Set<String> foundBrands = {};
          double currentSpend = 0.0;
          for (final p in products) {
            final pNorm = _normalize(p.name);
            for (final rb in rule.requiredBrands) {
              final rbNorm = _normalize(rb);
              if (pNorm.contains(rbNorm)) {
                foundBrands.add(rb);
              }
            }
            if (_matchesProduct(p, rule.triggerProduct, rule, campaignBrands, promotionalRules)) {
              currentSpend += p.actualLineSpend;
            }
          }

          final missingBrands = rule.requiredBrands
              .where((b) => !foundBrands.contains(b))
              .toList();
          final effectiveMin = rule.effectiveMinSpend;
          if (missingBrands.isNotEmpty) {
            reasons.add(
              '${rule.ruleTitle}: يشترط العرض شراء منتجات (${rule.requiredBrands.join(" و ")}) معاً في نفس الفاتورة. ينقص الفاتورة منتجات من (${missingBrands.join("، ")}).',
            );
          } else if (effectiveMin > 0 && currentSpend < effectiveMin) {
            final toleranceText = rule.discountTolerance > 0
                ? ' (مع سماحية ${rule.discountTolerance.toInt()} ج.م)'
                : '';
            reasons.add(
              '${rule.ruleTitle}: إجمالي مشتريات المنتجات المشروطة (${currentSpend.toInt()} ج.م) أقل من الحد الأدنى المطلوب للعرض (${rule.minSpend.toInt()} ج.م$toleranceText).',
            );
          }
        } else {
          double currentSpend = 0.0;
          for (final p in products) {
            if (_matchesProduct(p, rule.triggerProduct, rule, campaignBrands, promotionalRules)) {
              currentSpend += p.actualLineSpend;
            }
          }
          final effectiveMin = rule.effectiveMinSpend;
          if (currentSpend > 0 &&
              effectiveMin > 0 &&
              currentSpend < effectiveMin) {
            final toleranceText = rule.discountTolerance > 0
                ? ' (مع سماحية ${rule.discountTolerance.toInt()} ج.م)'
                : '';
            reasons.add(
              '${rule.ruleTitle}: إجمالي قيمة المشتريات المؤهلة (${currentSpend.toInt()} ج.م) أقل من الحد الأدنى للعرض (${rule.minSpend.toInt()} ج.م$toleranceText).',
            );
          }
        }
      } else {
        // Quantity-based rule check
        int count = 0;
        for (final p in products) {
          if (_matchesProduct(p, rule.triggerProduct, rule, campaignBrands, promotionalRules)) {
            count += getEffectiveProductQuantity(p);
          }
        }
        if (count > 0 && count < rule.minQuantity) {
          reasons.add(
            '${rule.ruleTitle}: تم رصد ($count) قطعة في الفاتورة، والحد الأدنى المطلوب للحصول على الهدية هو (${rule.minQuantity}) قطعة.',
          );
        }
      }
    }

    if (reasons.isEmpty) {
      if (products.any((p) => p.isTargetCompany)) {
        reasons.add(
          'المنتجات المشتراة تابعة للشركة لكنها غير مشمولة في شروط العروض الترويجية الحالية.',
        );
      } else {
        reasons.add(
          'الفاتورة لا تحتوي على أي من المنتجات المؤهلة لعروض الحملة الحالية.',
        );
      }
    }

    return reasons;
  }

  /// Verified Sunsilk promo twin bundle barcodes (Shampoo 350ml + Conditioner 350ml)
  static const Set<String> _knownSunsilkTwinBundleBarcodes = {
    '6221155611154', // صانسيلك شامبو نعومة الحرير 350 مل + بلسم (حزمة ترويجية مزدوجة 2 قطعة)
    '6221155611093', // صانسيلك شامبو أسود 350 مل + بلسم 350 مل
  };

  /// Verified Tresemme promo twin bundle barcodes (Shampoo 400ml + Conditioner 400ml)
  static const Set<String> _knownTresemmeTwinBundleBarcodes = {
    '6221155612182', // تريزيمي شامبو + بلسم 400 مل جوز الهند والصبار (حزمة ترويجية مزدوجة 2 قطعة)
    '6221155612199', // تريزيمي شامبو + بلسم 400 مل بوتنكس زبدة الشيا والكركديه (حزمة ترويجية مزدوجة 2 قطعة)
    '6221155612168', // تريزيمي شامبو + بلسم 400 مل كيراتين سموث (حزمة ترويجية مزدوجة 2 قطعة)
    '6221155612175', // تريزيمي شامبو + بلسم 400 مل إصلاح وحماية (حزمة ترويجية مزدوجة 2 قطعة)
    '6221155612144', // تريزيمي شامبو 400 مل + بلسم 400 مل
  };

  /// Unified set of all known twin bundle barcodes across brands
  static const Set<String> _knownTwinBundleBarcodes = {
    ..._knownSunsilkTwinBundleBarcodes,
    ..._knownTresemmeTwinBundleBarcodes,
  };

  /// Resolves the effective physical piece count of an item, taking into account twin bundles / shrink packs
  /// where POS registers 1 quantity for a 2-piece physical promotional pack.
  static int getEffectiveProductQuantity(ExtractedProductItem p) {
    int qty = p.quantity > 0 ? p.quantity : 1;
    final nameLower = _normalize(p.name);
    final cleanBarcode = p.barcode.trim();

    // 1. Verified Promo Twin Bundle Barcodes (Tresemme 400ml Promo Boxes, Sunsilk Twin Bundles, Axe/Rexona Promo Shrinks)
    if (cleanBarcode.isNotEmpty &&
        _knownTwinBundleBarcodes.contains(cleanBarcode)) {
      return qty * 2;
    }

    // 2. Explicit keyword indicators for bundle/shrink/twin packs
    final hasBundleName = RegExp(
      r'\b(شرنك|دبل|مزدوج|باندل|بندل|توين|2\s*قطعة|2\s*قطع|2\s*ق|2x|2\*)\b',
    ).hasMatch(nameLower);

    // 3. Hair care twin combo (Shampoo + Conditioner / شامبو + بلسم)
    // E.g. "تريزيمى شامبو + بلسم 400 ملى" or "صانسيلك شامبو نعومه الحرير 350 مل + بلسم" is physically 2 bottles (Shampoo + Conditioner @ combo price)
    final bool isShampooAndConditionerCombo =
        (nameLower.contains('شامبو') || nameLower.contains('shampoo')) &&
        (nameLower.contains('بلسم') || nameLower.contains('conditioner'));

    // If item has explicit bundle name or combo in title, it is legitimately 2 pieces
    if (hasBundleName || isShampooAndConditionerCombo) {
      return qty * 2;
    }

    // 4. Single large individual bottle guard (AIR-63):
    // Large individual bottles (600ml, 700ml, 900ml, 1000ml, 1L) inherently cost 200-350+ EGP as a single piece.
    // Unless explicitly stated in item title as a combo/twin pack above,
    // they must NEVER be inflated to 2 pieces based on price heuristics alone!
    final bool isSingleLargeBottle = RegExp(
      r'(600\s*م[ل|لي]|700\s*م[ل|لي]|900\s*م[ل|لي]|1000\s*م[ل|لي]|1\s*لت?ر|600\s*ml|700\s*ml|900\s*ml|1000\s*ml|1\s*l|٦٠٠\s*مل|٧٠٠\s*مل|٩٠٠\s*مل|٦٠٠\s*م|٧٠٠\s*م|٩٠٠\s*م)',
      caseSensitive: false,
    ).hasMatch(nameLower);

    if (isSingleLargeBottle) {
      return qty;
    }

    // 5. Price heuristic for hair care / Tresemme twin bundles (400ml promo boxes)
    // In Egyptian retail, a single standalone bottle of Tresemme 400ml is ~140-165 EGP.
    // A twin bundle / promo box is 240+ EGP (e.g. 295 EGP in Gomla Market, 299 EGP in Fathalla, 378 EGP gross).
    final bool isTresemmeHairCare =
        nameLower.contains('تريزيم') || nameLower.contains('tresemme');
    final double grossPrice = p.originalPrice ?? p.price;
    final bool hasTresemmeBundlePrice =
        isTresemmeHairCare &&
        (grossPrice >= 240.0 ||
            p.price >= 240.0 ||
            (p.price >= 220.0 && p.discountAmount >= 30.0));

    // 6. Price heuristic for Sunsilk twin bundles (350ml combo packs e.g. 184 EGP in Fathalla / Gomla Market)
    final bool isSunsilkHairCare =
        nameLower.contains('صنسيلك') ||
        nameLower.contains('صانسيلك') ||
        nameLower.contains('صنسلك') ||
        nameLower.contains('sunsilk');
    final bool hasSunsilkBundlePrice =
        isSunsilkHairCare &&
        (grossPrice >= 170.0 ||
            p.price >= 170.0 ||
            (p.price >= 160.0 && p.discountAmount >= 20.0));

    // 7. Price heuristic for deodorant bodyspray twin bundles (Axe / Rexona)
    // In retail, a single 150ml can is ~140-150 EGP. A twin bundle is 240+ EGP (e.g. 275 EGP in Fathalla, 335 EGP gross in Gomla Market).
    final bool isSpray =
        nameLower.contains('اسبراي') ||
        nameLower.contains('اكس') ||
        nameLower.contains('ريكسونا');
    final bool hasSprayBundlePrice =
        isSpray &&
        (grossPrice >= 240.0 ||
            p.price >= 240.0 ||
            (p.price >= 220.0 && p.discountAmount >= 30.0));

    if (hasSprayBundlePrice ||
        hasTresemmeBundlePrice ||
        hasSunsilkBundlePrice) {
      return qty * 2;
    }

    return qty;
  }

  static const Set<String> _noiseWords = {
    'شراء',
    'عرض',
    'من',
    'قطعة',
    'قطع',
    'علبة',
    'عبوة',
    'عدد',
    'مع',
    'على',
    'في',
    'او',
    'or',
    'and',
    'مل',
    'ml',
    'جرام',
    'جم',
    'g',
    'gm',
    'كيلو',
    'كجم',
    'kg',
    'اسنان',
    'أسنان',
    'سنان',
    'معجون',
    'فرشاة',
    'عناية',
    'حريمي',
    'حريمى',
    'رجالي',
    'رجال',
    'نسائي',
    'نسائى',
    'بناتي',
    'اطفال',
    'أطفال',
    'جديد',
    'قديم',
    'شكل',
    'اون',
    'أون',
    'on',
    'مزيل',
    'عرق',
    'منتجات',
    'منتج',
    'صنف',
    'اصناف',
    'أصناف',
    'باركود',
    'بار',
  };

  static const Set<String> _brandRoots = {
    'تريزيمي',
    'ريكسونا',
    'اكس',
    'كلير',
    'صنسيلك',
    'دوف',
    'لوكس',
    'لايفبوي',
    'سيجنال',
    'فازلين',
    'كلوس اب',
    'كلوساب',
    'الضحى',
    'الضحي',
    'الصحي',
    'الصحى',
    'المراعي',
    'المراعى',
    'almarai',
    'شومان',
    'shoman',
    'shouman',
    'الدره',
    'الدرة',
    'دره',
    'درة',
    'dorra',
    'هاينز',
    'heinz',
    'قودي',
    'قودى',
    'goody',
    'هارفست',
    'harvest',
    // Nestle FMCG sub-brands & categories
    'كيت كات',
    'كيت',
    'kitkat',
    'نسكافيه جولد',
    'نسكافية جولد',
    'nescafe gold',
    'نسكافيه',
    'نسكافية',
    'nescafe',
    'جولد',
    'gold',
    'كابتشينو',
    'cappuccino',
    'اسبرسو',
    'espresso',
    'سيريلاك',
    'cerelac',
    'اس26',
    'اس-26',
    's26',
    's-26',
    'بروجرس',
    'بروميل',
    'نسكويك',
    'nesquik',
    'نستله',
    'نستلة',
    'نسله',
    'nestle',
  };

  static const Set<String> _umbrellaCompanyNames = {
    'نستله',
    'نستلة',
    'نسله',
    'nestle',
    'يونيليفر',
    'unilever',
    'الضحى',
    'المراعي',
    'almarai',
    'هاينز',
    'heinz',
  };

  /// Filters out umbrella company names when specific sub-brands are present.
  static Set<String> _isolateSubBrands(Iterable<String> brands) {
    final normalized = brands.map((b) => _normalize(b)).where((b) => b.isNotEmpty).toSet();
    final specific = normalized.where((b) => !_umbrellaCompanyNames.contains(b)).toSet();
    return specific.isNotEmpty ? specific : normalized;
  }

  static final RegExp _explicitSizeRegex = RegExp(
    r'(\d{2,4})\s*(ملل|ملى|ملي|مل|ml|جرام|g|لتر|l)\b',
  );

  static final RegExp _standaloneFmcgVolumeRegex = RegExp(
    r'\b(1000|900|750|700|650|600|550|450|400|360|350|250|220|200|190|180|150)\b',
  );

  static int? _extractSizeMl(String text) {
    var norm = _normalize(text);
    // Strip voucher amounts and currency numbers to prevent voucher/price collisions with product sizes
    norm = norm.replaceAll(
      RegExp(r'(?:فوتشر|فاوتشر|فواتشر|فاوشر|قسيمة|قسيمه|كوبون|خصم|مبلغ|voucher|كاش باك|كاش)\s*\d+'),
      '',
    );
    norm = norm.replaceAll(
      RegExp(r'\d+\s*(?:ج\.م|ج\s*\.\s*م|جنيه|جنيها|ج|egp|le)\b'),
      '',
    );

    final match = _explicitSizeRegex.firstMatch(norm);
    if (match != null) {
      return int.tryParse(match.group(1)!);
    }
    final standaloneMatch = _standaloneFmcgVolumeRegex.firstMatch(norm);
    if (standaloneMatch != null) {
      return int.tryParse(standaloneMatch.group(1)!);
    }
    return null;
  }

  /// Extracts the required purchase volume from a promotional rule's trigger or condition clause.
  /// Isolates the trigger condition (e.g. "اشترى قطعة كلير 600") from the reward clause
  /// (e.g. "واحصل على قطعة كلير 360"), preventing reward volumes from leaking into trigger matching.
  static int? _extractRuleRequiredSize(PromotionalRuleItem? rule, String triggerProduct) {
    // 0. Spend rules (by_spend or minSpend > 0) never have bottle size requirements!
    if (rule != null && (rule.conditionType == 'by_spend' || rule.minSpend > 0)) {
      return null;
    }

    // 1. Check clean triggerProduct (excluding catalog counts like "(52 صنف)")
    final cleanTrigger = triggerProduct.replaceAll(
      RegExp(r'\(\s*\d+\s*(?:صنف|أصناف|اصناف|باركود|منتج|منتجات)[^\)]*\)'),
      '',
    );
    final triggerSize = _extractSizeMl(cleanTrigger);
    if (triggerSize != null) return triggerSize;

    // 2. If trigger doesn't have size, extract strictly from the condition clause of ruleTitle
    if (rule != null && rule.ruleTitle.isNotEmpty) {
      // Split raw title first before normalization so arrows (->, =>, →) are not stripped by regex
      final rawParts = rule.ruleTitle.split(
        RegExp(r'(?:->|=>|→|احصل|واحصل|اكسب|واكسب|هديه|هدية|مجانا|مجاناً|قسيمة|قسيمه|فوتشر|فاوتشر|فواتشر|فاوشر|كوبون|voucher)'),
      );
      final rawCondition = rawParts.first;

      final titleNorm = _normalize(rawCondition);

      // Ensure condition clause doesn't confuse excluded sizes with required sizes
      final conditionWithoutExclusion = titleNorm.replaceAll(
        RegExp(
          r'(?:ماعدا|ما\s*عدا|معادا|مع\s*عدا|باستثناء|استثناء|بدون|غير|except|excluding)\s*(?:الـ|ال)?\s*\d{2,4}\s*(?:ملل|ملى|ملي|مل|ml)?',
        ),
        '',
      );
      return _extractSizeMl(conditionWithoutExclusion);
    }

    return null;
  }

  /// Extracts explicitly excluded sizes from a rule (e.g. "ما عدا 180 مل", "معادا الـ 180 ملل")
  static int? _extractRuleExcludedSize(PromotionalRuleItem? rule, String triggerProduct) {
    final text = '${rule?.ruleTitle ?? ''} $triggerProduct';
    final norm = _normalize(text);
    final match = RegExp(
      r'(?:ماعدا|ما\s*عدا|معادا|مع\s*عدا|باستثناء|استثناء|بدون|غير|except|excluding)\s*(?:الـ|ال)?\s*(\d{2,4})\s*(?:ملل|ملى|ملي|مل|ml)?',
    ).firstMatch(norm);
    if (match != null) {
      return int.tryParse(match.group(1)!);
    }
    return null;
  }

  static Set<String> _getBrandRootsInText(String text, [Iterable<String>? dynamicBrands]) {
    final norm = _normalize(text);
    final brands = <String>{};
    final allBrandRoots = (dynamicBrands != null && dynamicBrands.isNotEmpty)
        ? {..._brandRoots, ...dynamicBrands.map((b) => _normalize(b)).where((b) => b.isNotEmpty)}
        : _brandRoots;

    for (final brand in allBrandRoots) {
      final brandNorm = _normalize(brand);
      if (brandNorm.isEmpty) continue;
      if (brandNorm == 'اكس' || brandNorm == 'axe') {
        // Must match standalone word 'اكس' / 'axe', NOT Arabic words derived from root (ك-س-ب) like 'واكسب', 'اكسب', 'مكسب'
        final words = norm.split(' ');
        final hasAxe = words.any((w) => (w == 'اكس' || w == 'axe') && !w.contains('كسب'));
        if (hasAxe) brands.add(brandNorm);
      } else if (norm.contains(brandNorm)) {
        brands.add(brandNorm);
      }
    }
    return brands;
  }

  static const List<String> _companyWideMarkers = [
    'شركه',
    'شركة',
    'company',
    'كل منتجات',
    'جميع منتجات',
    'all products',
  ];

  /// True when a spend rule covers all of the company's products rather than
  /// a single brand: it has no item scope at all, or its title or trigger
  /// names the company (e.g. «من منتجات شركه يونيلفر»), or an umbrella
  /// company name such as يونيليفر / نستله.
  static bool isCompanyWideSpendRule(PromotionalRuleItem rule) {
    // TAG-128: «every company product except …» covers the company.
    if (rule.hasProductScope) return true;
    if (!_ruleHasItemScope(rule)) return true;
    final text = '${_normalize(rule.ruleTitle)} ${_normalize(rule.triggerProduct)}';
    if (_companyWideMarkers.any((m) => text.contains(_normalize(m)))) return true;
    return _umbrellaCompanyNames.any((n) => text.contains(_normalize(n)));
  }

  /// TAG-87: a company-wide spend rule (see [isCompanyWideSpendRule]) that lists
  /// many products (20 or more barcodes or catalog names), so one deodorant form
  /// named in its text is a sample of the catalog, not a restriction.
  static bool isBroadCompanyWideSpendRule(PromotionalRuleItem rule) {
    if (!isCompanyWideSpendRule(rule)) return false;
    final listed = math.max(rule.listedBarcodeCount, rule.listedNameCount);
    return listed >= 20;
  }

  /// TAG-85: a spend rule with its own barcode list that does not cover the
  /// whole company (see [isCompanyWideSpendRule]). It does not take lines that
  /// a company-wide rule of the campaign lists by barcode. Combo rules keep
  /// their own logic.
  static bool isBarcodeScopedSpendRule(PromotionalRuleItem rule) {
    if (rule.isCombo) return false;
    if (!(rule.isSpendBased || rule.conditionType == 'by_spend')) return false;
    if (rule.listedBarcodeCount == 0) return false;
    return !isCompanyWideSpendRule(rule);
  }

  static bool _barcodeOutsideRuleCatalog(
    ExtractedProductItem product,
    PromotionalRuleItem rule,
  ) {
    final barcode = product.barcode.trim();
    if (barcode.isEmpty) return false;
    final catalog = rule.selectedBarcodes
        .map((b) => b.trim())
        .where((b) => b.isNotEmpty)
        .toList();
    // TAG-101: a set-backed rule holds this receipt's members only, which is
    // exact for this line; whether it lists barcodes at all is the summary's.
    if (rule.listedBarcodeCount == 0) return false;
    if (catalog.contains(barcode)) return false;
    if (catalog.any((b) => barcodePrefixVariant(barcode, b))) {
      return false;
    }
    return true;
  }

  /// Whether a company-flagged product may count toward [rule] without
  /// matching the rule's brands (TAG-67).
  /// TAG-102: the product is one of the rule's listed products: same barcode
  /// (or the 12/13-digit variant), else the exact catalog name.
  static bool listedItemMatch(ExtractedProductItem product, PromotionalRuleItem rule) {
    final barcode = product.barcode.trim();
    if (barcode.isNotEmpty && rule.selectedBarcodes.isNotEmpty) {
      if (rule.selectedBarcodes.any((b) => b.trim() == barcode)) return true;
      if (rule.selectedBarcodes.any((b) => barcodePrefixVariant(barcode, b))) return true;
    }
    final name = _normalize(product.name);
    return name.isNotEmpty &&
        rule.selectedProductNames.any((sel) {
          final n = _normalize(sel);
          return n.isNotEmpty && n == name;
        });
  }

  /// TAG-126 (AIR-91): [products] where each line read with no barcode gets
  /// the barcode of its catalog product when that is safe (see
  /// [CatalogBarcodeFill]): the name is kept and the line is marked
  /// `barcodeSource: catalog_fill`. [catalog] is the campaign company's own
  /// catalog. Membership of set-backed rules comes from the server for the
  /// candidate barcodes; when it cannot be read nothing is filled. Returns
  /// [products] itself when no line changes.
  ///
  /// TAG-158 (AIR-95 أ): a line that names only a product with no barcode in
  /// the catalog, listed in the same rules, takes that product's catalog name
  /// (the claim on the server matches a listed product by barcode or exact
  /// name); the name as read is kept in `nameRead`.
  static Future<List<ExtractedProductItem>> fillMissingBarcodes({
    required List<ExtractedProductItem> products,
    required List<CatalogProductRef> catalog,
    required List<PromotionalRuleItem> rules,
    // TAG-157: the whole catalog's vocabulary when [catalog] is only the
    // products the server picked for these lines.
    CatalogVocabulary? vocabulary,
    // TAG-315: products one lookup of a set-backed rule may ask for.
    int? setLookupLines,
  }) async {
    if (catalog.isEmpty || products.isEmpty) return products;
    if (!rules.any((r) => r.hasListedItems)) return products;
    final perLine = <int, List<String>>{};
    // TAG-158 (AIR-95 أ): lines that also name a product with NO barcode:
    // every candidate (barcodes and `name:` keys), tried only when the
    // barcodes alone give no fill.
    final perLineAll = <int, List<String>>{};
    // TAG-153 (AIR-94): the catalog's own words (brands, common words), once.
    // TAG-158: from the products with a barcode only, as on the server.
    vocabulary ??= CatalogVocabulary.of([
      for (final c in catalog)
        if (c.barcode.trim().isNotEmpty) c.name,
    ]);
    // TAG-149 (AIR-92, rule ج): lines whose printed barcode is in no catalog
    // product and whose name names exactly one product whose barcode is one
    // digit away from the printed one.
    final digitFix = <int>{};
    // TAG-204 (AIR-103): lines whose candidates are a close guess.
    final guessed = <int>{};
    // TAG-212 (AIR-105): lines whose «barcode» is the cut size and the price.
    final sizeFromPrice = <int>{};
    final catalogNameOf = <String, String>{};
    for (final c in catalog) {
      if (c.barcode.trim().isNotEmpty) catalogNameOf.putIfAbsent(c.barcode.trim(), () => c.name);
    }
    final catalogBarcodes = {
      for (final c in catalog)
        if (c.barcode.trim().isNotEmpty) c.barcode.trim(),
    };
    for (int i = 0; i < products.length; i++) {
      final p = products[i];
      // TAG-223: a code the catalog holds is a real one, however short.
      final gluedSize = catalogBarcodes.contains(p.barcode.trim()) ? null : p.sizeGluedToPrice;
      if (gluedSize != null) sizeFromPrice.add(i);
      if (p.name.trim().isEmpty) continue;
      final printed = gluedSize != null ? '' : p.barcode.trim();
      if (printed.isNotEmpty) {
        if (catalogBarcodes.contains(printed)) continue;
        // TAG-153: no extra leading brand words when correcting a printed code.
        final found = CatalogBarcodeFill.candidates(p.name, catalog, vocabulary: CatalogVocabulary.empty);
        // Both ways: the line names the product AND the product's name names
        // the line, so a short line («سويس فرو بار») with the real barcode
        // of a sibling product is never «corrected».
        // Only a printed code whose check digit is wrong (a misread): a valid
        // code is a real product and is never changed.
        //
        // TAG-171 (AIR-100): with one digit too many the code is not trusted
        // and the line goes by its name, like a line read with no barcode:
        // the name may be cut by the till, so the other way is not asked.
        if (found.length == 1 &&
            !CatalogBarcodeFill.hasValidCheckDigit(printed) &&
            CatalogBarcodeFill.hasValidCheckDigit(found.single) &&
            (CatalogBarcodeFill.oneExtraDigitOf(printed, found.single) ||
                CatalogBarcodeFill.oneDigitApart(printed, found.single) &&
                    catalog.any((c) =>
                        c.barcode.trim() == found.single &&
                        CatalogBarcodeFill.nameMatches(c.name, p.name)))) {
          perLine[i] = found;
          digitFix.add(i);
        }
        continue;
      }
      var found = CatalogBarcodeFill.candidates(
        p.name,
        catalog,
        vocabulary: vocabulary,
        includeNoBarcode: true,
        // TAG-158 (AIR-95 ب/ج): only for a line with no candidate otherwise.
        extended: true,
      );
      // TAG-204 (AIR-103): the close guess, only when nothing else names it.
      if (found.isEmpty) {
        found = CatalogBarcodeFill.guesses(p.name, catalog, vocabulary: vocabulary);
        if (found.isNotEmpty) guessed.add(i);
      }
      // TAG-223 (AIR-106): the same steps on the name without the price the
      // till glued to it, only when the name as read names nothing.
      final unglued = found.isEmpty ? p.nameWithoutPrice : null;
      if (unglued != null) {
        found = CatalogBarcodeFill.candidates(
          unglued.name,
          catalog,
          vocabulary: vocabulary,
          includeNoBarcode: true,
          extended: true,
        );
        if (found.isEmpty) {
          found = CatalogBarcodeFill.guesses(unglued.name, catalog, vocabulary: vocabulary);
          if (found.isNotEmpty) guessed.add(i);
        }
        // Such a short name must start like the product: «كادبوري شوكولاته»
        // is not «بسكويت كادبورى فينجرز شوكولاتة».
        found = [
          for (final c in found)
            if (CatalogBarcodeFill.sameFirstWord(
              unglued.name,
              CatalogBarcodeFill.noBarcodeName(c) ?? catalogNameOf[c] ?? '',
            ))
              c,
        ];
      }
      // TAG-212 (AIR-105): never a product of another size («بابلى شوكولاتة
      // 12», the 120 g bag, is not the 156 g one).
      for (final size in {gluedSize ?? '', unglued?.size ?? ''}) {
        if (size.isEmpty) continue;
        found = [
          for (final c in found)
            if (CatalogBarcodeFill.hasNumberStarting(
              size,
              CatalogBarcodeFill.noBarcodeName(c) ?? catalogNameOf[c] ?? '',
            ))
              c,
        ];
      }
      // TAG-214 (AIR-108): a line that lost its size and never names the brand
      // is unclear. Only when that is so for every product it may be, so a
      // line that names one of them properly keeps all its candidates. A close
      // guess is not asked: it already starts with the brand, however it is
      // spelled («ماكفيتيز بسكويت» for «مكفتيز مينى بسكويت قمح 60جم»).
      if (!guessed.contains(i) &&
          found.every(
            (c) => CatalogBarcodeFill.sizeLostAndBrandMissing(
              unglued?.name ?? p.name,
              CatalogBarcodeFill.noBarcodeName(c) ?? catalogNameOf[c] ?? '',
            ),
          )) {
        continue;
      }
      final withBarcode = [
        for (final c in found)
          if (CatalogBarcodeFill.noBarcodeName(c) == null) c,
      ];
      if (withBarcode.isNotEmpty && withBarcode.length <= kCatalogFillMaxCandidates) perLine[i] = withBarcode;
      if (found.length != withBarcode.length && found.length <= kCatalogFillMaxCandidates) {
        perLineAll[i] = found;
      }
    }
    if (perLine.isEmpty && perLineAll.isEmpty) return products;
    ExtractedProductItem probeOf(String key) {
      final noBarcode = CatalogBarcodeFill.noBarcodeName(key);
      return ExtractedProductItem(
        name: noBarcode ?? catalogNameOf[key] ?? '',
        price: 0,
        quantity: 1,
        isTargetCompany: true,
        barcode: noBarcode == null ? key : '',
      );
    }

    final probes = <ExtractedProductItem>[
      for (final key in {for (final c in perLine.values) ...c}) probeOf(key),
    ];
    // Every rule, set-backed ones with the members of the candidates and of
    // the lines as read (so "before" and "after" are judged the same way).
    var judgedAll = rules;
    if (ProductSetRules.needsMembers(rules)) {
      final asked = [...probes, for (final i in perLine.keys) products[i]];
      final most = setLookupLines ?? ProductSetRules.lookupLines;
      if (asked.length > most) return products;
      // TAG-158: the no-barcode candidates join only while the lookup stays
      // within its size; never at the cost of the barcode fills.
      final seen = {for (final p in probes) p.barcode.isNotEmpty ? p.barcode : '$kNoBarcodeCandidatePrefix${p.name}'};
      final extra = <ExtractedProductItem>[
        for (final key in {for (final c in perLineAll.values) ...c})
          if (!seen.contains(key)) probeOf(key),
        for (final i in perLineAll.keys)
          if (!perLine.containsKey(i)) products[i],
      ];
      if (asked.length + extra.length > most) {
        perLineAll.clear();
      } else {
        asked.addAll(extra);
      }
      if (perLine.isEmpty && perLineAll.isEmpty) return products;
      try {
        judgedAll = await ProductSetRules.hydrate(rules, asked);
      } catch (_) {
        return products;
      }
    }
    final judged = [
      for (final r in judgedAll)
        if (r.hasListedItems) r,
    ];
    final probeByKey = <String, ExtractedProductItem>{
      for (final key in {
        for (final c in perLine.values) ...c,
        for (final c in perLineAll.values) ...c,
      })
        key: probeOf(key),
    };
    final memo = <String, Set<String>>{};
    Set<String> rulesListing(String key) => memo.putIfAbsent(key, () {
          final probe = probeByKey[key];
          if (probe == null) return const <String>{};
          // Barcode only: the catalog name of a candidate is not on the receipt.
          // TAG-158: a product with no barcode is known by its name only.
          final asListed = probe.barcode.isNotEmpty ? probe.copyWith(name: '') : probe;
          return {
            for (int r = 0; r < judged.length; r++)
              if (listedItemMatch(asListed, judged[r]))
                judged[r].id.isNotEmpty ? judged[r].id : 'rule_$r',
          };
        });
    // The fill must never take a line out of a rule it already counted in
    // (e.g. the company-spend bypass of a company-wide rule whose own list
    // does not hold the filled barcode).
    // "Before" is judged as the final match would see the unfilled line: the
    // enrichment flags it as a company product (its name names a catalog
    // product), and the campaign brand words are passed as in the real match.
    final campaignBrands = _extractCampaignBrands(judgedAll);
    bool losesARule(ExtractedProductItem before, ExtractedProductItem after) {
      final asFinal = before.copyWith(isTargetCompany: true);
      for (final r in judgedAll) {
        if (_matchesProduct(asFinal, r.triggerProduct, r, campaignBrands, judgedAll) &&
            !_matchesProduct(after, r.triggerProduct, r, campaignBrands, judgedAll)) {
          return true;
        }
      }
      return false;
    }

    var changed = false;
    final out = List<ExtractedProductItem>.of(products);
    for (final i in {...perLine.keys, ...perLineAll.keys}.toList()..sort()) {
      final found = perLine[i];
      var chosen = found == null ? null : CatalogBarcodeFill.choose(found, rulesListing);
      final isDigitFix = digitFix.contains(i);
      // TAG-158 (AIR-95 أ): only when the barcodes give no fill.
      if (chosen == null && !isDigitFix && perLineAll.containsKey(i)) {
        chosen = CatalogBarcodeFill.choose(perLineAll[i]!, rulesListing);
      }
      if (chosen == null) continue;
      // The printed barcode must count in no rule as it is.
      if (isDigitFix) {
        final asPrinted = out[i].copyWith(name: '');
        if (judged.any((r) => listedItemMatch(asPrinted, r))) continue;
      }
      final noBarcodeName = CatalogBarcodeFill.noBarcodeName(chosen);
      final filled = noBarcodeName != null
          ? out[i].copyWith(
              name: noBarcodeName,
              barcode: sizeFromPrice.contains(i) ? '' : null,
              isTargetCompany: true,
              barcodeSource: guessed.contains(i) ? kBarcodeSourceCatalogGuess : kBarcodeSourceCatalogNameFill,
              nameRead: out[i].name,
            )
          : out[i].copyWith(
              barcode: chosen,
              isTargetCompany: true,
              barcodeSource: isDigitFix
                  ? kBarcodeSourceCatalogDigitFix
                  : guessed.contains(i)
                      ? kBarcodeSourceCatalogGuess
                      : kBarcodeSourceCatalogFill,
              barcodeRead: isDigitFix || sizeFromPrice.contains(i) ? out[i].barcode.trim() : null,
            );
      if (losesARule(out[i], filled)) continue;
      out[i] = filled;
      changed = true;
    }
    return changed ? out : products;
  }

  static bool companySpendBypassAllowed(
    ExtractedProductItem product,
    PromotionalRuleItem rule,
  ) {
    if (!isCompanyWideSpendRule(rule)) return false;
    return !_barcodeOutsideRuleCatalog(product, rule);
  }

  /// TAG-128: whether [product] counts for the «every company product
  /// except rule X» rule [rule] of [rules] (functions/product_scope.js
  /// productScopeMember). The rule's own listed item, or a company line with
  /// a readable name, and never an item of an excluded rule (its barcode,
  /// 12/13-digit variant, 14-digit carton, or exact name; brand words do not
  /// count). Fails closed: unknown rules or a missing excluded rule match
  /// nothing.
  static bool productScopeMember(
    ExtractedProductItem product,
    PromotionalRuleItem rule,
    List<PromotionalRuleItem>? rules,
  ) {
    final scope = rule.productScope;
    if (scope == null || !scope.isAllCompanyExcept || rules == null) return false;
    final excluded = <PromotionalRuleItem>[];
    for (final id in scope.excludeRuleIds.toSet()) {
      final other = rules.where((r) => r.id.trim() == id).toList();
      if (other.isEmpty || identical(other.first, rule)) return false;
      excluded.add(other.first);
    }
    if (excluded.isEmpty) return false;
    final named = RegExp(r'[\p{L}\p{N}]', unicode: true).hasMatch(_normalize(product.name));
    final inScope = listedItemMatch(product, rule) || (product.isTargetCompany && named);
    if (!inScope) return false;
    final barcode = product.barcode.trim();
    return !excluded.any((o) =>
        listedItemMatch(product, o) ||
        (barcode.isNotEmpty && o.selectedBarcodes.any((b) => gtin14CartonMatch(barcode, b))));
  }

  /// TAG-159: the third way a line counts for [rule] (functions/product_scope.js
  /// brandFallbackMember): only after the barcode and the exact name. A
  /// company line whose name holds one of the rule's brand words as whole
  /// words (server `norm`, never a substring), and that names no brand the
  /// campaign ([rules]) does not cover.
  static bool brandFallbackMember(
    ExtractedProductItem product,
    PromotionalRuleItem rule, [
    List<PromotionalRuleItem>? rules,
  ]) {
    final fallback = rule.brandFallback;
    if (fallback == null || !product.isTargetCompany) return false;
    final name = serverNorm(product.name);
    if (name.isEmpty) return false;
    final words = fallback.brandWords.map(serverNorm).where((w) => w.isNotEmpty);
    if (!words.any((w) => _hasWords(name, w))) return false;
    return !namesBrandOutsideCampaign(product.name, brandScopeTexts(rules ?? [rule]));
  }

  static bool _hasWords(String text, String token) => ' $text '.contains(' $token ');

  /// TAG-159: the campaign texts that cover brands (functions/campaign_eligibility.js
  /// scopeOf `texts`): rule brands, listed names (or a set's covered brand
  /// tokens), trigger, productScope and brandFallback words.
  static List<String> brandScopeTexts(List<PromotionalRuleItem> rules) {
    final texts = <String>[];
    for (final rule in rules) {
      texts.addAll(rule.requiredBrands);
      final set = rule.productSet;
      texts.addAll(set != null ? set.coveredBrandTokens : rule.selectedProductNames);
      if (rule.triggerProduct.trim().isNotEmpty) texts.add(rule.triggerProduct.trim());
      texts.addAll(rule.productScope?.brandWords ?? const []);
      texts.addAll(rule.brandFallback?.brandWords ?? const []);
    }
    return texts;
  }

  /// Port of namesBrandOutsideCampaign (functions/known_brands.js), from the
  /// same list (lib/core/constants/known_brands.dart).
  static bool namesBrandOutsideCampaign(String lineName, List<String> scopeTexts) {
    final name = serverNorm(lineName);
    if (name.isEmpty) return false;
    final scope = scopeTexts.map(serverNorm).where((t) => t.isNotEmpty).toList();
    bool covered(String token) => scope.any((text) => _hasWords(text, token));
    for (final group in kCompanyBrands) {
      final companyCovered = group.company.map(serverNorm).where((t) => t.isNotEmpty).any(covered);
      // Like GROUPS in functions/known_brands.js: a company name is a brand too.
      for (final raw in [...group.company, ...group.brands]) {
        final token = serverNorm(raw);
        if (token.isEmpty) continue;
        if (_hasWords(name, token) && !companyCovered && !covered(token)) return true;
      }
    }
    return false;
  }

  static bool _ruleHasItemScope(PromotionalRuleItem? rule) =>
      rule != null &&
      (rule.hasProductScope ||
          rule.hasListedItems ||
          rule.requiredBrands.any((b) => b.trim().isNotEmpty));

  static bool _matchesProduct(
    ExtractedProductItem product,
    String triggerProduct, [
    PromotionalRuleItem? rule,
    Iterable<String>? dynamicBrands,
    List<PromotionalRuleItem>? siblingRules,
    bool allowCompanySpendBypass = true,
  ]) {
    // TAG-102: a rule that lists products and does not ask for brand words
    // matches its own products only: the barcode (or its 12/13-digit
    // variant), then the exact catalog name. No brand word, trigger word or
    // company flag widens it.
    // TAG-128: a productScope decides first, before any list check.
    if (rule != null && rule.hasProductScope) {
      return productScopeMember(product, rule, siblingRules);
    }
    if (rule != null && rule.listOnlyMatching) {
      // TAG-159: barcode, then exact name, then the brand fallback.
      return listedItemMatch(product, rule) || brandFallbackMember(product, rule, siblingRules);
    }
    // TAG-159: the brand fallback never narrows a broader rule.
    if (rule != null && brandFallbackMember(product, rule, siblingRules)) return true;
    // TAG-127: in the guarded pricing a narrow offer does not take a line
    // outside its own list that a company-wide spend rule accepts.
    final guardKeys = _generalAcceptedLineKeys;
    if (guardKeys != null &&
        rule != null &&
        isNarrowListedSpendRule(rule) &&
        guardKeys.contains(generalLineKey(product)) &&
        !listedItemMatch(product, rule)) {
      return false;
    }
    // Company spend bypass: a target-company product counts toward a spend rule
    // even when its (often OCR-misspelled) name doesn't match the rule's brands.
    // Exception: if the rule has its own item scope (barcodes / names / brands)
    // and the product strictly belongs to ANOTHER scoped spend rule of the same
    // campaign, it must not leak into this rule (e.g. Dairy Milk products being
    // counted on the Oreo rules). Strict = matched without the bypass.
    // TAG-67: the company flag only stands in for brand membership on a rule
    // that covers all of the company's products. A brand-scoped rule (e.g.
    // Knorr only) must not count other products of the same company, and a
    // product whose barcode is outside the rule's catalog never gets the bypass.
    bool isCompanySpendRule = allowCompanySpendBypass &&
        rule != null &&
        (rule.isSpendBased || rule.conditionType == 'by_spend') &&
        product.isTargetCompany &&
        companySpendBypassAllowed(product, rule);
    if (isCompanySpendRule &&
        _ruleHasItemScope(rule) &&
        siblingRules != null &&
        siblingRules.length > 1) {
      final belongsToOtherScopedRule = siblingRules.any((other) =>
          other.id != rule.id &&
          (other.isSpendBased || other.conditionType == 'by_spend') &&
          _ruleHasItemScope(other) &&
          _matchesProduct(product, other.triggerProduct, other, dynamicBrands,
              other.hasProductScope ? siblingRules : null, false));
      if (belongsToOtherScopedRule &&
          !_matchesProduct(
              product, triggerProduct, rule, dynamicBrands, null, false)) {
        isCompanySpendRule = false;
      }
    }

    if (!isCompanySpendRule &&
        triggerProduct.trim().isEmpty &&
        (rule == null ||
            (!rule.hasListedItems &&
                rule.requiredBrands.isEmpty))) {
      return false;
    }

    // 0. Strict Multi-Tenant Brand Isolation Guard:
    // A competitor product (isTargetCompany == false) must NEVER match general promotional rules
    // unless explicitly selected by barcode or exact product name in the campaign's catalog.
    if (!product.isTargetCompany) {
      final cleanBarcode = product.barcode.trim();
      final bool isExplicitBarcodeMatch = cleanBarcode.isNotEmpty &&
          rule != null &&
          rule.selectedBarcodes.isNotEmpty &&
          (rule.selectedBarcodes.contains(cleanBarcode) ||
              rule.selectedBarcodes.any((b) => barcodePrefixVariant(cleanBarcode, b)));

      final bool isExplicitNameMatch = rule != null &&
          rule.selectedProductNames.isNotEmpty &&
          rule.selectedProductNames.any(
            (sel) => _normalize(sel) == _normalize(product.name),
          );

      if (!isExplicitBarcodeMatch && !isExplicitNameMatch) {
        return false;
      }
    }

    final Set<String> allDynamicBrands = {
      ...?dynamicBrands,
      if (rule != null) ...rule.requiredBrands,
    };

    // TAG-85: a spend rule scoped to its own barcode list (it does not cover the
    // whole company, e.g. «from the following items only») must not count a
    // line whose barcode is outside that list but inside the barcode list of a
    // company-wide spend rule of the same campaign. That line belongs to the
    // company-wide rule / ladder; the name / brand match would otherwise let
    // the narrow rule swallow it (Unilever «300 -> 50» on its own 250 items took
    // a whole receipt that the 200 / 400 / 700 ladder pays). A line with no
    // barcode, or with a barcode no rule lists, still uses the name / brand
    // match, so an incomplete catalog never loses a legit line. Rules of equal
    // scope (a Knorr ladder whose tiers list slightly different barcodes) are
    // not affected, which keeps TAG-67 / TAG-78 behaviour.
    final bool barcodeScopedOut = rule != null &&
        siblingRules != null &&
        isBarcodeScopedSpendRule(rule) &&
        _barcodeOutsideRuleCatalog(product, rule) &&
        siblingRules.any((other) =>
            other.id != rule.id &&
            !other.isCombo &&
            (other.isSpendBased || other.conditionType == 'by_spend') &&
            // TAG-128: a productScope rule takes the line by its scope.
            (other.hasProductScope
                ? productScopeMember(product, other, siblingRules)
                : other.listedBarcodeCount > 0 &&
                    isCompanyWideSpendRule(other) &&
                    !_barcodeOutsideRuleCatalog(product, other)));

    // 0. Exact catalog-name match: a product whose name equals one of the
    // rule's selected product names belongs to the rule's item scope.
    if (!barcodeScopedOut &&
        rule != null &&
        rule.selectedProductNames.isNotEmpty) {
      final nameNorm = _normalize(product.name);
      if (nameNorm.isNotEmpty &&
          rule.selectedProductNames.any((sel) => _normalize(sel) == nameNorm)) {
        return true;
      }
    }

    // 0. Golden Barcode Priority Match:
    // If the rule has selected barcodes from catalog, or trigger contains barcode, match immediately!
    final cleanBarcode = product.barcode.trim();
    if (cleanBarcode.isNotEmpty) {
      if (rule != null && rule.selectedBarcodes.isNotEmpty) {
        if (rule.selectedBarcodes.contains(cleanBarcode)) {
          return true;
        }
        // 12-digit vs 13-digit retail POS variations (e.g. 622300066001 vs
        // 6223000660010 in Hyper One). TAG-86: never a short catalog code.
        if (rule.selectedBarcodes.any((b) => barcodePrefixVariant(cleanBarcode, b))) {
          return true;
        }
      }
      if (cleanBarcode.length >= 6 && triggerProduct.contains(cleanBarcode)) {
        return true;
      }
      if (_knownSunsilkTwinBundleBarcodes.contains(cleanBarcode) &&
          (_normalize(triggerProduct).contains('صنسيلك') ||
              _normalize(triggerProduct).contains('صانسيلك') ||
              _normalize(triggerProduct).contains('sunsilk'))) {
        return true;
      }
      if (_knownTresemmeTwinBundleBarcodes.contains(cleanBarcode) &&
          (_normalize(triggerProduct).contains('تريزيم') ||
              _normalize(triggerProduct).contains('tresemme'))) {
        return true;
      }
    }

    // TAG-85: the line belongs to a company-wide rule's list (no twin-bundle /
    // trigger-barcode exception above): not a member of this narrow rule.
    if (barcodeScopedOut) return false;

    final pNorm = _normalize(product.name);
    final triggerNorm = _normalize(triggerProduct);
    final ruleTitleNorm = rule != null ? _normalize(rule.ruleTitle) : '';
    final fullRuleContext = '$triggerNorm $ruleTitleNorm';

    // 0.04 Strict Brand Root Anchor Guard:
    // If the rule explicitly defines requiredBrands (e.g. ['تريزيمي']), those brands MUST strictly take precedence
    // and lock the allowed brand scope, preventing broad catalog trigger strings (e.g. Unilever 497 items) from leaking foreign brands!
    final Set<String> rawTriggerBrands = <String>{};
    if (rule != null && rule.requiredBrands.isNotEmpty) {
      for (final rb in rule.requiredBrands) {
        final rbNorm = _normalize(rb);
        if (rbNorm.isNotEmpty) {
          rawTriggerBrands.add(rbNorm);
        }
        final roots = _getBrandRootsInText(rbNorm, allDynamicBrands);
        rawTriggerBrands.addAll(roots);
      }
    } else {
      rawTriggerBrands.addAll(_getBrandRootsInText(triggerProduct, allDynamicBrands));
      if (rule != null && rawTriggerBrands.isEmpty) {
        rawTriggerBrands.addAll(_getBrandRootsInText(rule.ruleTitle, allDynamicBrands));
      }
    }
    // Isolate sub-brands so umbrella parent company names (e.g. نستله / يونيليفر) don't bleed across sub-brands
    final triggerBrands = _isolateSubBrands(rawTriggerBrands);

    if (triggerBrands.isNotEmpty) {
      final Set<String> productBrands = _getBrandRootsInText(pNorm, triggerBrands);
      final bool hasMatchingBrand = triggerBrands.any(
        (tb) => productBrands.contains(tb) || pNorm.contains(tb),
      );
      // In spend rules for a company, if AI confirmed product belongs to target company, do not reject solely on brand name root
      final bool isCompanySpendAnchor =
          isCompanySpendRule && rule?.conditionType == 'by_spend';
      if (!hasMatchingBrand && !isCompanySpendAnchor) {
        return false;
      }
    }

    final int? pSize = _extractSizeMl(pNorm);

    // 0.045 Strict Volume & Pack-Size Segregation Guard (AIR-55):
    // 1. Explicit Size Exclusion (e.g. "ما عدا 180 مل", "معادا الـ 180 ملل"):
    final int? ruleExSize = _extractRuleExcludedSize(rule, triggerProduct);
    if (ruleExSize != null && pSize != null && ruleExSize == pSize) {
      return false;
    }

    // 2. Strict Required Bottle Volume Guard (e.g. 600ml vs 550ml):
    final int? ruleReqSize = _extractRuleRequiredSize(rule, triggerProduct);
    if (ruleReqSize != null && pSize != null && ruleReqSize != pSize) {
      return false;
    }

    // 0.05 Strict Product Form & Physical Category Collision Guard (حارس التصنيف الفيزيائي والفرعي للمنتج):
    // Disallows matching spray rules against roll-on products, coffee against confectionery, etc.
    final bool isProductRollOn =
        pNorm.contains('رول اون') ||
        // TAG-87: «البتروليم» (Vaseline petroleum jelly) contains «رول».
        (pNorm.contains('رول') && !pNorm.contains('بترول')) ||
        pNorm.contains('روول') ||
        pNorm.contains('ستيك') ||
        pNorm.contains('roll on') ||
        pNorm.contains('rollon') ||
        pNorm.contains('stick');
    final bool isProductSpray =
        pNorm.contains('اسبراي') ||
        pNorm.contains('بخاخ') ||
        pNorm.contains('spray') ||
        pNorm.contains('bodyspray') ||
        (pNorm.contains('150 مل') && !isProductRollOn);
    final bool isProductShampoo =
        pNorm.contains('شامبو') || pNorm.contains('shampoo');
    final bool isProductToothpaste =
        pNorm.contains('معجون') ||
        pNorm.contains('toothpaste') ||
        pNorm.contains('تسوس') ||
        pNorm.contains('سيجنال') ||
        pNorm.contains('كلوس اب') ||
        pNorm.contains('كلوساب');

    final bool isProductCoffee =
        pNorm.contains('نسكافيه') ||
        pNorm.contains('نسكافية') ||
        pNorm.contains('nescafe') ||
        pNorm.contains('جولد') ||
        pNorm.contains('كابتشينو') ||
        pNorm.contains('لاتيه') ||
        pNorm.contains('موكا') ||
        pNorm.contains('اسبرسو') ||
        pNorm.contains('قهوة') ||
        pNorm.contains('coffee');

    final bool isProductConfectionery =
        pNorm.contains('كيت') ||
        pNorm.contains('kitkat') ||
        pNorm.contains('شيكولاتة') ||
        pNorm.contains('شوكولاتة') ||
        pNorm.contains('شوكولاته') ||
        pNorm.contains('ويفر') ||
        pNorm.contains('لوتس') ||
        pNorm.contains('براوني') ||
        pNorm.contains('كراميل صنداي') ||
        pNorm.contains('شانكي') ||
        pNorm.contains('سناك');

    final bool isProductInfantFormula =
        pNorm.contains('اس26') ||
        pNorm.contains('اس 26') ||
        pNorm.contains('اس-26') ||
        pNorm.contains('s26') ||
        pNorm.contains('s-26') ||
        pNorm.contains('سيريلاك') ||
        pNorm.contains('cerelac') ||
        pNorm.contains('بروجرس') ||
        pNorm.contains('بروميل') ||
        pNorm.contains('حليب اطفال');

    final bool triggerNamesRollOn =
        fullRuleContext.contains('رول') ||
        fullRuleContext.contains('roll') ||
        fullRuleContext.contains('ستيك');
    final bool triggerNamesSpray =
        fullRuleContext.contains('اسبراي') ||
        fullRuleContext.contains('بخاخ') ||
        fullRuleContext.contains('spray') ||
        (fullRuleContext.contains('150 مل') && !triggerNamesRollOn);
    // TAG-87: a company-wide spend rule that lists many products covers both
    // deodorant forms. Naming one of them in the rule text («اسبراي» among the
    // brands) describes the catalog, it does not exclude the other form, so a
    // roll-on line (e.g. a Dove roll-on with no readable barcode) must not be
    // rejected by the spray / roll-on guards. A narrow rule that names one
    // form keeps both guards.
    final bool formWordsAreDescriptive = rule != null &&
        (rule.isSpendBased || rule.conditionType == 'by_spend') &&
        !rule.isCombo &&
        isBroadCompanyWideSpendRule(rule);
    final bool isTriggerRollOn =
        triggerNamesRollOn || (formWordsAreDescriptive && triggerNamesSpray);
    final bool isTriggerSpray =
        triggerNamesSpray || (formWordsAreDescriptive && triggerNamesRollOn);
    final bool isTriggerShampoo =
        fullRuleContext.contains('شامبو') ||
        fullRuleContext.contains('shampoo') ||
        RegExp(r'\b(sh|shmp|shamp)\b').hasMatch(fullRuleContext);
    final bool isTriggerToothpaste =
        fullRuleContext.contains('معجون') ||
        fullRuleContext.contains('toothpaste') ||
        fullRuleContext.contains('فم') ||
        fullRuleContext.contains('oral') ||
        (rule != null &&
            rule.requiredBrands.any((b) => b.contains('سيجنال') || b.contains('كلوس')));

    final bool isTriggerCoffee =
        fullRuleContext.contains('نسكافيه') ||
        fullRuleContext.contains('nescafe') ||
        fullRuleContext.contains('كابتشينو') ||
        fullRuleContext.contains('اسبرسو') ||
        fullRuleContext.contains('قهوة') ||
        (fullRuleContext.contains('جولد') &&
            !fullRuleContext.contains('اس26') &&
            !fullRuleContext.contains('اس-26') &&
            !fullRuleContext.contains('سيريلاك'));

    final bool isTriggerConfectionery =
        fullRuleContext.contains('كيت') ||
        fullRuleContext.contains('kitkat') ||
        fullRuleContext.contains('شيكولاتة') ||
        fullRuleContext.contains('شوكولاتة') ||
        fullRuleContext.contains('ويفر');

    final bool isTriggerInfantFormula =
        fullRuleContext.contains('اس26') ||
        fullRuleContext.contains('اس 26') ||
        fullRuleContext.contains('اس-26') ||
        fullRuleContext.contains('s26') ||
        fullRuleContext.contains('سيريلاك') ||
        fullRuleContext.contains('حليب اطفال');

    // Reject deodorant or spray or roll-on or shampoo matching oral care / toothpaste rules (unless trigger also covers that category):
    if (isProductShampoo && isTriggerToothpaste && !isTriggerShampoo) {
      return false;
    }
    if ((isProductSpray || isProductRollOn) &&
        isTriggerToothpaste &&
        !isTriggerSpray &&
        !isTriggerRollOn) {
      return false;
    }
    // Reject roll-on products matching pure spray rules:
    if (isProductRollOn &&
        !isProductSpray &&
        isTriggerSpray &&
        !isTriggerRollOn) {
      return false;
    }
    // Reject spray products matching pure roll-on rules:
    if (isProductSpray &&
        !isProductRollOn &&
        isTriggerRollOn &&
        !isTriggerSpray) {
      return false;
    }
    // Reject shampoo matching deodorant or toothpaste rules:
    if (isProductShampoo &&
        (isTriggerSpray || isTriggerRollOn || isTriggerToothpaste) &&
        !isTriggerShampoo) {
      return false;
    }
    // Reject toothpaste matching shampoo or deodorant rules:
    if (isProductToothpaste &&
        (isTriggerShampoo || isTriggerSpray || isTriggerRollOn) &&
        !isTriggerToothpaste) {
      return false;
    }
    // Reject coffee products matching confectionery/chocolate rules:
    if (isProductCoffee && isTriggerConfectionery && !isTriggerCoffee) {
      return false;
    }
    // Reject confectionery/chocolate matching coffee rules:
    if (isProductConfectionery && isTriggerCoffee && !isTriggerConfectionery) {
      return false;
    }
    // Reject coffee matching infant nutrition:
    if (isProductCoffee && isTriggerInfantFormula && !isTriggerCoffee) {
      return false;
    }
    // Reject infant formula matching coffee or chocolate rules:
    if (isProductInfantFormula &&
        (isTriggerCoffee || isTriggerConfectionery) &&
        !isTriggerInfantFormula) {
      return false;
    }

    // 0.051 Strict Sub-Brand Segregation: Nescafe Gold vs Regular Nescafe & Infant Nutrition (AIR-84):
    // When a promotional rule specifically targets Nescafe Gold, standard/general Nescafe items
    // (such as Nescafe Classic, Red Mug, Black, 3-in-1 standard) that lack the "جولد" / "gold" descriptor
    // must NEVER match the Nescafe Gold promotional rule!
    final bool isTriggerNescafeGold =
        fullRuleContext.contains('نسكافيه جولد') ||
        fullRuleContext.contains('نسكافية جولد') ||
        fullRuleContext.contains('nescafe gold') ||
        (rule != null &&
            rule.requiredBrands.any((b) =>
                _normalize(b).contains('نسكافيه جولد') ||
                _normalize(b).contains('نسكافية جولد') ||
                _normalize(b).contains('nescafe gold')));

    final bool isProductNescafeGold =
        (pNorm.contains('نسكافيه') ||
            pNorm.contains('نسكافية') ||
            pNorm.contains('nescafe') ||
            pNorm.contains('نسله') ||
            pNorm.contains('نستله') ||
            pNorm.contains('نستلة')) &&
        (pNorm.contains('جولد') || pNorm.contains('gold'));

    if (isTriggerNescafeGold && !isProductNescafeGold) {
      return false;
    }

    // 0.06 Selected Product Names from catalog match:
    // TAG-77: same checks as before, in the same order. The receipt-line words
    // are computed once (they do not depend on the catalog name) and each
    // catalog name's normalized form and core words come from a pure cache.
    if (rule != null && rule.selectedProductNames.isNotEmpty) {
      final pWords = pNorm
          .split(' ')
          .where((w) => w.isNotEmpty && !_noiseWords.contains(w))
          .toList();
      final pCoreWords = pWords
          .where((w) => !_optionalNameDescriptors.contains(w))
          .toList();
      final bool pCoreAllInSel = pWords.length >= 2 && pCoreWords.length >= 2;
      for (final selName in rule.selectedProductNames) {
        final selNorm = _normalize(selName);
        if (pNorm == selNorm ||
            pNorm.contains(selNorm) ||
            selNorm.contains(pNorm)) {
          return true;
        }

        // Token-based matching: handles supermarket POS descriptor omissions / additions
        // (e.g. POS prints "الضحى أرز 1كجم" while catalog has "الضحى ارز مصرى 1ك")
        if (pWords.length >= 2) {
          final selCoreWords = _selectedNameCoreWords(selNorm);
          if (pCoreAllInSel &&
              pCoreWords.every((w) => selCoreWords.contains(w))) {
            return true;
          }
          if (selCoreWords.length >= 2 &&
              selCoreWords.every((w) => pCoreWords.contains(w))) {
            return true;
          }
        }
      }
    }

    // 0.08 Brand Rule Match (including Company-Level Spend Rules):
    // If the rule has requiredBrands OR is a spend-based rule mentioning a brand in its title/trigger:
    final Set<String> rawEffectiveRuleBrands = <String>{};
    if (rule != null && rule.requiredBrands.isNotEmpty) {
      for (final rb in rule.requiredBrands) {
        final rbNorm = _normalize(rb);
        if (rbNorm.isNotEmpty) {
          rawEffectiveRuleBrands.add(rbNorm);
        }
        final roots = _getBrandRootsInText(rbNorm, allDynamicBrands);
        rawEffectiveRuleBrands.addAll(roots);
      }
    } else if (rule != null) {
      rawEffectiveRuleBrands.addAll(_getBrandRootsInText(rule.ruleTitle, allDynamicBrands));
      rawEffectiveRuleBrands.addAll(_getBrandRootsInText(triggerProduct, allDynamicBrands));
    }
    final effectiveRuleBrands = _isolateSubBrands(rawEffectiveRuleBrands);

    final bool isCompanyProductSpendRule =
        isCompanySpendRule && rule?.conditionType == 'by_spend';

    if (effectiveRuleBrands.isNotEmpty || isCompanyProductSpendRule) {
      final Set<String> productBrands =
          _getBrandRootsInText(pNorm, effectiveRuleBrands);
      final bool hasRuleBrand = effectiveRuleBrands.isEmpty ||
          effectiveRuleBrands.any((rb) {
            final rbNorm = _normalize(rb);
            return productBrands.contains(rbNorm) || pNorm.contains(rbNorm);
          });

      if (hasRuleBrand || isCompanyProductSpendRule) {
        // Form & category validation
        final bool hasCategoryFilter =
            isTriggerToothpaste ||
            isTriggerSpray ||
            isTriggerRollOn ||
            isTriggerShampoo ||
            isTriggerCoffee ||
            isTriggerConfectionery ||
            isTriggerInfantFormula;
        final bool matchesCategory =
            (isTriggerToothpaste && isProductToothpaste) ||
            (isTriggerSpray && isProductSpray) ||
            (isTriggerRollOn && isProductRollOn) ||
            (isTriggerShampoo && isProductShampoo) ||
            (isTriggerCoffee && isProductCoffee) ||
            (isTriggerConfectionery && isProductConfectionery) ||
            (isTriggerInfantFormula && isProductInfantFormula);

        if (hasCategoryFilter && !matchesCategory) {
          // Skip if product category does not match any triggered categories
        } else {
          // Volume/size conflict guard for brand-level rules:
          // If the rule specifies a volume (e.g. 600ml or 550ml), and the product specifies a different volume, skip!
          if (ruleExSize != null && pSize != null && ruleExSize == pSize) {
            // Skip due to size exclusion
          } else if (ruleReqSize != null && pSize != null && ruleReqSize != pSize) {
            // Skip due to size mismatch
          } else {
            return true;
          }
        }
      }
    }

    // Direct barcode matching if trigger contains barcodes or known promo bundle barcodes:
    if (product.barcode.isNotEmpty) {
      final cleanBarcode = product.barcode.trim();
      if (triggerProduct.contains(cleanBarcode)) return true;
      if (_knownSunsilkTwinBundleBarcodes.contains(cleanBarcode) &&
          (triggerNorm.contains('صنسيلك') ||
              triggerNorm.contains('صانسيلك') ||
              triggerNorm.contains('sunsilk'))) {
        return true;
      }
      if (_knownTresemmeTwinBundleBarcodes.contains(cleanBarcode) &&
          (triggerNorm.contains('تريزيم') ||
              triggerNorm.contains('tresemme'))) {
        return true;
      }
    }

    final int? productSize = _extractSizeMl(pNorm);

    // Strip parenthetical catalog metadata (e.g. "(23 صنف - 19 باركود)", "(457 صنف)")
    final cleanTrigger = triggerProduct.replaceAll(
      RegExp(r'\(\s*\d+\s*(?:صنف|أصناف|اصناف|باركود|منتج|منتجات)\s*(?:-\s*\d+\s*(?:صنف|أصناف|اصناف|باركود|منتج|منتجات))?\s*\)'),
      '',
    );

    final parts = cleanTrigger.split(
      RegExp(r'[|؛,،/\+\n]|(\s+أو\s+)|(\s+or\s+)|(\s+و\s+)', caseSensitive: false),
    );

    for (final part in parts) {
      final partNorm = _normalize(part);
      if (partNorm.isEmpty) continue;

      final bool isPartRollOn =
          partNorm.contains('رول') ||
          partNorm.contains('roll') ||
          partNorm.contains('ستيك');
      final bool isPartSpray =
          partNorm.contains('اسبراي') ||
          partNorm.contains('بخاخ') ||
          partNorm.contains('spray') ||
          partNorm.contains('150 مل');

      // Skip part if format conflicts with the physical product
      if (isProductRollOn && !isProductSpray && isPartSpray && !isPartRollOn) {
        continue;
      }
      if (isProductSpray && !isProductRollOn && isPartRollOn && !isPartSpray) {
        continue;
      }

      final int? partSize = _extractSizeMl(partNorm);
      // Volume/size conflict guard: If part specifies volume (e.g. 400ml) and product specifies a different volume (e.g. 600ml), reject!
      if (partSize != null && productSize != null && partSize != productSize) {
        continue;
      }
      // If the trigger explicitly specifies a volume (e.g. 400ml) anywhere in the rule, but the product has a conflicting volume (e.g. 600ml), reject generic parts
      if (partSize == null && productSize != null) {
        final int? triggerReqSize = _extractRuleRequiredSize(rule, triggerProduct);
        if (triggerReqSize != null && triggerReqSize != productSize) {
          continue;
        }
      }

      // 1. Direct substring match (product name must contain the trigger phrase)
      if (pNorm.contains(partNorm)) return true;

      // 2. Phrase matching (all non-noise words in phrase must be present or fuzzy matched)
      final phraseWords = partNorm
          .split(' ')
          .where((w) => w.length >= 2 && !_noiseWords.contains(w))
          .toList();

      if (phraseWords.isNotEmpty) {
        final pWords = pNorm
            .split(' ')
            .where((w) => w.length >= 2 && !_noiseWords.contains(w))
            .toList();
        final bool allWordsMatched = phraseWords.every((targetWord) {
          if (pWords.contains(targetWord) || pNorm.contains(targetWord)) {
            return true;
          }
          return pWords.any((pw) => _isFuzzyWordMatch(pw, targetWord, allDynamicBrands));
        });
        if (allWordsMatched) return true;
      }
    }

    return false;
  }

  static bool _isFuzzyWordMatch(
    String w1,
    String w2, [
    Iterable<String>? dynamicBrands,
  ]) {
    if (w1 == w2) return true;
    if (w1.isEmpty || w2.isEmpty) return false;

    // Brand words require exact canonical root match
    if (_brandRoots.contains(w1) || _brandRoots.contains(w2)) {
      return false;
    }
    if (dynamicBrands != null) {
      for (final b in dynamicBrands) {
        final bNorm = _normalize(b);
        if (bNorm.isNotEmpty && (w1 == bNorm || w2 == bNorm)) {
          return false;
        }
      }
    }

    // Both words must share the same first character to prevent false phonetic matches (e.g. حريمي vs تريزيمي)
    if (w1[0] != w2[0]) return false;

    // Substring contains for prefix/suffix
    if (w1.length >= 4 && w2.length >= 4) {
      if (w1.startsWith(w2) || w2.startsWith(w1)) return true;
    }

    // Levenshtein edit distance check (allow 1 single character edit only for words of length >= 5)
    final distance = _levenshtein(w1, w2);
    final maxLen = math.max(w1.length, w2.length);
    if (maxLen >= 5 && distance <= 1) return true;

    return false;
  }

  static int _levenshtein(String s, String t) {
    if (s == t) return 0;
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;

    final v0 = List<int>.filled(t.length + 1, 0);
    final v1 = List<int>.filled(t.length + 1, 0);

    for (int i = 0; i <= t.length; i++) {
      v0[i] = i;
    }

    for (int i = 0; i < s.length; i++) {
      v1[0] = i + 1;
      for (int j = 0; j < t.length; j++) {
        final cost = (s[i] == t[j]) ? 0 : 1;
        v1[j + 1] = math.min(v1[j] + 1, math.min(v0[j + 1] + 1, v0[j] + cost));
      }
      for (int j = 0; j <= t.length; j++) {
        v0[j] = v1[j];
      }
    }

    return v1[t.length];
  }

  // TAG-77: _normalize is a pure String -> String function (~45 regex
  // passes). The matcher used to re-run it on every catalog name of a rule
  // for every receipt line and every rule (3 x 3,331 names on Unilever), so
  // it is memoized by its input. Same input -> same output, so results are
  // unchanged and nothing can leak between campaigns.
  static const int _normalizeCacheLimit = 20000;
  static final Map<String, String> _normalizeCache = <String, String>{};

  static String _normalize(String s) {
    final cached = _normalizeCache[s];
    if (cached != null) return cached;
    final out = _normalizeUncached(s);
    if (_normalizeCache.length >= _normalizeCacheLimit) _normalizeCache.clear();
    _normalizeCache[s] = out;
    return out;
  }

  /// Words of a normalized catalog name used by the 0.06 token match, minus
  /// noise words and optional descriptors. Pure function of [selNorm].
  static const int _coreWordsCacheLimit = 20000;
  static final Map<String, Set<String>> _selCoreWordsCache = <String, Set<String>>{};

  static Set<String> _selectedNameCoreWords(String selNorm) {
    final cached = _selCoreWordsCache[selNorm];
    if (cached != null) return cached;
    final words = Set<String>.unmodifiable(selNorm
        .split(' ')
        .where((w) => w.isNotEmpty && !_noiseWords.contains(w))
        .where((w) => !_optionalNameDescriptors.contains(w)));
    if (_selCoreWordsCache.length >= _coreWordsCacheLimit) _selCoreWordsCache.clear();
    _selCoreWordsCache[selNorm] = words;
    return words;
  }

  static const Set<String> _optionalNameDescriptors = {
    'مصري',
    'مصرى',
    'فاخر',
    'ممتاز',
    'سادة',
    'ساده',
    'طبيعي',
    'طبيعى',
    'اصلي',
    'اصلى',
    'نقي',
    'نقى',
    'عادي',
    'عادى',
    'ابيض',
    'بلدي',
    'بلدى',
  };

  @visibleForTesting
  static void clearNormalizeCachesForTest() {
    _normalizeCache.clear();
    _selCoreWordsCache.clear();
  }

  @visibleForTesting
  static int get normalizeCacheSizeForTest => _normalizeCache.length;

  @visibleForTesting
  static String normalizeUncachedForTest(String s) => _normalizeUncached(s);

  static String _normalizeUncached(String s) {
    var str = s.toEnglishDigits(convertDecimal: false).toLowerCase().trim();
    // Normalize Arabic diacritics / tatweel
    str = str.replaceAll(RegExp(r'[\u064B-\u0652\u0640]'), '');
    str = str.replaceAll(RegExp(r'[أإآ]'), 'ا');
    str = str.replaceAll('ى', 'ي');
    str = str.replaceAll('ة', 'ه');
    str = str.replaceAll('ؤ', 'و');
    str = str.replaceAll('ئ', 'ي');

    // Separate number from unit size (e.g. 400مل -> 400 مل, 150ml -> 150 ml, 400ملل -> 400 ملل)
    str = str.replaceAllMapped(
      RegExp(r'(\d+)\s*(ملى|ملي|ملل|مل|جرام|جم|لتر|كجم|g|ml|kg|l)'),
      (m) => '${m.group(1)} ${m.group(2)}',
    );

    // POS Concatenated Volume and Price Separation (e.g. 600132.00 -> 600 132.00, 300160.00 -> 300 160.00, 150218.00 -> 150 218.00)
    str = str.replaceAllMapped(
      RegExp(r'\b(1000|900|750|700|650|600|550|500|450|400|360|350|300|250|220|200|180|150|120|100|90|75|50)(\d{2,4}\.\d{2})\b'),
      (m) => '${m.group(1)} ${m.group(2)}',
    );

    // Spaced Al-Durra brand normalization in thermal POS (e.g. "د ر ه عرض كاتشب", "د ر ة" -> "دره")
    str = str.replaceAllMapped(
      RegExp(r'(^|\s)د\s+ر\s+[هة]($|\s)'),
      (m) => '${m.group(1)}دره${m.group(2)}',
    );

    // POS Truncated & Clipped Brand Handler (e.g. "كس اسبراى", "كس رول", "ايس شيل" -> "اكس اسبراي")
    str = str.replaceAllMapped(
      RegExp(
        r'(^|\s)كس\s+(اسبراي|اسبرى|اسبري|اسبراى|سبراي|سبراى|رول|بخاخ|ايس|بلاك|دارك|افريكان|مارين|ابولو|شيل|شارج|جولد|كولد|تيمبتيشن)',
      ),
      (m) => '${m.group(1)}اكس ${m.group(2)}',
    );
    str = str.replaceAllMapped(
      RegExp(
        r'(^|\s)(اسبراي|اسبرى|اسبري|اسبراى|سبراي|سبراى|رول|بخاخ)\s+كس($|\s)',
      ),
      (m) => '${m.group(1)}${m.group(2)} اكس${m.group(3)}',
    );
    str = str.replaceAllMapped(
      RegExp(
        r'(^|\s)(ايس\s*شيل|ايس\s*تشيل|ice\s*chill|بلاك\s*تيمبتيشن|black\s*temptation|دارك\s*تيمبتيشن|dark\s*temptation|افريكان\s*كول)',
      ),
      (m) => '${m.group(1)}اكس ${m.group(2)}',
    );

    // Rice Synonym & POS Edge-Truncation Normalization (e.g. "ز مصرى", "ز بسمتي" -> "رز مصري", "ارز" -> "رز")
    // When printed near paper margins in thermal POS printers (e.g. Hyper One), "رز" is frequently clipped to "ز"
    str = str.replaceAllMapped(
      RegExp(r'(^|\s)ز\s+(مصري|مصرى|بسمتي|بسمتى|ابيض|أبيض|حبة|حبه|فاخر|اصفر|أصفر|طبيعي|طبيعى|الضحى|الضحي|1|2|5)'),
      (m) => '${m.group(1)}رز ${m.group(2)}',
    );
    // Unify "ارز" -> "رز"
    str = str.replaceAllMapped(
      RegExp(r'\bارز\b'),
      (_) => 'رز',
    );

    // Speed (سبيد) cleaner / detergent alias when POS printer drops 'ب' (e.g. "سيد منظف", "سيد باودر", "سيد ارضيات" -> "سبيد منظف", "سبيد باودر")
    str = str.replaceAllMapped(
      RegExp(r'(^|\s)سيد\s+(منظف|باودر|بودر|ارضيات|حمام|سائل|تواليت)'),
      (m) => '${m.group(1)}سبيد ${m.group(2)}',
    );

    // POS & transliteration dictionary normalization
    str = str.replaceAll('شامبوزيت', 'شامبو زيت');
    str = str.replaceAll('بلسمزيت', 'بلسم زيت');
    str = str.replaceAll(RegExp(r'\bحر\b'), 'حريمي');
    str = str.replaceAll(RegExp(r'\bرج\b'), 'رجالي');
    str = str.replaceAll(
      RegExp(r'رول\s*اون|روول\s*اون|رول\s*أون|روول\s*أون|roll\s*on|roll-on|rollon|روول|رووول'),
      'رول',
    );
    str = str.replaceAll(
      RegExp(r'اسبرى|اسبري|اسبراى|سبراي|سبراى|بخاخ|body\s*spray'),
      'اسبراي',
    );
    str = str.replaceAll(RegExp(r'شا\s*مبو|شا\s*مبوا|شمبو|شامبوا|shampoo'), 'شامبو');
    str = str.replaceAll(RegExp(r'صا\s*نسيلك|صا\s*نسلك|صن\s*سيلك|صن\s*سلك|صنسلك|صانسيلك|صانسلك|sunsilk'), 'صنسيلك');
    str = str.replaceAll(
      RegExp(r'تري\s*زيم[يهى]|تري\s*سم[يهى]|ترزيم[يهى]|tresemme|treseme'),
      'تريزيمي',
    );
    str = str.replaceAll(RegExp(r'ري\s*كسونا|رك\s*سونا|rexona'), 'ريكسونا');
    str = str.replaceAll(RegExp(r'\baxe\b'), 'اكس');
    str = str.replaceAll(RegExp(r'\bclear\b'), 'كلير');
    str = str.replaceAll(RegExp(r'\bdove\b'), 'دوف');
    str = str.replaceAll(RegExp(r'سي\s*جنال|سج\s*نال|\bsignal\b'), 'سيجنال');
    str = str.replaceAll(
      RegExp(r'كلوس\s*اب|كلوساب|close\s*up|closeup|close-up'),
      'كلوس اب',
    );
    str = str.replaceAll('فيشار', 'فشار');
    str = str.replaceAll(
      RegExp(r'ايزى\s*باستا|ايزي\s*باستا|easy\s*pasta'),
      'ايزي باستا',
    );
    str = str.replaceAll(
      RegExp(r'مينى\s*شيف|ميني\s*شيف|mini\s*chef'),
      'ميني شيف',
    );

    // FMCG Unit Normalization across retail POS:
    // Unify kilogram units: 1ك, 1 ك, 1كيلو, 1 كيلو, 1كجم, 1 كجم, 1kg -> 1 كجم
    str = str.replaceAllMapped(
      RegExp(r'(\d+)\s*(?:كجم|كيلو|كيلوجرام|ك|kg)(?!\S)', caseSensitive: false),
      (m) => '${m.group(1)} كجم',
    );
    // Unify gram units: 400جم, 400 جرام, 400g -> 400 جم
    str = str.replaceAllMapped(
      RegExp(r'(\d+)\s*(?:جرام|جم|g)(?!\S)', caseSensitive: false),
      (m) => '${m.group(1)} جم',
    );
    // Unify ml units: 400مل, 400 ملى, 400ml -> 400 مل
    str = str.replaceAllMapped(
      RegExp(r'(\d+)\s*(?:ملى|مل|ml)(?!\S)', caseSensitive: false),
      (m) => '${m.group(1)} مل',
    );
    // Unify liter units: 1لتر, 1 لتر, 1liter, 1l -> 1 لتر
    str = str.replaceAllMapped(
      RegExp(r'(\d+)\s*(?:لتر|liter|l)(?!\S)', caseSensitive: false),
      (m) => '${m.group(1)} لتر',
    );

    // Zahran Market & retail POS keyboard typo for El-Doha brand:
    // Cashiers frequently type 'ص' instead of 'ض' ('الصحي' / 'الصحى' -> 'الضحي')
    str = str.replaceAll('الصحي', 'الضحي');
    str = str.replaceAll('الصحى', 'الضحي');

    // 150ml Aerosol Bodyspray Resolution: In retail FMCG, 150ml for Rexona/Axe is ALWAYS an aerosol spray
    // E.g. "ريكسونا 150 مل حريمي" -> "ريكسونا اسبراي 150 مل حريمي", "اكس 150 مل" -> "اكس اسبراي 150 مل"
    if ((str.contains('ريكسونا') || str.contains('اكس')) &&
        (str.contains('150 مل') ||
            str.contains('150ml') ||
            str.contains('150')) &&
        !str.contains('اسبراي') &&
        !str.contains('رول') &&
        !str.contains('ستيك')) {
      str = str.replaceAllMapped(
        RegExp(r'(ريكسونا|اكس)'),
        (m) => '${m.group(1)} اسبراي',
      );
    }

    // Compress repeated Arabic long vowels (e.g. روول -> رول, شوكلييت -> شوكليت)
    str = str.replaceAll(RegExp(r'([و])\1+'), 'و');
    str = str.replaceAll(RegExp(r'([ي])\1+'), 'ي');
    str = str.replaceAll(RegExp(r'([ا])\1+'), 'ا');

    str = str.replaceAll(RegExp(r'[^\w\s\u0600-\u06FF]'), ' ');
    return str.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  @visibleForTesting
  static String normalize(String s) => _normalize(s);

  /// The catalog name of the product with the read [barcode] in
  /// [nameToBarcode], or null. TAG-171: the same code or its 12/13-digit
  /// variant only, never a catalog code inside a longer reading. A leading
  /// zero before a 13-digit code (its 14-digit form) is the same product.
  static String? catalogNameOfBarcode(String barcode, Map<String, String> nameToBarcode) {
    final read = barcode.trim();
    final code = RegExp(r'^0\d{13}$').hasMatch(read) ? read.substring(1) : read;
    for (final entry in nameToBarcode.entries) {
      if (entry.value.trim() == read || barcodesMatch(code, entry.value)) return entry.key.trim();
    }
    return null;
  }

  /// TAG-137: the name a line keeps after catalog enrichment by barcode. The
  /// catalog name is appended so later name checks still see it, unless the
  /// line already says it (a receipt printed with the catalog name, e.g. a
  /// synthetic one), which used to store the name twice. "Already says it" is
  /// decided with the server's `norm` ([serverNorm]), never the wider client
  /// normalizer (digits, brand transliteration, units), so the server always
  /// sees the catalog words in the stored name.
  static String catalogEnrichedName(String lineName, String catalogName) {
    final catalog = catalogName.trim();
    if (catalog.isEmpty) return lineName;
    final line = serverNorm(lineName);
    final cat = serverNorm(catalog);
    if (cat.isNotEmpty && ' $line '.contains(' $cat ')) return lineName;
    return '$lineName $catalog';
  }

  /// Port of `norm` in functions/consuming_spend_ladder.js (the claim's
  /// reference): أإآ→ا, ة→ه, ى→ي, anything but Arabic/Latin/digits → space,
  /// lowercase. No digit conversion, brand or unit mapping.
  @visibleForTesting
  static String serverNorm(String value) => value
      .replaceAll(RegExp('[أإآ]'), 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[^\u0600-\u06FFa-zA-Z0-9]+'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim()
      .toLowerCase();

  @visibleForTesting
  static bool matchesProduct(
    ExtractedProductItem p,
    String trigger, [
    PromotionalRuleItem? rule,
    Iterable<String>? dynamicBrands,
  ]) => _matchesProduct(p, trigger, rule, dynamicBrands);

  /// TAG-168: true when any rule of one campaign's [rules] accepts [product],
  /// spend, quantity and combo rules alike. The company flag alone does not
  /// accept a line on a rule that has its own items or brands, so the answer
  /// agrees with «المبلغ المؤهل» ([hasExplicitSpendMembership]). A rule with no
  /// item scope covers every company product, so there the flag is enough.
  static bool acceptedByAnyRule(
    ExtractedProductItem product,
    List<PromotionalRuleItem> rules,
  ) {
    final campaignBrands = _extractCampaignBrands(rules);
    final name = _normalize(product.name);
    return rules.any(
      (rule) =>
          _matchesProduct(
            product,
            rule.triggerProduct,
            rule,
            campaignBrands,
            rules,
            !_ruleHasItemScope(rule),
          ) ||
          // A combo also counts a line that only names a required brand.
          (rule.isCombo &&
              rule.requiredBrands.any((b) {
                final brand = _normalize(b);
                return brand.isNotEmpty && name.contains(brand);
              })),
    );
  }

  static List<String> _extractTokens(String trigger) {
    final parts = trigger.split(
      RegExp(r'[,،/\+\n]|(\s+أو\s+)|(\s+or\s+)', caseSensitive: false),
    );
    final tokens = <String>[];
    for (final part in parts) {
      final norm = _normalize(part);
      final words = norm.split(' ').where((w) {
        return w.length >= 2 && !_noiseWords.contains(w);
      }).toList();
      tokens.addAll(words);
    }
    return tokens.toSet().toList();
  }

  /// Gift value used to rank rules on the same products: voucher value, else
  /// catalog unitValue x quantity of linked gifts. 0 means unknown.
  static double ruleGiftValue(PromotionalRuleItem rule) {
    if (rule.totalVoucherValue > 0) return rule.totalVoucherValue;
    if (rule.rewardAmount > 0) return rule.rewardAmount;
    return rule.linkedGifts.fold<double>(0.0, (acc, g) => acc + g.unitValue * g.quantity);
  }

  /// Known gift value first (high to low); gifts without a value come after,
  /// ranked by spend tier (high to low).
  static int compareRulesByGiftValue(PromotionalRuleItem a, PromotionalRuleItem b) {
    final va = ruleGiftValue(a);
    final vb = ruleGiftValue(b);
    if ((va > 0) != (vb > 0)) return va > 0 ? -1 : 1;
    if (va != vb) return vb.compareTo(va);
    return b.effectiveMinSpend.compareTo(a.effectiveMinSpend);
  }

  /// True when two or more spend rules share one pool, so exclusive mode is a ladder.
  static bool hasExclusiveSpendLadder(List<PromotionalRuleItem> rules) {
    final Map<String, int> spendPoolCounts = {};
    for (final rule in rules) {
      final poolKey = _spendPoolKey(rule);
      if (poolKey != null) spendPoolCounts[poolKey] = (spendPoolCounts[poolKey] ?? 0) + 1;
    }
    final Map<String, int> groupCounts = {};
    for (final rule in rules) {
      if (!rule.isSpendBased) continue;
      final familyKey = _getProductGroupKey(rule);
      final poolKey = _spendPoolKey(rule);
      final bool sharedPool = poolKey != null && (spendPoolCounts[poolKey] ?? 0) > 1;
      final key = sharedPool
          ? poolKey
          : familyKey.contains('_family')
              ? familyKey
              : (poolKey ?? familyKey);
      groupCounts[key] = (groupCounts[key] ?? 0) + 1;
    }
    return groupCounts.values.any((count) => count > 1);
  }

  /// Spend rules on the same product set share one pool, whatever their wording.
  static String? _spendPoolKey(PromotionalRuleItem rule) {
    if (!rule.isSpendBased || rule.isCombo) return null;
    // TAG-128: rules that exclude the same rules form one ladder (server:
    // exclusive_spend_ladder.barcodeKey).
    final scope = rule.productScope;
    if (scope != null) {
      final ids = scope.excludeRuleIds.toSet().toList()..sort();
      return 'spend_pool_scope:${scope.type}:${ids.join(',')}';
    }
    // TAG-101: the whole set is identified by its hash (same grouping).
    if (rule.isSetBacked) {
      final set = rule.productSet!;
      return set.barcodeCount > 0 && set.hash.isNotEmpty ? 'spend_pool_#${set.hash}' : null;
    }
    if (rule.selectedBarcodes.isEmpty) return null;
    final codes = rule.selectedBarcodes.map((b) => b.trim()).where((b) => b.isNotEmpty).toSet().toList()..sort();
    if (codes.isEmpty) return null;
    return 'spend_pool_${codes.join(',')}';
  }

  static String _getProductGroupKey(PromotionalRuleItem rule) {
    final titleNorm = _normalize(rule.ruleTitle);
    final triggerNorm = _normalize(rule.triggerProduct);
    final combined = '$titleNorm $triggerNorm';

    // Canonical FMCG product family grouping:
    if (rule.isCombo ||
        (rule.requiredBrands.contains('سيجنال') &&
            rule.requiredBrands.contains('كلوس اب')) ||
        (combined.contains('سيجنال') && combined.contains('كلوس'))) {
      return 'oral_care_bundle_family';
    }
    if (combined.contains('كلوس اب') || combined.contains('closeup')) {
      return 'closeup_family';
    }
    // Check Roll-on first if explicitly mentioned in title or trigger
    if (titleNorm.contains('رول') ||
        titleNorm.contains('roll') ||
        titleNorm.contains('ستيك') ||
        (triggerNorm.contains('رول') && !triggerNorm.contains('اسبراي'))) {
      return 'rollon_family';
    }
    // Check Spray if explicitly mentioned in title or trigger
    if (titleNorm.contains('اسبراي') ||
        titleNorm.contains('spray') ||
        titleNorm.contains('بخاخ') ||
        titleNorm.contains('شرنك') ||
        (triggerNorm.contains('اسبراي') && !triggerNorm.contains('رول'))) {
      return 'spray_family';
    }
    String? baseFamily;
    if (combined.contains('كلير') || combined.contains('clear')) {
      baseFamily = 'clear_family';
    } else if (combined.contains('تريزيمي') || combined.contains('tresemme')) {
      baseFamily = 'tresemme_family';
    } else if (combined.contains('صنسيلك') || combined.contains('sunsilk')) {
      baseFamily = 'sunsilk_family';
    } else if (combined.contains('دوف') || combined.contains('dove')) {
      baseFamily = 'dove_family';
    } else if (combined.contains('سيجنال') || combined.contains('signal')) {
      baseFamily = 'signal_family';
    } else if (combined.contains('ريكسونا') || combined.contains('اكس')) {
      baseFamily = 'deodorant_general_family';
    } else if (combined.contains('كيت') || combined.contains('kitkat')) {
      baseFamily = 'kitkat_family';
    } else if (combined.contains('نسكافيه جولد') ||
        combined.contains('nescafe gold') ||
        (combined.contains('جولد') &&
            !combined.contains('سيريلاك') &&
            !combined.contains('اس26') &&
            !combined.contains('اس-26'))) {
      baseFamily = 'nescafe_gold_family';
    } else if (combined.contains('نسكافيه') || combined.contains('nescafe')) {
      baseFamily = 'nescafe_regular_family';
    } else if (combined.contains('اس26') ||
        combined.contains('اس-26') ||
        combined.contains('s26') ||
        combined.contains('s-26') ||
        combined.contains('بروجرس') ||
        combined.contains('بروميل')) {
      baseFamily = 's26_family';
    } else if (combined.contains('سيريلاك') || combined.contains('cerelac')) {
      baseFamily = 'cerelac_family';
    } else if (combined.contains('نسكويك') || combined.contains('nesquik')) {
      baseFamily = 'nesquik_family';
    }

    if (baseFamily != null) {
      final int? reqSize = _extractRuleRequiredSize(rule, rule.triggerProduct);
      if (reqSize != null) {
        return '${baseFamily}_size_$reqSize';
      }
      return baseFamily;
    }

    final tokens = _extractTokens(
      triggerNorm.isNotEmpty ? triggerNorm : titleNorm,
    )..sort();
    if (tokens.isNotEmpty) {
      return tokens.join('_');
    }
    return triggerNorm.isNotEmpty ? triggerNorm : titleNorm;
  }
}

/// Represents the resolved promotional rule result with multiplied rewards and chances
class MatchedPromotionalRuleResult {
  final PromotionalRuleItem rule;
  final int multiplier; // e.g. 2
  final int totalTriggerQuantity; // e.g. 4
  final double totalRewardAmount; // e.g. 250.0
  final String
  formattedPrizeSummary; // e.g. "2 × فواتشر بقيمة 125 جنيه (إجمالي 250 جنيه)"
  final List<LinkedGiftAllocation> multipliedLinkedGifts;
  final List<String> qualifyingProductNames;
  final double qualifyingSpend;

  MatchedPromotionalRuleResult({
    required this.rule,
    this.multiplier = 1,
    this.totalTriggerQuantity = 1,
    this.totalRewardAmount = 0.0,
    required this.formattedPrizeSummary,
    this.multipliedLinkedGifts = const [],
    this.qualifyingProductNames = const [],
    this.qualifyingSpend = 0.0,
  });

  /// Human-readable qualification reason in Arabic (e.g. "استحقاق لشراء (1) قطعة من (اكس اسبراى 150 مل)")
  String get qualifyingReasonText {
    if (qualifyingProductNames.isNotEmpty) {
      final joinedNames = qualifyingProductNames.toSet().join(' + ');
      if (rule.isSpendBased) {
        final spend = qualifyingSpend > 0 ? qualifyingSpend.toInt() : totalTriggerQuantity;
        return 'استحقاق لمشتريات بقيمة $spend ج.م من ($joinedNames)';
      } else {
        final qty = totalTriggerQuantity > 0 ? totalTriggerQuantity : multiplier;
        return 'استحقاق لشراء ($qty) قطعة من ($joinedNames)';
      }
    }
    if (rule.isSpendBased && rule.minSpend > 0) {
      return 'استحقاق لتجاوز مشتريات ${rule.minSpend.toInt()} ج.م من منتجات العرض';
    }
    if (rule.minQuantity > 0) {
      return 'استحقاق لشراء ${rule.minQuantity * multiplier} قطعة من منتجات العرض';
    }
    return 'استحقاق استيفاء شروط العرض الترويجي';
  }

  /// Human-readable qualification reason in English
  String get qualifyingReasonTextEn {
    if (qualifyingProductNames.isNotEmpty) {
      final joinedNames = qualifyingProductNames.toSet().join(' + ');
      if (rule.isSpendBased) {
        final spend = qualifyingSpend > 0 ? qualifyingSpend.toInt() : totalTriggerQuantity;
        return 'Qualified for purchases of $spend EGP of ($joinedNames)';
      } else {
        final qty = totalTriggerQuantity > 0 ? totalTriggerQuantity : multiplier;
        return 'Qualified for purchase of ($qty) pcs of ($joinedNames)';
      }
    }
    if (rule.isSpendBased && rule.minSpend > 0) {
      return 'Qualified for spending ${rule.minSpend.toInt()} EGP on promo items';
    }
    if (rule.minQuantity > 0) {
      return 'Qualified for purchasing ${rule.minQuantity * multiplier} pcs of promo items';
    }
    return 'Qualified for fulfilling promo conditions';
  }
}

/// A matched rule whose reward the customer must pick from several options.
class RewardChoiceGroup {
  final String ruleId;
  final String ruleTitle;
  final int multiplier;
  final List<RewardOption> options;

  const RewardChoiceGroup({
    required this.ruleId,
    required this.ruleTitle,
    this.multiplier = 1,
    required this.options,
  });

  static RewardChoiceGroup? fromRule(PromotionalRuleItem rule, {int multiplier = 1}) {
    if (!rule.hasRewardChoice) return null;
    return RewardChoiceGroup(
      ruleId: rule.id,
      ruleTitle: rule.ruleTitle,
      multiplier: multiplier < 1 ? 1 : multiplier,
      options: rule.rewardOptions,
    );
  }
}

/// Merges allocations that refer to the same gift (by id, or by name when no id).
/// Highest qualifying spend among matched spend-based rules (0 if none).
/// Matched spend rules already passed their own min-spend (with tolerance).
/// True for Cadbury / Mondelez campaigns (AIR-71 generic multipack rule scope).
bool isMondelezTargetCompany(String targetCompany) {
  final t = targetCompany.toLowerCase();
  return t.contains('كادبري') || t.contains('كدبري') || t.contains('كادبوري') ||
      t.contains('cadbury') || t.contains('مونديليز') || t.contains('mondelez');
}

double qualifyingSpendFromMatches(List<MatchedPromotionalRuleResult> matches) {
  double best = 0.0;
  for (final m in matches) {
    if (m.rule.isSpendBased && m.qualifyingSpend > best) best = m.qualifyingSpend;
  }
  return best;
}

/// Receipt fields describing what the customer actually received after picking
/// a reward option. Voucher value counts only voucher gifts, so choosing a
/// product option (e.g. 2x chocolate) reports 0 voucher value, not the rule's
/// default voucher amount.
Map<String, dynamic> chosenRewardReceiptFields(List<LinkedGiftAllocation> chosenGifts) {
  final voucherTotal = chosenGifts.fold<double>(0.0, (a, g) => a + g.totalMonetaryValue);
  return {
    'linked_gifts': chosenGifts.map((g) => g.toMap()).toList(),
    'unit_value': voucherTotal,
    'is_voucher': chosenGifts.any((g) => g.isVoucher),
  };
}

List<LinkedGiftAllocation> consolidateLinkedGifts(Iterable<LinkedGiftAllocation> gifts) {
  final Map<String, LinkedGiftAllocation> out = {};
  for (final g in gifts) {
    final key = g.giftId.isNotEmpty ? g.giftId : 'name:${g.giftName}';
    final existing = out[key];
    out[key] = existing == null ? g : existing.copyWith(quantity: existing.quantity + g.quantity);
  }
  return out.values.toList();
}

/// Represents a composite multi-offer prize bundle synthesized from all matched rules in a single receipt
/// One gift round after a consuming or exclusive ladder. The gifts belong to
/// this tier only, so a later round cannot offer the previous tier's voucher.
class SpendAwardRound {
  final String ruleId;
  final String ruleTitle;
  final double tierMinSpend;
  final List<String> prizeNames;
  final List<String> giftIds;
  final List<double> unitValues;

  const SpendAwardRound({
    required this.ruleId,
    required this.ruleTitle,
    required this.tierMinSpend,
    required this.prizeNames,
    required this.giftIds,
    required this.unitValues,
  });

  /// Visible label for one round. The gifts are this tier's gifts only.
  String roundLine(int index, int total, {required bool arabic}) {
    final gifts = prizeNames.map((name) => name.trim()).where((name) => name.isNotEmpty).join(' / ');
    final tier = tierMinSpend.toStringAsFixed(0);
    final number = index + 1;
    if (arabic) return 'الجولة $number من $total — شريحة $tier: $gifts';
    return 'Round $number of $total — tier $tier: $gifts';
  }

  static List<SpendAwardRound> expand(List<MatchedPromotionalRuleResult> rules) {
    final ordered = List<MatchedPromotionalRuleResult>.from(rules)
      ..sort((a, b) => b.rule.effectiveMinSpend.compareTo(a.rule.effectiveMinSpend));
    final rounds = <SpendAwardRound>[];
    for (final match in ordered) {
      final names = <String>[];
      final ids = <String>[];
      final values = <double>[];
      if (match.rule.rewardOptions.isNotEmpty) {
        for (final option in match.rule.rewardOptions) {
          final name = option.displayLabel.trim();
          if (name.isEmpty) continue;
          names.add(name);
          ids.add(option.giftId);
          values.add(option.monetaryValue);
        }
      } else if (match.rule.linkedGifts.isNotEmpty) {
        for (final gift in match.rule.linkedGifts) {
          names.add(gift.giftName);
          ids.add(gift.giftId);
          values.add(gift.unitValue);
        }
      } else if (match.rule.rewardValue.trim().isNotEmpty) {
        names.add(match.rule.rewardValue.trim());
        ids.add(match.rule.linkedGiftId ?? '');
        values.add(match.rule.rewardAmount);
      }
      final copies = match.multiplier > 0 ? match.multiplier : 1;
      for (var i = 0; i < copies; i++) {
        rounds.add(SpendAwardRound(
          ruleId: match.rule.id,
          ruleTitle: match.rule.ruleTitle,
          tierMinSpend: match.rule.minSpend,
          prizeNames: names,
          giftIds: ids,
          unitValues: values,
        ));
      }
    }
    return rounds;
  }
}

/// Chance count stored on the receipt.
///
/// Smart Multipliers OFF normally yields at most 1. An exclusive spend ladder
/// is the exception: the highest tier plus one remainder tier are both kept.
/// A per-receipt cap applies to that exception only when the campaign set it
/// above 1. Smart Multipliers ON keeps [clampCampaignChances].
int settleCampaignChances(
  int chances, {
  required bool allowMultipleChances,
  int maxChancesPerReceipt = 0,
  bool exclusiveLadder = false,
}) {
  if (chances <= 0) return chances;
  if (exclusiveLadder) {
    if (maxChancesPerReceipt > 1 && chances > maxChancesPerReceipt) {
      return maxChancesPerReceipt;
    }
    return chances;
  }
  return clampCampaignChances(
    chances,
    allowMultipleChances: allowMultipleChances,
    maxChancesPerReceipt: maxChancesPerReceipt,
  );
}

/// Applies the campaign-level Smart Multipliers switch to a chance count.
/// OFF => at most 1; ON => capped by [maxChancesPerReceipt] when > 0.
/// Values <= 0 are returned unchanged (0 means "no chance / rejected").
int clampCampaignChances(
  int chances, {
  required bool allowMultipleChances,
  int maxChancesPerReceipt = 0,
}) {
  if (chances <= 0) return chances;
  if (!allowMultipleChances) return 1;
  if (maxChancesPerReceipt > 0 && chances > maxChancesPerReceipt) {
    return maxChancesPerReceipt;
  }
  return chances;
}

class CompositePromotionalBundle {
  final List<MatchedPromotionalRuleResult> matchedRules;
  final List<LinkedGiftAllocation> combinedLinkedGifts;
  /// Gifts from rules WITHOUT a reward choice (always handed over).
  final List<LinkedGiftAllocation> baseLinkedGifts;
  /// Rules where the customer must choose one reward option.
  final List<RewardChoiceGroup> rewardChoiceGroups;
  final String compositePrizeTitle;
  final double totalVoucherValue;
  final int totalChances;
  final String? resolvedGameType;

  CompositePromotionalBundle({
    required this.matchedRules,
    required this.combinedLinkedGifts,
    required this.compositePrizeTitle,
    this.totalVoucherValue = 0.0,
    this.totalChances = 1,
    this.resolvedGameType,
    this.baseLinkedGifts = const [],
    this.rewardChoiceGroups = const [],
  });

  bool get requiresRewardChoice => rewardChoiceGroups.isNotEmpty;

  List<SpendAwardRound> get awardRounds => SpendAwardRound.expand(matchedRules);

  /// Gift names for "choose your gift" games: base gifts plus every reward option.
  List<String> get candidateGiftNames {
    if (!requiresRewardChoice) {
      return combinedLinkedGifts.map((g) => g.giftName.trim()).where((n) => n.isNotEmpty).toSet().toList();
    }
    return <String>{
      ...baseLinkedGifts.map((g) => g.giftName.trim()),
      for (final grp in rewardChoiceGroups)
        for (final o in grp.options) o.toAllocation().giftName.trim(),
    }.where((n) => n.isNotEmpty).toList();
  }

  static CompositePromotionalBundle fromMatchedRules(
    List<MatchedPromotionalRuleResult> rules, {
    String fallbackTitle = 'هدية ترويجية مميزة',
  }) {
    if (rules.isEmpty) {
      return CompositePromotionalBundle(
        matchedRules: [],
        combinedLinkedGifts: [],
        compositePrizeTitle: fallbackTitle,
        totalVoucherValue: 0.0,
        totalChances: 1,
        resolvedGameType: null,
      );
    }

    final Map<String, LinkedGiftAllocation> consolidatedGifts = {};
    final List<RewardChoiceGroup> choiceGroups = [];
    final List<LinkedGiftAllocation> defaultChoiceGifts = [];
    final List<LinkedGiftAllocation> baseGifts = [];
    double totalVoucher = 0.0;
    int chances = 0;
    String? ruleLevelGameType;

    for (final r in rules) {
      final ruleChoice = RewardChoiceGroup.fromRule(r.rule, multiplier: r.multiplier);
      // Choice rules: value comes from the (default) option, not the rule's own reward amount.
      totalVoucher += ruleChoice != null
          ? ruleChoice.options.first.toAllocation(multiplier: ruleChoice.multiplier).totalMonetaryValue
          : r.totalRewardAmount;
      // Chances == gift units handed over (cap is enforced on units).
      chances += PromotionalRuleMatcher.matchedRuleUnits(r);
      if (r.rule.gameType != null && r.rule.gameType!.trim().isNotEmpty) {
        ruleLevelGameType = r.rule.gameType!.trim();
      }
      final choice = RewardChoiceGroup.fromRule(r.rule, multiplier: r.multiplier);
      if (choice != null) {
        choiceGroups.add(choice);
        // Default (first) option keeps legacy consumers working until the customer picks.
        final def = choice.options.first.toAllocation(multiplier: choice.multiplier);
        final key = def.giftId.isNotEmpty ? def.giftId : 'name:${def.giftName}';
        defaultChoiceGifts.add(def);
        final existing = consolidatedGifts[key];
        consolidatedGifts[key] = existing == null ? def : existing.copyWith(quantity: existing.quantity + def.quantity);
        continue;
      }
      final ruleGifts = r.multipliedLinkedGifts.isNotEmpty
          ? r.multipliedLinkedGifts
          : [
              LinkedGiftAllocation(
                giftId: r.rule.id,
                giftName: r.rule.rewardValue,
                quantity: r.multiplier,
                unitValue: r.rule.rewardAmount > 0
                    ? r.rule.rewardAmount
                    : (r.rule.totalVoucherValue > 0
                          ? r.rule.totalVoucherValue
                          : 0.0),
                giftType:
                    (r.rule.rewardType == 'voucher' || r.totalRewardAmount > 0)
                    ? 'voucher'
                    : 'product',
              ),
            ];

      baseGifts.addAll(ruleGifts);
      for (final g in ruleGifts) {
        if (consolidatedGifts.containsKey(g.giftId)) {
          final existing = consolidatedGifts[g.giftId]!;
          consolidatedGifts[g.giftId] = existing.copyWith(
            quantity: existing.quantity + g.quantity,
          );
        } else {
          consolidatedGifts[g.giftId] = g;
        }
      }
    }

    final title = rules.map((r) => r.formattedPrizeSummary).join(' + ');

    return CompositePromotionalBundle(
      matchedRules: rules,
      combinedLinkedGifts: consolidatedGifts.values.toList(),
      compositePrizeTitle: title,
      totalVoucherValue: totalVoucher,
      totalChances: chances > 0 ? chances : 1,
      resolvedGameType: ruleLevelGameType,
      baseLinkedGifts: consolidateLinkedGifts(baseGifts),
      rewardChoiceGroups: choiceGroups,
    );
  }
}

/// TAG-77: memo for the promotional matcher during ONE receipt scan.
///
/// Run the scan inside [run]; every [PromotionalRuleMatcher.matchAllWithMultipliers]
/// call (and [PromotionalRuleMatcher.getUnfulfilledPromotionReasons], which
/// calls it) with exactly the same inputs is then computed once. An entry is
/// only reused when the rule list holds the very same rule objects in the same
/// order, so a multi-scan's combined rules and each campaign's own (TAG-67
/// scoped) rules never share an answer. The memo stops serving when the scan
/// ends, and callers always get a fresh list.
class PromotionalMatchScope {
  PromotionalMatchScope._();

  static final Object _zoneKey = Object();
  final Map<String, List<_PromotionalMatchMemoEntry>> _memo = {};
  bool _open = true;
  int _hits = 0;
  int _misses = 0;

  /// Scope of the current zone, or null (no memo) outside a scan.
  static PromotionalMatchScope? get current {
    final s = Zone.current[_zoneKey];
    return (s is PromotionalMatchScope && s._open) ? s : null;
  }

  /// Runs [body] as one scan. A nested call reuses the outer scan's memo.
  static Future<T> run<T>(Future<T> Function() body) {
    if (current != null) return body();
    final scope = PromotionalMatchScope._();
    return runZoned(
      () => body().whenComplete(scope._close),
      zoneValues: {_zoneKey: scope},
    );
  }

  @visibleForTesting
  static ({int hits, int misses}) statsOf(PromotionalMatchScope s) => (hits: s._hits, misses: s._misses);

  void _close() {
    _open = false;
    _memo.clear();
  }

  List<MatchedPromotionalRuleResult> _lookup(
    String key,
    List<PromotionalRuleItem> rules,
    List<MatchedPromotionalRuleResult> Function() compute,
  ) {
    final bucket = _memo.putIfAbsent(key, () => <_PromotionalMatchMemoEntry>[]);
    for (final e in bucket) {
      if (e.sameRules(rules)) {
        _hits++;
        return List<MatchedPromotionalRuleResult>.of(e.value);
      }
    }
    _misses++;
    final value = compute();
    bucket.add(_PromotionalMatchMemoEntry(List<PromotionalRuleItem>.of(rules), List<MatchedPromotionalRuleResult>.of(value)));
    return value;
  }
}

class _PromotionalMatchMemoEntry {
  _PromotionalMatchMemoEntry(this.rules, this.value);
  final List<PromotionalRuleItem> rules;
  final List<MatchedPromotionalRuleResult> value;

  bool sameRules(List<PromotionalRuleItem> other) {
    if (other.length != rules.length) return false;
    for (var i = 0; i < rules.length; i++) {
      if (!identical(rules[i], other[i])) return false;
    }
    return true;
  }
}
