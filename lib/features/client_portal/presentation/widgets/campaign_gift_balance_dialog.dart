import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/widgets/report_scope_line.dart';
import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/widgets/button_group.dart';
import '../../../../core/design/widgets/dialogs.dart';
import '../../../../core/design/widgets/loading_indicator.dart';
import '../../../../core/design/widgets/pos_widgets.dart' show EmptyState;
import '../../../../core/design/widgets/summary_card.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/constants/country_currency_config.dart';
import '../../../admin/domain/event_model.dart';
import '../../../company_portal/domain/portal_branch_filter.dart';
import '../../domain/branch_spend.dart';
import '../../domain/rep_branch_store.dart';

/// Gift stock for the delegate: the daily disbursal log (date navigation)
/// and each branch's remaining stock (TAG-109, M3 kit; `docs/m3-catalog.md`).
///
/// Built only from the kit, top to bottom:
/// * Container: C-27 dialog opened with [showTashilDialog] (F-17). Full
///   screen with a C-21 app bar on compact (< 600dp), a basic dialog up to
///   680dp wide on medium and up (the brand portal previews it on desktop).
/// * Mode: C-06 connected button group («حركة السحب…» / «رصيد ومخزون
///   الهدايا»).
/// * Branch: C-10 select menu (`DropdownMenu`) and a pin/unpin text button.
/// * Date: C-02 previous/next icon buttons, the date as a C-01 tonal button
///   opening the date picker (C-14), C-11 chips for today and all time.
/// * Numbers: P-07 [SummaryCard] (gifts given as the prominent value;
///   vouchers and «N فاتورة» as facts).
/// * Gifts: C-22 outlined cards with a C-23 row each («متبقي X من إجمالي Y»
///   stays in the same row as the gift name), a status label in the P-02
///   stock colours, and a C-32 progress bar.
/// * Nothing allocated: P-06 [EmptyState].
///
/// The gifts given come from the server ([BranchSpend], TAG-220): while they
/// load there is a loading indicator, and when they fail a message with a
/// retry button, never a zero. The remaining stock comes from the campaign.
/// Texts the Maestro and Patrol journeys look for stay as they were.
class CampaignGiftBalanceDialog extends ConsumerStatefulWidget {
  final EventModel event;

  /// The rep page shown inside the brand portal (TAG-193): it starts on the
  /// portal's branch and never reads or changes the rep's own pinned branch.
  final bool isPortalPreview;
  final PortalBranchOption? portalBranch;

  const CampaignGiftBalanceDialog({
    super.key,
    required this.event,
    this.isPortalPreview = false,
    this.portalBranch,
  });

  /// Opens the dialog with the M3 enter and exit transition.
  static Future<void> show(
    BuildContext context,
    EventModel event, {
    bool isPortalPreview = false,
    PortalBranchOption? portalBranch,
  }) {
    return showTashilDialog<void>(
      context: context,
      builder: (ctx) => CampaignGiftBalanceDialog(
        event: event,
        isPortalPreview: isPortalPreview,
        portalBranch: portalBranch,
      ),
    );
  }

  @override
  ConsumerState<CampaignGiftBalanceDialog> createState() => _CampaignGiftBalanceDialogState();
}

class _CampaignGiftBalanceDialogState extends ConsumerState<CampaignGiftBalanceDialog> {
  ColorScheme get colorScheme => Theme.of(context).colorScheme;

  String? _selectedBranchKey;

  /// The portal's picked branch is not in this campaign, until the user picks
  /// one here by hand.
  bool _portalBranchMissing = false;

  /// The saved branch was looked up, so the log is asked for once.
  bool _branchReady = false;
  String? _pinnedBranchKey;

  // View Tabs: 0 = Daily Disbursals / Handover, 1 = Remaining Stock Balance
  int _selectedTab = 0;

  // Date Filter for Daily Handover View
  late DateTime _selectedDate;
  bool _isAllTime = false;

  FirebaseFirestore? _lastFirestore;
  String? _lastEventId;
  Stream<DocumentSnapshot<Map<String, dynamic>>>? _eventDocStream;

