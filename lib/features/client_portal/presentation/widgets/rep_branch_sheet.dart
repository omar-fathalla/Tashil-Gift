import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/rep_label.dart';
import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/dialogs.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../company_portal/domain/portal_branch_filter.dart';

/// What the rep chose: a branch, or none ([branch] null). A null result means
/// the sheet was closed without saving.
typedef RepBranchChoice = ({PortalBranchOption? branch});

/// TAG-198: «فرعك فين؟», a bottom sheet with the campaign's branches.
///
/// [context] must be inside [M3Scope].
Future<RepBranchChoice?> showRepBranchSheet(
  BuildContext context, {
  required AppStrings strings,
  required List<PortalBranchOption> branches,
  required PortalBranchOption? selected,
}) => showModalBottomSheet<RepBranchChoice>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  useSafeArea: true,
  builder: (sheetContext) => Padding(
    padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
    child: SizedBox(
      height: MediaQuery.sizeOf(sheetContext).height * 0.7,
      child: _RepBranchSheet(strings: strings, branches: branches, selected: selected),
    ),
  ),
);

class _RepBranchSheet extends StatefulWidget {
  const _RepBranchSheet({required this.strings, required this.branches, required this.selected});

  final AppStrings strings;
  final List<PortalBranchOption> branches;
  final PortalBranchOption? selected;

  @override
  State<_RepBranchSheet> createState() => _RepBranchSheetState();
}

class _RepBranchSheetState extends State<_RepBranchSheet> {
  late PortalBranchOption? _picked = widget.selected;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final shown = [
      for (final b in widget.branches)
        if (b.matchesQuery(_query)) b,
    ];
    const side = EdgeInsets.symmetric(horizontal: TashilSpacing.xl);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: side,
          child: Text(strings.repBranchSheetTitle, style: tt.titleLarge),
        ),
        const SizedBox(height: TashilSpacing.xs),
        Padding(
          padding: side,
          child: Text(
            strings.repBranchSheetHint,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
        const SizedBox(height: TashilSpacing.md),
        Padding(
          padding: side,
          child: TextField(
            key: const ValueKey('rep_branch_search'),
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              hintText: strings.portalBranchSearch,
              prefixIcon: const Icon(Icons.search_rounded),
            ),
          ),
        ),
        const SizedBox(height: TashilSpacing.sm),
        Expanded(
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(TashilSpacing.xl),
                  child: Text(strings.portalBranchNoResults, textAlign: TextAlign.center),
                )
              : RadioGroup<PortalBranchOption>(
                  groupValue: _picked,
                  onChanged: (b) => setState(() => _picked = b),
                  child: ListView.builder(
                    itemCount: shown.length,
                    itemBuilder: (_, i) {
                      final b = shown[i];
                      return RadioListTile<PortalBranchOption>(
                        value: b,
                        title: Text(b.name),
                        // Two branches can share a name; the code tells them apart.
                        subtitle: b.code.isEmpty ? null : Text(strings.portalBranchCode(b.code)),
                        selected: b == _picked,
                        selectedTileColor: cs.secondaryContainer,
                      );
                    },
                  ),
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(TashilSpacing.lg),
          child: OverflowBar(
            alignment: MainAxisAlignment.end,
            overflowAlignment: OverflowBarAlignment.end,
            spacing: TashilSpacing.sm,
            children: [
              if (widget.selected != null)
                TextButton(
                  key: const ValueKey('rep_branch_clear'),
                  onPressed: () => Navigator.pop<RepBranchChoice>(context, (branch: null)),
                  child: Text(strings.repBranchClear),
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(strings.cancel),
              ),
              FilledButton(
                key: const ValueKey('rep_branch_save'),
                onPressed: _picked == null
                    ? null
                    : () => Navigator.pop<RepBranchChoice>(context, (branch: _picked)),
                child: Text(strings.save),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// TAG-198: the receipt is certainly from another branch than the rep's.
///
/// Information only: the caller opens the game however this closes. True when
/// the rep asked to make the receipt's branch their own.
Future<bool> showRepBranchMismatchDialog(
  BuildContext context, {
  required AppStrings strings,
  required PortalBranchOption mine,
  required List<PortalBranchOption> receipt,
}) async {
  final names = [for (final b in receipt) b.name];
  final change = await showTashilDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (dialogCtx) => M3Scope(
      child: AlertDialog(
        icon: const Icon(Icons.storefront_rounded),
        title: Text(strings.repBranchMismatchTitle(names)),
        scrollable: true,
        content: Text(strings.repBranchMismatchBody(mine.name, names)),
        actions: [
          // With two receipt branches there is no single one to switch to.
          if (receipt.length == 1)
            TextButton(
              key: const ValueKey('rep_branch_change'),
              onPressed: () => Navigator.pop(dialogCtx, true),
              child: Text(RepLabel.changeMyBranch.or(dialogCtx, strings.repBranchChange)),
            ),
          FilledButton(
            key: const ValueKey('rep_branch_continue'),
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(strings.repBranchContinue),
          ),
        ],
      ),
    ),
  );
  return change ?? false;
}
