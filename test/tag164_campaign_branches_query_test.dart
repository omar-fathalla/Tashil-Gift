import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

Future<FakeFirebaseFirestore> _seed() async {
  final db = FakeFirebaseFirestore();
  Future<void> add(String id, String chain, String name) => db
      .collection('branches')
      .doc(id)
      .set({'retailChainId': chain, 'retailChainName': chain, 'branchName': name});
  await add('b1', 'fathalla', 'فرع طنطا');
  await add('b2', 'fathalla', 'فرع الرحاب');
  await add('b3', 'fathalla', 'فرع سموحة');
  await add('x1', 'other', 'فرع برة السلسلة');
  return db;
}

void main() {
  test('ids + chain: only the campaign ids, including one outside the chain',
      () async {
    final svc = RetailChainsService(await _seed());
    final list = await svc.getCampaignBranches(
      branchIds: ['b1', 'b2', 'x1'],
      retailChainId: 'fathalla',
    );
    expect(list.map((b) => b.id).toSet(), {'b1', 'b2', 'x1'});
  });

  test('ids only: per-id reads as before', () async {
    final svc = RetailChainsService(await _seed());
    final list = await svc.getCampaignBranches(branchIds: ['b3']);
    expect(list.map((b) => b.id), ['b3']);
  });

  test('chain only: every branch of the chain', () async {
    final svc = RetailChainsService(await _seed());
    final list = await svc.getCampaignBranches(retailChainId: 'fathalla');
    expect(list.map((b) => b.id).toSet(), {'b1', 'b2', 'b3'});
  });

  test('ids that do not exist anywhere fall back to the chain', () async {
    final svc = RetailChainsService(await _seed());
    final list = await svc.getCampaignBranches(
      branchIds: ['gone'],
      retailChainId: 'fathalla',
    );
    expect(list.map((b) => b.id).toSet(), {'b1', 'b2', 'b3'});
  });
}
