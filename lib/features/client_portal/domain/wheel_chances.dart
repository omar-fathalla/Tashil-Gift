import '../../../core/services/ai_receipt_service.dart';
import '../../admin/domain/event_model.dart';

/// TAG-183: how many wheel chances each met rule gave this receipt. Empty
/// when the receipt doesn't play the wheel, where the rule already names the
/// exact gift. The game is picked as in the upload page: the last met rule
/// that sets one, else the campaign's.
Map<PromotionalRuleItem, int> wheelChancesByRule(
  EventModel? event,
  List<MatchedPromotionalRuleResult> matched,
) {
  if (event == null || event.spendLadderMode == 'consuming') return const {};
  final ruleGame = matched
      .map((m) => (m.rule.gameType ?? '').trim())
      .where((g) => g.isNotEmpty)
      .lastOrNull;
  final game = (ruleGame ?? event.gameType).trim().toLowerCase();
  if (game != 'wheel' && game != 'spinthewheel') return const {};
  return {
    for (final m in matched)
      m.rule: PromotionalRuleMatcher.matchedRuleUnits(m),
  };
}
