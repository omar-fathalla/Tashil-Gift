import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/bidi.dart';
import '../../../core/design/m3_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/pull_to_refresh.dart';
import '../../../core/localization/app_strings.dart';
import '../../client_portal/domain/refusal_titles.dart';
import '../domain/marketing_models.dart';
import '../domain/marketing_store.dart';
import 'marketing_parts.dart';

String marketingStatusText(AppStrings strings, MarketingStatus status) =>
    switch (status) {
      MarketingStatus.accepted => strings.marketingAcceptedTag,
      MarketingStatus.rejected => strings.marketingRejectedTag,
      MarketingStatus.waiting => strings.receiptUnderReview,
    };

/// TAG-325: one receipt, only to read: no picture, and the customer's number
/// as the server masks it.
class MarketingReceiptPage extends ConsumerWidget {
  const MarketingReceiptPage({super.key, required this.receipt});

  /// As the list shows it, until its details come.
  final MarketingReceipt receipt;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final store = ref.watch(marketingStoreProvider);
    final answer = store.receipt(receipt.id);
    Future<void> load() => store.loadReceipt(receipt.id);
    return M3Scope(
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(strings.marketingReceipt)),
          body: SafeArea(
            child: MarketingAsk(
              of: receipt.id,
              needed: store.isStale(answer),
              ask: load,
              child: PullToRefresh(
                onRefresh: load,
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: TashilSizes.compactMax,
                    ),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(TashilSpacing.page),
                      children: [
                        ..._head(context, ref, strings, answer.data ?? receipt),
                        const SizedBox(height: TashilSpacing.lg),
                        if (answer.data case final r?)
                          ..._details(context, ref, strings, r)
                        else
                          MarketingNoData(
                            answer: answer,
                            onRetry: () => unawaited(load()),
                          ),
                        MarketingFreshness(
                          answer: answer,
                          onRetry: () => unawaited(load()),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _head(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
    MarketingReceipt r,
  ) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final campaign = ref.watch(marketingStoreProvider).campaign(r.campaignId);
    final sent = r.sentAt;
    return [
      Wrap(
        spacing: TashilSpacing.md,
        runSpacing: TashilSpacing.sm,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Text(
            Bidi.ltr(r.number.isEmpty ? '-' : r.number),
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          MarketingTag(
            marketingStatusText(strings, r.status),
            color: switch (r.status) {
              MarketingStatus.accepted => cs.primaryContainer,
              MarketingStatus.rejected => cs.errorContainer,
              MarketingStatus.waiting => null,
            },
            onColor: switch (r.status) {
              MarketingStatus.accepted => cs.onPrimaryContainer,
              MarketingStatus.rejected => cs.onErrorContainer,
              MarketingStatus.waiting => null,
            },
          ),
        ],
      ),
      const SizedBox(height: TashilSpacing.lg),
      if (campaign != null) ...[
        Text(campaign.name, style: theme.textTheme.titleMedium),
        Text(
          campaign.companyName,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: TashilSpacing.md),
      ],
      if (r.receiptDate.isNotEmpty)
        _Line(
          strings.marketingReceiptDate,
          Bidi.ltr('${r.receiptDate} ${r.receiptTime}'.trim()),
        ),
      if (sent != null)
        _Line(
          strings.marketingSentAt,
          '${marketingDate(cairoClock(sent))} · '
          '${marketingClock(context, sent)}',
        ),
      if (r.companyTotal case final t?)
        _Line(strings.marketingCompanyTotal, marketingMoney(ref, t)),
      if (r.total case final t?)
        _Line(strings.marketingTotal, marketingMoney(ref, t)),
      if (r.phone.isNotEmpty)
        _Line(strings.marketingCustomer, Bidi.ltr(r.phone)),
    ];
  }

  List<Widget> _details(
    BuildContext context,
    WidgetRef ref,
    AppStrings strings,
    MarketingReceipt r,
  ) {
    final theme = Theme.of(context);
    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(bottom: TashilSpacing.sm),
      child: Semantics(
        header: true,
        child: Text(text, style: theme.textTheme.titleMedium),
      ),
    );
    const gap = SizedBox(height: TashilSpacing.lg);
    // The saved reasons are in Arabic.
    final reasons = r.reasons.isEmpty
        ? [strings.repLogNoReason]
        : strings.isAr
        ? r.reasons
        : refusalTitles(strings, r.reasons);
    return [
      if (r.status == MarketingStatus.rejected) ...[
        title(strings.marketingReasons),
        for (final reason in reasons)
          Padding(
            padding: const EdgeInsets.only(bottom: TashilSpacing.sm),
            child: MarketingNote(reason, icon: Icons.info_outline_rounded),
          ),
        gap,
      ],
      if (r.gifts.isNotEmpty) ...[
        title(strings.marketingGifts),
        for (final g in r.gifts)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              g.isVoucher
                  ? Icons.confirmation_number_outlined
                  : Icons.card_giftcard_outlined,
            ),
            title: Text(g.name.isEmpty ? strings.repGivenOther : g.name),
            trailing: Text('${g.quantity}', style: theme.textTheme.titleMedium),
          ),
        gap,
      ],
      title(strings.marketingItems),
      if (r.items.isEmpty)
        MarketingNote(strings.marketingNoItems, icon: Icons.list_alt_outlined),
      for (final i in r.items)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(i.name),
          subtitle: i.isCounted
              ? Text(
                  strings.marketingCounted,
                  style: TextStyle(color: theme.colorScheme.primary),
                )
              : null,
          trailing: _price(ref, i, theme),
        ),
      gap,
    ];
  }

  Widget? _price(WidgetRef ref, MarketingItem i, ThemeData theme) {
    final price = i.price, quantity = i.quantity;
    if (price == null && quantity == null) return null;
    return Text(
      [?quantity, if (price != null) marketingMoney(ref, price)].join(' × '),
      style: theme.textTheme.bodyLarge,
    );
  }
}

class _Line extends StatelessWidget {
  const _Line(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: TashilSpacing.xs),
        child: Row(
          spacing: TashilSpacing.md,
          children: [
            Expanded(
              flex: 2,
              child: Text(
                label,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            // Wide enough for a day with its time on one line.
            Expanded(
              flex: 3,
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: theme.textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
