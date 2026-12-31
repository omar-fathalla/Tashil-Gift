import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:material_ui/material_ui.dart';

import '../../../../core/localization/rep_label.dart';
import '../../../../core/design/layout.dart';
import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/dialogs.dart';
import '../../../../core/design/widgets/pos_widgets.dart' show EmptyState;
import '../../../../core/design/widgets/summary_card.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/services/rep_campaign_source.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/constants/country_currency_config.dart';
import '../../../admin/domain/event_model.dart';
import '../../../company_portal/domain/portal_branch_filter.dart';
import '../../../admin/domain/retail_chain_model.dart';
import '../../../../core/services/retail_chains_service.dart';
import '../../../../core/widgets/rep_app_scope.dart';
import '../../../../core/utils/branch_chain_resolver.dart';
import '../../domain/rep_gift_pick.dart';
import 'campaign_gift_balance_dialog.dart';
import 'promoter_invoices_dialog.dart';
import 'package:al_mraay/core/utils/receipt_date_window.dart';

/// The campaign brief the delegate opens from «الدليل» on the receipt page:
/// the campaign card, the guide shortcuts, every offer rule and the general
/// conditions (TAG-108, M3 kit; see `docs/m3-catalog.md`).
///
/// Built only from the kit, top to bottom:
/// * Container: C-27 dialog, opened with [showTashilDialog] (F-17 fade and
///   scale). Full screen with a C-21 app bar and close button on compact
///   (< 600dp), a basic dialog up to 680dp wide on medium and up.
/// * Campaign card: P-07 [SummaryCard] (status label, minimum spend as the
///   prominent value, start and end dates as facts) and one C-23 row per
///   participating organisation.
/// * Guide: C-22 outlined card, C-01 tonal buttons «الهدايا» and «الفواتير».
/// * Rules: C-22 outlined card per rule; type as a `labelMedium` text, the
///   condition and the reward as C-23 rows, then one linked gift per line
///   (TAG-381: «N × اسم الهدية» in a direct gift offer, the name alone else).
/// * No rules: P-06 [EmptyState]. General conditions: C-22 + F-14.
///
/// The kit lives in `package:material_ui`, apart from the app's
/// `flutter/material` theme, and the dialog route is built under the
/// Navigator, outside the receipt page's [M3Scope]; so the dialog adds its
/// own [M3Scope]. Texts the Patrol and Maestro journeys look for stay as
/// they were: «دليل وقواعد الحملة», «N عروض», «N × اسم الهدية», «الهدايا»,
/// «الفواتير» and the «إغلاق الدليل» button.
class CampaignBriefDialog extends ConsumerStatefulWidget {
  final EventModel event;

  /// The rep page shown inside the brand portal (TAG-193): it starts on the
  /// portal's branch and never reads or changes the rep's own pinned branch.
  final bool isPortalPreview;
  final PortalBranchOption? portalBranch;

  const CampaignBriefDialog({
    super.key,
    required this.event,
    this.isPortalPreview = false,
    this.portalBranch,
  });

  /// Opens the brief with the M3 enter and exit transition.
  static Future<void> show(
    BuildContext context,
    EventModel event, {
    bool isPortalPreview = false,
    PortalBranchOption? portalBranch,
  }) {
    return showTashilDialog<void>(
      context: context,
      builder: (ctx) => CampaignBriefDialog(
        event: event,
        isPortalPreview: isPortalPreview,
        portalBranch: portalBranch,
      ),
    );
  }

  @override
  ConsumerState<CampaignBriefDialog> createState() => _CampaignBriefDialogState();
}

class _CampaignBriefDialogState extends ConsumerState<CampaignBriefDialog> {
  Stream<EventModel?>? _eventStream;
  String? _lastEventId;
  List<BranchModel> _dbBranches = const [];
  bool _branchesRequested = false;

  /// TAG-311: the offers whose whole product list the rep opened, by place and
  /// id: two offers of a campaign can have the same id.
  final Set<String> _openProductLists = {};

  /// Loads branch docs once (only for multi-chain campaigns) so chain
  /// membership is resolved by branch ID instead of by name.
  void _ensureDbBranches(EventModel event) {
    if (_branchesRequested) return;
    if (BranchChainResolver.splitChainNames(event.retailChainName).length < 2) return;
    _branchesRequested = true;
    Future(() async {
      try {
        // TAG-71: campaign branches only (anonymous reps can't list all).
        final list = await ref.read(retailChainsServiceProvider).getCampaignBranches(
              branchIds: event.branchIds,
              retailChainId: event.retailChainId,
            );
        if (mounted) setState(() => _dbBranches = list);
      } catch (_) {}
    });
  }

