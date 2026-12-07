// TAG-130: multi-campaign receipt claim — receipt id per campaign, create
// without claim fields, failure isolation, retry without a second create,
// already_claimed counts as claimed.

import 'package:al_mraay/features/client_portal/domain/multi_campaign_claim_runner.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter_test/flutter_test.dart';

MultiCampaignClaimEntry _entry(String id, {bool consuming = false}) => MultiCampaignClaimEntry(
      campaignId: id,
      campaignName: 'name-$id',
      receiptId: 'rcpt_${id}_123',
      consuming: consuming,
      prizeSummary: 'name-$id: gift',
    );

class _Fake {
  final creates = <String>[];
  final claims = <String>[];
  final failCreate = <String>{};
  final failClaim = <String, Object>{};

  MultiCampaignClaimRunner runner() => MultiCampaignClaimRunner(
        createReceipt: (e) async {
          creates.add(e.receiptId);
          if (failCreate.contains(e.campaignId)) throw StateError('create failed');
        },
        claim: (e) async {
          claims.add(e.receiptId);
          final err = failClaim[e.campaignId];
          if (err != null) throw err;
        },
      );
}

FirebaseFunctionsException _alreadyClaimed() => FirebaseFunctionsException(
      code: 'failed-precondition',
      message: 'This receipt was already claimed.',
      details: {'reason': 'already_claimed'},
    );

void main() {
  test('every campaign is created then claimed with its own receipt id', () async {
    final f = _Fake();
    final entries = [_entry('a'), _entry('b')];
    final done = await f.runner().run(entries);
    expect(done, isTrue);
    expect(f.creates, ['rcpt_a_123', 'rcpt_b_123']);
    expect(f.claims, ['rcpt_a_123', 'rcpt_b_123']);
    expect(entries.every((e) => e.stage == MultiCampaignClaimStage.claimed), isTrue);
  });

  test('a failed claim does not stop the other campaigns', () async {
    final f = _Fake()..failClaim['a'] = FirebaseFunctionsException(code: 'failed-precondition', message: 'insufficient', details: {'reason': 'insufficient_stock'});
    final entries = [_entry('a'), _entry('b')];
    final done = await f.runner().run(entries);
    expect(done, isFalse);
    expect(f.claims, ['rcpt_a_123', 'rcpt_b_123']);
    expect(entries[0].stage, MultiCampaignClaimStage.receiptSaved);
    expect(entries[0].error, isNotNull);
    expect(entries[1].stage, MultiCampaignClaimStage.claimed);
  });

  test('retry claims again without creating the receipt a second time', () async {
    final f = _Fake()..failClaim['a'] = StateError('network');
    final entries = [_entry('a'), _entry('b')];
    final runner = f.runner();
    await runner.run(entries);
    f.failClaim.clear();
    f.creates.clear();
    f.claims.clear();
    final done = await runner.run(entries);
    expect(done, isTrue);
    expect(f.creates, isEmpty, reason: 'anonymous reps may not update a receipt');
    expect(f.claims, ['rcpt_a_123'], reason: 'the claimed campaign is not claimed again');
  });

  test('a failed create is retried as a create, then claimed', () async {
    final f = _Fake()..failCreate.add('a');
    final entries = [_entry('a')];
    final runner = f.runner();
    expect(await runner.run(entries), isFalse);
    expect(f.claims, isEmpty);
    expect(entries.single.stage, MultiCampaignClaimStage.pending);
    f.failCreate.clear();
    expect(await runner.run(entries), isTrue);
    expect(f.creates, ['rcpt_a_123', 'rcpt_a_123']);
    expect(f.claims, ['rcpt_a_123']);
  });

  test('already_claimed on retry counts as claimed, not as a failure', () async {
    final f = _Fake()..failClaim['a'] = _alreadyClaimed();
    final entries = [_entry('a')];
    expect(await f.runner().run(entries), isTrue);
    expect(entries.single.stage, MultiCampaignClaimStage.claimed);
    expect(entries.single.error, isNull);
  });

  test('a consuming campaign is saved and left for the later claim', () async {
    final f = _Fake();
    final entries = [_entry('a', consuming: true), _entry('b')];
    expect(await f.runner().run(entries), isTrue);
    expect(f.creates, ['rcpt_a_123', 'rcpt_b_123']);
    expect(f.claims, ['rcpt_b_123']);
    expect(entries[0].stage, MultiCampaignClaimStage.deferred);
  });

  test('started is false until a receipt is written', () async {
    final f = _Fake()..failCreate.add('a');
    final entries = [_entry('a')];
    expect(MultiCampaignClaimRunner.started(entries), isFalse);
    await f.runner().run(entries);
    expect(MultiCampaignClaimRunner.started(entries), isFalse);
    f.failCreate.clear();
    await f.runner().run(entries);
    expect(MultiCampaignClaimRunner.started(entries), isTrue);
  });

  test('server claim fields list covers what the old screen wrote itself', () {
    expect(
      multiCampaignServerClaimFields,
      containsAll(['game_played', 'claimed_gifts', 'claim_status', 'claimed_at', 'prize_won']),
    );
  });

  test('create data for a normal campaign has no claim field, even from AI metadata', () {
    final data = multiCampaignReceiptCreateData({
      'campaignId': 'a',
      'game_played': true,
      'claimed_gifts': const [],
      'claim_status': 'handed_over',
      'claimed_at': 'x',
      'prize_won': 'gift',
      'claimedAt': 'x',
      'total_value': 10,
    }, consuming: false);
    for (final k in ['game_played', 'claimed_gifts', 'claim_status', 'claimed_at', 'prize_won', 'claimedAt']) {
      expect(data.containsKey(k), isFalse, reason: k);
    }
    expect(data['total_value'], 10);
  });

  test('a consuming campaign keeps game_played false for the later claim', () {
    final data = multiCampaignReceiptCreateData({'game_played': false, 'prize_won': ''}, consuming: true);
    expect(data['game_played'], isFalse);
  });

  test('claimed gift uses the keys the server matches, with serials', () {
    final g = multiCampaignClaimedGift(
      giftId: 'v50',
      giftName: 'Voucher 50',
      quantity: 2,
      unitValue: 50,
      isVoucher: true,
      voucherSerials: const ['111', '222'],
    );
    expect(g['giftId'], 'v50');
    expect(g['giftName'], 'Voucher 50');
    expect(g['voucher_serials'], ['111', '222']);
    expect(g.containsKey('gift_id'), isFalse);
    expect(g.containsKey('gift_name'), isFalse);
  });
}
