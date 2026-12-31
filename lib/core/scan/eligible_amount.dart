/// The amount an offer counts on a receipt, for the refusal message. Shared by
/// the app and the server's scan (TAG-307).
library;

import '../../features/admin/domain/promotional_rule.dart';
import 'promotional_rule_matcher.dart';
import 'receipt_lines.dart';

/// TAG-149 / TAG-160: is [p] counted by spend rule [rule] of one campaign's
/// [rules]? A «all company except» rule (TAG-128) uses its scope, the same
/// check the matcher and the claim use; any other rule uses its lists
/// (barcode, catalog name, or an allowed brand word). Set-backed rules must be
/// hydrated first ([ProductSetMembership.hydrateEvent]).
bool isEligibleSpendLine(
  ExtractedProductItem p,
  PromotionalRuleItem rule,
  List<PromotionalRuleItem> rules,
) =>
    rule.hasProductScope
        ? PromotionalRuleMatcher.productScopeMember(p, rule, rules)
        : PromotionalRuleMatcher.hasExplicitSpendMembership(p, rule, rules);

/// TAG-149: the amount the offer actually counts: for each spend rule (not a
/// combo) the lines that are members of that rule, the best rule wins. Null
/// when there is no such rule. [rules] are ONE campaign's rules (a scope's
/// excluded rule ids are looked up among them). Same membership the
/// rejection message «إجمالي قيمة المشتريات المؤهلة» is built from, so the
/// «المبلغ المؤهل» row agrees with it.
double? eligibleSpendAmount({
  required List<ExtractedProductItem> products,
  required List<PromotionalRuleItem> rules,
}) {
  double? best;
  for (final rule in rules) {
    if (!rule.isSpendBased || rule.isCombo) continue;
    var sum = 0.0;
    for (final p in products) {
      if (isEligibleSpendLine(p, rule, rules)) sum += p.actualLineSpend;
    }
    if (best == null || sum > best) best = sum;
  }
  return best;
}

/// TAG-160: [eligibleSpendAmount] over several campaigns (the «all offers»
/// scan), each judged with its own rules; the best campaign wins.
double? eligibleSpendAmountForCampaigns({
  required List<ExtractedProductItem> products,
  required List<List<PromotionalRuleItem>> ruleGroups,
}) {
  double? best;
  for (final rules in ruleGroups) {
    final v = eligibleSpendAmount(products: products, rules: rules);
    if (v != null && (best == null || v > best)) best = v;
  }
  return best;
}
