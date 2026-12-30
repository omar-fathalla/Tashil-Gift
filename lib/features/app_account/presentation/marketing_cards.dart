import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/bidi.dart';
import '../../../core/design/tokens.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../domain/marketing_models.dart';
import '../domain/marketing_store.dart';
import 'marketing_parts.dart';
import 'marketing_receipt_page.dart';

// The cards of the marketing pages (TAG-325).

/// A card of these pages.
class MarketingPanel extends StatelessWidget {
  const MarketingPanel({super.key, required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card.filled(
    margin: EdgeInsets.zero,
    clipBehavior: Clip.antiAlias,
    color: Theme.of(context).colorScheme.surfaceContainer,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(TashilRadius.extraLarge),
    ),
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: child,
      ),
    ),
  );
}

class MarketingCampaignTitle extends ConsumerWidget {
  const MarketingCampaignTitle(
    this.campaign, {
    super.key,
    this.chevron = false,
  });

  final MarketingCampaign campaign;
  final bool chevron;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Row(
      spacing: TashilSpacing.sm,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: TashilSpacing.xs,
            children: [
              Text(
                campaign.name,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(campaign.companyName, style: quiet),
              if (campaign.agencyName.isNotEmpty)
                Text(
                  strings.marketingAgency(Bidi.auto(campaign.agencyName)),
                  style: quiet,
                ),
              if (!campaign.isRunning)
                MarketingTag(
                  campaign.state == MarketingState.stopped
                      ? strings.marketingStoppedTag
                      : strings.marketingEndedTag,
                ),
            ],
          ),
        ),
        if (chevron) const Icon(Icons.chevron_right_rounded),
      ],
    );
  }
}

/// A number that may not be here yet: never a zero in its place.
String _numberText(int? n, Answer<Object> answer) => n != null
    ? marketingCount(n)
    : answer.error != null
    ? '—'
    : '…';

class MarketingCampaignCard extends ConsumerWidget {
  const MarketingCampaignCard({
    super.key,
    required this.campaign,
    required this.onTap,
  });

  final MarketingCampaign campaign;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final spend = ref.watch(marketingStoreProvider).spend(campaign.id);
    final balance = campaign.balance;
    final theme = Theme.of(context);
    Widget number(String value, String label) => Expanded(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
            Text(label, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
    return Semantics(
      identifier: E2eIds.marketingCampaign(campaign.id),
      button: true,
      child: MarketingPanel(
        key: ValueKey(E2eIds.marketingCampaign(campaign.id)),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TashilSpacing.md,
          children: [
            MarketingCampaignTitle(campaign, chevron: true),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: TashilSpacing.md,
              children: [
                number(
                  _numberText(spend.data?.invoices, spend),
                  strings.marketingAccepted,
                ),
                if (balance != null)
                  number(marketingCount(balance.left), strings.marketingLeft),
              ],
            ),
            if (balance == null)
              MarketingNote(
                strings.repStockUntracked,
                icon: Icons.info_outline_rounded,
              )
            else if (balance.shared)
              MarketingNote(
                strings.repStockShared,
                icon: Icons.groups_outlined,
              ),
          ],
        ),
      ),
    );
  }
}

class MarketingStockCard extends ConsumerWidget {
  const MarketingStockCard({super.key, required this.campaign});

