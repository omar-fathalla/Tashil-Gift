// TAG-101: the campaign editor loads set-backed rule lists from
// events/{id}/products, keeps an unchanged rule's version, writes one new
// version for changed or large rules, and leaves small campaigns as before.
import 'package:al_mraay/features/admin/domain/campaign_product_set_editor.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

PromotionalRuleItem rule(String id, {List<String> barcodes = const [], List<String> names = const [], String? version}) =>
    PromotionalRuleItem.fromMap({
      'id': id,
      'ruleTitle': id,
      'triggerProduct': id,
      'rewardValue': '1',
      if (version == null) 'selectedBarcodes': barcodes,
      if (version == null) 'selectedProductNames': names,
      if (version != null) ...{'productSetVersion': version, 'productSetCount': barcodes.length + names.length,
        'productSetBarcodeCount': barcodes.length, 'productSetNameCount': names.length, 'productSetHash': 'h$id'},
    }, eventId: 'ev1');

void main() {
  test('small campaign is saved as before (no write)', () async {
    final rules = [rule('a', barcodes: ['1', '2'])];
    var writes = 0;
    final out = await CampaignProductSetEditor.prepareForSave(
      asSets: CampaignProductSetEditor.needsSets(rules), rules: rules, eventId: 'ev1', loaded: const {},
      write: (e, r) async { writes++; return {}; },
    );
    expect(identical(out, rules), isTrue);
    expect(writes, 0);
    expect(CampaignProductSetEditor.previewCompact(rules, asSets: CampaignProductSetEditor.needsSets(rules)), same(rules));
  });

  test('a large rule converts every rule with lists; brands-only rule stays inline', () async {
    final big = List.generate(600, (i) => '${6221155000000 + i}');
    final rules = [
      rule('big', barcodes: big),
      rule('small', names: ['كنور مكعبات']),
      PromotionalRuleItem.fromMap({'id': 'brands', 'ruleTitle': 'x', 'triggerProduct': 'x', 'rewardValue': '1',
        'requiredBrands': ['دوف']}),
    ];
    final preview = CampaignProductSetEditor.previewCompact(rules, asSets: CampaignProductSetEditor.needsSets(rules));
    expect(preview[0].isSetBacked && preview[1].isSetBacked, isTrue);
    expect(preview[0].toMap().containsKey('selectedBarcodes'), isFalse);
    expect(preview[2].isSetBacked, isFalse);

    List<Map<String, dynamic>>? sent;
    final out = await CampaignProductSetEditor.prepareForSave(
      asSets: CampaignProductSetEditor.needsSets(rules), rules: rules, eventId: 'ev9', loaded: const {},
      write: (eventId, r) async {
        sent = r;
        return {
          'setVersion': 'ps2',
          'summaries': {for (final x in r) x['id']: {'productSetVersion': 'ps2', 'productSetCount': 1, 'productSetHash': 'z'}},
        };
      },
    );
    expect(sent!.map((r) => r['id']), ['big', 'small']);
    expect((sent!.first['selectedBarcodes'] as List).length, 600);
    expect(out[0].productSet!.version, 'ps2');
    expect(out[0].productSet!.eventId, 'ev9');
    expect(out[1].productSet!.version, 'ps2');
    expect(out[2].isSetBacked, isFalse);
  });

  test('load lists from the product docs, then an unchanged rule keeps its version', () async {
    final db = FakeFirebaseFirestore();
    final products = db.collection('events').doc('ev1').collection('products');
    await products.doc('_meta_ps1').set({'kind': 'meta', 'complete': true, 'setVersion': 'ps1'});
    await products.doc('ps1_b_1').set({'kind': 'barcode', 'barcode': '6221155000001', 'ruleIds': ['a', 'b'], 'setVersion': 'ps1'});
    await products.doc('ps1_n_1').set({'kind': 'name', 'name': 'كنور مكعبات', 'ruleIds': ['a'], 'setVersion': 'ps1'});
    await products.doc('ps0_b_1').set({'kind': 'barcode', 'barcode': '999', 'ruleIds': ['a'], 'setVersion': 'ps0'});

    final stored = [
      rule('a', barcodes: ['x'], names: ['y'], version: 'ps1'),
      rule('b', barcodes: ['x'], version: 'ps1'),
    ];
    final loadedRules = await CampaignProductSetEditor.loadLists(db, 'ev1', stored);
    expect(loadedRules[0].selectedBarcodes, ['6221155000001']);
    expect(loadedRules[0].selectedProductNames, ['كنور مكعبات']);
    expect(loadedRules[1].selectedBarcodes, ['6221155000001']);
    expect(loadedRules[1].isSetBacked, isTrue);

    final state = CampaignProductSetEditor.loadedState(loadedRules);
    var writes = 0;
    Future<Map<String, dynamic>> write(String _, List<Map<String, dynamic>> r) async {
      writes++;
      return {'summaries': {for (final x in r) x['id']: {'productSetVersion': 'ps3', 'productSetCount': 2}}};
    }

    final same = await CampaignProductSetEditor.prepareForSave(asSets: CampaignProductSetEditor.needsSets(loadedRules), rules: loadedRules, eventId: 'ev1', loaded: state, write: write);
    expect(writes, 0);
    expect(same.every((r) => r.productSet!.version == 'ps1'), isTrue);

    // Rule b edited in the dialog (a fresh rule without the summary).
    final edited = [loadedRules[0], rule('b', barcodes: ['6221155000001', '6221155000002'])];
    final out = await CampaignProductSetEditor.prepareForSave(asSets: CampaignProductSetEditor.needsSets(edited), rules: edited, eventId: 'ev1', loaded: state, write: write);
    expect(writes, 1);
    expect(out[0].productSet!.version, 'ps1');
    expect(out[1].productSet!.version, 'ps3');
  });

  test('TAG-391: a set saved with 40 brand words of 50 is written again, once', () async {
    PromotionalRuleItem big(int brands, List<String> hints) => PromotionalRuleItem.fromMap({
          'id': 'a', 'ruleTitle': 'a', 'triggerProduct': 'a', 'rewardValue': '1',
          'productSetVersion': 'ps1', 'productSetCount': brands, 'productSetHash': 'h', 'productSetBrandHints': hints,
          'selectedProductNames': [for (var i = 0; i < brands; i++) 'براند$i شامبو'],
        }, eventId: 'ev1');
    Future<int> writesFor(PromotionalRuleItem r) async {
      var writes = 0;
      final loaded = r.copyWith(selectedProductNames: r.selectedProductNames);
      await CampaignProductSetEditor.prepareForSave(
        asSets: true, rules: [loaded], eventId: 'ev1', loaded: CampaignProductSetEditor.loadedState([loaded]),
        write: (_, list) async {
          writes++;
          return {'summaries': {for (final x in list) x['id']: {'productSetVersion': 'ps2', 'productSetCount': 50}}};
        },
      );
      return writes;
    }

    List<String> words(int n) => [for (var i = 0; i < n; i++) 'براند$i'];
    expect(await writesFor(big(50, words(40))), 1);
    expect(await writesFor(big(50, words(50))), 0);
    expect(await writesFor(big(40, words(40))), 0);
  });

  test('missing or incomplete meta: load fails, never empty lists', () async {
    final db = FakeFirebaseFirestore();
    await expectLater(CampaignProductSetEditor.loadLists(db, 'ev1', [rule('a', barcodes: ['1'], version: 'ps1')]),
        throwsA(isA<CampaignProductSetLoadFailed>()));
    await db.collection('events').doc('ev1').collection('products').doc('_meta_ps1').set({'complete': false});
    await expectLater(CampaignProductSetEditor.loadLists(db, 'ev1', [rule('a', barcodes: ['1'], version: 'ps1')]),
        throwsA(isA<CampaignProductSetLoadFailed>()));
  });
}
