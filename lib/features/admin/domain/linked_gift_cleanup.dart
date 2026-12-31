import 'company_gift_model.dart';
import 'event_model.dart';

/// TAG-40 (C-02): keeps a campaign's tier gift links pointing at gifts that
/// exist in the company's gift list.
///
///  * a link whose giftId exists is kept as is;
///  * a link found only by name (the gift was re-created or its id changed)
///    gets the current giftId, so the server claim matches the right stock
///    row (TAG-48 matches by giftId first);
///  * a link to a gift that no longer exists is removed;
///  * a rule keeps its place while at least one of its gifts is left, and its
///    linkedGiftId / linkedGiftName are rebuilt from the gifts left (TAG-100);
///  * a rule whose gifts are all gone is dropped, and so is a legacy rule
///    (no linkedGifts) whose single linkedGiftId points at a removed gift.
///
/// Nothing is cleaned when [gifts] is empty: an empty list may only mean the
/// gifts did not load, and wiping every link then would lose data.
class LinkedGiftCleanup {
  LinkedGiftCleanup._();

  /// The rule label the editor shows and stores in linkedGiftName:
  /// `2x اسم` when the quantity is above 1, joined by « + ».
  static String displayName(Iterable<LinkedGiftAllocation> links) =>
      links.map((d) => d.quantity > 1 ? '${d.quantity}x ${d.giftName}' : d.giftName).join(' + ');

  /// [rule] with [links] as its gifts and linkedGiftId / linkedGiftName
  /// rebuilt from them (empty when no gift is left).
  static PromotionalRuleItem withLinks(PromotionalRuleItem rule, List<LinkedGiftAllocation> links) => rule.copyWith(
        linkedGifts: links,
        linkedGiftId: links.isNotEmpty ? links.first.giftId : '',
        linkedGiftName: links.isNotEmpty ? displayName(links) : '',
      );

  static List<PromotionalRuleItem> reconcile(List<PromotionalRuleItem> rules, List<CompanyGiftModel> gifts) {
    if (gifts.isEmpty) return rules;
    final byId = {for (final g in gifts) g.id: g};
    final out = <PromotionalRuleItem>[];
    for (final rule in rules) {
      if (rule.linkedGifts.isEmpty) {
        // Legacy single-gift rule: linkedGiftId is its only gift.
        final legacyId = rule.linkedGiftId ?? '';
        if (legacyId.isNotEmpty &&
            !byId.containsKey(legacyId) &&
            !gifts.any((g) => g.giftName == rule.linkedGiftName)) {
          continue;
        }
        out.add(rule);
        continue;
      }
      final links = <LinkedGiftAllocation>[];
      var changed = false;
      for (final lg in rule.linkedGifts) {
        if (byId.containsKey(lg.giftId)) {
          links.add(lg);
          continue;
        }
        changed = true;
        final byName = gifts.where((g) => g.giftName == lg.giftName).toList();
        if (byName.length == 1) links.add(lg.copyWith(giftId: byName.single.id));
        // No gift, or the name is ambiguous: the link is dead.
      }
      // The rule had gifts and none is left: it would give nothing.
      if (links.isEmpty) continue;
      final legacyStale = (rule.linkedGiftId ?? '') != links.first.giftId;
      out.add(changed || legacyStale ? withLinks(rule, links) : rule);
    }
    return out;
  }

  /// [reconcile] would leave no rule although [rules] had some.
  static bool reconcileDropsAllRules(List<PromotionalRuleItem> rules, List<CompanyGiftModel> gifts) =>
      rules.isNotEmpty && reconcile(rules, gifts).isEmpty;

  /// Links in [rules] that [reconcile] would change or remove (for reports).
  static int deadLinks(List<PromotionalRuleItem> rules, List<CompanyGiftModel> gifts) {
    final ids = {for (final g in gifts) g.id};
    return rules.fold(0, (n, r) => n + r.linkedGifts.where((lg) => !ids.contains(lg.giftId)).length);
  }

  /// Gift names compared the same way everywhere (Arabic letter variants,
  /// diacritics, digits and punctuation unified).
  static String normalizeName(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '') // Remove Arabic tashkeel/diacritics
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll('٠', '0')
        .replaceAll('١', '1')
        .replaceAll('٢', '2')
        .replaceAll('٣', '3')
        .replaceAll('٤', '4')
        .replaceAll('٥', '5')
        .replaceAll('٦', '6')
        .replaceAll('٧', '7')
        .replaceAll('٨', '8')
        .replaceAll('٩', '9')
        .replaceAll(RegExp(r'[^\w\s\d\u0600-\u06FF]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
