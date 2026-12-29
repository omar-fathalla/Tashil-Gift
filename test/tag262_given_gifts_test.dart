// TAG-262: the gift stock screen reads the receipts once, not once per stock
// row, and every row keeps the number it had.
import 'dart:collection';
import 'dart:math';

import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/company_portal/domain/given_gifts.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:al_mraay/features/company_portal/domain/receipt_gift.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Receipt = Map<String, dynamic>;

/// The count as the screen made it before TAG-262: every receipt, every row.
int _before(List<Receipt> receipts, PortalBranchOption? Function(Receipt)? branchOf, EventModel event, AllocatedPrize row) {
  var count = 0;
  for (final data in receipts) {
    final campaign = (data['campaignId'] ?? data['event_id'] ?? data['campaign_id'] ?? '').toString().trim();
    if (event.id.isNotEmpty && campaign.isNotEmpty && campaign != event.id) continue;
    if (!ReceiptGift.wasGiven(data)) continue;
    if (branchOf != null &&
        !PortalBranchIndex.isRowReceipt(branchOf(data), event,
            rowBranchId: row.branchId, rowBranchName: row.branchName)) {
      continue;
    }
    final claimed = (data['claimed_gifts'] as List?) ?? [];
    if (claimed.isNotEmpty) {
      for (final cg in claimed) {
        if (cg is! Map) continue;
        final gift = ReceiptGift.fromMap(cg);
        if (CompanyPrizesStockReportScreen.matchesPrizeStrict(row, gift)) count += gift.quantity;
      }
    } else {
      final won = (data['prizes_won'] as List?)?.map((p) => p.toString()).toList() ??
          [(data['prize_won'] ?? '').toString()];
      for (final p in won) {
        if (p.trim().isNotEmpty && CompanyPrizesStockReportScreen.matchesPrizeStrict(row, ReceiptGift(name: p))) count++;
      }
    }
  }
  return count;
}

AllocatedPrize _row(String id, String name,
        {String branchId = '', String branch = '', String type = 'product', double value = 0}) =>
    AllocatedPrize(
      giftId: id,
      name: name,
      allocatedQuantity: 50,
      remainingQuantity: 50,
      branchId: branchId,
      branchName: branch,
      giftType: type,
      unitValue: value,
    );

EventModel _event(String id, List<AllocatedPrize> rows, {List<String> ids = const [], List<String> names = const []}) =>
    EventModel(
      id: id,
      eventName: id,
      targetCompany: 'شركة',
      companySlug: 'co',
      minimumSpend: 0,
      requiredProducts: const [],
      customPrompt: '',
      branchIds: ids,
      branchNames: names,
      allocatedPrizes: rows,
    );

Receipt _receipt(String campaign, String branchId, Object gifts, {String branch = '', String status = 'accepted'}) => {
      'campaignId': campaign,
      'branch_id': branchId,
      'canonical_branch': branch,
      'status': status,
      'claimed_gifts': gifts,
    };

GivenGifts _given(Iterable<Receipt> receipts, PortalBranchOption? Function(Receipt)? branchOf) =>
    GivenGifts(receipts, branchOf: branchOf, matches: CompanyPrizesStockReportScreen.matchesPrizeStrict);

/// Counts how many receipts were read.
class _Counting extends IterableBase<Receipt> {
  _Counting(this._source);
  final List<Receipt> _source;
  int reads = 0;
  @override
  Iterator<Receipt> get iterator => _source.map((r) {
        reads++;
        return r;
      }).iterator;
}

