import 'package:cloud_firestore/cloud_firestore.dart';

/// TAG-135: queries of the company portal, scoped to one campaign when the
/// session is locked to it (`/ep/<eventId>`).
///
/// A campaign user's token carries `lockedEventId`, and once the rules switch
/// `rules_switches/ep_lock` is on, Firestore refuses any query that could
/// return another campaign's documents. So in `/ep/` every query filters by
/// the campaign on the server (document id for `events`, `campaignId` for the
/// rest), not only on the phone.
class PortalScope {
  const PortalScope._();

  /// The locked campaign id, or null when the session isn't locked.
  static String? lockedId(String? lockedEventId) {
    final id = lockedEventId?.trim() ?? '';
    return id.isEmpty ? null : id;
  }

  /// `events` of [companySlug]; only the locked campaign when [lockedEventId] is set.
  static Query<Map<String, dynamic>> events(
    FirebaseFirestore db,
    String companySlug, {
    String? lockedEventId,
  }) {
    Query<Map<String, dynamic>> q = db.collection('events').where('companySlug', isEqualTo: companySlug);
    final id = lockedId(lockedEventId);
    if (id != null) q = q.where(FieldPath.documentId, isEqualTo: id);
    return q;
  }

  /// TAG-260: receipts of [companySlug], narrowed to [campaignId] when given.
  ///
  /// Firestore shares one download between identical queries only, and the
  /// order of the filters is part of a query. Every portal screen builds its
  /// receipts query here, so the same receipts are not downloaded twice.
  /// Stored slugs are trimmed lowercase, as in [effectiveSlug].
  static Query<Map<String, dynamic>> receipts(
    FirebaseFirestore db,
    String companySlug, {
    String? campaignId,
  }) =>
      byCampaign(
        db.collection('receipts_transactions').where('companySlug', isEqualTo: companySlug.trim().toLowerCase()),
        lockedEventId: campaignId,
      );

  /// TAG-146: the company the portal reads. The route slug first; `/ep/<id>`
  /// has none, so the signed-in portal session's slug (lowercase from the
  /// server token) is used.
  static String effectiveSlug(String routeSlug, String? sessionSlug) {
    final route = routeSlug.trim().toLowerCase();
    if (route.isNotEmpty) return route;
    return (sessionSlug ?? '').trim().toLowerCase();
  }

  /// TAG-146: the portal shell's `events` query.
  ///
  /// With a company slug (route or session) it is [events]. Without one, only
  /// an admin (no portal session) reads `events` unfiltered; a portal session
  /// with no slug gets null, because the rules refuse an unfiltered list for
  /// partners and that must not be retried as one.
  static Query<Map<String, dynamic>>? portalEvents(
    FirebaseFirestore db, {
    required String routeSlug,
    required bool hasPortalSession,
    String? sessionSlug,
    String? lockedEventId,
  }) {
    final slug = effectiveSlug(routeSlug, hasPortalSession ? sessionSlug : null);
    if (slug.isNotEmpty) return events(db, slug, lockedEventId: lockedEventId);
    if (hasPortalSession) return null;
    return db.collection('events');
  }

  /// Adds `campaignId == lockedEventId` when the session is locked.
  static Query<Map<String, dynamic>> byCampaign(
    Query<Map<String, dynamic>> query, {
    String? lockedEventId,
  }) {
    final id = lockedId(lockedEventId);
    return id == null ? query : query.where('campaignId', isEqualTo: id);
  }
}
