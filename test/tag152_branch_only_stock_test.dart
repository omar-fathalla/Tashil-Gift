// TAG-152: each branch draws only from its own gift rows; the rep's scan is
// stopped when the branch (or the campaign) has no stock; chances are capped
// to the stock; a campaign with chosen branches never saves a branchless gift.
import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/core/services/branch_stock_gate.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/features/admin/domain/campaign_edit_save.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';

AllocatedPrize row(String gift, String branch, int remaining, {int allocated = 10}) =>
    AllocatedPrize(
      giftId: gift,
      name: 'هدية $gift',
      allocatedQuantity: allocated,
      remainingQuantity: remaining,
      branchId: branch,
      branchName: branch.isEmpty ? '' : 'فرع $branch',
    );

EventModel campaign(List<AllocatedPrize> rows, {List<String> branches = const []}) => EventModel(
      id: 'e1',
      eventName: 'مهرجان',
      targetCompany: 'شركة',
      minimumSpend: 350,
      requiredProducts: const [],
      allocatedPrizes: rows,
      branchIds: branches,
      branchNames: [for (final b in branches) 'فرع $b'],
      isAllBranches: branches.isEmpty,
    );

void main() {
  group('strict branch stock (event model)', () {
    test('strict mode only when the campaign has a branch row', () {
      expect(campaign([row('g1', '', 5)]).strictBranchStock, isFalse);
      expect(campaign([]).strictBranchStock, isFalse);
      expect(campaign([row('g1', '', 5), row('g1', 'b1', 2)]).strictBranchStock, isTrue);
    });

    test('branch with stock sees only its own rows', () {
      final e = campaign([row('g1', 'b1', 3), row('g2', 'b2', 4), row('g3', '', 50)],
          branches: ['b1', 'b2']);
      final names = e.availablePrizesForBranch('b1').map((p) => p.giftId).toList();
      expect(names, ['g1']);
      expect(e.remainingUnitsForBranch('b1'), 3);
    });

    test('branch without rows gets nothing, never the general row', () {
      final e = campaign([row('g1', 'b1', 3), row('g3', '', 50)], branches: ['b1', 'b2']);
      expect(e.availablePrizesForBranch('b2'), isEmpty);
      expect(e.remainingUnitsForBranch('b2'), 0);
      expect(e.availablePrizeNamesForBranch('b2'), isEmpty);
    });

    test('wheel filter drops the general row in strict mode', () {
      final e = campaign([row('g1', 'b1', 0), row('g3', '', 50)], branches: ['b1']);
      expect(e.filterGiftsByBranchStock(candidateGifts: ['هدية g3'], branch: 'b1'), isEmpty);
    });

    test('all-general campaign keeps its shared pool', () {
      final e = campaign([row('g3', '', 5)]);
      expect(e.availablePrizesForBranch('anything').length, 1);
      expect(e.remainingUnitsForBranch('anything'), 5);
    });

    test('legacy campaign without rows tracks no stock', () {
      expect(campaign([]).remainingUnitsForBranch('b1'), isNull);
    });
  });

  group('scan gate', () {
    test('blocks before the AI only when every campaign is out of stock', () {
      final empty = campaign([row('g1', 'b1', 0), row('g1', 'b2', 0)], branches: ['b1', 'b2']);
      final full = campaign([row('g1', 'b1', 2)], branches: ['b1']);
      expect(BranchStockGate.blocksBeforeScan([empty]), isTrue);
      expect(BranchStockGate.blocksBeforeScan([empty, full]), isFalse);
      expect(BranchStockGate.blocksBeforeScan([campaign([])]), isFalse);
      expect(BranchStockGate.blocksBeforeScan(const []), isFalse);
    });

    test('a general row does not keep a strict campaign open', () {
      final e = campaign([row('g1', 'b1', 0), row('g3', '', 50)], branches: ['b1']);
      expect(BranchStockGate.blocksBeforeScan([e]), isTrue);
    });

    test('blocks the receipt branch at zero, lets a branch with stock through', () {
      final e = campaign([row('g1', 'b1', 0), row('g1', 'b2', 4)], branches: ['b1', 'b2']);
      expect(BranchStockGate.blocksBranch(e, 'b1'), isTrue);
      expect(BranchStockGate.blocksBranch(e, 'b2'), isFalse);
      expect(BranchStockGate.blocksBranch(e, 'b9'), isTrue);
      expect(BranchStockGate.blocksBranch(campaign([]), 'b1'), isFalse);
    });

    test('chances are capped to the branch stock and the rest reported', () {
      final cap = BranchStockGate.capChances(3, 1);
      expect(cap.granted, 1);
      expect(cap.cancelled, 2);
      expect(BranchStockGate.cancelledNotice(cap), contains('اتلغت 2'));
      final full = BranchStockGate.capChances(3, 10);
      expect(full.granted, 3);
      expect(full.cancelled, 0);
      expect(BranchStockGate.capChances(2, null).granted, 2);
    });

    test('no-stock message text', () {
      expect(BranchStockGate.noStockMessage, 'الفرع مفيهوش رصيد هدايا وبرجاء إدخال رصيد');
    });
  });

  group('claim row match (client mirror of the server)', () {
    Map<String, dynamic> m(AllocatedPrize p) => p.toMap();

    test('strict campaign never matches the general row or another branch', () {
      final rows = [m(row('g1', 'b1', 3)), m(row('g1', '', 50))];
      expect(CompanyGiftsService.findBestPrizeMatchIndex(rows, 'g1', branchId: 'b1'), 0);
      expect(CompanyGiftsService.findBestPrizeMatchIndex(rows, 'g1', branchId: 'b2'), -1);
    });

    test('all-general campaign still matches its general row', () {
      final rows = [m(row('g1', '', 50))];
      expect(CompanyGiftsService.findBestPrizeMatchIndex(rows, 'g1', branchId: 'b2'), 0);
    });
  });

  group('campaign save', () {
    test('a campaign with chosen branches cannot save a gift without a branch', () {
      final problem = CampaignEditSave.generalGiftProblem(
        [row('g1', 'b1', 3), row('g2', '', 5)],
        allBranches: false,
      );
      expect(problem, isNotNull);
      expect(problem, contains('هدية g2'));
    });

    test('all-branches campaign and branch-only rows save normally', () {
      expect(CampaignEditSave.generalGiftProblem([row('g2', '', 5)], allBranches: true), isNull);
      expect(CampaignEditSave.generalGiftProblem([row('g1', 'b1', 3)], allBranches: false), isNull);
      expect(CampaignEditSave.generalGiftProblem([row('g2', '', 0, allocated: 0)], allBranches: false), isNull);
    });
  });
}
