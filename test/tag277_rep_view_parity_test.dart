// TAG-277: the rep app reads one campaign from two small documents (the
// campaign without its stock, and the stock of one branch). Everything it
// decides or shows must be what the whole campaign gives. The documents of the
// fixture are the ones functions/rep_view.js writes (tested there too).
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/branch_stock_gate.dart';
import 'package:al_mraay/core/services/pending_stock.dart';
import 'package:al_mraay/core/services/rep_campaign_source.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/rep_branch_store.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:flutter_test/flutter_test.dart';

typedef _Case = Map<String, dynamic>;

final _cases = (jsonDecode(File('test/fixtures/rep_view_parity.json').readAsStringSync()) as List).cast<_Case>();

/// The rows after the gifts that wait in `stock_used` are taken off.
List<Map<String, dynamic>> _rowsNow(_Case c) {
  final rows = [for (final r in c['rows'] as List? ?? []) Map<String, dynamic>.from(r as Map)];
  for (final bucket in c['used'] as List? ?? []) {
    for (final u in ((bucket as Map)['used'] as Map).values.cast<Map<dynamic, dynamic>>()) {
      final row = rows.firstWhere((r) => r['giftId'] == u['giftId'] && r['branchId'] == u['branchId']);
      row['remainingQuantity'] = (row['remainingQuantity'] as int) - (u['n'] as int);
    }
  }
  return rows;
}

EventModel _whole(_Case c) => EventModel.fromFirestoreMap('ev', {
  ...c['event'] as Map<String, dynamic>,
  'allocatedPrizes': _rowsNow(c),
});

StockBranch _branchOf(_Case c, String id) {
  final event = c['event'] as Map<String, dynamic>;
  for (final b in (c['chain'] as List? ?? [])) {
    if ((b as Map)['id'] == id) return (id: id, name: '${b['name']}');
  }
  final i = (event['branchIds'] as List? ?? []).indexOf(id);
  return (id: id, name: i < 0 ? 'فرع $id' : '${(event['branchNames'] as List)[i]}');
}

/// The campaign as the app of [branch] holds it, and the documents it asked
/// for.
Future<(EventModel, RepCampaignSource, List<String>)> _small(_Case c, StockBranch branch) async {
  final docs = c['docs'] as Map<String, dynamic>;
  final asked = <String>[];
  final source = RepCampaignSource.using(
    listen: (path) {
      asked.add(path);
      final data = docs[path.replaceFirst('events/ev/rep_view/', '')] as Map<String, dynamic>?;
      return Stream.value((data: data, saved: false));
    },
    readSaved: (_) async => null,
  );
  addTearDown(source.dispose);
  source
    ..signedIn(branch, {'acme': ['ev']})
    ..follow('acme', source);
  await pumpEventQueue();
  expect(source.eventOf('ev'), isNotNull, reason: '${c['name']} · $asked');
  return (source.eventOf('ev')!, source, asked);
}

List<Object> _rows(Iterable<AllocatedPrize> rows) => [
  for (final p in rows) (p.giftId, p.name, p.giftType, p.unitValue, p.branchId, p.allocatedQuantity, p.remainingQuantity),
];

