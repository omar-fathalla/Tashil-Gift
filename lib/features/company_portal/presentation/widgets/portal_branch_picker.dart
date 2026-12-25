import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../domain/portal_branch_filter.dart';

/// What the picker returned: a branch, or all of them ([branch] null).
/// Null from [showPortalBranchPicker] means it was closed with no choice.
typedef PortalBranchChoice = ({PortalBranchOption? branch});

/// TAG-193: the brand portal's branch picker; a dialog on wide screens, a
/// bottom sheet on phones.
Future<PortalBranchChoice?> showPortalBranchPicker(
  BuildContext context, {
  required AppStrings strings,
  required List<PortalBranchOption> branches,
  required PortalBranchOption? selected,
}) {
  final direction = strings.isAr ? TextDirection.rtl : TextDirection.ltr;
  final list = PortalBranchPicker(strings: strings, branches: branches, selected: selected);
  if (MediaQuery.sizeOf(context).width < 600) {
    return showModalBottomSheet<PortalBranchChoice>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      useSafeArea: true,
      builder: (sheetContext) => Directionality(
        textDirection: direction,
        child: Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(sheetContext).bottom),
          child: SizedBox(height: MediaQuery.sizeOf(sheetContext).height * 0.7, child: list),
        ),
      ),
    );
  }
  return showDialog<PortalBranchChoice>(
    context: context,
    builder: (_) => Directionality(
      textDirection: direction,
      child: Dialog(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480, maxHeight: 560),
            child: list,
          ),
        ),
      ),
    ),
  );
}

class PortalBranchPicker extends StatefulWidget {
  const PortalBranchPicker({super.key, required this.strings, required this.branches, required this.selected});

  final AppStrings strings;
  final List<PortalBranchOption> branches;
  final PortalBranchOption? selected;

  @override
  State<PortalBranchPicker> createState() => _PortalBranchPickerState();
}

class _PortalBranchPickerState extends State<PortalBranchPicker> {
  String _query = '';
  bool _chosen = false;

  @override
  Widget build(BuildContext context) {
    final strings = widget.strings;
    final selected = widget.selected;
    final q = _query.trim();
    final shown = [
      for (final b in widget.branches)
        if (b.matchesQuery(q)) b,
    ];
    // Only the first choice closes the picker; a second tap while it closes
    // would pop the portal under it.
    void choose(PortalBranchOption? b) {
      if (_chosen || !mounted || ModalRoute.of(context)?.isCurrent != true) return;
      _chosen = true;
      Navigator.of(context).pop((branch: b));
    }

    Widget tile({required String title, String? subtitle, required bool isSelected, required VoidCallback onTap}) {
      final scheme = Theme.of(context).colorScheme;
      return ListTile(
        title: Text(title),
        subtitle: subtitle == null ? null : Text(subtitle),
        selected: isSelected,
        selectedColor: scheme.onSecondaryContainer,
        selectedTileColor: scheme.secondaryContainer,
        trailing: isSelected ? const Icon(Icons.check_rounded) : null,
        contentPadding: const EdgeInsets.symmetric(horizontal: 24),
        onTap: onTap,
      );
    }

    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(strings.portalBranchPick, style: Theme.of(context).textTheme.titleLarge),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
            child: Text(strings.portalBranchPickHint, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: TextField(
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                hintText: strings.portalBranchSearch,
                prefixIcon: const Icon(Icons.search_rounded),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              children: [
                if (q.isEmpty)
                  tile(
                    title: strings.portalBranchAll,
                    isSelected: selected == null,
                    onTap: () => choose(null),
                  ),
                for (final b in shown)
                  tile(
                    title: b.name,
                    // Two branches can share a name; the code tells them apart.
                    subtitle: b.code.isEmpty ? null : strings.portalBranchCode(b.code),
                    isSelected: selected != null && b.isSame(selected),
                    onTap: () => choose(b),
                  ),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(strings.portalBranchNoResults, textAlign: TextAlign.center),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
