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

  /// Adds `campaignId == lockedEventId` when the session is locked.
  static Query<Map<String, dynamic>> byCampaign(
    Query<Map<String, dynamic>> query, {
    String? lockedEventId,
  }) {
    final id = lockedId(lockedEventId);
    return id == null ? query : query.where('campaignId', isEqualTo: id);
  }
}
