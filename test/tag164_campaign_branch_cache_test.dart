import 'dart:async';

import 'package:al_mraay/core/services/campaign_branch_cache.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:flutter_test/flutter_test.dart';

BranchModel _b(String id) => BranchModel(
      id: id,
      retailChainId: 'c1',
      retailChainName: 'سلسلة',
      branchName: 'فرع $id',
    );

EventModel _ev(String id, {List<String> ids = const [], String chain = ''}) =>
    EventModel.fromFirestoreMap(id, {
      'eventName': id,
      'branchIds': ids,
      'branchNames': [for (final i in ids) 'فرع $i'],
      'retailChainId': chain,
    });

void main() {
  var clock = DateTime(2026, 12, 21, 12);

  setUp(() {
    CampaignBranchCache.clear();
    CampaignBranchCache.ttl = const Duration(minutes: 30);
    clock = DateTime(2026, 12, 21, 12);
    CampaignBranchCache.now = () => clock;
  });

  group('CampaignBranchCache', () {
    test('miss loads, then hit serves from memory without a new load', () async {
      var calls = 0;
      Future<List<BranchModel>> loader() async {
        calls++;
        return [_b('1'), _b('2')];
      }

      expect(CampaignBranchCache.sourceFor('k'), 'fresh');
      final a = await CampaignBranchCache.load('k', loader);
      expect(a.length, 2);
      expect(CampaignBranchCache.sourceFor('k'), 'cache');
      final b = await CampaignBranchCache.load('k', loader);
      expect(b.length, 2);
      expect(calls, 1);
    });

    test('expires after ttl', () async {
      var calls = 0;
      Future<List<BranchModel>> loader() async {
        calls++;
        return [_b('1')];
      }

      await CampaignBranchCache.load('k', loader);
      clock = clock.add(const Duration(minutes: 31));
      expect(CampaignBranchCache.sourceFor('k'), 'fresh');
      await CampaignBranchCache.load('k', loader);
      expect(calls, 2);
    });

    test('a timed-out wait does not start a second load; the next wait joins it',
        () async {
      var calls = 0;
      final gate = Completer<List<BranchModel>>();
      Future<List<BranchModel>> loader() {
        calls++;
        return gate.future;
      }

      await expectLater(
        CampaignBranchCache.load('k', loader)
            .timeout(const Duration(milliseconds: 10)),
        throwsA(isA<TimeoutException>()),
      );
      expect(CampaignBranchCache.sourceFor('k'), 'inflight');
      final second = CampaignBranchCache.load('k', loader);
      gate.complete([_b('1')]);
      expect((await second).single.id, '1');
      expect(calls, 1);
      expect(CampaignBranchCache.sourceFor('k'), 'cache');
    });

    test('an error is not kept and clears the running load', () async {
      var calls = 0;
      Future<List<BranchModel>> bad() async {
        calls++;
        throw StateError('offline');
      }

      await expectLater(CampaignBranchCache.load('k', bad), throwsStateError);
      expect(CampaignBranchCache.sourceFor('k'), 'fresh');
      final ok = await CampaignBranchCache.load('k', () async {
        calls++;
        return [_b('1')];
      });
      expect(ok.length, 1);
      expect(calls, 2);
    });

    test('an empty result is not kept', () async {
      var calls = 0;
      Future<List<BranchModel>> empty() async {
        calls++;
        return const [];
      }

      await CampaignBranchCache.load('k', empty);
      expect(CampaignBranchCache.sourceFor('k'), 'fresh');
      await CampaignBranchCache.load('k', empty);
      expect(calls, 2);
    });
  });

  group('CampaignBranchScope', () {
    test('same campaigns give the same key whatever the order', () {
      final a = _ev('a', ids: ['2', '1'], chain: 'c1');
      final b = _ev('b', ids: ['3'], chain: 'c2');
      final k1 = CampaignBranchScope.fromEvents([a, b], primary: a).cacheKey;
      final k2 = CampaignBranchScope.fromEvents([b, a], primary: b).cacheKey;
      expect(k1, k2);
    });

    test('changing campaign branch ids changes the key', () {
      final a = _ev('a', ids: ['1'], chain: 'c1');
      final a2 = _ev('a', ids: ['1', '2'], chain: 'c1');
      expect(
        CampaignBranchScope.fromEvents([a], primary: a).cacheKey,
        isNot(CampaignBranchScope.fromEvents([a2], primary: a2).cacheKey),
      );
    });

    test('multi-campaign scope covers every campaign without duplicates', () {
      final a = _ev('a', ids: ['1', '2'], chain: 'c1');
      final b = _ev('b', ids: ['2', '3'], chain: 'c1');
      final s = CampaignBranchScope.fromEvents([a, b], primary: a);
      expect(s.branchIds, ['1', '2', '3']);
      expect(s.branchNames, ['فرع 1', 'فرع 2', 'فرع 3']);
      expect(s.chainIdsJoined, 'c1,c1');
      expect(s.usesEventFallback, isFalse);
      expect(s.cacheKey.endsWith('ev='), isTrue);
    });

    test('no ids and no chain keys by the primary event', () {
      final a = _ev('a');
      final b = _ev('b');
      final s = CampaignBranchScope.fromEvents([a], primary: a);
      expect(s.usesEventFallback, isTrue);
      expect(
        s.cacheKey,
        isNot(CampaignBranchScope.fromEvents([b], primary: b).cacheKey),
      );
    });
  });
}
