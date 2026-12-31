import '../../features/admin/domain/event_model.dart';
import '../scan/product_set_membership.dart';

export '../scan/product_set_membership.dart';

/// [ProductSetRules] for the app, plus the campaign as a whole.
abstract final class ProductSetMembership {
  static ProductSetMemberLoader get loader => ProductSetRules.loader;
  static set loader(ProductSetMemberLoader value) => ProductSetRules.loader = value;

  static String key(String ruleId, String version) => ProductSetRules.key(ruleId, version);

  static bool needsMembers(Iterable<PromotionalRuleItem> rules) => ProductSetRules.needsMembers(rules);

  static Future<List<PromotionalRuleItem>> hydrate(
    List<PromotionalRuleItem> rules,
    Iterable<dynamic> products,
  ) =>
      ProductSetRules.hydrate(rules, products);

  static List<PromotionalRuleItem> apply(
    List<PromotionalRuleItem> rules,
    Map<String, ProductSetMembers> members,
  ) =>
      ProductSetRules.apply(rules, members);

  /// Same campaign with its set-backed rules hydrated for [products].
  static Future<EventModel> hydrateEvent(EventModel event, Iterable<dynamic> products) async {
    if (!needsMembers(event.promotionalRules)) return event;
    return event.copyWith(promotionalRules: await hydrate(event.promotionalRules, products));
  }
}
