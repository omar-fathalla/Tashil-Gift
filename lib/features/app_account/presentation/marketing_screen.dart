import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/bidi.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/navigation.dart';
import '../../../core/design/widgets/pull_to_refresh.dart';
import '../../../core/design/widgets/sheets.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/localization/rep_label.dart';
import '../../../core/services/e2e_semantics.dart';
import '../domain/marketing_models.dart';
import '../domain/marketing_store.dart';
import 'account_more_page.dart';
import 'marketing_parts.dart';
import 'marketing_receipt_page.dart';

enum _Tab { campaigns, receipts, stock, more }

/// TAG-325: branch marketing: every campaign in the person's own branch, its
/// receipts and its gifts. Only to look at. Everything comes from
/// `marketingView`; nothing here reads Firestore.
class MarketingScreen extends ConsumerStatefulWidget {
  const MarketingScreen({super.key});

  @override
  ConsumerState<MarketingScreen> createState() => _MarketingScreenState();
}

class _MarketingScreenState extends ConsumerState<MarketingScreen> {
  late final AppLifecycleListener _lifecycle;
  _Tab _tab = _Tab.campaigns;

  /// The campaigns that ended or stopped, in place of the running ones.
  bool _ended = false;

  String? _campaignId;
  late DateTime? _day = _store.today;
  MarketingStatus? _status;

  MarketingStore get _store => ref.read(marketingStoreProvider);

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    scheduleMicrotask(_store.loadCampaigns);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  ReceiptQuery _query(MarketingStore store) => ReceiptQuery(
    // A campaign of the other branch is not in this one.
    campaignId: _campaignId != null && store.campaign(_campaignId!) != null
        ? _campaignId
        : null,
    day: _day,
  );

  void _onResume() {
    if (!mounted || !_store.isStale(_store.campaigns)) return;
    unawaited(_store.loadCampaigns());
    switch (_tab) {
      case _Tab.receipts:
        // A list that was read further down stays as it is.
        final list = _store.receipts(_query(_store)).data;
        if ((list?.items.length ?? 0) <= MarketingStore.pageSize) {
          unawaited(_loadReceipts());
        }
      case _Tab.campaigns || _Tab.stock:
        unawaited(_loadSpends());
      case _Tab.more:
    }
  }

  Future<void> _loadReceipts({bool older = false}) =>
      _store.loadReceipts(_query(_store), wanted: _status, older: older);

  /// Of the campaigns whose numbers were already asked for.
  Future<void> _loadSpends() => Future.wait([
    for (final c in _listed(_store))
      if (_store.spend(c.id).at != null || _store.spend(c.id).error != null)
        _store.loadSpend(c.id),
  ]);

  Future<void> _refresh() => Future.wait([
    _store.loadCampaigns(),
    if (_tab == _Tab.receipts) _loadReceipts() else _loadSpends(),
  ]);