  void _ensureStreams(FirebaseFirestore firestore) {
    if (_lastFirestore == firestore && _lastEventId == widget.event.id && _eventDocStream != null) {
      return;
    }
    _lastFirestore = firestore;
    _lastEventId = widget.event.id;
    if (widget.event.id.isNotEmpty) {
      _eventDocStream = firestore.collection('events').doc(widget.event.id).snapshots();
    }
  }

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    if (widget.isPortalPreview) {
      final branch = widget.portalBranch;
      if (branch != null) {
        final name = branch.nameIn(widget.event);
        _portalBranchMissing = name == null;
        _selectedBranchKey = name ?? 'all';
      }
      _branchReady = true;
    } else {
      _loadSavedBranch();
    }
  }

  // TAG-198: the same saved choice as the page and «الفواتير».
  final RepBranchStore _branchStore = RepBranchStore();
  late final PortalBranchIndex _branchIndex = RepBranchStore.indexFor([widget.event]);

  PortalBranchOption _branchFor(String key) => _branchIndex.branches.firstWhere(
        (b) => b.nameIn(widget.event) == key,
        orElse: () => PortalBranchOption(name: key),
      );

  Future<void> _loadSavedBranch() async {
    final saved = await _branchStore.load(_branchIndex, [widget.event]);
    final name = saved?.nameIn(widget.event);
    if (!mounted) return;
    setState(() {
      _branchReady = true;
      if (name == null || !widget.event.branchNames.any((b) => b.trim() == name)) return;
      _selectedBranchKey = name;
      _pinnedBranchKey = name;
    });
  }

  Future<void> _savePinnedBranch(String branchKey) async {
    await _branchStore.save(_branchFor(branchKey), _branchIndex, [widget.event]);
    if (mounted) setState(() => _pinnedBranchKey = branchKey);
  }

  Future<void> _clearPinnedBranch() async {
    final pinned = _pinnedBranchKey;
    if (pinned == null) return;
    await _branchStore.clear(_branchFor(pinned), [widget.event]);
    if (mounted) setState(() => _pinnedBranchKey = null);
  }

  static String _cleanBranchForComparison(String branch) {
    var s = branch.trim().toLowerCase();
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
    s = s.replaceAll(RegExp(r'[أإآ]'), 'ا');
    s = s.replaceAll('ة', 'ه').replaceAll('ى', 'ي');
    s = s.replaceAll(RegExp(r'[\u0660-\u0669]'), '');
    s = s.replaceAll(RegExp(r'\((القاهرة|الإسكندرية|الاسكندرية|الجيزة|الغربية|الدقهلية|المنوفية|الشرقية|البحيرة|كفر الشيخ|دمياط|بورسعيد|السويس|الإسماعيلية|الفيوم|بني سويف|المنيا|أسيوط|سوهاج|قنا|الأقصر|أسوان|مطروح|cairo|alexandria|giza)\)', caseSensitive: false), ' ');
    s = s.replaceAll(RegExp(r'[\(\)\[\]\{\}\-\_\,\.\:\/]'), ' ');
    s = s.replaceAll(RegExp(r'\b(فرع|سلسلة|store|branch|مفرع|pos|كود|محافظة|مدينة)\b', caseSensitive: false), ' ');
    s = s.replaceAll(RegExp(r'\s+'), ' ').trim();
    return s;
  }

  static String _normalizeBranchName(
    String rawBranch,
    List<String> canonicalBranches,
    bool isAr,
  ) {
    final clean = rawBranch.trim();
    if (clean.isEmpty) return isAr ? 'فرع غير محدد' : 'Unspecified Branch';
    if (canonicalBranches.isEmpty) return clean;

    // 1. Direct case-insensitive match
    for (final canonical in canonicalBranches) {
      if (canonical.trim().toLowerCase() == clean.toLowerCase()) {
        return canonical;
      }
    }

    // 2. Cleaned exact match
    final cleanComp = _cleanBranchForComparison(clean);
    for (final canonical in canonicalBranches) {
      final canonComp = _cleanBranchForComparison(canonical);
      if (cleanComp == canonComp && cleanComp.isNotEmpty) {
        return canonical;
      }
    }

    // 3. Precision Area matching
    if (clean.contains('418') || cleanComp.contains('منتزه') || cleanComp.contains('montazah')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('منتزه') || c.contains('montazah') || canonical.contains('418')) return canonical;
      }
    }
    if (cleanComp.contains('سموح') || cleanComp.contains('smouha')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('سموح')) return canonical;
      }
    }
    if (cleanComp.contains('سيوف') || cleanComp.contains('siouf') || cleanComp.contains('seyouf')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('سيوف')) return canonical;
      }
    }
    if (cleanComp.contains('ميام') || cleanComp.contains('miami')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('ميام')) return canonical;
      }
    }
    if (cleanComp.contains('عجم') || cleanComp.contains('agamy') || cleanComp.contains('agami')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('عجم')) return canonical;
      }
    }
    if (cleanComp.contains('جناكليس') || cleanComp.contains('janaklis')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('جناكليس')) return canonical;
      }
    }
    if (cleanComp.contains('لوران') || cleanComp.contains('loran')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('لوران')) return canonical;
      }
    }
    if (cleanComp.contains('تجمع') || cleanComp.contains('tagmoo') || cleanComp.contains('park mall') || cleanComp.contains('fifth')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('تجمع') || c.contains('tagmoo')) return canonical;
      }
    }
    if (cleanComp.contains('اكتوبر') || cleanComp.contains('أكتوبر') || cleanComp.contains('october') || cleanComp.contains('سادس')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('اكتوبر') || c.contains('أكتوبر') || c.contains('october')) return canonical;
      }
    }
    if (cleanComp.contains('صلاح سالم') || cleanComp.contains('عبور') || cleanComp.contains('obour')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('صلاح سالم') || c.contains('عبور')) return canonical;
      }
    }
    if (cleanComp.contains('منصور') || cleanComp.contains('mansoura')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('منصور')) return canonical;
      }
    }
    if (cleanComp.contains('شين') || cleanComp.contains('شبين') || cleanComp.contains('shebin')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('شبين') || c.contains('شين')) return canonical;
      }
    }
    if (cleanComp.contains('محله') || cleanComp.contains('mahalla')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('محله')) return canonical;
      }
    }
    if (cleanComp.contains('جاردينيا') || cleanComp.contains('gardenia')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('جاردينيا')) return canonical;
      }
    }

    // 4. Store Code Match (e.g. "Store: 418" / "418")
    final rawDigits = RegExp(r'\b\d+\b').allMatches(clean).map((m) => m.group(0)!).toSet();
    if (rawDigits.isNotEmpty) {
      for (final canonical in canonicalBranches) {
        final canonDigits = RegExp(r'\b\d+\b').allMatches(canonical).map((m) => m.group(0)!).toSet();
        if (rawDigits.intersection(canonDigits).isNotEmpty) {
          return canonical;
        }
      }
    }

    // 5. Containment match
    for (final canonical in canonicalBranches) {
      final canonComp = _cleanBranchForComparison(canonical);
      if (canonComp.isNotEmpty && (cleanComp.contains(canonComp) || canonComp.contains(cleanComp))) {
        return canonical;
      }
    }

    return canonicalBranches.first;
  }

  static List<AllocatedPrize> _aggregatePrizes(List<AllocatedPrize> prizes) {
    final Map<String, AllocatedPrize> aggMap = {};
    for (final p in prizes) {
      final key = '${p.giftId}_${p.name}_${p.unitValue}_${p.giftType}';
      if (!aggMap.containsKey(key)) {
        aggMap[key] = AllocatedPrize(
          giftId: p.giftId,
          name: p.name,
          allocatedQuantity: p.allocatedQuantity,
          remainingQuantity: p.remainingQuantity,
          unitValue: p.unitValue,
          giftType: p.giftType,
          branchId: 'all',
          branchName: 'كافة الفروع',
        );
      } else {
        final existing = aggMap[key]!;
        aggMap[key] = AllocatedPrize(
          giftId: existing.giftId,
          name: existing.name,
          allocatedQuantity: existing.allocatedQuantity + p.allocatedQuantity,
          remainingQuantity: existing.remainingQuantity + p.remainingQuantity,
          unitValue: existing.unitValue,
          giftType: existing.giftType,
          branchId: 'all',
          branchName: 'كافة الفروع',
        );
      }
    }
    return aggMap.values.toList();
  }

  bool _isToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  Future<void> _pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(now.year - 1, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme,
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(picked.year, picked.month, picked.day);
        _isAllTime = false;
      });
    }
  }


  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final isAr = strings.isAr;
    final currencySymbol = ref.watch(activeCountryProvider).currencySymbolFor(strings.languageCode);

    Stream<DocumentSnapshot<Map<String, dynamic>>>? eventDocStream;
    try {
      final firestore = ref.watch(firestoreProvider);
      _ensureStreams(firestore);
      eventDocStream = _eventDocStream;
    } catch (_) {}

    return M3Scope(
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        child: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
            stream: eventDocStream,
            builder: (context, eventSnap) {
              EventModel liveEvent = widget.event;
              if (eventSnap.hasData && eventSnap.data != null && eventSnap.data!.exists) {
                try {
                  liveEvent = EventModel.fromFirestore(eventSnap.data!);
                } catch (_) {}
              }

              // 1. Strictly Canonical Branches from Event definition
              final List<String> canonicalBranches = liveEvent.branchNames
                  .map((b) => b.trim())
                  .where((b) => b.isNotEmpty)
                  .toList();

              final allPrizes = liveEvent.allocatedPrizes;
              final Map<String, List<AllocatedPrize>> branchPrizesMap = {};
              final Map<String, String> branchDisplayNames = {};

              // A. Add "All Branches" Scope
              branchDisplayNames['all'] = strings.allBranchesScope;
              branchPrizesMap['all'] = allPrizes;

              // B. Initialize entry for each canonical branch
              for (final b in canonicalBranches) {
                branchDisplayNames[b] = b;
                branchPrizesMap[b] = [];
              }

              // C. Map allocated prizes to their canonical branch
              for (final prize in allPrizes) {
                final rawPrizeBranch = (prize.branchName.isNotEmpty ? prize.branchName : prize.branchId).trim();
                if (rawPrizeBranch.isEmpty) continue;
                final canonBranch = _normalizeBranchName(rawPrizeBranch, canonicalBranches, isAr);
                branchPrizesMap.putIfAbsent(canonBranch, () => []).add(prize);
              }

              // D. Branch Keys: Strictly 'all' + canonicalBranches ONLY (Zero Rogue Branches)
              final List<String> branchKeys = ['all', ...canonicalBranches];

              // Auto-select pinned branch or fallback
              if (_selectedBranchKey == null || !branchKeys.contains(_selectedBranchKey)) {
                if (_pinnedBranchKey != null && branchKeys.contains(_pinnedBranchKey)) {
                  _selectedBranchKey = _pinnedBranchKey;
                } else if (branchKeys.length > 1) {
                  _selectedBranchKey = branchKeys.firstWhere((k) => k != 'all', orElse: () => 'all');
                } else {
                  _selectedBranchKey = 'all';
                }
              }

              final currentBranchKey = _selectedBranchKey ?? 'all';

              // TAG-198: where stock is split by branch, a branch without
              // rows has none; it never shows every branch's total.
              final ownPrizes = branchPrizesMap[currentBranchKey] ?? const <AllocatedPrize>[];
              final activeBranchPrizes =
                  currentBranchKey != 'all' && (ownPrizes.isNotEmpty || liveEvent.strictBranchStock)
                      ? ownPrizes
                      : _aggregatePrizes(allPrizes);

              // Stock calculations
              int totalAllocatedInBranch = 0;
              int totalRemainingInBranch = 0;
              for (final p in activeBranchPrizes) {
                totalAllocatedInBranch += p.allocatedQuantity;
                totalRemainingInBranch += p.remainingQuantity;
              }

              final body = SingleChildScrollView(
                padding: const EdgeInsets.all(TashilSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (_portalBranchMissing) ...[
                      ReportScopeLine(text: strings.portalBranchNotInCampaign(widget.portalBranch!.name)),
                      const SizedBox(height: TashilSpacing.lg),
                    ],
                    if (branchKeys.length > 1) ...[
                      _buildBranchSelector(
                        context: context,
                        strings: strings,
                        branchKeys: branchKeys,
                        branchNames: branchDisplayNames,
                        branchPrizesMap: branchPrizesMap,
                      ),
                      const SizedBox(height: TashilSpacing.lg),
                    ],
                    if (_selectedTab == 0) ...[
                      _buildDateFilterBar(context: context, strings: strings),
                      const SizedBox(height: TashilSpacing.md),
                      if (!_branchReady)
                        const _SpendLoading()
                      else
                        _SpendLoader(
                          load: ref.watch(branchSpendLoaderProvider),
                          query: BranchSpendQuery(
                            campaignId: widget.event.id,
                            branchName: currentBranchKey == 'all' ? null : currentBranchKey,
                            day: _isAllTime ? null : _selectedDate,
                          ),
                          // A gift given in this branch changes its stock.
                          // Not for all branches: that is every claim.
                          refreshOn: currentBranchKey == 'all' ? null : totalRemainingInBranch,
                          failedText: strings.repBalanceLogFailed,
                          retryText: strings.wheelTryAgain,
                          builder: (spend) {
                            final perRow = spend.perRow(activeBranchPrizes);
                            return [
                              _buildDailyKpis(
                                context: context,
                                strings: strings,
                                totalGifts: spend.pieces,
                                totalVouchers: spend.vouchersValue,
                                totalInvoices: spend.invoices,
                                currencySymbol: currencySymbol,
                              ),
                              const SizedBox(height: TashilSpacing.md),
                              if (activeBranchPrizes.isEmpty)
                                EmptyState(
                                  icon: Icons.card_giftcard_outlined,
                                  title: strings.noGiftsAllocatedForBranch,
                                )
                              else
                                for (final (i, prize) in activeBranchPrizes.indexed)
                                  _buildDailyDisbursedCard(
                                    context: context,
                                    strings: strings,
                                    currencySymbol: currencySymbol,
                                    prize: prize,
                                    disbursedCount: perRow[i].pieces,
                                    disbursedValue: perRow[i].value,
                                  ),
                            ];
                          },
                        ),
                    ] else ...[
                      _buildBranchSummaryCard(
                        context: context,
                        strings: strings,
                        remaining: totalRemainingInBranch,
                        total: totalAllocatedInBranch,
                      ),
                      const SizedBox(height: TashilSpacing.md),
                      if (activeBranchPrizes.isEmpty)
                        EmptyState(
                          icon: Icons.card_giftcard_outlined,
                          title: strings.noGiftsAllocatedForBranch,
                        )
                      else
                        for (final prize in activeBranchPrizes)
                          _buildPrizeInventoryCard(
                            context: context,
                            strings: strings,
                            prize: prize,
                          ),
                    ],
                  ],
                ),
              );

              return _buildFrame(
                context: context,
                strings: strings,
                event: liveEvent,
                body: body,
              );
            },
          ),
      ),
    );
  }

  /// Full screen on compact, a basic dialog from 600dp.
  Widget _buildFrame({
    required BuildContext context,
    required AppStrings strings,
    required EventModel event,
    required Widget body,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final compact = MediaQuery.sizeOf(context).width < TashilSizes.compactMax;
    final title = _selectedTab == 0
        ? strings.promoterDailyDisbursalTitle
        : strings.promoterGiftsBalanceTitle;
    // TAG-134: isolate each name so a Latin company name inside Arabic text
    // keeps its brackets in the right place.
    final subtitle = '\u2068${event.eventName}\u2069 (\u2068${event.targetCompany}\u2069)';
    // The line follows the campaign name's own direction: an Arabic name on an
    // English/Hindi page was reordered by the LTR paragraph (dev test, TAG-134).
    final subtitleDirection = _firstStrongIsRtl(event.eventName) ? TextDirection.rtl : TextDirection.ltr;

    final mode = Padding(
      padding: const EdgeInsets.fromLTRB(
        TashilSpacing.lg,
        TashilSpacing.sm,
        TashilSpacing.lg,
        TashilSpacing.md,
      ),
      child: ButtonGroup<int>(
        variant: ButtonGroupVariant.connected,
        expand: true,
        items: [
          ButtonGroupItem(
            value: 0,
            label: strings.promoterDailyDisbursalTab,
            icon: Icons.query_builder_rounded,
          ),
          ButtonGroupItem(
            value: 1,
            label: strings.promoterStockBalanceTab,
            icon: Icons.inventory_rounded,
          ),
        ],
        selected: {_selectedTab},
        onSelectionChanged: (s) => setState(() => _selectedTab = s.first),
      ),
    );

    final footer = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: TashilSpacing.lg,
        vertical: TashilSpacing.md,
      ),
      child: FilledButton.tonalIcon(
        onPressed: () => Navigator.of(context).pop(),
        icon: const Icon(Icons.check_rounded),
        label: Text(strings.closeInventoryDialog),
      ),
    );

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(
          subtitle,
          key: const ValueKey('rep-balance-subtitle'),
          textDirection: subtitleDirection,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );

    if (compact) {
      return Dialog.fullscreen(
        child: Scaffold(
          appBar: AppBar(
            leading: CloseButton(onPressed: () => Navigator.of(context).pop()),
            title: heading,
          ),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              mode,
              const Divider(height: 1),
              Expanded(child: body),
            ],
          ),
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
                0,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: DefaultTextStyle.merge(
                      style: textTheme.headlineSmall,
                      child: heading,
                    ),
                  ),
                  CloseButton(onPressed: () => Navigator.of(context).pop()),
                ],
              ),
            ),
            mode,
            const Divider(height: 1),
            Flexible(child: body),
            const Divider(height: 1),
            footer,
          ],
        ),
      ),
    );
  }

  Widget _buildDateFilterBar({
    required BuildContext context,
    required AppStrings strings,
  }) {
    final isCurrentDayToday = _isToday(_selectedDate) && !_isAllTime;
    final scheme = Theme.of(context).colorScheme;

    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(TashilSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  // TAG-134: chevron_left/right mirror in RTL (matchTextDirection),
                  // so «previous» uses chevron_left to point to the line start.
                  key: const ValueKey('rep-balance-prev-day'),
                  icon: const Icon(Icons.chevron_left_rounded),
                  tooltip: strings.previousDayTooltip,
                  onPressed: () {
                    setState(() {
                      _selectedDate = _selectedDate.subtract(const Duration(days: 1));
                      _isAllTime = false;
                    });
                  },
                ),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () => _pickDate(context),
                    icon: const Icon(Icons.calendar_month_rounded),
                    label: Text(
                      _isAllTime
                          ? strings.allTimeShortcut
                          : isCurrentDayToday
                              ? '${strings.todayShortcut} (${_selectedDate.day}/${_selectedDate.month})'
                              : strings.repBalanceLongDate(_selectedDate),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                IconButton(
                  key: const ValueKey('rep-balance-next-day'),
                  icon: const Icon(Icons.chevron_right_rounded),
                  tooltip: strings.nextDayTooltip,
                  onPressed: _isToday(_selectedDate)
                      ? null
                      : () {
                          setState(() {
                            _selectedDate = _selectedDate.add(const Duration(days: 1));
                            _isAllTime = false;
                          });
                        },
                ),
              ],
            ),
            if (!_isToday(_selectedDate) || _isAllTime) ...[
              const SizedBox(height: TashilSpacing.sm),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: TashilSpacing.sm,
                children: [
                  ActionChip(
                    avatar: Icon(Icons.today_rounded, color: scheme.primary),
                    label: Text(strings.repBalanceBackToToday),
                    onPressed: () {
                      final now = DateTime.now();
                      setState(() {
                        _selectedDate = DateTime(now.year, now.month, now.day);
                        _isAllTime = false;
                      });
                    },
                  ),
                  FilterChip(
                    avatar: const Icon(Icons.all_inclusive_rounded),
                    label: Text(strings.allTimeShortcut),
                    selected: _isAllTime,
                    onSelected: (_) => setState(() => _isAllTime = true),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// The day's numbers as a P-07 `SummaryCard`. With no `onTap` every label
  /// and value is its own semantics node (TAG-113), so Maestro (web) still
  /// matches «N فاتورة» on its own.
  Widget _buildDailyKpis({
    required BuildContext context,
    required AppStrings strings,
    required int totalGifts,
    required double totalVouchers,
    required int totalInvoices,
    required String currencySymbol,
  }) {
    return SummaryCard(
      icon: Icons.card_giftcard_rounded,
      title: _isAllTime ? strings.allTimeShortcut : strings.disbursedOnDateLabel,
      margin: EdgeInsets.zero,
      facts: [
        SummaryFact(
          icon: Icons.redeem_rounded,
          label: strings.totalDisbursedCountLabel,
          value: strings.repBalancePieces(totalGifts),
        ),
        if (totalVouchers > 0)
          SummaryFact(
            icon: Icons.confirmation_number_rounded,
            label: strings.totalDisbursedVouchersLabel,
            value: '${totalVouchers.toInt()} $currencySymbol',
          ),
        SummaryFact(
          icon: Icons.receipt_long_rounded,
          label: strings.disbursedInvoicesCountLabel,
          value: strings.repBalanceInvoices(totalInvoices),
        ),
      ],
    );
  }

  /// One gift on the chosen day. The name and «… X من إجمالي Y» are one
  /// list row, so Maestro's «name.*X من إجمالي Y.*» still matches.
  Widget _buildDailyDisbursedCard({
    required BuildContext context,
    required AppStrings strings,
    required String currencySymbol,
    required AllocatedPrize prize,
    required int disbursedCount,
    required double disbursedValue,
  }) {
    final isVoucher = prize.isVoucher;
    final hasDisbursed = disbursedCount > 0;
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: TashilSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ListTile(
            leading: CircleAvatar(
              backgroundColor: scheme.primary,
              foregroundColor: scheme.onPrimary,
              child: Icon(isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded),
            ),
            title: Text(prize.name),
            subtitle: Text(
              '${strings.branchRemainingStockLabel}: ${prize.remainingQuantity} ${strings.outOfLabel} ${prize.allocatedQuantity}',
            ),
            trailing: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  strings.repBalanceDisbursedLabel(
                    isToday: _isToday(_selectedDate),
                    isAllTime: _isAllTime,
                  ),
                  style: textTheme.labelSmall,
                ),
                Text(
                  strings.repBalancePieces(disbursedCount),
                  style: textTheme.titleMedium?.copyWith(
                    color: hasDisbursed ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (isVoucher && disbursedValue > 0)
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                TashilSpacing.lg,
                0,
                TashilSpacing.lg,
                TashilSpacing.md,
              ),
              child: Row(
                children: [
                  Icon(Icons.payments_rounded, size: 18, color: scheme.primary),
                  const SizedBox(width: TashilSpacing.sm),
                  Expanded(
                    child: Text(
                      '${strings.disbursedVoucherAmountLabel}: ${disbursedValue.toInt()} $currencySymbol',
                      style: textTheme.labelMedium,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  /// Branch picker (C-10 select menu) and the pin/unpin action.
  Widget _buildBranchSelector({
    required BuildContext context,
    required AppStrings strings,
    required List<String> branchKeys,
    required Map<String, String> branchNames,
    required Map<String, List<AllocatedPrize>> branchPrizesMap,
  }) {
    final effectiveValue = (branchKeys.contains(_selectedBranchKey))
        ? _selectedBranchKey
        : (branchKeys.isNotEmpty ? branchKeys.first : null);

    final isPinned = _pinnedBranchKey != null && _pinnedBranchKey == effectiveValue && effectiveValue != 'all';
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownMenu<String>(
          key: ValueKey('branch_picker_${effectiveValue}_${branchKeys.length}'),
          initialSelection: effectiveValue,
          expandedInsets: EdgeInsets.zero,
          label: Text(strings.selectBranchToViewStock),
          leadingIcon: const Icon(Icons.storefront_rounded),
          dropdownMenuEntries: [
            for (final key in branchKeys)
              () {
                var remainingInBranch = 0;
                for (final p in branchPrizesMap[key] ?? const <AllocatedPrize>[]) {
                  remainingInBranch += p.remainingQuantity;
                }
                final isItemPinned = _pinnedBranchKey == key && key != 'all';
                return DropdownMenuEntry<String>(
                  value: key,
                  label: branchNames[key] ?? key,
                  leadingIcon: isItemPinned ? const Icon(Icons.push_pin_rounded) : null,
                  trailingIcon: remainingInBranch > 0
                      ? Text(strings.remainingInBranchShort(remainingInBranch), style: textTheme.labelMedium)
                      : null,
                );
              }(),
          ],
          onSelected: (newKey) {
            if (newKey != null) {
              // Looking at another branch does not change the rep's own
              // branch (TAG-198); the pin button does.
              setState(() {
                _selectedBranchKey = newKey;
                _portalBranchMissing = false;
              });
            }
          },
        ),
        if (effectiveValue != null && effectiveValue != 'all' && !widget.isPortalPreview)
          Padding(
            padding: const EdgeInsets.only(top: TashilSpacing.xs),
            child: Row(
              children: [
                Icon(
                  isPinned ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                  size: 18,
                  color: isPinned ? scheme.primary : scheme.onSurfaceVariant,
                ),
                const SizedBox(width: TashilSpacing.sm),
                Expanded(
                  child: Text(
                    isPinned ? strings.repBalancePinnedHint : strings.repBalancePinHint,
                    style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    if (isPinned) {
                      _clearPinnedBranch();
                    } else {
                      _savePinnedBranch(effectiveValue);
                    }
                  },
                  child: Text(isPinned ? strings.repBalanceUnpin : strings.pinBranchAction),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildBranchSummaryCard({
    required BuildContext context,
    required AppStrings strings,
    required int remaining,
    required int total,
  }) {
    final ratio = total > 0 ? (remaining / total).clamp(0.0, 1.0) : 0.0;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SummaryCard(
          icon: Icons.analytics_outlined,
          title: strings.totalBranchStock,
          trailingValue: '$remaining / $total',
          trailingMuted: remaining == 0,
          margin: EdgeInsets.zero,
        ),
        const SizedBox(height: TashilSpacing.sm),
        LinearProgressIndicator(
          value: ratio,
          color: remaining == 0 ? scheme.error : scheme.primary,
        ),
      ],
    );
  }

  /// One gift's stock. «متبقي X من إجمالي Y» stays in the same list row as
  /// the gift name; the status label (P-02 colours) is an addition.
  Widget _buildPrizeInventoryCard({
    required BuildContext context,
    required AppStrings strings,
    required AllocatedPrize prize,
  }) {
    final remaining = prize.remainingQuantity;
    final total = prize.allocatedQuantity;
    final ratio = total > 0 ? (remaining / total).clamp(0.0, 1.0) : 0.0;
    final isVoucher = prize.isVoucher;

    final isOut = remaining <= 0;
    final isLow = remaining > 0 && remaining <= 2;

    final scheme = Theme.of(context).colorScheme;
    final sem = TashilSemanticColors.of(context);
    final (Color container, Color onContainer, Color bar) = isOut
        ? (scheme.errorContainer, scheme.onErrorContainer, scheme.error)
        : isLow
            ? (sem.warningContainer, sem.onWarningContainer, sem.warning)
            : (sem.successContainer, sem.onSuccessContainer, sem.success);

    final String statusText = isOut
        ? strings.giftStatusEmpty
        : (isLow ? strings.giftStatusLow : strings.giftStatusAvailable);

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: TashilSpacing.sm),
      child: Padding(
        padding: const EdgeInsets.only(bottom: TashilSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: CircleAvatar(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                child: Icon(isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded),
              ),
              title: Text(prize.name),
              subtitle: Text('${strings.remainingOutOfTotal} $remaining ${strings.outOfLabel} $total'),
              trailing: SummaryLabel(
                statusText,
                container: container,
                onContainer: onContainer,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
              child: LinearProgressIndicator(value: ratio, color: bar),
            ),
          ],
        ),
      ),
    );
  }
}

/// TAG-134: true when the first letter with a strong direction is Arabic/Hebrew.
bool _firstStrongIsRtl(String text) {
  for (final r in text.runes) {
    if ((r >= 0x0590 && r <= 0x08FF) || (r >= 0xFB1D && r <= 0xFDFF) || (r >= 0xFE70 && r <= 0xFEFF)) {
      return true;
    }
    if ((r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A) || (r >= 0x00C0 && r <= 0x024F) || (r >= 0x0900 && r <= 0x097F)) {
      return false;
    }
  }
  return false;
}

/// Asks the server for one view of the log and shows it (TAG-220). The old
/// numbers stay on screen only while the same view is asked for again.
class _SpendLoader extends StatefulWidget {
  const _SpendLoader({
    required this.load,
    required this.query,
    required this.refreshOn,
    required this.failedText,
    required this.retryText,
    required this.builder,
  });

  final BranchSpendLoader load;
  final BranchSpendQuery query;

  /// Asks again when it changes.
  final Object? refreshOn;
  final String failedText;
  final String retryText;
  final List<Widget> Function(BranchSpend spend) builder;

  @override
  State<_SpendLoader> createState() => _SpendLoaderState();
}

class _SpendLoaderState extends State<_SpendLoader> {
  BranchSpend? _spend;
  bool _failed = false;

  /// Only the last request may change the screen.
  int _request = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(_SpendLoader old) {
    super.didUpdateWidget(old);
    if (old.query != widget.query) {
      _spend = null;
      _load();
    } else if (old.refreshOn != widget.refreshOn) {
      _load();
    }
  }

  Future<void> _load() async {
    final request = ++_request;
    _failed = false;
    BranchSpend? spend;
    try {
      spend = await widget.load(widget.query);
    } catch (e) {
      debugPrint('branchGiftSpend failed: $e');
    }
    if (!mounted || request != _request) return;
    setState(() {
      _spend = spend;
      _failed = spend == null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final spend = _spend;
    if (_failed) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: widget.failedText,
        action: FilledButton.tonalIcon(
          onPressed: () {
            _load();
            setState(() {});
          },
          icon: const Icon(Icons.refresh_rounded),
          label: Text(widget.retryText),
        ),
      );
    }
    if (spend == null) return const _SpendLoading();
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: widget.builder(spend));
  }
}

class _SpendLoading extends StatelessWidget {
  const _SpendLoading();

  @override
  Widget build(BuildContext context) => const Padding(
        padding: EdgeInsets.all(TashilSpacing.xl),
        child: Center(child: DelayedLoadingIndicator()),
      );
}
