import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/features/admin/domain/campaign_edit_save.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

// TAG-38: the campaign edit is saved by the saveCampaignEdit callable. The
// server port of the stock merge must agree with the app's merge on the same
// cases (functions/test/tag38_campaign_edit_save.test.js reads this file too).

AllocatedPrize _row(int alloc, int rem, {String branch = 'b1'}) =>
    AllocatedPrize(giftId: 'g1', name: 'هدية', allocatedQuantity: alloc, remainingQuantity: rem, branchId: branch);

EventModel _campaign({List<AllocatedPrize>? prizes, String title = 'w', DateTime? start, int stockRev = 0}) => EventModel(
      id: 'E1',
      eventName: 'حملة',
      targetCompany: 'c',
      companySlug: 'c',
      minimumSpend: 100,
      requiredProducts: const ['a'],
      welcomeTitle: title,
      startDate: start ?? DateTime(2026, 11, 1),
      endDate: DateTime(2026, 12, 1),
      allocatedPrizes: prizes ?? [_row(10, 10)],
      stockRev: stockRev,
    );

void main() {
  group('parity fixture', () {
    final cases = (jsonDecode(File('test/fixtures/campaign_edit_merge_cases.json').readAsStringSync()) as List)
        .cast<Map<String, dynamic>>();
    for (final c in cases) {
      test(c['name'] as String, () {
        List<AllocatedPrize> rows(String k) =>
            [for (final m in c[k] as List) AllocatedPrize.fromMap(Map<String, dynamic>.from(m as Map))];
        List<Map<String, dynamic>>? run() => CampaignEditSave.mergeAllocationsForEdit(
              opened: rows('opened'),
              draft: rows('draft'),
              currentRaw: [for (final m in c['current'] as List) Map<String, dynamic>.from(m as Map)],
            );
        if (c['rejected'] != null) {
          expect(run, throwsA(isA<CampaignEditRejected>().having((e) => e.message, 'message', c['rejected'])));
        } else {
          expect(jsonDecode(jsonEncode(run())), c['expected']);
        }
      });
    }
  });

  group('request', () {
    test('sends only changed editor fields, dates as ms, both stock lists and stockRev', () {
      final opened = _campaign(stockRev: 7);
      final draft = _campaign(title: 'جديد', start: DateTime(2026, 11, 5), prizes: [_row(12, 10)], stockRev: 7);
      final req = CampaignEditSave.buildRequest(draft: draft, opened: opened, saveToken: 'tok');
      expect(req['eventId'], 'E1');
      final fields = req['fields'] as Map;
      expect(fields.keys.toSet(), {'welcomeTitle', 'startDate'});
      expect(fields['startDate'], DateTime(2026, 11, 5).millisecondsSinceEpoch);
      expect(fields.containsKey('allocatedPrizes'), isFalse);
      expect((req['draftPrizes'] as List).single['allocatedQuantity'], 12);
      expect((req['openedPrizes'] as List).single['allocatedQuantity'], 10);
      expect(req['openedStockRev'], 7);
      expect(req['saveToken'], 'tok');
      expect(() => jsonEncode(req), returnsNormally, reason: 'callable payload must be plain JSON');
    });

    test('server refusals become CampaignEditRejected; other errors do not', () {
      expect(CampaignEditSave.rejectionFrom('failed-precondition', 'أرصدة اتعدلت')!.message, 'أرصدة اتعدلت');
      expect(CampaignEditSave.rejectionFrom('permission-denied', null)!.message, isNotEmpty);
      expect(CampaignEditSave.rejectionFrom('unavailable', 'x'), isNull);
      expect(CampaignEditSave.rejectionFrom('deadline-exceeded', 'x'), isNull);
    });

    test('stockRev is read from the stored campaign', () {
      final e = EventModel.fromFirestoreMap('E9', {'eventName': 'x', 'stockRev': 5});
      expect(e.stockRev, 5);
      expect(e.toFirestore().containsKey('stockRev'), isFalse, reason: 'only the server writes stockRev');
    });
  });
}
