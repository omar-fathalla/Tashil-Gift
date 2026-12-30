import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:material_ui/material_ui.dart';

import '../../../core/constants/country_currency_config.dart';
import '../../../core/design/bidi.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/loading_indicator.dart';
import '../../../core/design/widgets/sheets.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../client_portal/presentation/widgets/rep_message.dart';
import '../domain/marketing_models.dart';
import '../domain/marketing_store.dart';
import 'account_sign_in_form.dart' show accountErrorText;

// What the marketing pages share (TAG-325).

String marketingCount(int n) => NumberFormat.decimalPattern('en').format(n);

String marketingMoney(WidgetRef ref, num amount) {
  final symbol = ref
      .watch(activeCountryProvider)
      .currencySymbolFor(ref.watch(localeProvider).languageCode);
  return '${NumberFormat('#,##0.##', 'en').format(amount)} $symbol';
}

String marketingDate(DateTime d) => Bidi.ltr('${d.day}/${d.month}/${d.year}');

String marketingClock(BuildContext context, DateTime instant) =>
    MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(cairoClock(instant)));

/// Asks for the numbers its child shows, once for each [of], when they are
/// [needed]. A question that failed is not asked again by itself.
class MarketingAsk extends StatefulWidget {
  const MarketingAsk({
    super.key,
    required this.of,
    required this.needed,
    required this.ask,
    required this.child,
  });

  final Object of;
  final bool needed;
  final Future<void> Function() ask;
  final Widget child;

  @override
  State<MarketingAsk> createState() => _MarketingAskState();
}

class _MarketingAskState extends State<MarketingAsk> {
  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void didUpdateWidget(MarketingAsk old) {
    super.didUpdateWidget(old);
    if (old.of != widget.of) _ask();
  }

  // After this build: asking tells the pages that are being built.
  void _ask() {
    if (widget.needed) scheduleMicrotask(widget.ask);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The time of the numbers on screen, or that they are the last ones known.
class MarketingFreshness extends ConsumerWidget {
  const MarketingFreshness({
    super.key,
    required this.answer,
    required this.onRetry,
  });

  final Answer<Object> answer;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final at = answer.at;
    if (at == null) return const SizedBox.shrink();
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(TimeOfDay.fromDateTime(at));
    if (answer.error == null) {
      return Text(
        strings.repBalanceUpdatedAt(time),
        textAlign: TextAlign.center,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      );
    }
    return Semantics(
      liveRegion: true,
      child: Row(
        spacing: TashilSpacing.sm,
        children: [
          Icon(Icons.cloud_off_outlined, color: theme.colorScheme.error),
          Expanded(child: Text(strings.repBalanceNotUpdated(time))),
          TextButton(onPressed: onRetry, child: Text(strings.repSignInRetry)),
        ],
      ),
    );
  }
}

/// In place of numbers that never came: loading, or why and «حاول تاني».
class MarketingNoData extends ConsumerWidget {
  const MarketingNoData({
    super.key,
    required this.answer,
    required this.onRetry,
  });

  final Answer<Object> answer;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final error = answer.error;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TashilSpacing.xl),
      child: Column(
        spacing: TashilSpacing.lg,
        children: [
          if (error == null)
            LoadingIndicator(semanticsLabel: strings.loading)
          else ...[
            RepMessage(accountErrorText(strings, error)),
            FilledButton(
              onPressed: onRetry,
              child: Text(strings.repSignInRetry),
            ),
          ],
        ],
      ),
    );
  }
}

/// A short word on a coloured ground.
class MarketingTag extends StatelessWidget {
  const MarketingTag(this.text, {super.key, this.color, this.onColor});

  final String text;
  final Color? color;
  final Color? onColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: color ?? cs.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TashilRadius.small),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: TashilSpacing.sm,
          vertical: TashilSpacing.xs,
        ),
        child: Text(
          text,
          style: theme.textTheme.labelLarge?.copyWith(
            color: onColor ?? cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// A plain line about what is, or is not, on the page.
class MarketingNote extends StatelessWidget {
  const MarketingNote(this.text, {super.key, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Row(
      spacing: TashilSpacing.sm,
      children: [
        Icon(icon, color: color),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodyMedium?.copyWith(color: color),
          ),
        ),
      ],
    );
  }
}

/// TAG-325: the branch in the page's title. With more than one it opens the
/// list; the server gives the branches of the account and no others.
class MarketingBranchTitle extends ConsumerWidget {
  const MarketingBranchTitle({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final store = ref.watch(marketingStoreProvider);
    final branch = store.branch;
    final name = Text(
      branch?.name ?? strings.accountMarketing,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    if (branch == null || store.branches.length < 2) return name;
    return Semantics(
      identifier: E2eIds.marketingBranch,
      button: true,
      hint: strings.marketingPickBranch,
      child: InkWell(
        key: const ValueKey(E2eIds.marketingBranch),
        borderRadius: BorderRadius.circular(TashilRadius.small),
        onTap: () async {
          final id = await showActionSheet<String>(
            context: context,
            title: strings.marketingPickBranch,
            groups: [
              [
                for (final b in store.branches)
                  SheetAction(
                    label: b.name,
                    value: b.id,
                    supportingText: b.chainName.isEmpty ? null : b.chainName,
                    selected: b.id == branch.id,
                  ),
              ],
            ],
          );
          if (id != null) store.pickBranch(id);
        },
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: name),
            const Icon(Icons.arrow_drop_down),
          ],
        ),
      ),
    );
  }
}
