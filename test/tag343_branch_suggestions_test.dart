import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/core/utils/store_code_branch_resolver.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

// TAG-343: data read from a receipt is suggested on its own branch or on none.

typedef _Branch = ({String id, String chain, String name, String code});

const _short = (id: 'fathalla_116', chain: 'فتح الله', name: 'فرع كفر الدوار', code: '116');
const _long = (id: 'fathalla_245', chain: 'فتح الله', name: 'فرع كفر الدوار مول', code: '245');

Future<FakeFirebaseFirestore> _seed(List<_Branch> branches) async {
  final db = FakeFirebaseFirestore();
  for (final b in branches) {
    await db.collection('branches').doc(b.id).set({
      'retailChainId': b.id.split('_').first,
      'retailChainName': b.chain,
      'branchName': b.name,
      'branchCode': b.code,
    });
  }
  return db;
}

/// The ids of the branches that got a suggestion.
Future<List<String>> _suggest(
  List<_Branch> branches, {
  String branchId = '',
  String chain = 'فتح الله',
  required String name,
  String storeId = '',
}) async {
  final db = await _seed(branches);
  await RetailChainsService(db).stageBranchEnrichment(
    branchId: branchId,
    chainName: chain,
    branchName: name,
    storeId: storeId,
    posNumber: '',
    taxNumber: '100-200-300',
    commercialReg: '',
    hotline: '',
    branchAddress: '',
    receiptNumber: '1',
    receiptDate: '',
  );
  final docs = await db.collection('branches').get();
  return [
    for (final d in docs.docs)
      if (d.data()['pendingEnrichment'] != null) d.id,
  ];
}

