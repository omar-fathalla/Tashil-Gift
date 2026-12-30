import 'package:flutter/material.dart';

import '../../../core/deferred/deferred_page.dart';
import '../../../core/deferred/deferred_part.dart';
import '../../../core/theme/admin_theme.dart';
import 'admin_dashboard_screen.dart' deferred as dashboard;

final DeferredPart adminDashboardPart =
    DeferredPart('admin', () => dashboard.loadLibrary());

/// The admin dashboard, downloaded only when it is opened (TAG-250). Code that
/// a rep link can reach must use this, never [admin_dashboard_screen.dart].
class AdminDashboardPage extends StatelessWidget {
  const AdminDashboardPage({super.key});

  @override
  Widget build(BuildContext context) => AdminTheme(
        child: DeferredPage(
          part: adminDashboardPart,
          builder: (_) => dashboard.AdminDashboardScreen(),
        ),
      );
}
