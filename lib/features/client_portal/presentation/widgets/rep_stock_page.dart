import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/motion.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/button_group.dart';
import '../../../../core/design/widgets/date_time_fields.dart';
import '../../../../core/design/widgets/loading_indicator.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/rep_label.dart';
import '../../../../core/widgets/enter_motion.dart';
import '../../../admin/domain/event_model.dart';
import '../../../company_portal/domain/portal_branch_filter.dart';
import '../../domain/branch_spend.dart';
import '../../domain/rep_branch_stock.dart';
import '../../domain/rep_branch_store.dart';
import 'branch_spend_view.dart';

/// The rep app's «الرصيد» (TAG-278, TAG-280): what the rep's own branch has
/// left, and what it gave. The stock follows the campaigns of the rep page and
/// is not read here; the gifts given are asked for when their tab opens.
class RepStockPage extends ConsumerStatefulWidget {
  const RepStockPage({
    super.key,
    required this.stock,
    required this.branch,
    required this.index,
  });

  final ValueListenable<RepStockNow> stock;
  final PortalBranchOption branch;
  final PortalBranchIndex index;

  @override
  ConsumerState<RepStockPage> createState() => _RepStockPageState();
}

class _RepStockPageState extends ConsumerState<RepStockPage> {
  bool _given = false;

  /// Null is the whole campaign.
  late DateTime? _day = _daysAgo(0);

  /// When the server last confirmed the stock on screen.
  DateTime? _confirmedAt;

  /// TAG-390: how often the server came back; «المنصرف» asks again then.
  int _returns = 0;
  bool _wasConfirmed = false;

