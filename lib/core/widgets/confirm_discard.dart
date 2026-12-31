import 'package:material_ui/material_ui.dart';

import '../design/m3_scope.dart';
import '../design/widgets/dialogs.dart';
import '../localization/app_strings.dart';

/// Asks before changes that were not saved are lost. True: lose them.
Future<bool> confirmDiscardChanges(BuildContext context, AppStrings strings) async {
  final leave = await showTashilDialog<bool>(
    context: context,
    // The context may be above the scope of the page.
    builder: (c) => M3Scope(
      child: AlertDialog(
        title: Text(strings.accountUnsavedTitle),
        content: Text(strings.accountUnsavedBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(strings.accountKeepEditing),
          ),
          TextButton(
            onPressed: () => Navigator.pop(c, true),
            child: Text(strings.accountDiscard),
          ),
        ],
      ),
    ),
  );
  return leave ?? false;
}