  List<MarketingCampaign> _listed(MarketingStore store) => [
    for (final c in store.campaigns.data ?? const <MarketingCampaign>[])
      if (c.isRunning != _ended) c,
  ];

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final store = ref.watch(marketingStoreProvider);
    return Column(
      children: [
        Expanded(
          child: _tab == _Tab.more
              ? const AccountMorePage()
              : PullToRefresh(
                  onRefresh: _refresh,
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: TashilSizes.compactMax,
                      ),
                      child: _page(context, strings, store),
                    ),
                  ),
                ),
        ),
        NavigationBar(
          height: HidingNavigationBar.height,
          selectedIndex: _tab.index,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          onDestinationSelected: (i) => setState(() => _tab = _Tab.values[i]),
          destinations: [
            for (final tab in _Tab.values) _destination(strings, tab),
          ],
        ),
      ],
    );
  }

  Widget _destination(AppStrings strings, _Tab tab) {
    final (icon, selected, label) = switch (tab) {
      _Tab.campaigns => (
        Icons.campaign_outlined,
        Icons.campaign,
        strings.marketingCampaigns,
      ),
      _Tab.receipts => (
        Icons.receipt_long_outlined,
        Icons.receipt_long,
        strings.repInvoicesAction,
      ),
      _Tab.stock => (
        Icons.inventory_2_outlined,
        Icons.inventory_2,
        strings.marketingStock,
      ),
      _Tab.more => (Icons.menu_outlined, Icons.menu, strings.marketingMore),
    };
    return Semantics(
      identifier: E2eIds.marketingTab(tab.name),
      child: NavigationDestination(
        key: ValueKey(E2eIds.marketingTab(tab.name)),
        icon: Icon(icon),
        selectedIcon: Icon(selected),
        label: label,
      ),
    );
  }

  Widget _page(BuildContext context, AppStrings strings, MarketingStore store) {
    final answer = store.campaigns;
    final children = answer.data == null
        ? [
            MarketingNoData(
              answer: answer,
              onRetry: () => unawaited(store.loadCampaigns()),
            ),
          ]
        : switch (_tab) {
            _Tab.receipts => _receipts(context, strings, store),
            _ => _campaigns(context, strings, store),
          };
    return ListView.separated(
      key: PageStorageKey('marketing-${_tab.name}'),
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(TashilSpacing.page),
      itemCount: children.length,
      separatorBuilder: (_, _) => const SizedBox(height: TashilSpacing.md),
      itemBuilder: (_, i) => children[i],
    );
  }

  // --- Campaigns and balances ---

  List<Widget> _campaigns(
    BuildContext context,
    AppStrings strings,
    MarketingStore store,
  ) {
    final listed = _listed(store);
    final running = store.campaigns.data!.where((c) => c.isRunning).length;
    return [
      Row(
        spacing: TashilSpacing.sm,
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                _ended
                    ? strings.marketingEndedTitle
                    : strings.marketingRunning(running),
                style: Theme.of(context).textTheme.titleMedium,
              ),
            ),
          ),
          Semantics(
            identifier: E2eIds.marketingEnded,
            child: FilterChip(
              key: const ValueKey(E2eIds.marketingEnded),
              label: Text(strings.marketingEnded),
              selected: _ended,
              onSelected: (on) => setState(() => _ended = on),
            ),
          ),
        ],
      ),
      if (listed.isEmpty && _ended)
        MarketingNote(
          strings.marketingEndedNone,
          icon: Icons.campaign_outlined,
        ),
      for (final c in listed)
        MarketingAsk(
          key: ValueKey('${_tab.name}-${store.branch?.id}-${c.id}'),
          of: c.id,
          needed: store.isStale(store.spend(c.id)),
          ask: () => store.loadSpend(c.id),
          child: _tab == _Tab.stock
              ? _StockCard(campaign: c)
              : _CampaignCard(
                  campaign: c,
                  onTap: () => setState(() {
                    _tab = _Tab.receipts;
                    _campaignId = c.id;
                    _day = null;
                    _status = null;
                  }),
                ),
        ),
      MarketingFreshness(
        answer: store.campaigns,
        onRetry: () => unawaited(_refresh()),
      ),
    ];
  }

  // --- Receipts ---

  List<Widget> _receipts(
    BuildContext context,
    AppStrings strings,
    MarketingStore store,
  ) {
    final query = _query(store);
    final answer = store.receipts(query);
    final data = answer.data;
    final shown = [
      for (final r in data?.items ?? const <MarketingReceipt>[])
        if (_status == null || r.status == _status) r,
    ];
    return [
      Row(
        spacing: TashilSpacing.md,
        children: [
          Expanded(
            child: _PickField(
              id: E2eIds.marketingPickCampaign,
              label: strings.marketingCampaign,
              value: query.campaignId == null
                  ? strings.all
                  : store.campaign(query.campaignId!)!.name,
              onTap: () => _pickCampaign(strings, store),
            ),
          ),
          Expanded(
            child: _PickField(
              id: E2eIds.marketingPickDay,
              label: strings.marketingDay,
              value: _dayName(context, strings, store),
              onTap: () => _pickDay(strings, store),
            ),
          ),
        ],
      ),
      Wrap(
        spacing: TashilSpacing.sm,
        children: [
          for (final s in [MarketingStatus.accepted, MarketingStatus.rejected])
            FilterChip(
              label: Text(marketingStatusText(strings, s)),
              selected: _status == s,
              onSelected: (on) {
                setState(() => _status = on ? s : null);
                // The pages so far may hold few of them.
                if (on &&
                    data != null &&
                    data.hasMore &&
                    data.items.where((r) => r.status == s).length <
                        MarketingStore.enoughRows) {
                  unawaited(_loadReceipts(older: true));
                }
              },
            ),
        ],
      ),
      MarketingAsk(
        key: ValueKey(('receipts', store.branch?.id)),
        of: query,
        needed: store.isStale(answer),
        ask: _loadReceipts,
        child: data == null
            ? MarketingNoData(
                answer: answer,
                onRetry: () => unawaited(_loadReceipts()),
              )
            : Text(
                shown.isEmpty && !data.hasMore
                    ? strings.marketingNoReceipts
                    : strings.marketingReceipts(
                        shown.length,
                        more: data.hasMore,
                      ),
                style: Theme.of(context).textTheme.titleMedium,
              ),
      ),
      for (final r in shown)
        _ReceiptCard(
          key: ValueKey(r.id),
          receipt: r,
          campaign: store.campaign(r.campaignId),
          showDay: _day == null,
        ),
      if (data != null) ...[
        if (data.hasMore)
          Center(
            child: Semantics(
              identifier: E2eIds.marketingOlder,
              child: FilledButton.tonal(
                key: const ValueKey(E2eIds.marketingOlder),
                onPressed: answer.loading
                    ? null
                    : () => unawaited(_loadReceipts(older: true)),
                child: Text(strings.marketingOlder),
              ),
            ),
          ),
        MarketingFreshness(
          answer: answer,
          onRetry: () => unawaited(_loadReceipts()),
        ),
        MarketingNote(
          strings.marketingUnknownBranch,
          icon: Icons.info_outline_rounded,
        ),
      ],
    ];
  }

  String _dayName(
    BuildContext context,
    AppStrings strings,
    MarketingStore store,
  ) {
    final day = _day, today = store.today;
    if (day == null) return strings.repGivenAll;
    if (day == today) return RepLabel.today.or(context, strings.todayShortcut);
    if (day == DateTime(today.year, today.month, today.day - 1)) {
      return strings.repGivenYesterday;
    }
    return marketingDate(day);
  }

  Future<void> _pickCampaign(AppStrings strings, MarketingStore store) async {
    final now = _query(store).campaignId;
    final all = store.campaigns.data!;
    SheetAction<String> action(MarketingCampaign c) => SheetAction(
      label: c.name,
      value: c.id,
      supportingText: c.companyName,
      selected: c.id == now,
    );
    final ended = [
      for (final c in all)
        if (!c.isRunning) action(c),
    ];
    final picked = await showActionSheet<String>(
      context: context,
      title: strings.marketingCampaign,
      groups: [
        [
          SheetAction(label: strings.all, value: '', selected: now == null),
          for (final c in all)
            if (c.isRunning) action(c),
        ],
        if (ended.isNotEmpty) ended,
      ],
    );
    if (picked == null || !mounted) return;
    setState(() => _campaignId = picked.isEmpty ? null : picked);
  }

  Future<void> _pickDay(AppStrings strings, MarketingStore store) async {
    final today = store.today;
    final yesterday = DateTime(today.year, today.month, today.day - 1);
    final other = _day != null && _day != today && _day != yesterday;
    final picked = await showActionSheet<Future<(DateTime?,)?> Function()>(
      context: context,
      title: strings.marketingDay,
      groups: [
        [
          SheetAction(
            label: RepLabel.today.or(context, strings.todayShortcut),
            value: () async => (today,),
            selected: _day == today,
          ),
          SheetAction(
            label: strings.repGivenYesterday,
            value: () async => (yesterday,),
            selected: _day == yesterday,
          ),
          SheetAction(
            label: strings.repGivenAll,
            value: () async => (null,),
            selected: _day == null,
          ),
          SheetAction(
            label: strings.marketingOtherDay,
            selected: other,
            value: () async {
              final day = await showDatePicker(
                context: context,
                initialDate: _day ?? today,
                firstDate: DateTime(today.year - 1, today.month, today.day),
                lastDate: today,
                initialEntryMode: DatePickerEntryMode.calendarOnly,
              );
              return day == null
                  ? null
                  : (DateTime(day.year, day.month, day.day),);
            },
          ),
        ],
      ],
    );
    if (picked == null || !mounted) return;
    final day = await picked();
    if (day != null && mounted) setState(() => _day = day.$1);
  }
}

/// A card of these pages.
class _Panel extends StatelessWidget {
  const _Panel({super.key, required this.child, this.onTap});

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

class _CampaignTitle extends ConsumerWidget {
  const _CampaignTitle(this.campaign, {this.chevron = false});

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

class _CampaignCard extends ConsumerWidget {
  const _CampaignCard({required this.campaign, required this.onTap});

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
      child: _Panel(
        key: ValueKey(E2eIds.marketingCampaign(campaign.id)),
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: TashilSpacing.md,
          children: [
            _CampaignTitle(campaign, chevron: true),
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

class _StockCard extends ConsumerWidget {
  const _StockCard({required this.campaign});

  final MarketingCampaign campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final strings = AppStrings.of(ref);
    final store = ref.watch(marketingStoreProvider);
    final spend = store.spend(campaign.id);
    final balance = campaign.balance;
    final lines = marketingGiftLines(balance, spend.data);
    return _Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: TashilSpacing.md,
        children: [
          _CampaignTitle(campaign),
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
class _PickField extends StatelessWidget {
  const _PickField({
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

class _ReceiptCard extends ConsumerWidget {
  const _ReceiptCard({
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
      child: _Panel(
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
