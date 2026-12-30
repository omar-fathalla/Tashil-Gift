// TAG-309: the 500 limit counts items, not names + barcodes. Extra spellings
// of an item no longer turn a campaign set-backed; the size guards still do.
import 'dart:io';

import 'package:al_mraay/core/services/reading_product_names.dart';
import 'package:al_mraay/core/utils/firestore_doc_size.dart';
import 'package:al_mraay/features/admin/data/campaign_content_repository.dart';
import 'package:al_mraay/features/admin/domain/campaign_doc_size.dart';
import 'package:al_mraay/features/admin/domain/campaign_product_set_editor.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

typedef Editor = CampaignProductSetEditor;

String code(int i) => '${6221155000000 + i}';

/// [lines] entries over [items] barcodes: the first ones carry the correct
/// names, the rest are spellings.
PromotionalRuleItem rule(int items, int lines, {String id = 'r', String pad = ''}) => PromotionalRuleItem.fromMap({
      'id': id, 'ruleTitle': id, 'triggerProduct': id, 'rewardValue': '1',
      'selectedBarcodes': [for (var i = 0; i < lines; i++) code(i % items)],
      'selectedProductNames': [for (var i = 0; i < lines; i++) i < items ? 'صنف رقم $i$pad' : 'كتابة $i$pad'],
    });

/// Lists as the open editor holds them; a stored rule drops blank entries when
/// it is read, so its lists then no longer line up.
PromotionalRuleItem lists(List<String> barcodes, List<String> names) =>
    rule(1, 1).copyWith(selectedBarcodes: barcodes, selectedProductNames: names);

void main() {
  test('109 items on 249 lines take 50 more spellings and stay inline', () {
    final r = rule(109, 299);
    expect(Editor.itemCount(r), 598);
    expect(Editor.limitCount(r), 109);
    expect(Editor.needsSets([r]), isFalse);
    expect(Editor.previewCompact([r], asSets: false).single, same(r));
    final reading = ReadingProductNames.of(const [], [r]);
    expect(reading.forReading, [for (var i = 0; i < 109; i++) 'صنف رقم $i']);
  });

  test('items: a barcode once, a name with a blank barcode once', () {
    expect(Editor.limitCount(lists(['1', '1 ', '', '2'], ['أ', 'ب', 'ج', 'د'])), 3);
  });

  test('lists that do not line up count every entry, as before', () {
    expect(Editor.limitCount(lists(['1', '1', '2'], ['أ'])), 4);
    expect(Editor.limitCount(lists(['1', '1'], ['أ', ' '])), 4);
    expect(Editor.limitCount(lists(List.filled(600, '1'), const [])), 600);
  });

  test('limits: 499 items inline, 500 a set; 2000 names a set', () {
    expect(Editor.needsSets([rule(499, 499)]), isFalse);
    expect(Editor.needsSets([rule(500, 500)]), isTrue);
    expect(Editor.needsSets([rule(100, 1999)]), isFalse);
    expect(Editor.needsSets([rule(100, 2000)]), isTrue);
  });

  test('300 KiB of lists over all rules is a set, whatever each rule holds', () {
    final pad = 'x' * 200;
    final one = rule(100, 600, id: 'a', pad: pad);
    expect(Editor.needsSets([one]), isFalse);
    expect(Editor.needsSets([one, rule(100, 600, id: 'b', pad: pad), rule(100, 600, id: 'c', pad: pad)]), isTrue);
  });

  test('a set-backed rule keeps the whole campaign as sets', () {
    final set = PromotionalRuleItem.fromMap({
      'id': 's', 'ruleTitle': 's', 'triggerProduct': 's', 'rewardValue': '1',
      'productSetVersion': 'ps1', 'productSetCount': 2, 'productSetHash': 'h',
    }, eventId: 'ev1');
    final rules = [set, rule(3, 5)];
    expect(Editor.needsSets(rules), isTrue);
    final preview = Editor.previewCompact(rules, asSets: true);
    expect(preview.every((r) => r.isSetBacked), isTrue);
    // The summary still counts barcodes + names, like the server's.
    expect(preview[1].productSet!.count, 10);
  });

  test('other large fields never turn small rules into sets', () {
    final r = rule(109, 299);
    final payload = {
      'promotionalRules': [r.toMap()],
      'termsText': 'x' * (FirestoreDocSize.warnBytes - 40 * 1024),
    };
    expect(CampaignDocSize.of('ev1', payload).level, CampaignSizeLevel.ok);
    expect(Editor.needsSets([r]), isFalse);
  });

  test('a large inline campaign keeps every line; its product list moves to content', () {
    final r = rule(400, 1900, pad: ' ${'ب' * 62}');
    expect(Editor.needsSets([r]), isFalse);
    expect(CampaignContentRepository.fitsInline(r.selectedProductNames, ''), isFalse);
    final back = PromotionalRuleItem.fromMap(r.toMap(), eventId: 'ev1');
    expect(back.isSetBacked, isFalse);
    expect(back.selectedBarcodes, r.selectedBarcodes);
    expect(back.selectedProductNames, r.selectedProductNames);
  });

  test('the save decides once and passes the answer on', () {
    final src = File('lib/features/admin/presentation/create_event_screen.dart').readAsStringSync();
    expect('CampaignProductSetEditor.needsSets('.allMatches(src).length, 1);
    expect('asSets: asSets'.allMatches(src).length, 2);
  });
}
