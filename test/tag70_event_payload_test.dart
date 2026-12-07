import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';

/// TAG-70: campaign agency login fields are written by the
/// setPortalCredentials callable only, never by the editor payloads.
void main() {
  test('toFirestore / toEditFirestore carry no portal credential field', () {
    final stored = EventModel.fromFirestoreMap('e1', {
      'eventName': 'Old',
      'targetCompany': 'Acme',
      'companySlug': 'acme',
      'minimumSpend': 100,
      'hasCustomAgencyCredentials': true,
      'customAgencyUsername': 'camp',
      'customAgencyPassword': 'Leaked#123456',
      'customAgencyCredentialVersion': 3,
    });
    // still readable for display
    expect(stored.hasCustomAgencyCredentials, isTrue);
    expect(stored.customAgencyCredentialVersion, 3);

    final draft = EventModel.fromFirestoreMap('e1', {
      'eventName': 'New',
      'targetCompany': 'Acme',
      'companySlug': 'acme',
      'minimumSpend': 120,
    });
    final create = stored.toFirestore();
    final edit = draft.toEditFirestore(existing: stored, updatedBy: 'admin-1');
    for (final key in EventModel.portalCredentialFields) {
      expect(create.containsKey(key), isFalse, reason: 'create $key');
      expect(edit.containsKey(key), isFalse, reason: 'edit $key');
      expect(EventModel.campaignEditorOwnedFields.contains(key), isFalse, reason: 'owned $key');
    }
    expect(edit['eventName'], 'New');
  });
}
