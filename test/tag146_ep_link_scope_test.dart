import 'package:al_mraay/features/company_portal/domain/portal_scope.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-146: `/ep/<eventId>` opens the portal with an empty route slug, so the
/// shell must query `events` by the portal session's company, never unfiltered.
void main() {
  late FakeFirebaseFirestore db;

  setUp(() async {
    db = FakeFirebaseFirestore();
    await db.collection('events').doc('A').set({'companySlug': 'acme'});
    await db.collection('events').doc('B').set({'companySlug': 'acme'});
    await db.collection('events').doc('X').set({'companySlug': 'other'});
  });

  Future<Set<String>> ids(dynamic q) async =>
      ((await q.get()).docs as List).map((d) => d.id as String).toSet();

  test('effectiveSlug: route first, else the session (trimmed, lowercase)', () {
    expect(PortalScope.effectiveSlug(' Acme ', 'other'), 'acme');
    expect(PortalScope.effectiveSlug('', ' ACME '), 'acme');
    expect(PortalScope.effectiveSlug('  ', null), '');
  });

  test('/ep/ with a general ops session: the company campaigns only', () async {
    final q = PortalScope.portalEvents(db, routeSlug: '', hasPortalSession: true, sessionSlug: 'acme');
    expect(q, isNotNull);
    expect(await ids(q), {'A', 'B'});
  });

  test('/ep/ with a campaign user: the locked campaign only', () async {
    final q = PortalScope.portalEvents(
      db,
      routeSlug: '',
      hasPortalSession: true,
      sessionSlug: 'acme',
      lockedEventId: 'A',
    );
    expect(await ids(q), {'A'});
  });

  test('a portal session without a company slug never gets an unfiltered query', () {
    expect(PortalScope.portalEvents(db, routeSlug: '', hasPortalSession: true, sessionSlug: ''), isNull);
    expect(PortalScope.portalEvents(db, routeSlug: '', hasPortalSession: true), isNull);
  });

  test('admin without a portal session: unfiltered, as before', () async {
    final q = PortalScope.portalEvents(db, routeSlug: '', hasPortalSession: false, sessionSlug: 'acme');
    expect(await ids(q), {'A', 'B', 'X'});
  });

  test('/ops/<slug> and /portal/<slug>: the route slug, as before', () async {
    final q = PortalScope.portalEvents(db, routeSlug: 'acme', hasPortalSession: true, sessionSlug: 'other');
    expect(await ids(q), {'A', 'B'});
    final admin = PortalScope.portalEvents(db, routeSlug: 'acme', hasPortalSession: false);
    expect(await ids(admin), {'A', 'B'});
  });
}
