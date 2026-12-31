import '../../admin/domain/event_model.dart';

/// How a winning receipt gets its gift, as the terms page says it (TAG-272).
enum RepGiftPick { wheel, scratch, choose, direct }

/// How [rule] of [event] gives its gift: the rule's own game, else the
/// campaign's. A consuming campaign always lets the customer choose.
RepGiftPick ruleGiftPick(EventModel event, [PromotionalRuleItem? rule]) {
  if (event.spendLadderMode == 'consuming') return RepGiftPick.choose;
  final own = rule?.gameType ?? '';
  return switch (own.isEmpty ? event.gameType : own) {
    'directGift' || 'direct_gift' => RepGiftPick.direct,
    'chooseGift' => RepGiftPick.choose,
    'scratch' => RepGiftPick.scratch,
    _ => RepGiftPick.wheel,
  };
}