void main() {
  for (final order in [
    [_short, _long],
    [_long, _short],
  ]) {
    group('${order.first.name} first', () {
      test('a name inside another name is its own branch', () async {
        expect(await _suggest(order, name: 'كفر الدوار'), [_short.id]);
        expect(await _suggest(order, name: 'كفر الدوار مول'), [_long.id]);
      });

      test('a part of a name is no branch', () async {
        expect(await _suggest(order, name: 'الدوار'), isEmpty);
      });

      test('the store number of another branch: the name was read wrong', () async {
        expect(await _suggest(order, name: 'كفر الدوار', storeId: '245'), isEmpty);
        expect(await _suggest(order, name: 'كفر الدوار', storeId: '116'), [_short.id]);
      });

      test('the branch id wins over the name', () async {
        expect(
          await _suggest(order, branchId: _long.id, name: 'كفر الدوار', storeId: '245'),
          [_long.id],
        );
      });
    });
  }

  test('a store number nobody owns yet is still not the named branch', () async {
    const noCode = (id: 'fathalla_mall', chain: 'فتح الله', name: 'فرع كفر الدوار مول', code: '');
    expect(await _suggest([_short, noCode], name: 'كفر الدوار', storeId: '245'), isEmpty);
    // The mall itself, and a short number that may be the till.
    expect(await _suggest([_short, noCode], name: 'كفر الدوار مول', storeId: '245'), [noCode.id]);
    expect(await _suggest([_short, noCode], name: 'كفر الدوار', storeId: '3'), [_short.id]);
    // A code without digits says nothing about the store number.
    const letters = (id: 'zahran_rsh', chain: 'فتح الله', name: 'رشدي', code: 'ZAH-RSH');
    expect(await _suggest([letters], name: 'رشدي', storeId: '245'), [letters.id]);
  });

  test('the same name in two chains', () async {
    const other = (id: 'gomla_7', chain: 'جملة ماركت', name: 'كفر الدوار', code: '7');
    expect(await _suggest([_short, other], name: 'كفر الدوار'), [_short.id]);
    expect(await _suggest([_short, other], chain: '', name: 'كفر الدوار'), isEmpty);
    const noChain = (id: 'x_9', chain: '', name: 'كفر الدوار', code: '9');
    expect(await _suggest([_short, noChain], name: 'كفر الدوار'), isEmpty);
  });

  test('an id from another chain with the same store number is not used', () async {
    const other = (id: 'gomla_116', chain: 'جملة ماركت', name: 'لوران', code: '116');
    expect(
      await _suggest([_short, other], branchId: other.id, name: 'كفر الدوار'),
      [_short.id],
    );
  });

  test('two branches that differ only by the city in brackets', () async {
    expect(
      await _suggest([
        (id: 'fathalla_1', chain: 'فتح الله', name: 'الجلاء (القاهرة)', code: '301'),
        (id: 'fathalla_2', chain: 'فتح الله', name: 'الجلاء (الدقهلية)', code: '302'),
      ], name: 'الجلاء'),
      isEmpty,
    );
  });

  test('the page takes the id from the store number only', () {
    const ids = ['fathalla_116', 'fathalla_245'];
    String id(String receipt, String store) =>
        StoreCodeBranchResolver.campaignBranchId(receipt, store, ids);
    expect(id('116/3/245/271226', ''), 'fathalla_245');
    expect(id('116', 'Store:245'), 'fathalla_245');
    expect(id('116/3/245/271226', '116'), 'fathalla_245');
    expect(id('116', ''), '');
    expect(id('1/2/999/271226', '116'), '');
  });

  group('merge', () {
    Future<Map<String, dynamic>> merge(Map<String, dynamic> branch, {String storeId = '245'}) async {
      final db = FakeFirebaseFirestore();
      await db.collection('branches').doc('b').set({
        'retailChainId': 'fathalla',
        'retailChainName': 'فتح الله',
        'branchName': 'كفر الدوار',
        ...branch,
        'pendingEnrichment': {
          'storeId': storeId,
          'taxNumber': 'new-tax',
          'hotline': '19999',
          'branchAddress': 'new address',
        },
      });
      await RetailChainsService(db).applyBranchEnrichment('b');
      return (await db.collection('branches').doc('b').get()).data()!;
    }

    test('keeps every value the branch has and fills the missing one', () async {
      final b = await merge({
        'branchCode': '116',
        'address': 'old address',
        'receiptSignature': {'storeId': '116', 'taxNumber': 'old-tax'},
      }, storeId: '116');
      final sig = b['receiptSignature'] as Map;
      expect(b['branchCode'], '116');
      expect(b['address'], 'old address');
      expect(sig['storeId'], '116');
      expect(sig['taxNumber'], 'old-tax');
      expect(sig['hotline'], '19999');
      expect(b.containsKey('pendingEnrichment'), isFalse);
    });

    test('nothing is taken from a receipt with another store number', () async {
      final b = await merge({'branchCode': '116', 'address': ''});
      expect(b['branchCode'], '116');
      expect(b['address'], '');
      expect(b['receiptSignature'], isNull);
      expect(b.containsKey('pendingEnrichment'), isFalse);
    });

    test('a short number is not saved as a store number', () async {
      final b = await merge({'branchCode': '116'}, storeId: '3');
      final sig = b['receiptSignature'] as Map;
      expect(sig['storeId'], '');
      expect(sig['taxNumber'], 'new-tax');
    });

    test('an empty branch takes everything', () async {
      final b = await merge({'branchCode': 'DEF'});
      expect(b['branchCode'], '245');
      expect(b['address'], 'new address');
      expect((b['receiptSignature'] as Map)['storeId'], '245');
    });

    test('a number another branch owns is not written on a branch without one', () async {
      final db = FakeFirebaseFirestore();
      final branches = db.collection('branches');
      Map<String, dynamic> doc(String name, String code, [String? pending]) => {
            'retailChainId': 'fathalla',
            'retailChainName': 'فتح الله',
            'branchName': name,
            'branchCode': code,
            if (pending != null)
              'pendingEnrichment': {'storeId': pending, 'taxNumber': 'new-tax'},
          };
      await branches.doc('short').set(doc('كفر الدوار', '0116'));
      await branches.doc('mall').set(doc('كفر الدوار مول', '', '116'));
      await branches.doc('fine').set(doc('لوران', '', '300'));
      // The same number read for two branches: only the first one takes it.
      await branches.doc('later').set(doc('سموحة', '', '300'));

      final done = await RetailChainsService(db).applyAllPendingEnrichments();
      expect(done, (merged: 1, removed: 2));
      Future<Map<String, dynamic>> read(String id) async =>
          (await branches.doc(id).get()).data()!;
      final mall = await read('mall');
      expect(mall['branchCode'], '');
      expect(mall['receiptSignature'], isNull);
      expect(mall.containsKey('pendingEnrichment'), isFalse);
      expect([(await read('fine'))['branchCode'], (await read('later'))['branchCode']]..sort(),
          ['', '300']);
    });

    test('a zero in front is the same store number', () async {
      const zero = (id: 'fathalla_z', chain: 'فتح الله', name: 'لوران', code: '0245');
      expect(await _suggest([zero], name: 'لوران', storeId: '0245'), [zero.id]);
      expect(await _suggest([zero], name: 'لوران', storeId: '245'), [zero.id]);
      final b = await merge({'branchCode': '0245'}, storeId: '0245');
      expect((b['receiptSignature'] as Map)['taxNumber'], 'new-tax');
      expect(b['branchCode'], '0245');
    });
  });
}
