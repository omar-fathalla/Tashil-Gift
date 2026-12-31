import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/design/m3_scope.dart';
import '../../../core/design/tokens.dart';
import '../../../core/design/widgets/pull_to_refresh.dart';
import '../../../core/localization/app_strings.dart';
import '../../client_portal/presentation/widgets/rep_message.dart';
import '../domain/marketing_models.dart';
import '../domain/marketing_store.dart';
import 'marketing_cards.dart';
import 'marketing_parts.dart';
import 'marketing_receipt_list.dart';

/// TAG-368: one campaign in the open branch: the balance of its gifts, then
/// its receipts. TAG-394: a running campaign opens on today's, another one on
/// every day, since it has none today.
class MarketingCampaignPage extends StatelessWidget {
  const MarketingCampaignPage({super.key, required this.campaign});

  /// As the list shows it, until a newer answer comes.
  final MarketingCampaign campaign;

  // The page's own context has the theme of the kit, for its texts and sheets.
  @override
  Widget build(BuildContext context) =>
      M3Scope(child: _CampaignBody(campaign: campaign));
}

class _CampaignBody extends ConsumerStatefulWidget {
  const _CampaignBody({required this.campaign});

  final MarketingCampaign campaign;

  @override
  ConsumerState<_CampaignBody> createState() => _CampaignBodyState();
}

class _CampaignBodyState extends ConsumerState<_CampaignBody>
    with MarketingReceiptList {
  late final AppLifecycleListener _lifecycle;

  /// The page stays on the branch it was opened in.
  late final MarketingBranch? _branch = _store.branch;

  MarketingStore get _store => ref.read(marketingStoreProvider);
  String get _id => widget.campaign.id;

  @override
  void initState() {
    super.initState();
    if (widget.campaign.isRunning) receiptDay = _store.today;
    _lifecycle = AppLifecycleListener(onResume: _onResume);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  // The list under this page asks for the campaigns and their gifts.
  void _onResume() {
    if (!mounted || _isGone(_store)) return;
    if (_store.isStale(_store.receipts(receiptQuery(_store)))) {
      unawaited(reloadReceipts());
    }
  }

  @override
  ReceiptQuery receiptQuery(MarketingStore store) =>
      ReceiptQuery(campaignId: _id, day: receiptDay);

  /// The campaign left the branch, or the account did.
  bool _isGone(MarketingStore store) =>
      store.branch?.id != _branch?.id ||
      (store.campaigns.data != null && store.campaign(_id) == null);

  Future<void> _refresh() => Future.wait([
    _store.loadCampaigns(),
    _store.loadSpend(_id),
    loadReceipts(),
  ]);

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final store = ref.watch(marketingStoreProvider);
    final gone = _isGone(store);
    final children = gone
        ? [RepMessage(strings.marketingCampaignGone)]
        : [
            MarketingAsk(
              of: _id,
              needed: store.isStale(store.spend(_id)),
              ask: () => store.loadSpend(_id),
              child: MarketingStockCard(
                campaign: store.campaign(_id) ?? widget.campaign,
              ),
            ),
            ...receiptItems(strings, store),
          ];
    return Scaffold(
      appBar: AppBar(
        // Room for the branch under the title, at any text size.
        toolbarHeight: MediaQuery.textScalerOf(
          context,
        ).scale(TashilSizes.keypadKey),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(strings.marketingCampaign),
            if (_branch case final b?)
              Text(
                b.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium,
              ),
          ],
        ),
      ),
      body: SafeArea(
        child: PullToRefresh(
          onRefresh: gone ? () async {} : _refresh,
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: TashilSizes.compactMax,
              ),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(TashilSpacing.page),
                itemCount: children.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: TashilSpacing.md),
                itemBuilder: (_, i) => children[i],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