  final MarketingCampaign campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final store = ref.watch(marketingStoreProvider);
    final spend = store.spend(campaign.id);
    final balance = campaign.balance;
    final lines = marketingGiftLines(balance, spend.data);
    return MarketingPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TashilSpacing.md,
        children: [
          MarketingCampaignTitle(campaign),
          if (balance == null)
            MarketingNote(
              strings.repStockUntracked,
              icon: Icons.info_outline_rounded,
            )
          else if (balance.shared)
            MarketingNote(strings.repStockShared, icon: Icons.groups_outlined)
          else if (balance.rows.isEmpty)
            MarketingNote(
              strings.repStockEmpty,
              icon: Icons.inventory_2_outlined,
            ),
          for (final l in lines) _gift(context, strings, l, spend),
          if (spend.error != null)
            Semantics(
              liveRegion: true,
              child: Row(
                spacing: TashilSpacing.sm,
                children: [
                  Expanded(child: Text(strings.repBalanceLogFailed)),
                  TextButton(
                    onPressed: () => unawaited(store.loadSpend(campaign.id)),
                    child: Text(strings.repSignInRetry),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _gift(
    BuildContext context,
    AppStrings strings,
    MarketingGiftLine line,
    Answer<MarketingSpend> spend,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final left = line.left;
    Widget number(String label, String value, Color color) => Column(
      children: [
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            color: color,
            fontWeight: FontWeight.w700,
          ),
        ),
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
    );
    return MergeSemantics(
      // A long name keeps its line; the numbers then go under it.
      child: OverflowBar(
        alignment: MainAxisAlignment.spaceBetween,
        spacing: TashilSpacing.md,
        overflowSpacing: TashilSpacing.sm,
        overflowAlignment: OverflowBarAlignment.end,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: TashilSpacing.md,
            children: [
              Icon(
                line.isVoucher
                    ? Icons.confirmation_number_outlined
                    : Icons.card_giftcard_outlined,
                color: cs.primary,
              ),
              Flexible(
                child: Text(
                  line.name.isEmpty ? strings.repGivenOther : line.name,
                  style: theme.textTheme.bodyLarge,
                ),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            spacing: TashilSpacing.lg,
            children: [
              number(
                strings.repGivenTotal,
                _numberText(line.given, spend),
                cs.onSurface,
              ),
              if (left != null)
                number(
                  strings.repStockRemaining,
                  marketingCount(left),
                  left > 0 ? cs.primary : cs.error,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A choice that shows its value and opens a sheet, so back closes the sheet.
class MarketingPickField extends StatelessWidget {
  const MarketingPickField({
    super.key,
    required this.id,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String id;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    identifier: id,
    button: true,
    child: InkWell(
      key: ValueKey(id),
      borderRadius: BorderRadius.circular(TashilRadius.extraSmall),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    ),
  );
}

class MarketingReceiptCard extends ConsumerWidget {
  const MarketingReceiptCard({
    super.key,
    required this.receipt,
    required this.campaign,
    required this.showDay,
  });

  final MarketingReceipt receipt;
  final MarketingCampaign? campaign;
  final bool showDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final r = receipt;
    final sent = r.sentAt;
    final amount = r.companyTotal ?? r.total;
    final quiet = theme.textTheme.bodyMedium?.copyWith(
      color: cs.onSurfaceVariant,
    );
    return Semantics(
      identifier: E2eIds.marketingReceipt(r.id),
      button: true,
      child: MarketingPanel(
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => MarketingReceiptPage(receipt: r),
          ),
        ),
        child: Row(
          spacing: TashilSpacing.md,
          children: [
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: TashilSpacing.xs,
                children: [
                  Text(
                    Bidi.ltr(r.number.isEmpty ? '-' : r.number),
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    [
                      if (campaign case final c?) Bidi.auto(c.companyName),
                      if (amount != null) marketingMoney(ref, amount),
                    ].join(' · '),
                    style: quiet,
                  ),
                  if (sent != null)
                    Text(
                      [
                        if (showDay) marketingDate(cairoClock(sent)),
                        marketingClock(context, sent),
                      ].join(' · '),
                      style: quiet,
                    ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Align(
                alignment: AlignmentDirectional.centerEnd,
                child: switch (r.status) {
                  MarketingStatus.accepted => MarketingTag(
                    r.prize.isEmpty ? strings.marketingAcceptedTag : r.prize,
                    color: cs.primary,
                    onColor: cs.onPrimary,
                  ),
                  MarketingStatus.rejected => MarketingTag(
                    strings.marketingRejectedTag,
                    color: cs.errorContainer,
                    onColor: cs.onErrorContainer,
                  ),
                  MarketingStatus.waiting => MarketingTag(
                    strings.receiptUnderReview,
                  ),
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
