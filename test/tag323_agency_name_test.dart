// TAG-323: the agency's name on a campaign: optional, 80 characters.
import 'package:al_mraay/features/admin/domain/campaign_edit_save.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

EventModel campaign([String agency = '']) =>
    EventModel(id: 'e1', eventName: 'مهرجان', targetCompany: 'شركة', minimumSpend: 350, agencyName: agency);

void main() {
  test('an old campaign has none; a stored one is read back, and always written so it can be cleared', () {
    expect(EventModel.fromFirestoreMap('e1', {'eventName': 'x'}).agencyName, '');
    expect(EventModel.fromFirestoreMap('e1', {'agencyName': 5}).agencyName, '');
    expect(EventModel.fromFirestoreMap('e1', campaign('وكالة النجوم').toFirestore()).agencyName, 'وكالة النجوم');
    expect(campaign().toFirestore(), containsPair('agencyName', ''));
    expect(campaign('وكالة').copyWith(eventName: 'y').agencyName, 'وكالة');
  });

  test('empty, 80 and 81 characters, counted after the spaces like the server', () {
    expect(EventModel.isAgencyNameTooLong(null), isFalse);
    expect(EventModel.isAgencyNameTooLong(''), isFalse);
    expect(EventModel.isAgencyNameTooLong('  ${'ن' * 80}  '), isFalse);
    expect(EventModel.isAgencyNameTooLong('ن' * 81), isTrue);
    expect(EventModel.cleanAgencyName('  وكالة \n  النجوم '), 'وكالة النجوم');
  });

  test('an edit sends it only when it changed, including a clear', () {
    Map<String, dynamic> fields(EventModel draft) => Map<String, dynamic>.from(
        CampaignEditSave.buildRequest(draft: draft, opened: campaign('وكالة'), saveToken: 't')['fields'] as Map);
    expect(fields(campaign('وكالة').copyWith(eventName: 'اسم')).keys, isNot(contains('agencyName')));
    expect(fields(campaign('وكالة').copyWith(agencyName: ''))['agencyName'], '');
  });
}
