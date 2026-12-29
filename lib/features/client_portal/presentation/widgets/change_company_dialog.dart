import 'package:material_ui/material_ui.dart';

import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/widgets/dialogs.dart';
import '../../../../core/localization/app_strings.dart';

/// TAG-239: asked before the rep app leaves a receipt that was started.
Future<bool> confirmChangeCompany(
  BuildContext context,
  AppStrings strings,
) async {
  final yes = await showTashilDialog<bool>(
    context: context,
    builder: (_) => M3Scope(
      child: Builder(
        builder: (c) => AlertDialog(
          title: Text(strings.repChangeCompanyTitle),
          content: Text(strings.repChangeCompanyBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(strings.cancel),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(strings.repChangeCompany),
            ),
          ],
        ),
      ),
    ),
  );
  return yes ?? false;
}
