import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../../../core/design/motion.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/widgets/enter_motion.dart';
import '../../../company_portal/domain/portal_branch_filter.dart';
import '../../domain/rep_branch_stock.dart';

/// TAG-278, the rep app: the rep's own branch, its gifts and what is left of
/// each. It follows the campaigns of the rep page; it reads nothing itself.
class RepStockPage extends StatelessWidget {
  const RepStockPage({
    super.key,
    required this.stock,
    required this.branch,
    required this.strings,
  });

  final ValueListenable<RepStockNow> stock;
  final PortalBranchOption branch;
  final AppStrings strings;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(strings.repMenuStock)),
    body: SafeArea(
      child: ValueListenableBuilder(
        valueListenable: stock,
        builder: (context, now, _) {
          final all = [
            for (final e in now.events) (name: e.eventName, stock: RepBranchStock.of(e, branch)),
          ];
          final several = all.length > 1;
          var order = 0;
          return CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 640),
                    child: Padding(
                      padding: const EdgeInsets.all(TashilSpacing.page),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        spacing: TashilSpacing.md,
                        children: [
                          EnterMotion(child: _branchCard(context, all.map((c) => c.stock))),
                          if (!now.confirmed) _note(context, Icons.sync_rounded, strings.repStockSaved),
                          for (final c in all) ...[
                            if (several) Text(c.name, style: Theme.of(context).textTheme.titleMedium),
                            if (c.stock == null)
                              _note(context, Icons.info_outline_rounded, strings.repStockUntracked)
                            else ...[
                              if (c.stock!.shared)
                                _note(context, Icons.groups_rounded, strings.repStockShared),
                              if (c.stock!.gifts.isEmpty)
                                _note(context, Icons.inventory_2_outlined, strings.repStockEmpty),
                              for (final g in c.stock!.gifts)
                                // Few gifts share the whole screen; many scroll.
                                Flexible(
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      minHeight: 92,
                                      maxHeight: MediaQuery.textScalerOf(context).scale(176),
                                    ),
                                    child: SizedBox(
                                      height: double.infinity,
                                      child: EnterMotion(order: ++order, child: _gift(context, g)),
                                    ),
                                  ),
                                ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );

  Widget _branchCard(BuildContext context, Iterable<RepBranchStock?> stocks) {
    final cs = Theme.of(context).colorScheme;
    final style = Theme.of(context).textTheme.titleLarge?.copyWith(color: cs.onPrimaryContainer);
    final known = stocks.nonNulls;
    return Card.filled(
      margin: EdgeInsets.zero,
      color: cs.primaryContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TashilRadius.extraLarge)),
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: Row(
          spacing: TashilSpacing.md,
          children: [
            Icon(Icons.storefront_rounded, color: cs.onPrimaryContainer),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: TashilSpacing.md,
                children: [
                  Text(branch.name, style: style),
                  if (known.isNotEmpty)
                    Text(
                      strings.repStockGifts(known.fold(0, (sum, s) => sum + s.left)),
                      style: style?.copyWith(fontWeight: FontWeight.w700),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _note(BuildContext context, IconData icon, String text) {
    final cs = Theme.of(context).colorScheme;
    return Row(
      spacing: TashilSpacing.sm,
      children: [
        Icon(icon, color: cs.onSurfaceVariant),
        Expanded(
          child: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
        ),
      ],
    );
  }

  Widget _gift(BuildContext context, RepStockGift g) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final share = g.total <= 0 ? 0.0 : (g.left / g.total).clamp(0.0, 1.0);
    return Card.filled(
      margin: EdgeInsets.zero,
      color: cs.surfaceContainerHigh,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TashilRadius.extraLarge)),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TashilSpacing.lg,
          vertical: TashilSpacing.md,
        ),
        child: Row(
          spacing: TashilSpacing.lg,
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: cs.primaryContainer,
              foregroundColor: cs.onPrimaryContainer,
              child: Icon(
                g.isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded,
              ),
            ),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TashilSpacing.sm,
                children: [
                  Text(g.name, style: tt.titleMedium),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: share),
                    duration: TashilMotion.scaled(context, TashilEasing.emphasized.duration),
                    curve: TashilEasing.emphasized.curve,
                    builder: (_, v, _) => LinearProgressIndicator(
                      value: v,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(TashilRadius.extraSmall),
                    ),
                  ),
                ],
              ),
            ),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${g.left}',
                  style: tt.headlineLarge?.copyWith(
                    color: g.left > 0 ? cs.primary : cs.error,
                    fontWeight: FontWeight.w700,
                    height: 1.1,
                  ),
                ),
                Text(
                  strings.repStockLeft,
                  style: tt.labelMedium?.copyWith(color: cs.onSurfaceVariant),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
