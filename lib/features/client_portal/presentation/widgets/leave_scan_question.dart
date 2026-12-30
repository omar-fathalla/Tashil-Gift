import 'package:material_ui/material_ui.dart';

import '../../../../core/design/m3_scope.dart';
import '../../../../core/localization/app_strings.dart';

/// TAG-243: the Android back button while a receipt is read or saved. Part of
/// the page and not a route, so a result that opens meanwhile covers it and it
/// goes away with the scan.
class LeaveScanQuestion extends StatelessWidget {
  const LeaveScanQuestion({
    super.key,
    required this.strings,
    required this.onStay,
    required this.onLeave,
  });

  final AppStrings strings;
  final VoidCallback onStay;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) => M3Scope(
    child: Builder(
      builder: (context) => Stack(
        children: [
          ModalBarrier(
            color: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.32),
            onDismiss: onStay,
          ),
          AlertDialog(
            title: Text(strings.repLeaveScanTitle),
            content: Text(strings.repLeaveScanBody),
            actions: [
              TextButton(
                onPressed: onLeave,
                child: Text(strings.repLeaveScanLeave),
              ),
              TextButton(
                autofocus: true,
                onPressed: onStay,
                child: Text(strings.repLeaveScanStay),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}
