import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/linked_gift_cleanup.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-100 (QA-06): deleting a gift from the catalog removes only that gift's
/// links and stock rows from campaigns, never a whole rule that still has
/// another gift, and never anything matched by a partial or empty name.

Map<String, dynamic> _link(String id, String name, {int qty = 1}) =>
    {'giftId': id, 'giftName': name, 'quantity': qty, 'unitValue': 100.0, 'giftType': 'voucher'};

Map<String, dynamic> _rule(String id, List<Map<String, dynamic>> links, {String? legacyId, String? legacyName}) => {
      'id': id,
      'ruleTitle': id,
      'conditionType': 'by_spend',
      'minSpend': 150.0,
      'linkedGifts': links,
      'linkedGiftId': legacyId ?? (links.isNotEmpty ? links.first['giftId'] : ''),
      'linkedGiftName': legacyName ??
          LinkedGiftCleanup.displayName(links.map(LinkedGiftAllocation.fromMap)),
    };

Map<String, dynamic> _prize(String id, String name, {int qty = 10}) =>
    {'giftId': id, 'name': name, 'allocatedQuantity': qty, 'remainingQuantity': qty, 'branchId': '', 'branchName': ''};

const card = 'كارت مشتريات 100 جنيه (تجربة)';
const qa = 'هدية QA-06';

