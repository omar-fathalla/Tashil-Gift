import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/navigation.dart';
import '../../../core/design/widgets/pull_to_refresh.dart';
import '../../../core/design/widgets/sheets.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/services/e2e_semantics.dart';
import '../domain/marketing_models.dart';
import '../domain/marketing_store.dart';
import 'marketing_campaign_page.dart';
import 'marketing_cards.dart';
import 'marketing_parts.dart';
import 'marketing_receipt_list.dart';

enum _Tab { campaigns, receipts, stock }

/// TAG-325: branch marketing: every campaign in the person's own branch, its
/// receipts and its gifts. Only to look at. Everything comes from
/// `marketingView`; nothing here reads Firestore.
class MarketingScreen extends ConsumerStatefulWidget {
  const MarketingScreen({super.key});

  @override
  ConsumerState<MarketingScreen> createState() => _MarketingScreenState();
}

class _MarketingScreenState extends ConsumerState<MarketingScreen>
    with MarketingReceiptList {
  late final AppLifecycleListener _lifecycle;
  _Tab _tab = _Tab.campaigns;

  /// The campaigns that ended or stopped, in place of the running ones.
  bool _ended = false;

  String? _campaignId;

  MarketingStore get _store => ref.read(marketingStoreProvider);

  @override
  void initState() {
    super.initState();
    receiptDay = _store.today;
    _lifecycle = AppLifecycleListener(onResume: _onResume);
    scheduleMicrotask(_store.loadCampaigns);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  ReceiptQuery receiptQuery(MarketingStore store) => ReceiptQuery(
    // A campaign of the other branch is not in this one.
    campaignId: _campaignId != null && store.campaign(_campaignId!) != null
        ? _campaignId
        : null,
    day: receiptDay,
  );

  void _onResume() {
    if (!mounted || !_store.isStale(_store.campaigns)) return;
    unawaited(_store.loadCampaigns());
    switch (_tab) {
      case _Tab.receipts:
        unawaited(reloadReceipts());
      case _Tab.campaigns || _Tab.stock:
        unawaited(_loadSpends());
    }
  }

  /// Of the campaigns whose numbers were already asked for.
  Future<void> _loadSpends() => Future.wait([
    for (final c in _listed(_store))
      if (_store.spend(c.id).at != null || _store.spend(c.id).error != null)
        _store.loadSpend(c.id),
  ]);

  Future<void> _refresh() => Future.wait([
    _store.loadCampaigns(),
    if (_tab == _Tab.receipts) loadReceipts() else _loadSpends(),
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
          child: PullToRefresh(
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
            _Tab.receipts => receiptItems(
              strings,
              store,
              campaignField: MarketingPickField(
                id: E2eIds.marketingPickCampaign,
                label: strings.marketingCampaign,
                value: switch (receiptQuery(store).campaignId) {
                  null => strings.all,
                  final id => store.campaign(id)!.name,
                },
                onTap: () => _pickCampaign(strings, store),
              ),
            ),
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
              ? MarketingStockCard(campaign: c)
              : MarketingCampaignCard(
                  campaign: c,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => MarketingCampaignPage(campaign: c),
                    ),
                  ),
                ),
        ),
      MarketingFreshness(
        answer: store.campaigns,
        onRetry: () => unawaited(_refresh()),
      ),
    ];
  }

  Future<void> _pickCampaign(AppStrings strings, MarketingStore store) async {
    final now = receiptQuery(store).campaignId;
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
}
