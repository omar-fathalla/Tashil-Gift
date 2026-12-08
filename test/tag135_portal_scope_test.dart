import 'package:al_mraay/features/company_portal/domain/portal_scope.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-135: in /ep/ the portal queries only the locked campaign on the server.
void main() {
  late FakeFirebaseFirestore db;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('events').doc('A').set({'companySlug': 'acme'});
    await db.collection('events').doc('B').set({'companySlug': 'acme'});
    await db.collection('events').doc('X').set({'companySlug': 'other'});
    await db.collection('receipts_transactions').doc('rA').set({'companySlug': 'acme', 'campaignId': 'A'});
    await db.collection('receipts_transactions').doc('rB').set({'companySlug': 'acme', 'campaignId': 'B'});
  });

  test('lockedId trims and treats empty as not locked', () {
    expect(PortalScope.lockedId(null), isNull);
    expect(PortalScope.lockedId('  '), isNull);
    expect(PortalScope.lockedId(' A '), 'A');
  });

  test('events: the whole company when not locked, one campaign when locked', () async {
    final all = await PortalScope.events(db, 'acme').get();
    expect(all.docs.map((d) => d.id).toSet(), {'A', 'B'});
    final locked = await PortalScope.events(db, 'acme', lockedEventId: 'A').get();
    expect(locked.docs.map((d) => d.id).toList(), ['A']);
    final empty = await PortalScope.events(db, 'acme', lockedEventId: '').get();
    expect(empty.docs.length, 2);
  });

  test('byCampaign adds campaignId only when locked', () async {
    final base = db.collection('receipts_transactions').where('companySlug', isEqualTo: 'acme');
    final all = await PortalScope.byCampaign(base).get();
    expect(all.docs.map((d) => d.id).toSet(), {'rA', 'rB'});
    final locked = await PortalScope.byCampaign(base, lockedEventId: 'B').get();
    expect(locked.docs.map((d) => d.id).toList(), ['rB']);
  });
}
