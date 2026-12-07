import 'dart:io';

import 'package:al_mraay/features/admin/domain/company_gift_model.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/linked_gift_cleanup.dart';
import 'package:flutter_test/flutter_test.dart';

CompanyGiftModel _gift(String id, String name) => CompanyGiftModel(
      id: id,
      companySlug: 'knorr',
      companyName: 'Knorr',
      giftName: name,
      totalQuantity: 10,
      availableQuantity: 10,
      allocatedInOtherCampaigns: 0,
      giftType: 'voucher',
      unitValue: 25,
    );

PromotionalRuleItem _rule(String id, List<LinkedGiftAllocation> links, {String? legacyId, String? legacyName}) => PromotionalRuleItem(
      id: id,
      ruleTitle: id,
      triggerProduct: 'كنور',
      conditionType: 'by_spend',
      minSpend: 60,
      rewardValue: 'x',
      linkedGifts: links,
      linkedGiftId: legacyId,
      linkedGiftName: legacyName,
    );

LinkedGiftAllocation _link(String id, String name) => LinkedGiftAllocation(giftId: id, giftName: name, unitValue: 25, giftType: 'voucher');

void main() {
  final gifts = [_gift('v25', 'فواتشر 25 جنيه'), _gift('v50new', 'فواتشر 50 جنيه')];

  test('keeps live links, re-points links found by name, drops dead ones', () {
    final rules = [
      _rule('r1', [_link('v25', 'فواتشر 25 جنيه'), _link('gone', 'شنطة قديمة'), _link('v50old', 'فواتشر 50 جنيه')]),
    ];
    final out = LinkedGiftCleanup.reconcile(rules, gifts);
    expect(out.single.linkedGifts.map((l) => l.giftId), ['v25', 'v50new']);
    expect(LinkedGiftCleanup.deadLinks(rules, gifts), 2);
    expect(LinkedGiftCleanup.deadLinks(out, gifts), 0);
  });

  test('a rule whose legacy single gift was deleted is dropped; one found by name stays', () {
    final out = LinkedGiftCleanup.reconcile([
      _rule('dead', const [], legacyId: 'gone', legacyName: 'شنطة قديمة'),
      _rule('renamed', const [], legacyId: 'old', legacyName: 'فواتشر 25 جنيه'),
    ], gifts);
    expect(out.map((r) => r.id), ['renamed']);
  });

  test('an ambiguous name is not guessed', () {
    final dup = [...gifts, _gift('v25b', 'فواتشر 25 جنيه')];
    final out = LinkedGiftCleanup.reconcile([
      _rule('r', [_link('old', 'فواتشر 25 جنيه'), _link('v50new', 'فواتشر 50 جنيه')])
    ], dup);
    expect(out.single.linkedGifts.map((l) => l.giftId), ['v50new']);
  });

  test('TAG-100: the first gift (linkedGiftId) was deleted; the rule stays on the gift left', () {
    final links = [_link('gone', 'هدية QA-06'), _link('v25', 'فواتشر 25 جنيه').copyWith(quantity: 2)];
    final rule = _rule('r', links, legacyId: 'gone', legacyName: LinkedGiftCleanup.displayName(links));
    expect(rule.linkedGiftName, 'هدية QA-06 + 2x فواتشر 25 جنيه');

    final out = LinkedGiftCleanup.reconcile([rule], gifts);
    expect(out.single.id, 'r');
    expect(out.single.linkedGifts.map((l) => l.giftId), ['v25']);
    expect(out.single.linkedGiftId, 'v25');
    expect(out.single.linkedGiftName, '2x فواتشر 25 جنيه');
    expect(LinkedGiftCleanup.reconcileDropsAllRules([rule], gifts), isFalse);
  });

  test('TAG-100: the second gift was deleted; name rebuilt from the first', () {
    final links = [_link('v25', 'فواتشر 25 جنيه'), _link('gone', 'هدية QA-06')];
    final rule = _rule('r', links, legacyId: 'v25', legacyName: LinkedGiftCleanup.displayName(links));
    final out = LinkedGiftCleanup.reconcile([rule], gifts);
    expect(out.single.linkedGiftId, 'v25');
    expect(out.single.linkedGiftName, 'فواتشر 25 جنيه');
  });

  test('TAG-100: a rule whose every gift was deleted is dropped; the last such rule is reported', () {
    final dead = _rule('dead', [_link('gone', 'هدية QA-06')], legacyId: 'gone', legacyName: 'هدية QA-06');
    final live = _rule('live', [_link('v25', 'فواتشر 25 جنيه')], legacyId: 'v25', legacyName: 'فواتشر 25 جنيه');
    expect(LinkedGiftCleanup.reconcile([dead, live], gifts).map((r) => r.id), ['live']);
    expect(LinkedGiftCleanup.reconcileDropsAllRules([dead, live], gifts), isFalse);
    expect(LinkedGiftCleanup.reconcileDropsAllRules([dead], gifts), isTrue);
    // No rules to begin with (rule-free campaign): nothing was lost.
    expect(LinkedGiftCleanup.reconcileDropsAllRules(const [], gifts), isFalse);
    // A rule the admin left without gifts is not touched.
    final emptied = _rule('emptied', const [], legacyId: '', legacyName: '');
    expect(LinkedGiftCleanup.reconcile([emptied], gifts).single.id, 'emptied');
  });

  test('TAG-100: displayName matches the editor label', () {
    expect(
      LinkedGiftCleanup.displayName([_link('a', 'كارت'), _link('b', 'فواتشر').copyWith(quantity: 3)]),
      'كارت + 3x فواتشر',
    );
    expect(LinkedGiftCleanup.displayName(const []), '');
  });

  test('TAG-100: name fallback is exact, normalized, non-empty and only without an id', () {
    bool m(String id, String name) =>
        LinkedGiftCleanup.refersTo(refId: id, refName: name, giftId: 'g', giftName: 'كارت');
    expect(m('', 'كارت'), isTrue);
    expect(m('', 'كارت مشتريات 100 جنيه'), isFalse);
    expect(m('', ''), isFalse);
    expect(m('other', 'كارت'), isFalse);
    expect(m('g', ''), isTrue);
    expect(LinkedGiftCleanup.refersTo(refId: '', refName: '', giftId: 'g', giftName: ''), isFalse);
    expect(LinkedGiftCleanup.refersTo(refId: '', refName: 'كارت', giftId: 'g', giftName: 'كارت', allowName: false), isFalse);
  });

  test('gifts not loaded (empty list): nothing is cleaned', () {
    final rules = [_rule('r', [_link('gone', 'x')], legacyId: 'gone', legacyName: 'x')];
    final out = LinkedGiftCleanup.reconcile(rules, const []);
    expect(out.single.linkedGifts.single.giftId, 'gone');
  });

  test('the editor cleans on gift load and on save', () {
    final src = File('lib/features/admin/presentation/create_event_screen.dart').readAsStringSync();
    expect(RegExp(r'LinkedGiftCleanup\.reconcile\(').allMatches(src).length, 2);
    expect(src.contains('promotionalRules: LinkedGiftCleanup.reconcile(_promotionalRules, _companyGifts)'), isTrue);
    // TAG-100: the rule label comes from the shared helper only.
    expect(src.contains("d.quantity > 1 ? '\${d.quantity}x \${d.giftName}'"), isFalse);
    // TAG-100: an active campaign whose rules all lost their gifts is not saved.
    expect(src.contains('if (_activeCampaignLostAllRules) {'), isTrue);
    expect(src.contains('LinkedGiftCleanup.reconcileDropsAllRules(_promotionalRules, _companyGifts)'), isTrue);
  });
}
