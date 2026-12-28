import 'package:flutter/material.dart';

import '../../../core/deferred/deferred_page.dart';
import '../../../core/deferred/deferred_part.dart';
import 'company_manager_portal_screen.dart' deferred as portal;

final DeferredPart companyPortalPart =
    DeferredPart('portal', () => portal.loadLibrary());

/// The brand and operations portal, downloaded only when it is opened
/// (TAG-250). Same parameters as the screen it opens.
class CompanyPortalPage extends StatelessWidget {
  const CompanyPortalPage({
    super.key,
    required this.companySlug,
    this.initialEventId,
    this.isAgencyOpsMode = false,
    this.requirePortalAuth = false,
  });

  final String companySlug;
  final String? initialEventId;
  final bool isAgencyOpsMode;
  final bool requirePortalAuth;

  @override
  Widget build(BuildContext context) => DeferredPage(
        part: companyPortalPart,
        builder: (_) => portal.CompanyManagerPortalScreen(
          companySlug: companySlug,
          initialEventId: initialEventId,
          isAgencyOpsMode: isAgencyOpsMode,
          requirePortalAuth: requirePortalAuth,
        ),
      );
}