  static DateTime _daysAgo(int days) {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - days);
  }

  @override
  void initState() {
    super.initState();
    widget.stock.addListener(_noteTime);
    _noteTime();
  }

  @override
  void dispose() {
    widget.stock.removeListener(_noteTime);
    super.dispose();
  }

  String? _nameIn(EventModel event) => repBranchName(widget.index, widget.branch, event);

  void _noteTime() {
    final confirmed = widget.stock.value.confirmed;
    if (confirmed) _confirmedAt = DateTime.now();
    if (confirmed && !_wasConfirmed) _returns++;
    _wasConfirmed = confirmed;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    return M3Scope(
      child: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(title: Text(RepLabel.stock.or(context, strings.repMenuStock))),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: ValueListenableBuilder(
                  valueListenable: widget.stock,
                  builder: (context, now, _) => ListView(
                    padding: const EdgeInsets.all(TashilSpacing.page),
                    children: _content(context, strings, now),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context, AppStrings strings, RepStockNow now) {
    const gap = SizedBox(height: TashilSpacing.md);
    // A campaign without this branch is left out: its gifts are not «finished»
    // here, and its total is not this branch's.
    final events = [
      for (final e in now.events)
        if (_nameIn(e) != null && widget.index.inEvent(widget.branch, e) != null) e,
    ];
    return [
      ButtonGroup<bool>(
        variant: ButtonGroupVariant.connected,
        expand: true,
        items: [
          ButtonGroupItem(value: false, label: RepLabel.stock.or(context, strings.promoterStockBalanceTab)),
          ButtonGroupItem(value: true, label: RepLabel.given.or(context, strings.promoterDailyDisbursalTab)),
        ],
        selected: {_given},
        onSelectionChanged: (s) => setState(() => _given = s.first),
      ),
      const SizedBox(height: TashilSpacing.lg),
      if (_given) ...[..._dayPicker(context, strings), gap],
      if (events.isEmpty) _note(context, Icons.info_outline_rounded, strings.repBranchInNoCampaign),
      for (final e in events) ...[
        if (events.length > 1) Text(e.eventName, style: Theme.of(context).textTheme.titleMedium),
        if (_given) _givenIn(context, strings, e) else ..._leftIn(context, strings, e),
        gap,
      ],
      if (!_given)
        QuietLine(
          now.confirmed && _confirmedAt != null
              ? strings.repBalanceUpdatedAt(
                  MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(_confirmedAt!)),
                )
              : strings.repStockSaved,
        ),
    ];
  }

  List<Widget> _dayPicker(BuildContext context, AppStrings strings) => [
    DateField(
      label: strings.repGivenDay,
      value: _day,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: _daysAgo(0),
      onChanged: (d) => setState(() => _day = d == null ? null : DateTime(d.year, d.month, d.day)),
    ),
    const SizedBox(height: TashilSpacing.sm),
    Wrap(
      spacing: TashilSpacing.sm,
      children: [
        for (final (label, day) in [
          (RepLabel.today.or(context, strings.todayShortcut), _daysAgo(0)),
          (strings.repGivenYesterday, _daysAgo(1)),
          (strings.repGivenAll, null),
        ])
          ChoiceChip(
            label: Text(label),
            showCheckmark: false,
            selected: _day == day,
            onSelected: (_) => setState(() => _day = day),
          ),
      ],
    ),
  ];

  List<Widget> _leftIn(BuildContext context, AppStrings strings, EventModel event) {
    // TAG-277: the branch's rows are still on their way: not «nothing here».
    if (!event.coversBranch(_nameIn(event))) {
      return const [Center(child: DelayedLoadingIndicator())];
    }
    final stock = RepBranchStock.of(event, widget.branch);
    if (stock == null) {
      return [_note(context, Icons.info_outline_rounded, strings.repStockUntracked)];
    }
    if (stock.gifts.isEmpty) {
      return [
        _total(context, strings.repStockRemaining, strings.repStockGifts(0)),
        _note(context, Icons.inventory_2_outlined, strings.repStockEmpty),
      ];
    }
    return [
      _total(context, strings.repStockRemaining, strings.repStockGifts(stock.left)),
      if (stock.shared) _note(context, Icons.groups_rounded, strings.repStockShared),
      for (final (i, g) in stock.gifts.indexed)
        _gift(
          context,
          order: i,
          name: g.name,
          isVoucher: g.isVoucher,
          count: g.left,
          share: g.total <= 0 ? 0 : (g.left / g.total).clamp(0.0, 1.0),
        ),
    ];
  }

  /// Asks for the same view the rep page asked for early (TAG-257), so today
  /// opens with its numbers.
  Widget _givenIn(BuildContext context, AppStrings strings, EventModel event) => BranchSpendView(
    key: ValueKey(event.id),
    quiet: true,
    load: ref.watch(branchSpendLoaderProvider),
    query: BranchSpendQuery(
      campaignId: event.id,
      branchName: _nameIn(event),
      day: _day,
    ),
    // A gift given in this branch changes what it has left.
    refreshOn: (RepBranchStock.of(event, widget.branch)?.left, _returns),
    failedText: strings.repBalanceLogFailed,
    retryText: RepLabel.retry.or(context, strings.wheelTryAgain),
    builder: (spend) {
      final lines = spend.lines(RepBranchStock.rowsOf(event, widget.branch));
      if (lines.isEmpty) {
        return [_note(context, Icons.card_giftcard_rounded, strings.repGivenNone)];
      }
      return [
        _total(
          context,
          strings.repGivenTotal,
          strings.repStockGifts(lines.fold(0, (sum, l) => sum + l.pieces)),
        ),
        for (final (i, l) in lines.indexed)
          _gift(
            context,
            order: i,
            name: l.name.isEmpty ? strings.repGivenOther : l.name,
            isVoucher: l.isVoucher,
            count: l.pieces,
          ),
      ];
    },
  );

  Widget _total(BuildContext context, String label, String value) {
    final tt = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.xs, vertical: TashilSpacing.sm),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: tt.bodyLarge?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
            ),
          ),
          Text(value, style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }

  Widget _note(BuildContext context, IconData icon, String text) {
    final color = Theme.of(context).colorScheme.onSurfaceVariant;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: TashilSpacing.sm),
      child: Row(
        spacing: TashilSpacing.sm,
        children: [
          Icon(icon, color: color),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: color)),
          ),
        ],
      ),
    );
  }

  Widget _gift(
    BuildContext context, {
    required int order,
    required String name,
    required bool isVoucher,
    required int count,
    double? share,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return EnterMotion(
      order: order,
      child: Card.filled(
        margin: const EdgeInsets.only(bottom: TashilSpacing.sm),
        color: cs.surfaceContainerHigh,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(TashilRadius.extraLarge)),
        child: Padding(
          padding: const EdgeInsets.all(TashilSpacing.lg),
          child: Row(
            spacing: TashilSpacing.lg,
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: cs.primaryContainer,
                foregroundColor: cs.onPrimaryContainer,
                child: Icon(isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: TashilSpacing.sm,
                  children: [
                    Text(name, style: tt.titleMedium),
                    if (share != null)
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
              Text(
                '$count',
                style: tt.headlineMedium?.copyWith(
                  color: count > 0 ? cs.primary : cs.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
