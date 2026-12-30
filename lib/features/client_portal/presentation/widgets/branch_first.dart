import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/rep_label.dart';
import '../../../../core/widgets/rep_app_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../company_portal/domain/portal_branch_filter.dart';

/// TAG-236: «اختار الفرع الأول», the first view of «الفواتير» and «الرصيد»
/// when no branch is pinned. Nothing is loaded while it shows.
///
/// Kit: C-09 search bar, C-22 outlined card with C-23 rows, C-01 text button.
/// One tap on a row picks it. The parent scrolls.
class BranchPickView extends StatefulWidget {
  const BranchPickView({
    super.key,
    required this.strings,
    required this.branches,
    required this.selected,
    required this.allLabel,
    required this.onPicked,
    this.detailOf,
  });

  final AppStrings strings;
  final List<PortalBranchOption> branches;

  /// The branch on screen before «تغيير», or null.
  final String? selected;
  final String allLabel;

  /// The branch name as the campaign writes it; null for all branches.
  final ValueChanged<String?> onPicked;

  /// A short text already known without loading, or null.
  final String? Function(PortalBranchOption branch)? detailOf;

  @override
  State<BranchPickView> createState() => _BranchPickViewState();
}

class _BranchPickViewState extends State<BranchPickView> {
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: TashilSpacing.sm),
        Icon(Icons.storefront_rounded, size: 40, color: cs.primary),
        const SizedBox(height: TashilSpacing.sm),
        Text(strings.branchFirstTitle, style: tt.titleLarge, textAlign: TextAlign.center),
        const SizedBox(height: TashilSpacing.xs),
        Text(
          strings.branchFirstHint,
          style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: TashilSpacing.lg),
        SearchBar(
          key: const ValueKey('branch_first_search'),
          hintText: strings.portalBranchSearch,
          elevation: RepAppScope.of(context) ? const WidgetStatePropertyAll(0) : null,
          leading: const Icon(Icons.search_rounded),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: TashilSpacing.md),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(TashilSpacing.xl),
            child: Text(strings.portalBranchNoResults, textAlign: TextAlign.center),
          )
        else
          Card.outlined(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final (i, b) in shown.indexed) ...[
                  if (i > 0) const Divider(height: 1),
                  _row(b, cs),
                ],
              ],
            ),
          ),
        const SizedBox(height: TashilSpacing.md),
        Center(
          child: TextButton.icon(
            key: const ValueKey('branch_first_all'),
            onPressed: () => widget.onPicked(null),
            icon: const Icon(Icons.apps_rounded),
            label: Text(RepLabel.allBranches.or(context, widget.allLabel)),
          ),
        ),
        const SizedBox(height: TashilSpacing.lg),
      ],
    );
  }

  Widget _row(PortalBranchOption b, ColorScheme cs) {
    final detail = widget.detailOf?.call(b);
    return ListTile(
      key: ValueKey('branch_first_${b.name}'),
      leading: const Icon(Icons.storefront_rounded),
      title: Text(b.name),
      subtitle: detail == null ? null : Text(detail),
      trailing: const Icon(Icons.chevron_right_rounded),
      selected: b.name == widget.selected,
      selectedTileColor: cs.secondaryContainer,
      selectedColor: cs.onSecondaryContainer,
      onTap: () => widget.onPicked(b.name),
    );
  }
}

/// TAG-236: the branch on screen, its pin and «تغيير», with the offer to pin
/// it under them.
class BranchHeader extends StatelessWidget {
  const BranchHeader({
    super.key,
    required this.strings,
    required this.branch,
    required this.isPinned,
    required this.offersPin,
    required this.onTogglePin,
    required this.onDismissOffer,
    required this.onChange,
  });

  final AppStrings strings;

  /// Null for all branches.
  final String? branch;
  final bool isPinned;
  final bool offersPin;
  final VoidCallback onTogglePin;
  final VoidCallback onDismissOffer;

  /// Null when there is no other branch to change to.
  final VoidCallback? onChange;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final name = branch;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Card.outlined(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(TashilSpacing.xs),
            child: Row(
              children: [
                if (name == null)
                  const Padding(
                    padding: EdgeInsets.all(TashilSpacing.md),
                    child: Icon(Icons.apps_rounded),
                  )
                else
                  IconButton(
                    key: const ValueKey('branch_header_pin'),
                    isSelected: isPinned,
                    icon: const Icon(Icons.push_pin_outlined),
                    selectedIcon: const Icon(Icons.push_pin_rounded),
                    tooltip: isPinned ? strings.unpinBranchTooltip : strings.pinMyBranchTooltip,
                    onPressed: onTogglePin,
                  ),
                const SizedBox(width: TashilSpacing.xs),
                Expanded(
                  child: Text(
                    name ?? strings.branchFirstAll,
                    style: tt.titleMedium,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onChange != null)
                  TextButton(
                    key: const ValueKey('branch_header_change'),
                    onPressed: onChange,
                    child: Text(strings.branchFirstChange),
                  ),
              ],
            ),
          ),
        ),
        if (name != null && offersPin) ...[
          const SizedBox(height: TashilSpacing.sm),
          Card.filled(
            key: const ValueKey('branch_pin_offer'),
            margin: EdgeInsets.zero,
            color: cs.secondaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(TashilSpacing.lg),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    strings.branchPinOfferTitle(name),
                    style: tt.titleSmall?.copyWith(color: cs.onSecondaryContainer),
                  ),
                  const SizedBox(height: TashilSpacing.xs),
                  Text(
                    strings.branchPinOfferBody,
                    style: tt.bodyMedium?.copyWith(color: cs.onSecondaryContainer),
                  ),
                  const SizedBox(height: TashilSpacing.sm),
                  OverflowBar(
                    alignment: MainAxisAlignment.end,
                    overflowAlignment: OverflowBarAlignment.end,
                    spacing: TashilSpacing.sm,
                    children: [
                      TextButton(
                        key: const ValueKey('branch_pin_offer_no'),
                        onPressed: onDismissOffer,
                        child: Text(strings.branchPinOfferNo),
                      ),
                      FilledButton.icon(
                        key: const ValueKey('branch_pin_offer_yes'),
                        onPressed: onTogglePin,
                        icon: const Icon(Icons.push_pin_rounded),
                        label: Text(strings.branchPinOfferYes),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// The branches [event] names, each name once, in the campaign's order.
///
/// Both windows select a branch by its name in the campaign.
List<PortalBranchOption> pickableBranches(List<String> names, List<String> ids) {
  final seen = <String>{};
  return [
    for (final (i, raw) in names.indexed)
      if (raw.trim() case final name when name.isNotEmpty && seen.add(name))
        PortalBranchOption(id: i < ids.length ? ids[i].trim() : '', name: name),
  ];
}
