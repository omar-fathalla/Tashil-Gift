import 'package:flutter/foundation.dart';

import '../../features/admin/presentation/admin_dashboard_page.dart';
import '../../features/company_portal/presentation/company_portal_page.dart';
import '../services/anonymous_session_policy.dart' show entryRouteRoot;
import 'deferred_part.dart';

const Set<String> _repRoots = {
  'c', 'client', 'promoter', 'submit', 'event', 'e', //
};
const Set<String> _portalRoots = {
  'portal', 'p', 'brand', 'company', //
  'ops', 'agency', 'operations', //
  'ep', 'event-portal', //
};

/// The code the page at [uri] needs besides main.dart.js. Null on rep links:
/// they must not download the admin or portal code (TAG-250). Everything else
/// is the admin entry, like the default route.
DeferredPart? entryPartFor(Uri uri) {
  final root = entryRouteRoot(uri);
  if (_repRoots.contains(root)) return null;
  return _portalRoots.contains(root) ? companyPortalPart : adminDashboardPart;
}

/// Starts that download without waiting. A failure is handled by the page,
/// which asks for the same part again.
void preloadEntryPart(Uri uri) {
  entryPartFor(uri)?.load().catchError((Object e) {
    debugPrint('[preloadEntryPart] $e');
  });
}
