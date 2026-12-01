import 'company_gift_model.dart';
import 'event_model.dart';

/// What [LinkedGiftCleanup.removeGiftFromEvent] changes in one stored campaign.
class GiftRemovalResult {
  /// allocatedPrizes without the rows of the deleted gift.
  final List<dynamic> allocatedPrizes;

  /// promotionalRules without the links to the deleted gift. A rule is gone
  /// only when the deleted gift was its last gift.
  final List<dynamic> promotionalRules;

  /// Something referred to the deleted gift, so the campaign must be written.
  final bool changed;

  /// The campaign had rules and the deletion removed the last one. It must be
  /// switched off: with zero rules the claim gives a prize without any
  /// condition (Zero Fallback Prize Invariant only holds while rules exist).
  final bool lostAllRules;

  const GiftRemovalResult({
    required this.allocatedPrizes,
    required this.promotionalRules,
    required this.changed,
    required this.lostAllRules,
  });
}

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

  /// TAG-100: a stored reference (prize row, rule, link) points at the gift
  /// [giftId] / [giftName].
  ///
  /// The id decides. The name is used only when the reference has no id, both
  /// names are not empty after [normalizeName], and they are equal: «كارت»
  /// never matches «كارت مشتريات 100 جنيه», and an empty name matches nothing.
  /// [allowName] false (company unknown) matches by id only.
  static bool refersTo({
    required String refId,
    required String refName,
    required String giftId,
    required String giftName,
    bool allowName = true,
  }) {
    final id = refId.trim();
    if (id.isNotEmpty) return id == giftId.trim();
    if (!allowName) return false;
    final a = normalizeName(refName);
    final b = normalizeName(giftName);
    return a.isNotEmpty && b.isNotEmpty && a == b;
  }

  /// TAG-100: what deleting the gift [giftId] / [giftName] changes in one
  /// stored campaign ([eventData] is the Firestore map).
  ///
  ///  * allocatedPrizes rows of that gift are removed;
  ///  * in each rule only the links to that gift are removed; the rule stays
  ///    with the gifts left and its linkedGiftId / linkedGiftName rebuilt;
  ///  * a rule is removed only when that gift was its last gift (a linkedGifts
  ///    list left empty, or a legacy rule whose linkedGiftId is that gift).
  ///
  /// [allowName] false matches by id only (used when the company is unknown).
  static GiftRemovalResult removeGiftFromEvent(
    Map<String, dynamic> eventData, {
    required String giftId,
    required String giftName,
    bool allowName = true,
  }) {
    bool matches(Object? id, Object? name) => refersTo(
          refId: (id ?? '').toString(),
          refName: (name ?? '').toString(),
          giftId: giftId,
          giftName: giftName,
          allowName: allowName,
        );

    var changed = false;
    final prizesRaw = eventData['allocatedPrizes'] as List<dynamic>? ?? const [];
    final prizes = <dynamic>[];
    for (final p in prizesRaw) {
      if (p is Map && matches(p['giftId'], p['name'])) {
        changed = true;
        continue;
      }
      prizes.add(p);
    }

    final rulesRaw = eventData['promotionalRules'] as List<dynamic>? ?? const [];
    final rules = <dynamic>[];
    for (final r in rulesRaw) {
      if (r is! Map) {
        rules.add(r);
        continue;
      }
      final linksRaw = r['linkedGifts'] as List<dynamic>? ?? const [];
      if (linksRaw.isEmpty) {
        // Legacy single-gift rule.
        if (matches(r['linkedGiftId'], r['linkedGiftName'])) {
          changed = true;
          continue;
        }
        rules.add(r);
        continue;
      }
      final kept = <dynamic>[
        for (final lg in linksRaw)
          if (!(lg is Map && matches(lg['giftId'], lg['giftName']))) lg,
      ];
      if (kept.length == linksRaw.length) {
        rules.add(r);
        continue;
      }
      changed = true;
      if (kept.isEmpty) continue; // its last gift was deleted
      final keptLinks = [
        for (final lg in kept)
          if (lg is Map) LinkedGiftAllocation.fromMap(Map<String, dynamic>.from(lg)),
      ];
      rules.add(<String, dynamic>{
        ...Map<String, dynamic>.from(r),
        'linkedGifts': kept,
        'linkedGiftId': keptLinks.isNotEmpty ? keptLinks.first.giftId : '',
        'linkedGiftName': displayName(keptLinks),
      });
    }

    return GiftRemovalResult(
      allocatedPrizes: prizes,
      promotionalRules: rules,
      changed: changed,
      lostAllRules: rulesRaw.isNotEmpty && rules.isEmpty,
    );
  }
}