void main() {
  const ids = ['f_1', 'f_2', 'f_3'];
  // f_1 and f_2 are two branches written the same way.
  const names = ['سموحة', 'سموحة', 'فيصل'];

  final gifts = [
    _row('g_mug', 'مج هدية'),
    _row('g_v100', 'فاوتشر 100 جنيه', type: 'voucher', value: 100),
    _row('g_v100b', 'قسيمة مشتريات خاصة', type: 'voucher', value: 100),
    _row('g_v50', 'فاوتشر 50 جنيه', type: 'voucher', value: 50),
    _row('g_same', 'شامبو كلير 90 مل'),
    _row('g_clear', 'clear shampoo 90'),
    _row('g_clear2', 'clear shampoo 250'),
    _row('g_tres', 'تريزيمي 250 مل'),
  ];
  AllocatedPrize at(AllocatedPrize g, int b) => g.copyWith(branchId: ids[b], branchName: names[b]);

  final one = _event('one', [for (final g in gifts) for (var b = 0; b < 3; b++) at(g, b)], ids: ids, names: names);
  final two = _event('two', [for (final g in gifts.take(4)) at(g, 2)], ids: const ['f_3'], names: const ['فيصل']);
  final shared = _event('shared', gifts, ids: ids, names: names);
  final events = [one, two, shared];

  test('a gift matches by id, name, voucher value or brand spelling, on every row it fits', () {
    final index = PortalBranchIndex.build(events);
    final receipts = [
      _receipt('one', 'f_1', [
        {'giftId': 'g_mug', 'quantity': 2},
        {'gift_id': 'one', 'gift_name': 'مج هديه'},
        {'giftName': 'فاوتشر 100 جنيه', 'isVoucher': true, 'unitValue': 100},
        {'giftName': 'كلير 90'},
      ]),
    ];
    final given = _given(receipts, index.branchOf);
    int count(int gift) => given.countFor(one, at(gifts[gift], 0));
    expect(count(0), 3);
    expect(count(1), 1);
    expect(count(2), 1, reason: 'another voucher of the same value');
    expect(count(3), 0);
    expect(count(5), 1, reason: 'the brand in the other spelling, same size');
    expect(count(6), 0, reason: 'another size');
    expect(given.countFor(one, at(gifts[0], 1)), 0, reason: 'same branch name, another id');
  });

  test('a row without a branch takes the whole campaign only where the stock is shared', () {
    final index = PortalBranchIndex.build(events);
    final receipts = [
      _receipt('shared', 'f_1', [{'giftId': 'g_mug'}]),
      _receipt('shared', '', [{'giftId': 'g_mug'}], branch: 'فرع مش معروف'),
      _receipt('one', '', [{'giftId': 'g_mug'}], branch: 'فرع مش معروف'),
    ];
    final given = _given(receipts, index.branchOf);
    expect(given.countFor(shared, gifts.first), 2);
    expect(given.countFor(one, gifts.first), 0);
    expect([for (var b = 0; b < 3; b++) given.countFor(one, at(gifts.first, b))], [0, 0, 0]);
  });

  test('receipts without claimed_gifts count by prizes_won, else prize_won', () {
    final given = _given([
      {'campaignId': 'one', 'branch_id': 'f_3', 'game_played': true, 'prizes_won': ['مج هدية', ' ', 'مج هدية']},
      {'campaign_id': 'one', 'branch_id': 'f_3', 'game_played': true, 'claimed_gifts': [], 'prize_won': 'مج هدية'},
      {'campaignId': 'one', 'branch_id': 'f_3', 'status': 'rejected', 'game_played': true, 'prize_won': 'مج هدية'},
    ], PortalBranchIndex.build(events).branchOf);
    expect(given.countFor(one, at(gifts.first, 2)), 3);
  });

  test('every row of random receipts has the number it had before', () {
    final random = Random(262);
    T pick<T>(List<T> l) => l[random.nextInt(l.length)];
    final entries = <Object>[
      for (final g in gifts) {'giftId': g.giftId, 'giftName': g.name, 'giftType': g.giftType, 'unitValue': g.unitValue},
      {'giftId': 'g_mug', 'giftName': 'فاوتشر 50', 'isVoucher': true, 'quantity': 2},
      {'gift_id': 'one', 'gift_name': 'فاوتشر 100 جنيه', 'count': 3},
      {'giftName': 'فاوتشر ١٠٠'},
      {'giftName': 'كلير 90'},
      {'giftName': 'كلير 250'},
      {'giftName': 'TRESemme 250 ml'},
      {'giftId': 'G_MUG'},
      'not a map',
    ];
    Receipt receipt() => {
          pick(['campaignId', 'campaign_id', 'event_id']): pick(['one', 'one', 'two', 'shared', 'gone', '']),
          'branch_id': pick(['f_1', 'f_2', 'f_3', 'F_3', 'f_9', '']),
          'canonical_branch': pick(['سموحة', 'فيصل', 'فرع فيصل', 'غيره', '']),
          'receipt_number': pick(['12/3/1', '12/3/3', '55', '']),
          'status': pick(['accepted', 'accepted', 'completed', 'rejected', 'pending']),
          if (random.nextBool()) 'is_valid': random.nextInt(5) > 0,
          if (random.nextBool()) 'game_played': random.nextBool(),
          if (random.nextInt(4) > 0) 'claimed_gifts': [for (var i = random.nextInt(4); i > 0; i--) pick(entries)],
          if (random.nextInt(3) == 0) 'prizes_won': [for (var i = random.nextInt(3); i > 0; i--) pick(gifts).name],
          if (random.nextInt(3) == 0) 'prize_won': pick(gifts).name,
        };
    final receipts = [for (var i = 0; i < 3000; i++) receipt()];
    final index = PortalBranchIndex.build(events);
    var counted = 0;
    for (final branchOf in [index.branchOf, null]) {
      final given = _given(receipts, branchOf);
      for (final event in events) {
        for (final row in [...event.allocatedPrizes, ...gifts, for (final g in gifts) for (var b = 0; b < 3; b++) at(g, b)]) {
          final now = given.countFor(event, row);
          expect(now, _before(receipts, branchOf, event, row),
              reason: '${event.id} ${row.branchId} ${row.name} filter=${branchOf == null}');
          counted += now;
        }
      }
    }
    expect(counted, greaterThan(1000), reason: 'the data must really match rows');
  });

  test('the receipts are read once, whatever the number of rows', () {
    final receipts = _Counting([
      for (var i = 0; i < 200; i++) _receipt('one', ids[i % 3], [{'giftId': 'g_mug'}]),
    ]);
    final given = _given(receipts, PortalBranchIndex.build(events).branchOf);
    for (var i = 0; i < 2; i++) {
      for (final row in one.allocatedPrizes) {
        given.countFor(one, row);
      }
    }
    expect(receipts.reads, 200);
    expect(given.countFor(one, at(gifts.first, 0)), 67);
  });
}