void _same(EventModel small, EventModel whole, String branch, String why) {
  expect(small.coversBranch(branch), isTrue, reason: why);
  expect(small.giftUnits ?? 0, whole.giftUnits ?? 0, reason: why);
  expect(small.remainingUnitsForBranch(branch), whole.remainingUnitsForBranch(branch), reason: why);
  expect(_rows(small.availablePrizesForBranch(branch)), _rows(whole.availablePrizesForBranch(branch)), reason: why);
  expect(BranchStockGate.blocksBranch(small, branch), BranchStockGate.blocksBranch(whole, branch), reason: why);
  final capped = BranchStockGate.capChances(3, BranchStockGate.remainingFor(small, branch));
  final expected = BranchStockGate.capChances(3, BranchStockGate.remainingFor(whole, branch));
  expect((capped.granted, capped.cancelled), (expected.granted, expected.cancelled), reason: why);

  final shown = {for (final p in whole.allocatedPrizes) p.name, 'هدية مش في الحملة'}.toList();
  final rules = whole.promotionalRules;
  for (final applied in [
    const <PromotionalRuleItem>[],
    for (final r in rules) [r],
    rules,
  ]) {
    final chances = {for (final r in applied) r: 2};
    expect(
      small.remainingUnitsForRules(chances, branch),
      whole.remainingUnitsForRules(chances, branch),
      reason: '$why · rules',
    );
    final draw = whole.wheelGiftNamesForBranch(shownGifts: shown, branch: branch, appliedRules: applied);
    expect(
      small.wheelGiftNamesForBranch(shownGifts: shown, branch: branch, appliedRules: applied),
      draw,
      reason: '$why · draw list',
    );
    expect(
      small.extraWheelGiftNames(drawNames: draw, branch: branch, appliedRules: applied),
      whole.extraWheelGiftNames(drawNames: draw, branch: branch, appliedRules: applied),
      reason: '$why · shown gifts',
    );
    expect(
      small.filterGiftsByBranchStock(candidateGifts: shown, branch: branch, appliedRules: applied),
      whole.filterGiftsByBranchStock(candidateGifts: shown, branch: branch, appliedRules: applied),
      reason: '$why · filtered gifts',
    );
  }
}

void main() {
  test('the fixture is there', () => expect(_cases, hasLength(greaterThanOrEqualTo(13))));

  for (final c in _cases) {
    group(c['name'], () {
      final left = c['left'] as Map<String, dynamic>;

      for (final id in left.keys) {
        test('branch $id: same stock, gifts, wheel and chances', () async {
          final branch = _branchOf(c, id);
          final whole = _whole(c);
          final (small, _, asked) = await _small(c, branch);
          expect(asked, isNot(contains('events/ev')), reason: 'the whole campaign was read');

          expect(small.tracksStock, whole.tracksStock);
          expect(small.strictBranchStock, whole.strictBranchStock);
          expect(small.giftsDependOnRule, whole.giftsDependOnRule);
          expect({for (final g in small.stockGifts) g.name}, {for (final g in whole.stockGifts) g.name});
          expect(
            _names(RepBranchStore.indexFor([small])),
            _names(RepBranchStore.indexFor([whole])),
            reason: 'branches to pick from',
          );

          for (final key in {id, branch.name}) {
            _same(small, whole, key, key);
            expect(small.remainingUnitsForBranch(key), left[id], reason: key);
          }
        });
      }

      test('the block before the scan', () async {
        final whole = _whole(c);
        for (final id in left.keys) {
          final (small, _, _) = await _small(c, _branchOf(c, id));
          expect(BranchStockGate.blocksBeforeScan([small]), BranchStockGate.blocksBeforeScan([whole]), reason: id);
        }
      });

      test('a receipt of another branch', () async {
        final whole = _whole(c);
        for (final mine in left.keys) {
          for (final other in left.keys.where((o) => o != mine)) {
            final (small, source, _) = await _small(c, _branchOf(c, mine));
            final name = _branchOf(c, other).name;
            if (!small.coversBranch(name)) {
              // Not known is never «no stock».
              expect(small.remainingUnitsForBranch(name), isNull);
              expect(BranchStockGate.blocksBranch(small, name), isFalse);
            }
            await source.loadBranches({'ev': name});
            _same(source.eventOf('ev')!, whole, name, '$mine -> $other');
            _same(source.eventOf('ev')!, whole, _branchOf(c, mine).name, '$mine still');
          }
        }
      });
    });
  }

  test('the document id is the one the server writes', () {
    final ids = {
      for (final c in _cases)
        for (final MapEntry(:key, :value) in (c['docs'] as Map<String, dynamic>).entries)
          if (key != 'base') key: PendingStock.docIdOf('${value['branchId'] ?? ''}', '${value['branchName'] ?? ''}'),
    };
    ids.forEach((written, read) => expect(read, written));
  });
}

List<(String, String)> _names(PortalBranchIndex index) => [for (final b in index.branches) (b.id, b.name)];