  static EventModel? _eventIn(DocumentSnapshot<Map<String, dynamic>> doc) {
    try {
      return doc.exists ? EventModel.fromFirestore(doc) : null;
    } catch (_) {
      return null;
    }
  }

  Stream<EventModel?>? _ensureEventStream() {
    if (_eventStream == null || _lastEventId != widget.event.id) {
      _lastEventId = widget.event.id;
      try {
        final own = ref.read(repCampaignSourceProvider);
        if (own?.eventOf(widget.event.id) != null) {
          _eventStream = own!.watch(widget.event.id);
        } else if (widget.event.id.isNotEmpty) {
          final firestore = ref.read(firestoreProvider);
          _eventStream = firestore.collection('events').doc(widget.event.id).snapshots().map(_eventIn);
        }
      } catch (_) {
        _eventStream = null;
      }
    }
    return _eventStream;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final isAr = strings.isAr;
    final currencySymbol = ref.watch(activeCountryProvider).currencySymbolFor(strings.languageCode);
    final eventStream = _ensureEventStream();

    return M3Scope(
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: StreamBuilder<EventModel?>(
          stream: eventStream,
          builder: (context, snapshot) {
            final liveEvent = snapshot.data ?? widget.event;
            final compact =
                MediaQuery.sizeOf(context).width < TashilSizes.compactMax;
            final body = _buildBody(
              context: context,
              strings: strings,
              event: liveEvent,
              currencySymbol: currencySymbol,
            );
            final footer = _buildFooter(context, strings);
            final title = Text(
              strings.repGuideHeading(app: RepAppScope.of(context)),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            );

            if (compact) {
              return Dialog.fullscreen(
                child: Scaffold(
                  appBar: AppBar(
                    leading: CloseButton(
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                    title: title,
                  ),
                  body: body,
                  bottomNavigationBar: SafeArea(child: footer),
                ),
              );
            }

            return Dialog(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 680,
                  maxHeight: MediaQuery.sizeOf(context).height * 0.88,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        TashilSpacing.xl,
                        TashilSpacing.lg,
                        TashilSpacing.sm,
                        TashilSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: DefaultTextStyle.merge(
                              style: Theme.of(context).textTheme.headlineSmall,
                              child: title,
                            ),
                          ),
                          CloseButton(
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ],
                      ),
                    ),
                    const Divider(height: 1),
                    Flexible(child: body),
                    const Divider(height: 1),
                    footer,
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required AppStrings strings,
    required EventModel event,
    required String currencySymbol,
  }) {
    final rules = event.promotionalRules;
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(TashilSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildCampaignOverviewCard(
            context: context,
            event: event,
            currencySymbol: currencySymbol,
            strings: strings,
          ),
          // TAG-278: in the rep app the menu has the gifts and the receipts.
          if (!RepAppScope.of(context)) ...[
            const SizedBox(height: TashilSpacing.md),
            _buildCampaignGuideSection(context: context, event: event, strings: strings),
          ],
          const SizedBox(height: TashilSpacing.xl),
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.repGuideOffers(app: RepAppScope.of(context)),
                  style: textTheme.titleMedium,
                ),
              ),
              const SizedBox(width: TashilSpacing.sm),
              Text(
                strings.repGuideOffersCount(rules.length),
                style: textTheme.labelLarge?.copyWith(color: scheme.primary),
              ),
            ],
          ),
          const SizedBox(height: TashilSpacing.sm),
          if (rules.isEmpty)
            Card.outlined(
              margin: EdgeInsets.zero,
              child: EmptyState(
                icon: Icons.rule_rounded,
                title: strings.noSpecificPromotionalRules,
              ),
            )
          else
            for (final (index, rule) in rules.indexed)
              _buildRuleCard(
                context: context,
                strings: strings,
                rule: rule,
                index: index,
                currencySymbol: currencySymbol,
              ),
          // TAG-289: in the app the first card already has the branches and the
          // minimum spend.
          if (!RepAppScope.of(context)) ...[
            const SizedBox(height: TashilSpacing.md),
            _buildGeneralConditionsCard(
              context: context,
              strings: strings,
              event: event,
              currencySymbol: currencySymbol,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, AppStrings strings) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TashilSpacing.lg,
        vertical: TashilSpacing.md,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FilledButton.tonalIcon(
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.check_rounded),
            label: Text(RepLabel.close.or(context, strings.closeBriefDialog)),
          ),
        ],
      ),
    );
  }

  /// «دليل وقواعد الحملة»: the quick reference with shortcuts to the prizes
  /// and invoices dialogs.
  Widget _buildCampaignGuideSection({
    required BuildContext context,
    required EventModel event,
    required AppStrings strings,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Card.outlined(
      margin: EdgeInsets.zero,
      semanticContainer: false,
      child: Padding(
        padding: const EdgeInsets.only(bottom: TashilSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _row(
              context,
              leading: CircleAvatar(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                child: const Icon(Icons.menu_book_rounded),
              ),
              title: strings.repGuideTitle,
              subtitle: strings.repGuideSubtitle,
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
              child: Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => CampaignGiftBalanceDialog.show(
                        context,
                        event,
                        isPortalPreview: widget.isPortalPreview,
                        portalBranch: widget.portalBranch,
                      ),
                      icon: const Icon(Icons.card_giftcard_rounded),
                      label: Text(strings.repGuidePrizesBtn),
                    ),
                  ),
                  const SizedBox(width: TashilSpacing.sm),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      onPressed: () => PromoterInvoicesDialog.show(
                        context,
                        event,
                        isPortalPreview: widget.isPortalPreview,
                        portalBranch: widget.portalBranch,
                      ),
                      icon: const Icon(Icons.receipt_long_rounded),
                      label: Text(strings.repGuideInvoicesBtn),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCampaignOverviewCard({
    required BuildContext context,
    required EventModel event,
    required String currencySymbol,
    required AppStrings strings,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final app = RepAppScope.of(context);
    // The app shows the same date shape as its receipts log, left to right.
    final dateFormat = app ? DateFormat('dd/MM/yyyy', 'en') : DateFormat('yyyy/MM/dd');
    String day(DateTime? d) => d == null
        ? '—'
        : app
            ? '\u2066${dateFormat.format(d)}\u2069'
            : dateFormat.format(d);
    final startDateStr = day(campaignFirstDay(event.startDate));
    final endDateStr = day(campaignLastDay(event.endDate));
    final groups = app && event.isAllBranches
        ? [
            for (final chain in BranchChainResolver.splitChainNames(event.retailChainName))
              MapEntry(chain, const <String>[]),
          ]
        : _organizationGroups(event, strings);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryCard(
          icon: Icons.campaign_rounded,
          title: event.eventName,
          subtitle: event.targetCompany,
          labels: [
            event.isActive
                ? SummaryLabel(
                    strings.repGuideActive(app: app),
                    container: app ? scheme.secondaryContainer : scheme.tertiaryContainer,
                    onContainer: app ? scheme.onSecondaryContainer : scheme.onTertiaryContainer,
                  )
                : SummaryLabel(
                    strings.repGuideInactiveLabel,
                    container: scheme.surfaceContainerHighest,
                    onContainer: scheme.onSurfaceVariant,
                  ),
          ],
          trailingValue: event.minimumSpend > 0
              ? '${event.minimumSpend.toInt()} $currencySymbol'
              : null,
          trailingCaption: event.minimumSpend > 0
              ? strings.repGuideMinimumSpend
              : null,
          facts: [
            SummaryFact(
              label: strings.repGuideFrom,
              value: startDateStr,
              icon: Icons.event_rounded,
            ),
            SummaryFact(
              label: strings.repGuideTo(app: app),
              value: endDateStr,
              icon: Icons.event_available_rounded,
            ),
          ],
          margin: EdgeInsets.zero,
        ),
        if (app || groups.isNotEmpty) ...[
          const SizedBox(height: TashilSpacing.md),
          Text(
            strings.repGuideBranches(app: app),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: TashilSpacing.sm),
          Card.outlined(
            margin: EdgeInsets.zero,
            child: Column(
              children: [
                if (groups.isEmpty)
                  ListTile(
                    leading: CircleAvatar(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      child: const Icon(Icons.storefront_rounded),
                    ),
                    title: Text(strings.repGuideAllBranches),
                  ),
                for (final g in groups)
                  if (app && g.value.isNotEmpty)
                    _buildChainTile(
                      context: context,
                      chain: g.key,
                      branches: g.value,
                      strings: strings,
                    )
                  else
                    _buildOrganizationTile(
                      context: context,
                      orgName: g.key,
                      branches: g.value,
                      strings: strings,
                    ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  /// Groups the campaign's participating branches by organization (retail chain).
  /// Chain membership is resolved ID-first (branchIds[i] -> branch doc ->
  /// retailChainId); name matching is only a fallback for legacy events.
  List<MapEntry<String, List<String>>> _organizationGroups(EventModel event, AppStrings strings) {
    _ensureDbBranches(event);
    final orgs = BranchChainResolver.splitChainNames(event.retailChainName);
    final branches = <String>[];
    for (var i = 0; i < event.branchIds.length || i < event.branchNames.length; i++) {
      final n = i < event.branchNames.length ? event.branchNames[i].trim() : '';
      final id = i < event.branchIds.length ? event.branchIds[i].trim() : '';
      final label = n.isNotEmpty ? n : id;
      if (label.isNotEmpty && !branches.contains(label)) branches.add(label);
    }
    if (orgs.isEmpty) {
      if (branches.isEmpty) return const [];
      return [MapEntry(strings.repGuideParticipatingBranches, branches)];
    }
    if (orgs.length == 1) return [MapEntry(orgs.first, branches)];
    return BranchChainResolver.groupBranchesByChain(
      retailChainId: event.retailChainId,
      retailChainName: event.retailChainName,
      branchIds: event.branchIds,
      branchNames: event.branchNames,
      dbBranches: _dbBranches,
      unknownToAllChains: false,
    ).entries.toList();
  }

  /// One organisation (C-23): name, branch count and the branch names as
  /// plain text (display-only values are not chips).
  Widget _buildOrganizationTile({
    required BuildContext context,
    required String orgName,
    required List<String> branches,
    required AppStrings strings,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: CircleAvatar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        child: const Icon(Icons.business_rounded),
      ),
      title: Text(orgName),
      subtitle: branches.isEmpty ? null : Text(branches.join(' • ')),
      trailing: Text(
        branches.isEmpty
            ? strings.repGuideAllBranches
            : strings.repGuideBranchCount(branches.length),
        style: Theme.of(context).textTheme.labelMedium,
      ),
    );
  }

  /// TAG-311, app only: a chain is one closed row with its branch count; a tap
  /// opens its branches, one per line. The key keeps an open chain open when
  /// the campaign or the branch docs arrive again.
  Widget _buildChainTile({
    required BuildContext context,
    required String chain,
    required List<String> branches,
    required AppStrings strings,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return ExpansionTile(
      key: PageStorageKey('rep_guide_chain_$chain'),
      shape: const Border(),
      leading: CircleAvatar(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        child: const Icon(Icons.business_rounded),
      ),
      // The count goes under a long name instead of squeezing it.
      title: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: TashilSpacing.sm,
        children: [
          Text(chain),
          Text(
            strings.repGuideBranchCount(branches.length),
            style: Theme.of(context).textTheme.labelMedium,
          ),
        ],
      ),
      childrenPadding: const EdgeInsetsDirectional.fromSTEB(
        TashilSpacing.xl,
        0,
        TashilSpacing.lg,
        TashilSpacing.md,
      ),
      children: [for (final b in branches) _bullet(context, b)],
    );
  }

  /// One line of a list, with a dot before it.
  Widget _bullet(BuildContext context, String text) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: TashilSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '•',
            semanticsLabel: '',
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.primary),
          ),
          const SizedBox(width: TashilSpacing.sm),
          Expanded(
            child: Text(
              text,
              style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  /// TAG-311, app only: the condition as lines, the amount first and then one
  /// product per line. A long list shows the first few and a button for the
  /// rest, built only when it is opened.
  Widget _buildConditionLines(
    BuildContext context,
    AppStrings strings,
    String offerKey,
    RuleConditionLines lines,
  ) {
    final textTheme = Theme.of(context).textTheme;
    final open = _openProductLists.contains(offerKey);
    final long = lines.items.length > _shortListLength;
    final shown = long && !open ? lines.items.take(_shortListLength) : lines.items;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(lines.amount, style: textTheme.bodyMedium),
        const SizedBox(height: TashilSpacing.xs),
        Text(lines.listTitle, style: textTheme.labelMedium),
        for (final item in shown) _bullet(context, item),
        if (long)
          TextButton(
            key: ValueKey('rep_guide_products_$offerKey'),
            onPressed: () => setState(
              () => open ? _openProductLists.remove(offerKey) : _openProductLists.add(offerKey),
            ),
            child: Text(
              open ? strings.repGuideShowLess : strings.repGuideShowAll(lines.items.length),
            ),
          ),
      ],
    );
  }

  /// A list-style row (C-23 layout: leading, title, supporting text) that
  /// keeps every text as its own semantics node. `ListTile` merges its texts
  /// into one, and the delegate journeys (Maestro on web) look for some of
  /// these texts on their own.
  Widget _row(
    BuildContext context, {
    required Widget leading,
    required String title,
    String? subtitle,
    Widget? subtitleWidget,
    CrossAxisAlignment alignment = CrossAxisAlignment.center,
    double bottom = TashilSpacing.md,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        TashilSpacing.lg,
        TashilSpacing.md,
        TashilSpacing.lg,
        bottom,
      ),
      child: Row(
        crossAxisAlignment: alignment,
        children: [
          IconTheme.merge(
            data: IconThemeData(color: scheme.onSurfaceVariant),
            child: leading,
          ),
          const SizedBox(width: TashilSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: textTheme.bodyLarge),
                if (subtitleWidget != null)
                  subtitleWidget
                else if (subtitle != null)
                  Text(
                    subtitle,
                    style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// TAG-381: one gift per line under the reward text. The list only says which
  /// gifts can come out, so it has names and no numbers; a direct gift offer
  /// ([counted]) hands over every gift in it, so its numbers stay. Without a
  /// reward text (TAG-131), or when it is the only gift's name, nothing is
  /// written above the gifts.
  Widget _giftLines(
    BuildContext context,
    AppStrings strings,
    PromotionalRuleItem rule, {
    required bool app,
    required bool counted,
  }) {
    final theme = Theme.of(context);
    final gifts = rule.linkedGifts;
    final reward = rule.rewardValue.trim();
    final repeated = !counted && gifts.length == 1 && gifts.single.giftName.trim() == reward;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (reward.isNotEmpty && !repeated)
          Text(
            ruleRewardText(strings, rule, app: app),
            style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        for (final g in gifts)
          Padding(
            padding: const EdgeInsets.only(top: TashilSpacing.sm),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  g.isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded,
                  size: 20,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: TashilSpacing.sm),
                Expanded(
                  child: Text(
                    counted ? '${g.quantity} × ${g.giftName}' : g.giftName,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildRuleCard({
    required BuildContext context,
    required AppStrings strings,
    required PromotionalRuleItem rule,
    required int index,
    required String currencySymbol,
  }) {
    final isExplicitVoucher = rule.rewardType == 'voucher' ||
        rule.rewardValue.contains('فواتشر') ||
        rule.rewardValue.contains('قسيمة') ||
        rule.rewardValue.toLowerCase().contains('voucher');
    final isExplicitProduct = rule.rewardType == 'free_product' ||
        rule.rewardType == 'game_spin' ||
        rule.rewardValue.contains('هدية') ||
        rule.rewardValue.contains('منتج') ||
        (rule.linkedGifts.isNotEmpty && rule.linkedGifts.every((g) => !g.isVoucher));

    final isVoucher = isExplicitVoucher && !isExplicitProduct;
    final app = RepAppScope.of(context);
    final lines = app ? ruleConditionLines(strings, rule, currencySymbol) : null;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: TashilSpacing.sm),
      // Each text stays its own node: Maestro looks for the reward text alone.
      semanticContainer: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _row(
            context,
            leading: CircleAvatar(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              child: Icon(
                isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded,
              ),
            ),
            title: rule.ruleTitle,
            subtitleWidget: Text(
              isVoucher ? strings.voucherRewardLabel : strings.repGuideGift(app: app),
              style: textTheme.labelMedium?.copyWith(
                color: isVoucher ? scheme.secondary : scheme.tertiary,
              ),
            ),
          ),
          const Divider(height: 1, indent: TashilSpacing.lg, endIndent: TashilSpacing.lg),
          _row(
            context,
            leading: const Icon(Icons.shopping_cart_outlined),
            title: strings.repGuideCondition(app: app),
            subtitle: ruleConditionText(strings, rule, currencySymbol, app: app),
            subtitleWidget:
                lines == null ? null : _buildConditionLines(context, strings, '$index:${rule.id}', lines),
            alignment: lines == null ? CrossAxisAlignment.center : CrossAxisAlignment.start,
            // The «الكل (N)» button brings its own space.
            bottom: lines != null && lines.items.length > _shortListLength ? 0 : TashilSpacing.md,
          ),
          _row(
            context,
            leading: Icon(isVoucher ? Icons.payments_rounded : Icons.redeem_rounded),
            title: strings.repGuideGet(app: app),
            subtitle: ruleRewardText(strings, rule, app: app),
            subtitleWidget: rule.linkedGifts.isEmpty
                ? null
                : _giftLines(
                    context,
                    strings,
                    rule,
                    app: app,
                    counted: ruleGiftPick(widget.event, rule) == RepGiftPick.direct,
                  ),
            alignment: rule.linkedGifts.isEmpty ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          ),
        ],
      ),
    );
  }

  Widget _buildGeneralConditionsCard({
    required BuildContext context,
    required AppStrings strings,
    required EventModel event,
    required String currencySymbol,
  }) {
    final branchesText = event.isAllBranches || event.branchNames.isEmpty
        ? strings.allBranchesScope
        : event.branchNames.join(' • ');
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    Widget bullet(IconData icon, String label) => Padding(
          padding: const EdgeInsets.only(top: TashilSpacing.sm),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(icon, size: 18, color: scheme.primary),
              const SizedBox(width: TashilSpacing.sm),
              Expanded(
                child: Text(
                  label,
                  style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],
          ),
        );

    return Card.filled(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.lg),
        child: ReadingWidth(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.campaignGeneralConditions,
                style: textTheme.titleSmall?.copyWith(color: scheme.primary),
              ),
              bullet(Icons.store_rounded, strings.repGuideBranchesCondition(branchesText)),
              bullet(
                Icons.qr_code_scanner_rounded,
                strings.repGuideReceiptAuditCondition,
              ),
              if (event.minimumSpend > 0)
                bullet(
                  Icons.receipt_long_rounded,
                  strings.repGuideMinInvoiceCondition(event.minimumSpend.toInt(), currencySymbol),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// TAG-289: the wheel spin is the one reward text the app translates; anything
/// else the admin wrote is shown as it is.
@visibleForTesting
String ruleRewardText(AppStrings strings, PromotionalRuleItem rule, {bool app = false}) {
  final reward = rule.displayReward;
  if (reward.isEmpty) return strings.repGuideNoReward;
  if (app && reward.trim() == 'لفة على عجلة الحظ') {
    return strings.repGuideWheelSpin;
  }
  return reward;
}

String _money(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

final _countedItems = RegExp(r'^\d+ صنف( \S+)* محدد من الكتالوج$');

/// TAG-131: the rep guide's condition line. A spend rule shows its amount, and
/// a rule with no trigger text shows how many catalog items it lists, never «[]».
String ruleConditionText(
  AppStrings strings,
  PromotionalRuleItem rule,
  String currencySymbol, {
  bool app = false,
}) {
  var trigger = rule.triggerProduct.trim();
  // TAG-279: the editor writes «N صنف محدد من الكتالوج» for more than 3 picked
  // items. That is a count, not a product name; a real name always stays.
  if (app && _countedItems.hasMatch(trigger)) trigger = '';
  final count = rule.listedItemCount;
  var products = trigger.isNotEmpty
      ? trigger
      : app
          ? strings.repGuideOfferItems
          : (count > 0 ? strings.repGuideListedItems(count) : strings.repGuideCampaignProducts);
  if (rule.isCombo) {
    final brands = rule.requiredBrands.where((b) => b.trim().isNotEmpty).toList();
    products = strings.repGuideTogether(brands.isNotEmpty ? brands.join(strings.repGuideAnd) : products);
  }
  if (rule.isSpendBased && app) {
    return rule.hasSpendRange
        ? strings.repGuideSpendRangeShort(_money(rule.minSpend), _money(rule.maxSpend!), currencySymbol, products)
        : strings.repGuideSpendFromShort(_money(rule.minSpend), currencySymbol, products);
  }
  if (rule.isSpendBased) {
    if (rule.hasSpendRange) {
      return strings.repGuideSpendRange(_money(rule.minSpend), _money(rule.maxSpend!), currencySymbol, products);
    }
    return strings.repGuideSpendFrom(_money(rule.minSpend), currencySymbol, products);
  }
  if (rule.isCombo) return strings.repGuideBuyQuantityOf(rule.minQuantity, products);
  // No trigger and no list: the TAG-134 text («N قطعة من منتجات العرض»).
  if (trigger.isNotEmpty || count == 0) return strings.repGuideBuyQuantity(rule.minQuantity, trigger);
  return strings.repGuideBuyQuantityOf(rule.minQuantity, products);
}

/// TAG-311: how many products an offer shows before «الكل».
const _shortListLength = 5;

/// TAG-311: the app's condition in parts, instead of one long sentence.
@visibleForTesting
class RuleConditionLines {
  final String amount;
  final String listTitle;
  final List<String> items;

  const RuleConditionLines(this.amount, this.listTitle, this.items);
}

/// Null when the rule has nothing to list (no names, or its products live
/// outside the campaign document): [ruleConditionText] is shown then.
@visibleForTesting
RuleConditionLines? ruleConditionLines(
  AppStrings strings,
  PromotionalRuleItem rule,
  String currencySymbol,
) {
  final brands = [
    if (rule.isCombo)
      for (final b in rule.requiredBrands)
        if (b.trim().isNotEmpty) b.trim(),
  ];
  // «Every company product except ...» is not a list of names either.
  final unlisted = rule.isSetBacked || rule.productScope != null;
  final items = brands.isNotEmpty
      ? brands
      : unlisted
          ? const <String>[]
          : ruleProductNames(rule);
  if (items.isEmpty) return null;

  final amount = !rule.isSpendBased
      ? strings.repGuideBuyPieces(rule.minQuantity)
      : rule.hasSpendRange
          ? strings.repGuideSpendRangeAmount(_money(rule.minSpend), _money(rule.maxSpend!), currencySymbol)
          : strings.repGuideSpendAmount(_money(rule.minSpend), currencySymbol);

  // The admin's own words («كل منتجات كلير») stay. The editor's «a، b، c» or
  // «N صنف محدد من الكتالوج» only repeats the list below it.
  final trigger = rule.triggerProduct.trim();
  final ownWords = trigger.isNotEmpty &&
      !_countedItems.hasMatch(trigger) &&
      !_onlyRepeats(trigger, rule.selectedProductNames);
  final title = rule.isCombo
      ? strings.repGuideAllTogether
      : ownWords
          ? strings.repGuideFromProducts(trigger)
          : strings.repGuideFromThese;
  return RuleConditionLines(amount, title, items);
}

bool _onlyRepeats(String text, List<String> names) {
  final longestFirst = [
    for (final n in names)
      if (n.trim().isNotEmpty) n.trim(),
  ]..sort((a, b) => b.length.compareTo(a.length));
  var rest = text;
  for (final n in longestFirst) {
    rest = rest.replaceAll(n, '');
  }
  return rest.replaceAll(RegExp(r'[\s،,]'), '').isEmpty;
}

/// One name per barcode, so the extra spellings of a product (TAG-256) are not
/// shown as products. Brands are never in this list. Names and barcodes that
/// do not line up can't be paired: every different name is kept.
@visibleForTesting
List<String> ruleProductNames(PromotionalRuleItem rule) {
  final names = [for (final n in rule.selectedProductNames) n.trim()];
  final barcodes = [for (final b in rule.selectedBarcodes) b.trim()];
  if (names.length != barcodes.length) {
    return {...names.where((n) => n.isNotEmpty)}.toList();
  }
  final letter = RegExp(r'\p{L}', unicode: true);
  final byBarcode = <String, String>{};
  for (var i = 0; i < names.length; i++) {
    if (names[i].isEmpty) continue;
    final key = barcodes[i].isEmpty ? 'name:${names[i]}' : barcodes[i];
    final kept = byBarcode[key];
    // «15225» is a misread price; the product's real name wins over it.
    if (kept == null || (!letter.hasMatch(kept) && letter.hasMatch(names[i]))) {
      byBarcode[key] = names[i];
    }
  }
  return {...byBarcode.values}.toList();
}