void main() {
  group('removeGiftFromEvent (pure)', () {
    test('QA-06: deleting the second of two gifts keeps the rule with the first', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'promotionalRules': [
          _rule('spend150', [_link('card', card), _link('qa06', qa)])
        ],
        'allocatedPrizes': [_prize('card', card), _prize('qa06', qa)],
      }, giftId: 'qa06', giftName: qa);

      expect(r.changed, isTrue);
      expect(r.lostAllRules, isFalse);
      final rule = r.promotionalRules.single as Map;
      expect(rule['id'], 'spend150');
      expect((rule['linkedGifts'] as List).map((l) => l['giftId']), ['card']);
      expect(rule['linkedGiftId'], 'card');
      expect(rule['linkedGiftName'], card);
      expect(r.allocatedPrizes.map((p) => p['giftId']), ['card']);
    });

    test('deleting the first gift (linkedGiftId) keeps the rule and re-points it to the next gift', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'promotionalRules': [
          _rule('spend150', [_link('card', card), _link('qa06', qa, qty: 2), _link('v25', 'فواتشر 25 جنيه')])
        ],
      }, giftId: 'card', giftName: card);

      final rule = r.promotionalRules.single as Map;
      expect(rule['linkedGiftId'], 'qa06');
      // Same label the editor writes: «2x اسم», joined by « + ».
      expect(rule['linkedGiftName'], '2x $qa + فواتشر 25 جنيه');
      expect((rule['linkedGifts'] as List).first['quantity'], 2);
      // Other rule fields are kept.
      expect(rule['minSpend'], 150.0);
    });

    test('a gift whose name is part of another gift name does not touch the other', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'promotionalRules': [
          _rule('linked', [_link('', 'كارت مشتريات 100 جنيه')]),
          _rule('legacy', const [], legacyId: '', legacyName: 'كارت مشتريات 100 جنيه'),
        ],
        'allocatedPrizes': [_prize('', 'كارت مشتريات 100 جنيه'), _prize('card100', 'كارت مشتريات 100 جنيه')],
      }, giftId: 'kart', giftName: 'كارت');

      expect(r.changed, isFalse);
      expect(r.promotionalRules.length, 2);
      expect(r.allocatedPrizes.length, 2);
    });

    test('rules and prizes with an empty name survive any deletion', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'promotionalRules': [
          _rule('unnamed', const [], legacyId: '', legacyName: ''),
          _rule('unnamedLink', [_link('', '')]),
        ],
        'allocatedPrizes': [_prize('', ''), _prize('', '   ')],
      }, giftId: 'qa06', giftName: qa);

      expect(r.changed, isFalse);
      expect(r.promotionalRules.length, 2);
      expect(r.allocatedPrizes.length, 2);
    });

    test('a deleted gift with an empty name matches by id only', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'allocatedPrizes': [_prize('', ''), _prize('x', '')],
      }, giftId: 'x', giftName: '');
      expect(r.allocatedPrizes.single['giftId'], '');
    });

    test('a reference without an id matches by the exact normalized name', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'allocatedPrizes': [_prize('', 'هديه qa-06'), _prize('other', qa)],
      }, giftId: 'qa06', giftName: qa);
      // «ة»/«ه» and case are unified; a row with another id is never matched by name.
      expect(r.allocatedPrizes.single['giftId'], 'other');
    });

    test('a rule whose only gift was deleted goes (linkedGifts of one, and legacy)', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'promotionalRules': [
          _rule('modern', [_link('qa06', qa)]),
          _rule('legacy', const [], legacyId: 'qa06', legacyName: qa),
          _rule('other', [_link('card', card)]),
        ],
      }, giftId: 'qa06', giftName: qa);
      expect(r.promotionalRules.map((x) => x['id']), ['other']);
      expect(r.lostAllRules, isFalse);
    });

    test('deleting the last gift of the last rule reports lostAllRules', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'promotionalRules': [
          _rule('modern', [_link('qa06', qa)])
        ],
      }, giftId: 'qa06', giftName: qa);
      expect(r.promotionalRules, isEmpty);
      expect(r.lostAllRules, isTrue);
    });

    test('a campaign that never had rules is not reported as losing them', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'allocatedPrizes': [_prize('qa06', qa)],
      }, giftId: 'qa06', giftName: qa);
      expect(r.changed, isTrue);
      expect(r.lostAllRules, isFalse);
    });

    test('allowName false (company unknown) never matches by name', () {
      final r = LinkedGiftCleanup.removeGiftFromEvent({
        'allocatedPrizes': [_prize('', qa), _prize('qa06', qa)],
      }, giftId: 'qa06', giftName: qa, allowName: false);
      expect(r.allocatedPrizes.single['giftId'], '');
    });
  });

  group('deleteGiftCascade (fake Firestore)', () {
    late FakeFirebaseFirestore db;
    late CompanyGiftsService service;

    setUp(() async {
      db = FakeFirebaseFirestore();
      service = CompanyGiftsService(db);
      await db.collection('company_gifts').doc('qa06').set({
        'companySlug': 'devco-choco',
        'giftName': qa,
        'totalQuantity': 10,
        'availableQuantity': 10,
      });
      await db.collection('company_gifts').doc('card').set({
        'companySlug': 'devco-choco',
        'giftName': card,
        'totalQuantity': 10,
        'availableQuantity': 10,
      });
    });

    test('QA-06: the rule stays with the other gift, only the deleted gift rows go, stockRev moves', () async {
      await db.collection('events').doc('live').set({
        'companySlug': 'devco-choco',
        'isActive': true,
        'stockRev': 3,
        'promotionalRules': [
          _rule('spend150', [_link('card', card), _link('qa06', qa)])
        ],
        'allocatedPrizes': [_prize('card', card), _prize('qa06', qa), _prize('', '')],
      });

      await service.deleteGiftCascade(actorUid: 'admin-1', giftId: 'qa06', companySlug: 'devco-choco', giftName: qa);

      final data = (await db.collection('events').doc('live').get()).data()!;
      final rules = data['promotionalRules'] as List;
      expect(rules.single['id'], 'spend150');
      expect((rules.single['linkedGifts'] as List).map((l) => l['giftId']), ['card']);
      expect(rules.single['linkedGiftId'], 'card');
      expect(rules.single['linkedGiftName'], card);
      expect((data['allocatedPrizes'] as List).map((p) => p['giftId']), ['card', '']);
      expect(data['stockRev'], 4);
      expect(data['isActive'], isTrue);
      expect(data.containsKey('pausedManually'), isFalse);
      expect((await db.collection('company_gifts').doc('qa06').get()).exists, isFalse);
    });

    test('deleting the first gift keeps the rule pointed at the second', () async {
      await db.collection('events').doc('live').set({
        'companySlug': 'devco-choco',
        'isActive': true,
        'stockRev': 0,
        'promotionalRules': [
          _rule('spend150', [_link('card', card), _link('qa06', qa)])
        ],
      });

      await service.deleteGiftCascade(actorUid: 'admin-1', giftId: 'card', companySlug: 'devco-choco', giftName: card);

      final rule = ((await db.collection('events').doc('live').get()).data()!['promotionalRules'] as List).single;
      expect(rule['linkedGiftId'], 'qa06');
      expect(rule['linkedGiftName'], qa);
    });

    test('the last rule losing its last gift switches the campaign off and marks it paused', () async {
      await db.collection('events').doc('only').set({
        'companySlug': 'devco-choco',
        'isActive': true,
        'stockRev': 1,
        'promotionalRules': [
          _rule('spend150', [_link('qa06', qa)])
        ],
        'allocatedPrizes': [_prize('qa06', qa)],
      });
      // A rule-free campaign holding the same gift stays as it is.
      await db.collection('events').doc('ruleFree').set({
        'companySlug': 'devco-choco',
        'isActive': true,
        'stockRev': 1,
        'allocatedPrizes': [_prize('qa06', qa), _prize('card', card)],
      });

      await service.deleteGiftCascade(actorUid: 'admin-1', giftId: 'qa06', companySlug: 'devco-choco', giftName: qa);

      final only = (await db.collection('events').doc('only').get()).data()!;
      expect(only['promotionalRules'], isEmpty);
      expect(only['isActive'], isFalse);
      expect(only['pausedManually'], isTrue);
      // TAG-115: the admin's own uid (the rules refuse anything else) and
      // the reason in its own field.
      expect(only['statusUpdatedBy'], 'admin-1');
      expect(only['statusReason'], 'gift_deleted');
      expect(only['stockRev'], 2);

      final ruleFree = (await db.collection('events').doc('ruleFree').get()).data()!;
      expect(ruleFree['isActive'], isTrue);
      expect(ruleFree.containsKey('pausedManually'), isFalse);
      expect((ruleFree['allocatedPrizes'] as List).map((p) => p['giftId']), ['card']);
    });

    test('a campaign with nothing of the deleted gift is not written', () async {
      await db.collection('events').doc('untouched').set({
        'companySlug': 'devco-choco',
        'stockRev': 7,
        'promotionalRules': [
          _rule('r', [_link('card', card)])
        ],
        'allocatedPrizes': [_prize('card', card)],
      });
      await service.deleteGiftCascade(actorUid: 'admin-1', giftId: 'qa06', companySlug: 'devco-choco', giftName: qa);
      expect((await db.collection('events').doc('untouched').get()).data()!['stockRev'], 7);
    });

    test('another company is never touched, even with a same-named gift', () async {
      await db.collection('events').doc('foreign').set({
        'companySlug': 'other-co',
        'stockRev': 0,
        'allocatedPrizes': [_prize('', qa)],
      });
      await service.deleteGiftCascade(actorUid: 'admin-1', giftId: 'qa06', companySlug: 'devco-choco', giftName: qa);
      final data = (await db.collection('events').doc('foreign').get()).data()!;
      expect((data['allocatedPrizes'] as List).length, 1);
      expect(data['stockRev'], 0);
    });

    test('company unknown (no slug, no gift doc): only exact id matches are cleaned, in any campaign', () async {
      await db.collection('events').doc('a').set({
        'companySlug': 'co-a',
        'stockRev': 0,
        'allocatedPrizes': [_prize('ghost', 'هدية'), _prize('', 'هدية')],
      });
      await db.collection('events').doc('b').set({
        'companySlug': 'co-b',
        'stockRev': 0,
        'allocatedPrizes': [_prize('', 'هدية')],
      });

      await service.deleteGiftCascade(actorUid: 'admin-1', giftId: 'ghost', giftName: 'هدية');

      final a = (await db.collection('events').doc('a').get()).data()!;
      expect((a['allocatedPrizes'] as List).map((p) => p['giftId']), ['']);
      expect(a['stockRev'], 1);
      final b = (await db.collection('events').doc('b').get()).data()!;
      expect((b['allocatedPrizes'] as List).length, 1);
      expect(b['stockRev'], 0);
    });
  });

  group('TAG-115: deleting the last gift of a rule', () {
    late FakeFirebaseFirestore db;

    Future<void> seedGift(FirebaseFirestore f) => f.collection('company_gifts').doc('qa06').set({
          'companySlug': 'devco-choco',
          'giftName': qa,
          'totalQuantity': 10,
          'availableQuantity': 10,
        });

    setUp(() async {
      db = FakeFirebaseFirestore();
      await seedGift(db);
    });

    test('a campaign with two rules loses only the rule of the deleted gift and stays on', () async {
      await db.collection('events').doc('two').set({
        'companySlug': 'devco-choco',
        'isActive': true,
        'stockRev': 0,
        'promotionalRules': [
          _rule('only-qa', [_link('qa06', qa)]),
          _rule('card-rule', [_link('card', card)]),
        ],
      });

      await CompanyGiftsService(db).deleteGiftCascade(actorUid: 'admin-1', giftId: 'qa06', companySlug: 'devco-choco', giftName: qa);

      final d = (await db.collection('events').doc('two').get()).data()!;
      expect((d['promotionalRules'] as List).map((r) => r['id']), ['card-rule']);
      expect(d['isActive'], isTrue);
      for (final k in ['pausedManually', 'statusUpdatedBy', 'statusUpdatedAt', 'statusReason']) {
        expect(d.containsKey(k), isFalse, reason: k);
      }
      expect((await db.collection('company_gifts').doc('qa06').get()).exists, isFalse);
    });

    test('an empty admin uid writes nothing', () async {
      await db.collection('events').doc('only').set({
        'companySlug': 'devco-choco',
        'isActive': true,
        'stockRev': 0,
        'promotionalRules': [_rule('r', [_link('qa06', qa)])],
      });

      await expectLater(
        CompanyGiftsService(db).deleteGiftCascade(actorUid: '  ', giftId: 'qa06', companySlug: 'devco-choco', giftName: qa),
        throwsA(isA<GiftDeleteException>()
            .having((e) => e.message, 'message', CompanyGiftsService.deleteNoActorText)),
      );

      expect((await db.collection('company_gifts').doc('qa06').get()).exists, isTrue);
      final d = (await db.collection('events').doc('only').get()).data()!;
      expect(d['isActive'], isTrue);
      expect(d['stockRev'], 0);
      expect((await db.collection('gift_stock_movements').get()).docs, isEmpty);
    });

    test('a refused write (e.g. the rules) leaves the gift and every campaign as they were', () async {
      final failing = _FailingBatchFirestore();
      await seedGift(failing);
      await failing.collection('events').doc('only').set({
        'companySlug': 'devco-choco',
        'isActive': true,
        'stockRev': 0,
        'promotionalRules': [_rule('r', [_link('qa06', qa)])],
      });

      await expectLater(
        CompanyGiftsService(failing).deleteGiftCascade(actorUid: 'admin-1', giftId: 'qa06', companySlug: 'devco-choco', giftName: qa),
        throwsA(isA<GiftDeleteException>()
            .having((e) => e.message, 'message', CompanyGiftsService.deleteFailedText)),
      );

      expect((await failing.collection('company_gifts').doc('qa06').get()).exists, isTrue);
      final d = (await failing.collection('events').doc('only').get()).data()!;
      expect(d['isActive'], isTrue);
      expect((d['promotionalRules'] as List).single['linkedGiftId'], 'qa06');
      expect(d['stockRev'], 0);
      expect((await failing.collection('gift_stock_movements').get()).docs, isEmpty);
    });
  });

  group('cleanupOrphanedPrizesForCompany (fake Firestore)', () {
    late FakeFirebaseFirestore db;

    setUp(() async {
      db = FakeFirebaseFirestore();
      await db.collection('company_gifts').doc('kart').set({'companySlug': 'co', 'giftName': 'كارت'});
      await db.collection('company_gifts').doc('v50').set({'companySlug': 'co', 'giftName': 'فواتشر 50 جنيه'});
    });

    Future<List<dynamic>> run(List<Map<String, dynamic>> prizes) async {
      await db.collection('events').doc('e').set({'companySlug': 'co', 'stockRev': 0, 'allocatedPrizes': prizes});
      await CompanyGiftsService(db).cleanupOrphanedPrizesForCompany('co');
      return (await db.collection('events').doc('e').get()).data()!['allocatedPrizes'] as List;
    }

    test('the id decides: a stale id is an orphan even when a live gift has the same name', () async {
      final kept = await run([
        _prize('kart', 'كارت'), // live id
        _prize('v50old', 'فواتشر 50 جنيه'), // stale id, same name as live «v50»
      ]);
      expect(kept.map((p) => p['giftId']), ['kart']);
      expect((await db.collection('events').doc('e').get()).data()!['stockRev'], 1);
    });

    test('a live id stays valid even when its row carries a different name', () async {
      final kept = await run([_prize('v50', 'اسم قديم للفواتشر')]);
      expect(kept.map((p) => p['giftId']), ['v50']);
      expect((await db.collection('events').doc('e').get()).data()!['stockRev'], 0);
    });

    test('a legacy row without an id is kept by the exact normalized name', () async {
      final kept = await run([_prize('', 'فواتشر  ٥٠ جنيه')]);
      expect(kept.single['name'], 'فواتشر  ٥٠ جنيه');
    });

    test('empty and partial names never match a live gift', () async {
      final kept = await run([
        _prize('', 'كارت مشتريات 100 جنيه'), // «كارت» is only part of its name
        _prize('', 'فواتشر'), // part of «فواتشر 50 جنيه»
        _prize('', ''),
        _prize('', '   '),
        _prize('', 'شنطة'),
        _prize('kart', 'كارت'),
      ]);
      expect(kept.map((p) => p['giftId']), ['kart']);
    });
  });
}

/// TAG-115: a Firestore whose batch commit is refused, like a rules denial.
class _FailingBatchFirestore extends FakeFirebaseFirestore {
  @override
  WriteBatch batch() => _FailingBatch();
}

class _FailingBatch implements WriteBatch {
  @override
  Future<void> commit() async =>
      throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}
