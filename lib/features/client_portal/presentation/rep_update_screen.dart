import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/design/m3_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/dialogs.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../domain/rep_app_update.dart';
import 'rep_sign_in_screen.dart' show RepMessage;
import 'widgets/rep_app_page.dart';

/// False when the phone could not open the store.
Future<bool> openRepAppStore() async {
  try {
    return await launchUrl(
      repAppStoreUrl,
      mode: LaunchMode.externalApplication,
    );
  } catch (_) {
    return false;
  }
}

/// TAG-245: this version may not be used any more. The only way on is the store.
class RepUpdateScreen extends ConsumerStatefulWidget {
  const RepUpdateScreen({super.key, this.openStore = openRepAppStore});

  final Future<bool> Function() openStore;

  @override
  ConsumerState<RepUpdateScreen> createState() => _RepUpdateScreenState();
}

class _RepUpdateScreenState extends ConsumerState<RepUpdateScreen> {
  bool _failed = false;

  Future<void> _update() async {
    final opened = await widget.openStore();
    if (mounted) setState(() => _failed = !opened);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    return RepAppPage(
      body: strings.repUpdateNeeded,
      children: [
        Semantics(
          identifier: E2eIds.repUpdate,
          child: FilledButton(
            key: const ValueKey(E2eIds.repUpdate),
            style: RepAppPage.wideButton,
            onPressed: _update,
            child: Text(strings.repUpdateNow),
          ),
        ),
        if (_failed) ...[
          const SizedBox(height: TashilSpacing.lg),
          RepMessage(strings.repUpdateNoStore),
        ],
      ],
    );
  }
}

/// TAG-245: a newer version is out, and this one still works. True: open the
/// store.
Future<bool> offerRepAppUpdate(BuildContext context, AppStrings strings) async {
  final yes = await showTashilDialog<bool>(
    context: context,
    builder: (_) => M3Scope(
      child: Builder(
        builder: (c) => AlertDialog(
          title: Text(strings.repUpdateOfferTitle),
          content: Text(strings.repUpdateOfferBody),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(strings.repUpdateLater),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(strings.repUpdateNow),
            ),
          ],
        ),
      ),
    ),
  );
  return yes ?? false;
}
