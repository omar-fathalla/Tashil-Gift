import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/widgets/report_scope_line.dart';
import '../../../admin/domain/event_model.dart';
import '../../domain/portal_branch_filter.dart';

/// TAG-193: hands the brand portal's picked branch to every section.
///
/// Only `/portal/` has it; the same screens in `/ops/`, `/ep/` and the admin
/// dashboard get null from [maybeOf] and behave as before.
class PortalBranchScope extends InheritedWidget {
  const PortalBranchScope({
    super.key,
    required this.index,
    required this.branch,
    required this.onPick,
    required this.onClear,
    required super.child,
  });

  final PortalBranchIndex index;
  final PortalBranchOption? branch;
  final VoidCallback onPick;
  final VoidCallback onClear;

  static PortalBranchScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PortalBranchScope>();

  /// For callbacks: reads the value without rebuilding on change.
  static PortalBranchScope? read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<PortalBranchScope>();

  /// The picked branch, or null when all branches are shown.
  PortalBranchFilter? get filter => branch == null ? null : PortalBranchFilter(index: index, branch: branch!);

  @override
  bool updateShouldNotify(PortalBranchScope oldWidget) =>
      branch != oldWidget.branch || index.signature != oldWidget.index.signature;
}

/// «فرع X بس» above a section's numbers. Nothing when no branch is picked.
class PortalBranchLine extends StatelessWidget {
  const PortalBranchLine({
    super.key,
    required this.strings,
    this.period,
    this.unknown = 0,
    this.unknownAccepted = 0,
    this.acceptedOnly = false,
    this.sharedStock = false,
    this.padding = const EdgeInsets.only(bottom: 12),
  });

  final AppStrings strings;

  /// What days the numbers cover, where the section can show one day (TAG-192).
  final String? period;
  final int unknown;
  final int unknownAccepted;

  /// [unknown] counts accepted receipts only.
  final bool acceptedOnly;

  /// The campaign's stock is not split by branch.
  final bool sharedStock;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final scope = PortalBranchScope.maybeOf(context);
    final branch = scope?.branch;
    if (scope == null || branch == null) return const SizedBox.shrink();
    return Padding(
      padding: padding,
      child: ReportScopeLine(
        text: [
          strings.portalBranchOnly(branch.name),
          ?period,
          if (unknown > 0)
            acceptedOnly
                ? strings.portalBranchUnknownAccepted(unknown)
                : strings.portalBranchUnknownReceipts(unknown, unknownAccepted),
          if (sharedStock) strings.portalBranchSharedStock,
        ].join(' • '),
        actionLabel: strings.portalBranchShowAll,
        onAction: scope.onClear,
      ),
    );
  }
}

/// Takes the place of the numbers when the picked branch is not in the
/// campaign on screen; the numbers never fall back to all branches.
class PortalBranchMissing extends StatelessWidget {
  const PortalBranchMissing({super.key, required this.strings, this.campaigns = const []});

  final AppStrings strings;

  /// The campaigns to name, where the screen shows more than one.
  final List<EventModel> campaigns;

  /// True when a branch is picked and none of [events] has it.
  static bool applies(PortalBranchFilter? filter, Iterable<EventModel> events) =>
      filter != null && events.isNotEmpty && !events.any(filter.hasBranch);

  @override
  Widget build(BuildContext context) {
    final scope = PortalBranchScope.maybeOf(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Card.outlined(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.store_mall_directory_outlined, size: 40, color: scheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              strings.portalBranchNotInCampaign(scope?.branch?.name ?? ''),
              textAlign: TextAlign.center,
              style: textTheme.titleMedium,
            ),
            if (campaigns.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(
                campaigns.map((e) => e.eventName).join(' • '),
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
            const SizedBox(height: 16),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton(onPressed: scope?.onPick, child: Text(strings.portalBranchPick)),
                TextButton(onPressed: scope?.onClear, child: Text(strings.portalBranchShowAll)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
