import 'package:material_ui/material_ui.dart';

import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/widgets/dialogs.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/rep_label.dart';

/// TAG-239: asked before the rep app leaves a receipt that was started.
Future<bool> confirmChangeCompany(
  BuildContext context,
  AppStrings strings, {
  bool byCompany = false,
}) =>
    _confirm(
      context,
      title: byCompany ? strings.repSwitchCompanyTitle : strings.repChangeCompanyTitle,
      body: strings.repChangeCompanyBody,
      stay: strings.cancel,
      leave: byCompany ? strings.repSwitchCompany : strings.repChangeCompany,
    );

/// TAG-314: before the rep signs out. [kept] receipts stay on the phone;
/// [started]: what is on the page is lost.
Future<bool> confirmSignOut(
  BuildContext context,
  AppStrings strings, {
  required int kept,
  required bool started,
}) =>
    _confirm(
      context,
      title: strings.repSignOutTitle,
      body: [
        strings.repSignOutBody,
        if (kept > 0) strings.repSignOutKept(kept),
        if (started) strings.repChangeCompanyBody,
      ].join('\n\n'),
      stay: strings.cancel,
      leave: RepLabel.leave.or(context, strings.repSignOut),
    );

/// TAG-244: the same question when a rep link was tapped in another app.
Future<bool> confirmOpenLink(BuildContext context, AppStrings strings) =>
    _confirm(
      context,
      title: strings.repOpenLinkTitle,
      body: strings.repOpenLinkBody,
      stay: strings.repOpenLinkStay,
      leave: strings.repOpenLinkGo,
    );

Future<bool> _confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String stay,
  required String leave,
}) async {
  final yes = await showTashilDialog<bool>(
    context: context,
    builder: (_) => M3Scope(
      child: Builder(
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(stay),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(leave),
            ),
          ],
        ),
      ),
    ),
  );
  return yes ?? false;
}
