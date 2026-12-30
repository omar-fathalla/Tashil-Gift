import 'package:al_mraay/core/widgets/slow_load_placeholder.dart';
import 'package:al_mraay/core/widgets/portal_data_error_view.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'package:excel/excel.dart' hide Border;
import '../../../core/services/firebase_service.dart';
import '../../../core/services/daily_sales_aggregation_service.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/services/live_data_freshness.dart';
import '../../../core/services/live_pace.dart';
import '../../../core/widgets/report_scope_line.dart';
import '../../../core/widgets/saved_data_notice.dart';
import '../../../core/services/retail_chains_service.dart';
import '../../../core/services/chain_products_intelligence_service.dart';
import '../../company_portal/domain/daily_summary.dart';
import '../../company_portal/domain/portal_branch_filter.dart';
import '../../company_portal/domain/campaign_choice.dart';
import '../../company_portal/domain/portal_scope.dart';
import '../../company_portal/presentation/widgets/deleted_campaign_view.dart';
import '../../company_portal/presentation/widgets/portal_branch_scope.dart';
import '../domain/retail_chain_model.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/constants/country_currency_config.dart';
import '../../../core/widgets/switch_point_branding.dart';
import '../../../core/widgets/m3_button_groups.dart';
import '../../../core/widgets/m3_list_tile.dart';
import '../domain/event_model.dart';
import '../../../core/utils/file_download_helper.dart';
import '../../../core/utils/arabic_numbers_utils.dart';
import '../../../core/utils/slug_utils.dart';
import '../../../core/utils/branch_chain_resolver.dart';
import '../../../core/widgets/portal_screen_header_card.dart';
import 'widgets/branch_chain_analytics_charts.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/theme/admin_look.dart';
import '../../../core/widgets/admin_scope.dart';
import '../../../core/widgets/admin_stat_card.dart';


typedef _ReportExport = void Function({
  required BuildContext context,
  required List<QueryDocumentSnapshot> filteredTransactions,
  required List<_ProductStat> sortedProducts,
  required List<_BranchStat> sortedBranches,
  required String effectiveCompanyName,
  required bool isAr,
  required CountryCurrency activeCountry,
});

/// High-performance data structure for memoized report analytics
class _ReportAggregationResult {
  final int totalScans;
  final int acceptedInvoices;
  final int rejectedInvoices;
  final double totalSalesVolume;
  final int totalUnitsSold;
  final List<_ProductStat> sortedProducts;
  final List<_BranchStat> sortedBranches;
  final List<_BranchStat> sortedChains;
  final String topProductName;

  const _ReportAggregationResult({
    required this.totalScans,
    required this.acceptedInvoices,
    required this.rejectedInvoices,
    required this.totalSalesVolume,
    required this.totalUnitsSold,
    required this.sortedProducts,
    required this.sortedBranches,
    required this.sortedChains,
    required this.topProductName,
  });
}

/// Comprehensive Reports & Analytics Screen (منظومة التقارير والتحليلات الشاملة)
/// Adheres strictly to Material Design 3, M3 Button Groups, Trilingual Localization,
/// and Event-Scoped Analytics breakdowns.
class CampaignReportsScreen extends ConsumerStatefulWidget {
  final EventModel? initialEvent;
  final String? initialEventId;
  final String? lockedCompanySlug;
  final String? lockedCompanyName;
  final bool isEmbedded;
  final VoidCallback? onBack;

  const CampaignReportsScreen({
    super.key,
    this.initialEvent,
    this.initialEventId,
    this.lockedCompanySlug,
    this.lockedCompanyName,
    this.isEmbedded = false,
    this.onBack,
  });

  @override
  ConsumerState<CampaignReportsScreen> createState() => _CampaignReportsScreenState();
}

class _CampaignReportsScreenState extends ConsumerState<CampaignReportsScreen>
    with AutomaticKeepAliveClientMixin, LivePace {
  Color get _onNotice => AdminScope.of(context)
      ? Theme.of(context).colorScheme.onInverseSurface
      : Colors.white;

  /// TAG-193: the brand portal's picked branch; null = all branches.
  PortalBranchFilter? _portalBranch;

  /// Names each receipt's branch by its certain id in the brand portal, so
  /// «سموحة» and «سموحة ميني» stay two branches (TAG-156).
  PortalBranchIndex? _portalIndex;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scope = PortalBranchScope.maybeOf(context);
    _portalBranch = scope?.filter;
    _portalIndex = scope?.index;
  }

  ColorScheme get colorScheme => Theme.of(context).colorScheme;

  @override
  bool get wantKeepAlive => true;

  // Selected Event: null means "All Campaigns / جميع الحملات"
  EventModel? _selectedEvent;
  String? _selectedEventId;

  /// TAG-310: another default campaign never replaces the user's choice.
  final _campaign = CampaignChoice();

  bool get _inPortal => (widget.lockedCompanySlug ?? '').isNotEmpty;
  int _selectedTab = 0; // 0: Products, 1: Branches

  final TextEditingController _productSearchController = TextEditingController();
  String _productSortBy = 'QTY'; // 'QTY', 'REVENUE', 'NAME'
  bool _onlyCompanyProductsFilter = true; // Strict company products filtering

  // Day Date Filter State
  DateTime _selectedDate = DateTime(DateTime.now().year, DateTime.now().month, DateTime.now().day);
  bool _isAllDays = true; // Default to all campaign days (cumulative)
  bool _isExporting = false;

  static bool _isDateToday(DateTime dt) {
    final now = DateTime.now();
    return dt.year == now.year && dt.month == now.month && dt.day == now.day;
  }

  static String _formatDisplayDate(DateTime dt, bool isAr) {
    if (!isAr) {
      return '${dt.day}/${dt.month}/${dt.year}';
    }
    const weekdays = [
      'الإثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    final weekdayName = weekdays[(dt.weekday - 1) % 7];
    final monthName = months[(dt.month - 1) % 12];
    return '$weekdayName، ${dt.day} $monthName ${dt.year}';
  }

  static String _formatCompactDate(DateTime dt, bool isAr) {
    if (!isAr) {
      return '${dt.day}/${dt.month}';
    }
    const months = [
      'يناير',
      'فبراير',
      'مارس',
      'أبريل',
      'مايو',
      'يونيو',
      'يوليو',
      'أغسطس',
      'سبتمبر',
      'أكتوبر',
      'نوفمبر',
      'ديسمبر',
    ];
    final monthName = months[(dt.month - 1) % 12];
    return '${dt.day} $monthName';
  }

  Future<void> _pickReportDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2024, 1, 1),
      lastDate: DateTime(now.year + 1, 12, 31),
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
        _isAllDays = false;
        _productsCurrentPage = 0;
        _branchesCurrentPage = 0;
        _cachedMetrics = null;
        _lastMetricsCacheKey = null;
      });
    }
  }

  // Golden Standard: Static Persistent In-Memory Caches for 0ms instant render across tab switches
  static final Map<String, List<EventModel>> _persistentEventsCache = {};
  static final Map<String, List<BranchModel>> _persistentBranchesCache = {};
  static final Map<String, List<QueryDocumentSnapshot>> _persistentTransactionsCache = {};

  // Memoization cache for lightning-fast UI rendering
  _ReportAggregationResult? _cachedMetrics;
  String? _lastMetricsCacheKey;

  // Memoized stream lifecycle outside build()
  String? _lastStreamsKey;
  Stream<List<BranchModel>>? _branchesStream;
  Stream<QuerySnapshot>? _eventsStream;
  Stream<QuerySnapshot>? _transactionsStream;

  // TAG-192: are the receipts on screen confirmed by the server?
  late final LiveDataFreshness _freshness = LiveDataFreshness(onChanged: liveDataChanged);

  // The admin's own screens act on what they show (refuse, re-check, delete),
  // so there every update shows at once.
  @override
  bool get pacesUpdates => widget.isEmbedded;

  @override
  Object get liveStatus => (_freshness.state, _freshness.error, _freshness.isRefreshing);

  Future<void> _refreshFromServer(FirebaseFirestore firestore) async {
    final answered = await _freshness.refresh();
    if (answered && mounted) {
      setState(() => _ensureStreams(firestore, force: true));
    }
  }

  bool _blockUnconfirmedExport(BuildContext context, bool isAr) {
    if (!_freshness.blocksExport) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(SavedDataNotice.exportBlockedText(isAr))),
    );
    return true;
  }

  void _showAllDays() {
    setState(() {
      _isAllDays = true;
      _productsCurrentPage = 0;
      _branchesCurrentPage = 0;
      _productsMobileLimit = _reportPageSize;
      _branchesMobileLimit = _reportPageSize;
      _cachedMetrics = null;
      _lastMetricsCacheKey = null;
    });
  }

  /// TAG-263: the numbers come from the server's ready totals, not from the
  /// receipts. Only in a company's portal, and for one campaign.
  bool _fromSummary = false;

  DailySummaryScope? get _summaryScope =>
      DailySummary.scope(widget.lockedCompanySlug, _selectedEvent?.id ?? _selectedEventId);

  void _ensureStreams(FirebaseFirestore firestore, {bool force = false}) {
    final effectiveSlug = widget.lockedCompanySlug ?? 'all';
    final effectiveEventId = _selectedEvent?.id ?? (_selectedEventId != null && _selectedEventId != 'ALL' && _selectedEventId != 'all' ? _selectedEventId : 'all');
    final summary = _summaryScope;
    final streamKey = '${effectiveSlug}_$effectiveEventId${_fromSummary ? '_summary' : ''}';

    if (_lastStreamsKey != streamKey || force || _transactionsStream == null) {
      _lastStreamsKey = streamKey;

      if (_branchesStream == null || force) {
        try {
          _branchesStream = ref.read(retailChainsServiceProvider).getAllBranchesStream();
        } catch (_) {
          _branchesStream = Stream.value([]);
        }
      }

      if (_eventsStream == null || force) {
        Query eventsQuery = firestore.collection('events');
        if (widget.lockedCompanySlug != null && widget.lockedCompanySlug!.isNotEmpty) {
          eventsQuery = eventsQuery.where('companySlug', isEqualTo: widget.lockedCompanySlug!.trim().toLowerCase());
        }
        _eventsStream = eventsQuery.snapshots();
      }

      final campaignId = effectiveEventId == 'all' ? null : effectiveEventId;
      // Partner reads must be constrained by companySlug to satisfy rules.
      final Query transactionsQuery = _fromSummary
          ? DailySummary.query(firestore, summary!)
          : (widget.lockedCompanySlug ?? '').isNotEmpty
              ? PortalScope.receipts(firestore, widget.lockedCompanySlug!, campaignId: campaignId)
              : PortalScope.byCampaign(firestore.collection('receipts_transactions'), lockedEventId: campaignId);
      _transactionsStream = _freshness.watch(
        ref.read(liveQuerySourceProvider),
        transactionsQuery,
        onData: (snapshot) {
          // Zero-wipe invariant: an empty copy from the device never replaces
          // saved receipts, but an empty answer from the server does.
          if (snapshot.docs.isNotEmpty ||
              !snapshot.metadata.isFromCache ||
              !_persistentTransactionsCache.containsKey(streamKey)) {
            _persistentTransactionsCache[streamKey] = snapshot.docs;
          }
        },
      );
    }
  }

  // Branch & Retail Chain Analytics Controls
  String _branchAggregationLevel = 'BRANCH'; // 'BRANCH' vs 'CHAIN'
  String _branchChartViewMode = 'DONUT'; // 'DONUT' (default initial view), 'BAR', 'LIST'
  String _branchMetricDimension = 'REVENUE'; // 'REVENUE' vs 'COUNT'

  // Pagination Constants & State (25 items per page / load)
  static const int _reportPageSize = 25;
  int _productsCurrentPage = 0;
  int _productsMobileLimit = _reportPageSize;
  int _branchesCurrentPage = 0;
  int _branchesMobileLimit = _reportPageSize;

  @override
  void initState() {
    super.initState();
    _selectedEvent = widget.initialEvent;
    _selectedEventId = widget.initialEventId ?? widget.initialEvent?.id;
  }

  @override
  void didUpdateWidget(covariant CampaignReportsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_inPortal) {
      final next = _campaign.next(
        selected: _selectedEvent?.id ?? _selectedEventId,
        oldLocked: null,
        locked: null,
        initial: widget.initialEventId ?? widget.initialEvent?.id,
      );
      if (next == null) return;
      setState(() {
        _selectedEventId = next;
        _selectedEvent = widget.initialEvent?.id == next ? widget.initialEvent : null;
      });
      return;
    }
    // The admin opens the reports of a campaign from its card.
    if (widget.initialEvent != oldWidget.initialEvent || widget.initialEventId != oldWidget.initialEventId) {
      setState(() {
        _selectedEvent = widget.initialEvent;
        _selectedEventId = widget.initialEventId ?? widget.initialEvent?.id;
        _cachedMetrics = null;
        _lastMetricsCacheKey = null;
      });
    }
  }

  @override
  void dispose() {
    _freshness.dispose();
    _productSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    // Out of [paced]: a hidden screen does not compute, and keeps the answer.
    final summary = _summaryScope;
    if (summary != null) ref.watch(dailySummaryReadyProvider(summary));
    return paced(context, () => _compute(context));
  }

  Widget _compute(BuildContext context) {
    final colorScheme = adminColors(context);
    FirebaseFirestore? firestore;
    try {
      firestore = ref.watch(firestoreProvider);
    } catch (_) {
      firestore = null;
    }
    final strings = AppStrings.of(ref);
    final isAr = ref.isArabic;
    final isHi = ref.isHindi;
    final activeCountry = ref.watch(activeCountryProvider);

    final content = _buildReportsBody(
      context: context,
      firestore: firestore,
      colorScheme: colorScheme,
      strings: strings,
      isAr: isAr,
      isHi: isHi,
      activeCountry: activeCountry,
    );

    if (widget.isEmbedded) {
      return content;
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: SwitchPointHeader(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          tooltip: strings.back,
          onPressed: () {
            if (widget.onBack != null) {
              widget.onBack!();
            } else if (Navigator.of(context).canPop()) {
              Navigator.of(context).pop();
            }
          },
        ),
      ),
      body: M3ContentBoundary(
        maxWidth: 1400.0,
        padding: EdgeInsets.zero,
        child: content,
      ),
    );
  }

  Widget _buildReportsBody({
    required BuildContext context,
    required FirebaseFirestore? firestore,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required CountryCurrency activeCountry,
  }) {
    if (firestore == null) {
      return _buildReportsViewContent(
        context: context,
        colorScheme: colorScheme,
        strings: strings,
        isAr: isAr,
        isHi: isHi,
        activeCountry: activeCountry,
        scopedEvents: const [],
        filteredTransactions: const [],
      );
    }

    final summaryScope = _summaryScope;
    if (summaryScope == null) {
      _fromSummary = false;
    } else {
      final ready = ref.watch(dailySummaryReadyProvider(summaryScope));
      if (!ready.hasValue && !ready.hasError) {
        return SlowLoadPlaceholder(
          message: isAr ? 'جاري تحميل التقارير…' : null,
          onRetry: () => ref.invalidate(dailySummaryReadyProvider(summaryScope)),
        );
      }
      _fromSummary = ready.value ?? false;
    }
    _ensureStreams(firestore);
    final eventsKey = widget.lockedCompanySlug ?? 'all';
    final effectiveEventId = _selectedEvent?.id ?? (_selectedEventId != null && _selectedEventId != 'ALL' && _selectedEventId != 'all' ? _selectedEventId : null);
    final persistentKey = _lastStreamsKey!;

    return PacedStreamBuilder<List<BranchModel>>(
      pacesUpdates: pacesUpdates,
      stream: _branchesStream,
      builder: (context, branchesSnapshot) {
        if (branchesSnapshot.hasData && branchesSnapshot.data!.isNotEmpty) {
          _persistentBranchesCache['all'] = branchesSnapshot.data!;
        }
        final dbBranches = branchesSnapshot.data ?? _persistentBranchesCache['all'] ?? [];
        final isLocked = widget.lockedCompanySlug != null && widget.lockedCompanySlug!.isNotEmpty;

        return PacedStreamBuilder<QuerySnapshot>(
          pacesUpdates: pacesUpdates,
          stream: _eventsStream,
          builder: (context, eventsSnapshot) {
            if (eventsSnapshot.hasData && eventsSnapshot.data!.docs.isNotEmpty) {
              _persistentEventsCache[eventsKey] = eventsSnapshot.data!.docs
                  .map((doc) => EventModel.fromFirestore(doc))
                  .toList();
            }

            final eventsAnswer = eventsSnapshot.data;
            if (_inPortal &&
                eventsAnswer != null &&
                _campaign.isDeleted(
                  _selectedEvent?.id ?? _selectedEventId,
                  eventsAnswer.docs.map((d) => d.id),
                  confirmed: !eventsAnswer.metadata.isFromCache,
                )) {
              return DeletedCampaignView(
                onShowOthers: () => setState(() {
                  _campaign.pickAll();
                  _selectedEventId = null;
                  _selectedEvent = null;
                }),
              );
            }

            final allEvents = _persistentEventsCache[eventsKey] ?? (eventsSnapshot.data?.docs ?? [])
                .map((doc) => EventModel.fromFirestore(doc))
                .toList();

            // Scope events if lockedCompanySlug is present
            final scopedEvents = isLocked
                ? allEvents.where((e) {
                    if (_selectedEventId != null && e.id == _selectedEventId) return true;
                    final matchSlug = e.companySlug.toLowerCase() == widget.lockedCompanySlug!.toLowerCase() ||
                        SlugUtils.toSlug(e.targetCompany).toLowerCase() == widget.lockedCompanySlug!.toLowerCase();
                    final matchName = widget.lockedCompanyName != null &&
                        widget.lockedCompanyName!.isNotEmpty &&
                        e.targetCompany.toLowerCase() == widget.lockedCompanyName!.toLowerCase();
                    return matchSlug || matchName;
                  }).toList()
                : allEvents;

            // If an initialEvent or initialEventId was provided, resolve and sync it
            if (_selectedEventId != null && _selectedEventId!.isNotEmpty && _selectedEventId != 'ALL' && _selectedEventId != 'all') {
              final matched = (scopedEvents.isNotEmpty ? scopedEvents : allEvents).where((e) => e.id == _selectedEventId).toList();
              if (matched.isNotEmpty) {
                _selectedEvent = matched.first;
              }
            } else if (_selectedEvent != null && scopedEvents.isNotEmpty) {
              final matched = scopedEvents.where((e) => e.id == _selectedEvent!.id).toList();
              if (matched.isNotEmpty) {
                _selectedEvent = matched.first;
              }
            }

            return PacedStreamBuilder<QuerySnapshot>(
              pacesUpdates: pacesUpdates,
              stream: _transactionsStream,
              builder: (context, _) {
                // The stream writes the receipts of its own campaign here, so a
                // snapshot left over from the previous campaign is never shown.
                final cachedDocs = _persistentTransactionsCache[persistentKey];
                if (cachedDocs == null) {
                  if (_freshness.state == DataFreshness.failed) {
                    return PortalDataErrorView(
                      error: _freshness.error,
                      onRetry: () => setState(() => _ensureStreams(firestore, force: true)),
                    );
                  }
                  return SlowLoadPlaceholder(
                    message: isAr ? 'جاري تحميل التقارير… لو طوّل تقدر تعيد المحاولة.' : null,
                    onRetry: () => setState(() => _ensureStreams(firestore, force: true)),
                  );
                }

                if (_fromSummary) {
                  final all = DailySummary.rows(cachedDocs);
                  final day = _dayKey(_selectedDate);
                  final rows = _isAllDays ? all : [for (final r in all) if (r.day == day) r];
                  final split = _portalBranch == null ? null : DailySummary.split(rows, _portalBranch!);
                  int count(List<DailySummaryRow> rows) => rows.fold(0, (n, r) => n + r.receipts);
                  return _buildReportsViewContent(
                    context: context,
                    colorScheme: colorScheme,
                    strings: strings,
                    isAr: isAr,
                    isHi: isHi,
                    activeCountry: activeCountry,
                    scopedEvents: scopedEvents,
                    filteredTransactions: const [],
                    summaryRows: split?.mine ?? rows,
                    totalCampaignTransactions:
                        count(_portalBranch == null ? all : DailySummary.split(all, _portalBranch!).mine),
                    unknownBranch: split?.unknown ?? 0,
                    unknownBranchAccepted: split?.unknownAccepted ?? 0,
                    dbBranches: dbBranches,
                    onRefresh: () => _refreshFromServer(firestore),
                  );
                }

                final allTransactions = cachedDocs;

                // 1. Scope transactions according to selected event or locked company
                final campaignTransactions = allTransactions.where((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  final cId = data['campaignId']?.toString() ?? '';
                  final cSlug = data['companySlug']?.toString() ?? '';
                  final compName = data['companyName']?.toString() ?? '';
                  final targetComp = data['target_company']?.toString() ?? '';

                  if (effectiveEventId != null && effectiveEventId.isNotEmpty) {
                    // Strict campaign isolation: Only invoices for this specific campaign!
                    return cId == effectiveEventId;
                  }

                  if (widget.lockedCompanySlug != null && widget.lockedCompanySlug!.isNotEmpty) {
                    final isSlugMatch = cSlug.toLowerCase() == widget.lockedCompanySlug!.toLowerCase();
                    final isNameMatch = widget.lockedCompanyName != null &&
                        widget.lockedCompanyName!.isNotEmpty &&
                        (compName.toLowerCase() == widget.lockedCompanyName!.toLowerCase() ||
                            targetComp.toLowerCase() == widget.lockedCompanyName!.toLowerCase());
                    final isScopedEventMatch = scopedEvents.any((e) => e.id == cId);
                    return isSlugMatch || isNameMatch || isScopedEventMatch;
                  }
                  return true;
                }).toList();

                // 2. Day Date Filtering: If _isAllDays is false, only keep transactions for _selectedDate
                final filteredTransactions = _ofPickedDay(campaignTransactions);
                final branchSplit = _portalBranch?.split(filteredTransactions);

                return _buildReportsViewContent(
                  context: context,
                  colorScheme: colorScheme,
                  strings: strings,
                  isAr: isAr,
                  isHi: isHi,
                  activeCountry: activeCountry,
                  scopedEvents: scopedEvents,
                  filteredTransactions: branchSplit?.mine ?? filteredTransactions,
                  totalCampaignTransactions: _portalBranch == null
                      ? campaignTransactions.length
                      : _portalBranch!.split(campaignTransactions).mine.length,
                  unknownBranch: branchSplit?.unknown ?? 0,
                  unknownBranchAccepted: branchSplit?.unknownAccepted ?? 0,
                  dbBranches: dbBranches,
                  onRefresh: () => _refreshFromServer(firestore),
                );
              },
            );
          },
        );
      },
    );
  }

  static String _dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  List<QueryDocumentSnapshot> _ofPickedDay(List<QueryDocumentSnapshot> receipts) {
    if (_isAllDays) return receipts;
    final day = _dayKey(_selectedDate);
    return [
      for (final d in receipts)
        if (DailySalesAggregationService.dayOf(d.data() as Map<String, dynamic>) == day) d,
    ];
  }

  /// The exports list every receipt, so with the ready totals on screen the
  /// receipts are downloaded now. The whole file is counted from them.
  Future<void> _exportWithReceipts(
    BuildContext context,
    bool isAr,
    void Function(List<QueryDocumentSnapshot> receipts) export,
  ) async {
    if (_blockUnconfirmedExport(context, isAr)) return;
    final scope = _summaryScope;
    final firestore = ref.read(firestoreProvider);
    final messenger = ScaffoldMessenger.of(context);
    if (scope == null) return;
    setState(() => _isExporting = true);
    try {
      final snap = await ref.read(liveQuerySourceProvider).fetchFromServer(
            PortalScope.receipts(firestore, scope.companySlug, campaignId: scope.campaignId),
          );
      // Another campaign was picked meanwhile.
      if (!mounted || _summaryScope != scope) return;
      final receipts = _ofPickedDay(snap.docs);
      export(_portalBranch?.split(receipts).mine ?? receipts);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(AppErrorHandler.getFriendlyMessage(e))));
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  String _branchLabel(PortalBranchOption? branch, bool isAr) => branch == null
      ? (isAr ? 'فرع غير محدد' : 'Unspecified Branch')
      : _portalIndex?.refresh(branch).name ?? branch.name;

  /// The numbers of [rows], the server's ready totals (TAG-263).
  _ReportAggregationResult _aggregateSummary(
    List<DailySummaryRow> rows, {
    required bool isAr,
    required bool isHi,
    required bool companyOnly,
    required String productSortBy,
  }) {
    final products = <String, _ProductStat>{};
    final branches = <String, _BranchStat>{};
    final chains = <String, _BranchStat>{};
    void add(Map<String, _BranchStat> to, String name, int receipts, double sales) {
      if (receipts == 0) return;
      to.putIfAbsent(name, () => _BranchStat(branchName: name))
        ..receiptCount += receipts
        ..totalRevenue += sales;
    }

    var scans = 0, accepted = 0, rejected = 0, units = 0;
    var sales = 0.0;
    for (final r in rows) {
      scans += r.receipts;
      accepted += r.accepted;
      rejected += r.rejected;
      sales += r.sales;
      final branch = _portalBranch?.branch.name ?? _branchLabel(r.branch, isAr);
      add(branches, branch, r.accepted, r.sales);
      var unnamed = r.accepted;
      var unnamedSales = r.sales;
      for (final c in r.chains) {
        add(chains, ChainProductsIntelligenceService.normalizeRetailChain(c.name), c.accepted, c.sales);
        unnamed -= c.accepted;
        unnamedSales -= c.sales;
      }
      add(chains, ChainProductsIntelligenceService.normalizeRetailChain(branch), unnamed, unnamedSales);
      for (final p in r.products) {
        if (companyOnly && !p.isTarget) continue;
        units += p.quantity;
        final stat = products.putIfAbsent(
          p.name,
          () => _ProductStat(name: p.name, totalQty: 0, totalRevenue: 0, isTargetCompany: p.isTarget),
        );
        stat.totalQty += p.quantity;
        stat.totalRevenue += p.sales;
        if (stat.barcode.isEmpty) stat.barcode = p.barcode;
      }
    }
    return _sorted(
      totalScans: scans,
      acceptedInvoices: accepted,
      rejectedInvoices: rejected,
      totalSalesVolume: sales,
      totalUnitsSold: units,
      products: products,
      branches: branches,
      chains: chains,
      productSortBy: productSortBy,
      isAr: isAr,
      isHi: isHi,
    );
  }

  static _ReportAggregationResult _sorted({
    required int totalScans,
    required int acceptedInvoices,
    required int rejectedInvoices,
    required double totalSalesVolume,
    required int totalUnitsSold,
    required Map<String, _ProductStat> products,
    required Map<String, _BranchStat> branches,
    required Map<String, _BranchStat> chains,
    required String productSortBy,
    required bool isAr,
    required bool isHi,
  }) {
    final sortedProducts = products.values.toList();
    if (productSortBy == 'QTY') {
      sortedProducts.sort((a, b) => b.totalQty.compareTo(a.totalQty));
    } else if (productSortBy == 'REVENUE') {
      sortedProducts.sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue));
    } else {
      sortedProducts.sort((a, b) => a.name.compareTo(b.name));
    }
    return _ReportAggregationResult(
      totalScans: totalScans,
      acceptedInvoices: acceptedInvoices,
      rejectedInvoices: rejectedInvoices,
      totalSalesVolume: totalSalesVolume,
      totalUnitsSold: totalUnitsSold,
      sortedProducts: sortedProducts,
      sortedBranches: branches.values.toList()..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue)),
      sortedChains: chains.values.toList()..sort((a, b) => b.totalRevenue.compareTo(a.totalRevenue)),
      topProductName: sortedProducts.isNotEmpty
          ? sortedProducts.first.name
          : (isAr ? 'لا توجد منتجات مسجلة' : (isHi ? 'कोई उत्पाद नहीं' : 'No items recorded')),
    );
  }

  /// Memoized computation of report metrics & aggregations (Ultra-Fast O(1) cache on rebuilds)
  _ReportAggregationResult _computeMetrics({
    required List<QueryDocumentSnapshot> filteredTransactions,
    List<DailySummaryRow>? summaryRows,
    required List<EventModel> scopedEvents,
    required List<BranchModel> dbBranches,
    required bool isAr,
    required bool isHi,
    required bool effectiveFilterCompanyOnly,
    required String productSortBy,
  }) {
    final firstId = filteredTransactions.isNotEmpty ? filteredTransactions.first.id : '';
    final lastId = filteredTransactions.isNotEmpty ? filteredTransactions.last.id : '';
    final dateFilterKey = _isAllDays
        ? 'all_days'
        : '${_selectedDate.year}_${_selectedDate.month}_${_selectedDate.day}';
    final cacheKey =
        '${filteredTransactions.length}_${firstId}_${lastId}_${productSortBy}_${effectiveFilterCompanyOnly}_${_selectedEvent?.id}_${dateFilterKey}_${isAr}_${_freshness.revision}_${_portalBranch?.cacheKey ?? ''}_${_portalIndex?.signature.hashCode}_${summaryRows != null}';

    if (_cachedMetrics != null && _lastMetricsCacheKey == cacheKey) {
      return _cachedMetrics!;
    }
    _lastMetricsCacheKey = cacheKey;
    if (summaryRows != null) {
      return _cachedMetrics = _aggregateSummary(
        summaryRows,
        isAr: isAr,
        isHi: isHi,
        companyOnly: effectiveFilterCompanyOnly,
        productSortBy: productSortBy,
      );
    }

    int totalScans = filteredTransactions.length;
    int acceptedInvoices = 0;
    int rejectedInvoices = 0;
    double totalSalesVolume = 0.0;
    int totalUnitsSold = 0;
    final Map<String, _ProductStat> productStatsMap = {};
    final Map<String, _BranchStat> branchStatsMap = {};
    final Map<String, _BranchStat> chainStatsMap = {};

    final allKnownBranches = _selectedEvent != null
        ? _selectedEvent!.branchNames
        : scopedEvents.expand((e) => e.branchNames).toSet().toList();

    for (final doc in filteredTransactions) {
      final data = doc.data() as Map<String, dynamic>;
      final bool isValid = DailySalesAggregationService.isValidInvoice(data);

      if (isValid) {
        acceptedInvoices++;
        final spendVal = (data['target_company_total'] ?? data['total_value'] as num?)?.toDouble() ?? 0.0;
        totalSalesVolume += spendVal;

        // Smart Branch aggregation with canonical matching & deduplication
        final rawBranch = (data['branch_detected'] ?? data['branchName'] ?? data['store_chain_detected'] ?? '').toString().trim();
        final effectiveBranch = _portalBranch?.branch.name ??
            (_portalIndex != null
                ? _branchLabel(_portalIndex!.companyBranchOf(data), isAr)
                : _normalizeBranchName(
                    rawBranch,
                    allKnownBranches,
                    isAr,
                    dbBranches: dbBranches,
                  ));
        if (!branchStatsMap.containsKey(effectiveBranch)) {
          branchStatsMap[effectiveBranch] = _BranchStat(branchName: effectiveBranch);
        }
        branchStatsMap[effectiveBranch]!.receiptCount++;
        branchStatsMap[effectiveBranch]!.totalRevenue += spendVal;

        // Smart Retail Chain Consolidation
        final printedChain = DailySalesAggregationService.chainOf(data);
        final rawStoreChain = printedChain.isEmpty && _portalIndex == null ? rawBranch : printedChain;
        final canonicalChain = ChainProductsIntelligenceService.normalizeRetailChain(rawStoreChain.isNotEmpty ? rawStoreChain : effectiveBranch);
        if (!chainStatsMap.containsKey(canonicalChain)) {
          chainStatsMap[canonicalChain] = _BranchStat(branchName: canonicalChain);
        }
        chainStatsMap[canonicalChain]!.receiptCount++;
        chainStatsMap[canonicalChain]!.totalRevenue += spendVal;

        // Product aggregation
        final rawProducts = data['extracted_products'];
        if (rawProducts is List) {
          for (final p in rawProducts) {
            if (p is Map) {
              final (:name, :price, quantity: qty) = DailySalesAggregationService.productOf(p);
              if (name.isEmpty) continue;

              final isTarget = p['isTargetCompany'] == true;
              final barcode = p['barcode']?.toString().trim() ?? '';

              // Strict company product filtering when scoped
              if (effectiveFilterCompanyOnly && !isTarget) {
                continue;
              }

              totalUnitsSold += qty;

              if (!productStatsMap.containsKey(name)) {
                productStatsMap[name] = _ProductStat(
                  name: name,
                  totalQty: 0,
                  totalRevenue: 0.0,
                  isTargetCompany: isTarget,
                  barcode: barcode,
                );
              }
              productStatsMap[name]!.totalQty += qty;
              productStatsMap[name]!.totalRevenue += (price * qty);
              if (barcode.isNotEmpty && productStatsMap[name]!.barcode.isEmpty) {
                productStatsMap[name]!.barcode = barcode;
              }
            }
          }
        }
      } else {
        rejectedInvoices++;
      }
    }

    return _cachedMetrics = _sorted(
      totalScans: totalScans,
      acceptedInvoices: acceptedInvoices,
      rejectedInvoices: rejectedInvoices,
      totalSalesVolume: totalSalesVolume,
      totalUnitsSold: totalUnitsSold,
      products: productStatsMap,
      branches: branchStatsMap,
      chains: chainStatsMap,
      productSortBy: productSortBy,
      isAr: isAr,
      isHi: isHi,
    );
  }

  String _scopeText(bool isAr) {
    if (!_isAllDays) {
      final day = _formatDisplayDate(_selectedDate, isAr);
      return isAr ? 'يوم $day بس' : 'Only $day';
    }
    final allCampaigns = _selectedEvent == null &&
        (_selectedEventId == null || _selectedEventId!.isEmpty || _selectedEventId!.toLowerCase() == 'all');
    if (allCampaigns) return isAr ? 'إجمالي كل الحملات' : 'Total of all campaigns';
    return isAr ? 'إجمالي الحملة' : 'Campaign total';
  }

  Widget _buildReportsViewContent({
    required BuildContext context,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required CountryCurrency activeCountry,
    required List<EventModel> scopedEvents,
    required List<QueryDocumentSnapshot> filteredTransactions,
    List<DailySummaryRow>? summaryRows,
    int totalCampaignTransactions = 0,
    int unknownBranch = 0,
    int unknownBranchAccepted = 0,
    List<BranchModel> dbBranches = const [],
    VoidCallback? onRefresh,
  }) {
    final bool branchMissing = PortalBranchMissing.applies(
      _portalBranch,
      _selectedEvent != null ? [_selectedEvent!] : scopedEvents,
    );
    final String effectiveCompanySlug = widget.lockedCompanySlug?.isNotEmpty == true
        ? widget.lockedCompanySlug!
        : (_selectedEvent?.companySlug ?? '');
    final String effectiveCompanyName = widget.lockedCompanyName?.isNotEmpty == true
        ? widget.lockedCompanyName!
        : (_selectedEvent?.targetCompany ?? effectiveCompanySlug);

    final bool isLockedToCompany = widget.lockedCompanySlug != null && widget.lockedCompanySlug!.isNotEmpty;
    final bool effectiveFilterCompanyOnly = isLockedToCompany || _onlyCompanyProductsFilter;

    // Use memoized metrics computation
    _ReportAggregationResult metricsOf(List<QueryDocumentSnapshot> receipts, [List<DailySummaryRow>? summaryRows]) =>
        _computeMetrics(
          filteredTransactions: receipts,
          summaryRows: summaryRows,
          scopedEvents: scopedEvents,
          dbBranches: dbBranches,
          isAr: isAr,
          isHi: isHi,
          effectiveFilterCompanyOnly: effectiveFilterCompanyOnly,
          productSortBy: _productSortBy,
        );
    final metrics = metricsOf(filteredTransactions, summaryRows);

    void export(_ReportExport exporter) {
      void run(List<QueryDocumentSnapshot> receipts, _ReportAggregationResult metrics) => exporter(
            context: context,
            filteredTransactions: receipts,
            sortedProducts: metrics.sortedProducts,
            sortedBranches: metrics.sortedBranches,
            effectiveCompanyName: effectiveCompanyName.isNotEmpty ? effectiveCompanyName : 'Tashil_Gift',
            isAr: isAr,
            activeCountry: activeCountry,
          );
      if (summaryRows == null) {
        run(filteredTransactions, metrics);
      } else {
        _exportWithReceipts(context, isAr, (receipts) => run(receipts, metricsOf(receipts)));
      }
    }

    final int totalScans = metrics.totalScans;
    final int acceptedInvoices = metrics.acceptedInvoices;
    final int rejectedInvoices = metrics.rejectedInvoices;
    final double totalSalesVolume = metrics.totalSalesVolume;
    final int totalUnitsSold = metrics.totalUnitsSold;
    final List<_ProductStat> sortedProducts = metrics.sortedProducts;
    final List<_BranchStat> sortedBranches = metrics.sortedBranches;
    final List<_BranchStat> sortedChains = metrics.sortedChains;
    final String topProductName = metrics.topProductName;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 900;
        final isMobile = constraints.maxWidth < 720;
        final isCompact = constraints.maxWidth < 1060;
        final stickyHeight = _computeStickyHeaderHeight(
          maxWidth: constraints.maxWidth,
          selectedTab: _selectedTab,
        );

        return CustomScrollView(
          shrinkWrap: constraints.maxHeight.isInfinite,
          physics: const BouncingScrollPhysics(),
          slivers: [
            // 1. Scrollable Upper Overview Section (Header + Campaign Info + KPI Cards)
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isMobile ? 12 : 20,
                  isMobile ? 12 : 20,
                  isMobile ? 12 : 20,
                  0,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Page Intro Card (Header Bar with Campaign Selector)
                    _buildHeaderCard(
                      context: context,
                      colorScheme: colorScheme,
                      strings: strings,
                      isAr: isAr,
                      isHi: isHi,
                      allEvents: scopedEvents,
                      effectiveSlug: effectiveCompanySlug,
                      effectiveCompanyName: effectiveCompanyName,
                      filteredTransactions: filteredTransactions,
                      isMobile: isMobile,
                    ),
                    const SizedBox(height: 8),
                    if (branchMissing)
                      PortalBranchMissing(strings: strings)
                    else ...[
                    // A picked day keeps its own line, so it can be undone
                    // apart from the branch; otherwise one line says both.
                    if (_portalBranch == null || !_isAllDays)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: ReportScopeLine(
                          text: _scopeText(isAr),
                          icon: _isAllDays ? Icons.analytics_outlined : Icons.today_rounded,
                          actionLabel: _isAllDays ? null : (isAr ? 'اعرض الإجمالي' : 'Show total'),
                          onAction: _isAllDays ? null : _showAllDays,
                        ),
                      ),
                    PortalBranchLine(
                      strings: strings,
                      period: _isAllDays ? strings.portalAllDays : null,
                      unknown: unknownBranch,
                      unknownAccepted: unknownBranchAccepted,
                      padding: const EdgeInsets.only(bottom: 8),
                    ),
                    SavedDataNotice(
                      freshness: _freshness,
                      isAr: isAr,
                      onRefresh: onRefresh ?? () {},
                    ),

                    // 2. M3 High-Impact KPI Metric Cards Grid (2 on top, 2 underneath on mobile)
                    _buildKpiMetricsGrid(
                      context: context,
                      colorScheme: colorScheme,
                      strings: strings,
                      isAr: isAr,
                      isHi: isHi,
                      activeCountry: activeCountry,
                      totalScans: totalScans,
                      acceptedInvoices: acceptedInvoices,
                      rejectedInvoices: rejectedInvoices,
                      totalSalesVolume: totalSalesVolume,
                      totalUnitsSold: totalUnitsSold,
                      topProductName: topProductName,
                      isWide: isWide,
                      effectiveFilterCompanyOnly: effectiveFilterCompanyOnly,
                    ),
                    const SizedBox(height: 14),

                    // 3. Active Campaign Information Card (if a specific campaign is selected)
                    if (_selectedEvent != null) ...[
                      _CampaignEventDetailsCard(
                        event: _portalBranch?.narrow(_selectedEvent!) ?? _selectedEvent!,
                        colorScheme: colorScheme,
                        activeCountry: activeCountry,
                        isAr: isAr,
                        isHi: isHi,
                        isMobile: isMobile,
                      ),
                      const SizedBox(height: 14),
                    ],
                    ],

                  ],
                ),
              ),
            ),

            // 2. PINNED STICKY HEADER DELEGATE (Unified Master Controls Header)
            if (!branchMissing) SliverPersistentHeader(
              pinned: true,
              delegate: _StickyReportsHeaderDelegate(
                height: stickyHeight,
                child: _buildStickyControlsSection(
                  context: context,
                  colorScheme: colorScheme,
                  strings: strings,
                  isAr: isAr,
                  isHi: isHi,
                  productsCount: sortedProducts.length,
                  branchesCount: sortedBranches.length,
                  matchingInvoicesCount: totalScans,
                  totalInvoicesCount: totalCampaignTransactions > 0 ? totalCampaignTransactions : totalScans,
                  onExportExcel: withLatest('excel', () => export(_exportAnalyticsExcel)),
                  onExportCSV: withLatest('csv', () => export(_exportAnalyticsCSV)),
                  isMobile: isMobile,
                  isCompact: isCompact,
                  isLockedToCompany: isLockedToCompany,
                  isPinned: true,
                ),
              ),
            ),

            // 3. Scrollable Active Tab View Content
            if (!branchMissing) SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  isMobile ? 12 : 20,
                  14,
                  isMobile ? 12 : 20,
                  isMobile ? 24 : 36,
                ),
                child: _selectedTab == 0
                    ? _buildProductsBreakdownTab(
                        sortedProducts: sortedProducts,
                        colorScheme: colorScheme,
                        strings: strings,
                        isAr: isAr,
                        isHi: isHi,
                        activeCountry: activeCountry,
                        isMobile: isMobile,
                        isLockedToCompany: isLockedToCompany,
                      )
                    : _buildBranchesBreakdownTab(
                        sortedBranches: sortedBranches,
                        sortedChains: sortedChains,
                        totalSales: totalSalesVolume,
                        totalReceipts: acceptedInvoices,
                        colorScheme: colorScheme,
                        strings: strings,
                        isAr: isAr,
                        isHi: isHi,
                        activeCountry: activeCountry,
                        isMobile: isMobile,
                      ),
              ),
            ),
          ],
        );
      },
    );
  }



    // ---------------------------------------------------------------------------
  // 1. Header Card with Event Selector & Export CSV & AI Discovery
  // ---------------------------------------------------------------------------
  Widget _buildHeaderCard({
    required BuildContext context,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required List<EventModel> allEvents,
    required String effectiveSlug,
    required String effectiveCompanyName,
    required List<QueryDocumentSnapshot> filteredTransactions,
    required bool isMobile,
  }) {
    final effectiveEventId = _selectedEvent?.id ?? (_selectedEventId != null && _selectedEventId != 'ALL' && _selectedEventId != 'all' ? _selectedEventId : null);

    return PortalScreenHeaderCard(
      icon: Icons.analytics_rounded,
      title: strings.analyticsTitle,
      subtitle: '',
      events: allEvents,
      selectedEventId: effectiveEventId,
      onEventChanged: (val) {
        setState(() {
          _cachedMetrics = null;
          _lastMetricsCacheKey = null;
          if (val == null || val == 'ALL' || val == 'all') {
            _campaign.pickAll();
            _selectedEventId = null;
            _selectedEvent = null;
          } else {
            _selectedEventId = val;
            _selectedEvent = allEvents.where((e) => e.id == val).firstOrNull;
          }
        });
      },
      lockedCompanySlug: widget.lockedCompanySlug,
      isMobile: isMobile,
      actions: const [],
    );
  }



  // ---------------------------------------------------------------------------
  // Canonical Branch Name Normalization Helpers
  // ---------------------------------------------------------------------------
  static String _normalizeBranchName(
    String rawBranch,
    List<String> canonicalBranches,
    bool isAr, {
    List<BranchModel> dbBranches = const [],
  }) {
    final clean = rawBranch.trim();
    if (clean.isEmpty) return isAr ? 'فرع غير محدد' : 'Unspecified Branch';

    // 1. Direct match against campaign canonical branches
    for (final canonical in canonicalBranches) {
      if (_isBranchMatch(clean, canonical)) {
        return canonical;
      }
    }

    // 2. Resolve via dbBranches by code, storeId, or branchName
    if (dbBranches.isNotEmpty) {
      final englishClean = clean.toEnglishDigits();

      // Extract candidate codes (e.g. from "Store: 418", "فرع كود 418", "كود 418", "418")
      final candidateCodes = <String>{};
      final codeMatches = RegExp(
        r'(?:store|كود|فرع|pos)?[\s:]*([0-9a-zA-Z\-]+)',
        caseSensitive: false,
      ).allMatches(englishClean);

      for (final m in codeMatches) {
        final val = m.group(1)?.trim();
        if (val != null &&
            val.isNotEmpty &&
            val.toLowerCase() != 'فرع' &&
            val.toLowerCase() != 'كود' &&
            val.toLowerCase() != 'store' &&
            val.toLowerCase() != 'pos') {
          candidateCodes.add(val.toLowerCase());
        }
      }

      final digitMatch = RegExp(r'\b\d+\b').firstMatch(englishClean);
      if (digitMatch != null) {
        candidateCodes.add(digitMatch.group(0)!);
      }

      for (final branch in dbBranches) {
        final bCode = branch.branchCode.trim().toLowerCase().toEnglishDigits();
        final storeId = (branch.receiptSignature?.storeId ?? '').trim().toLowerCase().toEnglishDigits();
        final bName = branch.branchName.trim();

        bool isCodeMatched = false;
        if (candidateCodes.isNotEmpty) {
          if (bCode.isNotEmpty && bCode != '0' && bCode != 'def' && candidateCodes.contains(bCode)) {
            isCodeMatched = true;
          }
          if (storeId.isNotEmpty && storeId != '0' && candidateCodes.contains(storeId)) {
            isCodeMatched = true;
          }
        }

        if (isCodeMatched || _isBranchMatch(clean, bName)) {
          // If this DB branch matches one of the canonical branches in the event, return that canonical branch
          for (final canonical in canonicalBranches) {
            if (_isBranchMatch(bName, canonical) ||
                (bCode.isNotEmpty && canonical.toEnglishDigits().contains(bCode)) ||
                (storeId.isNotEmpty && canonical.toEnglishDigits().contains(storeId))) {
              return canonical;
            }
          }
          return _standardizeBranchName(bName);
        }
      }
    }

    // 3. Fallback: normalize store code variations if unmatched (e.g. "Store: 418" / "فرع 418 :Store" -> "فرع كود 418")
    final englishDigitsStr = clean.toEnglishDigits();
    final codeRegex = RegExp(r'(?:store|كود|فرع|pos)[\s:]*(\d+)|(\d+)[\s:]*(?:store|كود|فرع|pos)', caseSensitive: false);
    final match = codeRegex.firstMatch(englishDigitsStr);
    if (match != null) {
      final codeNum = match.group(1) ?? match.group(2);
      if (codeNum != null && codeNum.isNotEmpty) {
        // Check if any canonical branch contains this code
        for (final canonical in canonicalBranches) {
          if (canonical.toEnglishDigits().contains(codeNum)) {
            return canonical;
          }
        }
        return 'فرع كود $codeNum';
      }
    }

    // 4. Standardize formatting
    return _standardizeBranchName(clean);
  }

  static bool _isBranchMatch(String a, String b) {
    final normA = _cleanBranchForComparison(a);
    final normB = _cleanBranchForComparison(b);
    if (normA.isEmpty || normB.isEmpty) return false;
    return normA == normB || normA.contains(normB) || normB.contains(normA);
  }

  static String _cleanBranchForComparison(String s) {
    String str = s.toLowerCase().trim();
    str = str.replaceAll(RegExp(r'[\u064B-\u065F]'), ''); // diacritics
    str = str.replaceAll(RegExp(r'[أإآ]'), 'ا');
    str = str.replaceAll('ة', 'ه');
    str = str.replaceAll('ى', 'ي');
    str = str.replaceAll(RegExp(r'\(.*?\)'), ''); // remove city in parentheses
    str = str.replaceAll(RegExp(r'^(فرع|branch|مفرع)\s+'), ''); // remove prefix
    str = str.replaceAll(RegExp(r'\s+'), ' ').trim();
    return str;
  }

  static String _standardizeBranchName(String raw) {
    String clean = raw.trim();
    if (!clean.startsWith('فرع ') &&
        !clean.toLowerCase().startsWith('branch ') &&
        !clean.startsWith('سلسلة ')) {
      return 'فرع $clean';
    }
    return clean;
  }

  // ---------------------------------------------------------------------------
  // 3. M3 High-Impact KPI Stat Cards Grid
  // ---------------------------------------------------------------------------
  Widget _buildKpiMetricsGrid({
    required BuildContext context,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required CountryCurrency activeCountry,
    required int totalScans,
    required int acceptedInvoices,
    required int rejectedInvoices,
    required double totalSalesVolume,
    required int totalUnitsSold,
    required String topProductName,
    required bool isWide,
    required bool effectiveFilterCompanyOnly,
  }) {
    final acceptanceRate = totalScans > 0 ? ((acceptedInvoices / totalScans) * 100).toStringAsFixed(0) : '100';

    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = M3Layout.fromConstraints(constraints);
        final int crossAxisCount;
        final double childAspectRatio;

        if (layout.isCompact) {
          // Exactly 2 cards on top, 2 cards underneath on all mobile screens (2x2 grid)
          crossAxisCount = 2;
          childAspectRatio = constraints.maxWidth < 360 ? 1.25 : 1.35;
        } else if (layout.isMedium) {
          crossAxisCount = 2;
          childAspectRatio = 1.85;
        } else {
          crossAxisCount = 4;
          childAspectRatio = 1.65;
        }

        return GridView(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            crossAxisSpacing: layout.isCompact ? 8 : M3Spacing.sm,
            mainAxisSpacing: layout.isCompact ? 8 : M3Spacing.sm,
            childAspectRatio: childAspectRatio,
            mainAxisExtent: AdminScope.of(context) ? AdminStatCard.heightOf(context, compact: layout.isCompact) : null,
          ),
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            // Card 1: Accepted Invoices
            _buildStatKpiCard(
              title: strings.metricAcceptedInvoices,
              value: '$acceptedInvoices',
              subtitle: _isAllDays
                  ? (isAr ? 'من إجمالي $totalScans فاتورة مفحوصة' : 'out of $totalScans total scanned')
                  : (isAr ? 'من $totalScans فاتورة في اليوم ده' : 'of $totalScans scanned that day'),
              icon: Icons.receipt_long_rounded,
              accentColor: colorScheme.primary,
              badgeText: '$acceptanceRate% ${isAr ? "مقبول" : "valid"}',
              colorScheme: colorScheme,
              tooltip: isAr ? 'عدد الفواتير المستوفية لكافة الشروط والحد الأدنى' : 'Count of validated receipts meeting campaign rules',
              isCompact: layout.isCompact,
            ),

            // Card 2: Total Sales Volume
            _buildStatKpiCard(
              title: strings.metricTotalSalesVolume,
              value: '${totalSalesVolume.toStringAsFixed(1)} ${activeCountry.currencySymbol}',
              subtitle: isAr ? 'مبيعات منتجات العرض المعتمدة' : 'Total promotional target revenue',
              icon: Icons.payments_rounded,
              accentColor: colorScheme.tertiary,
              badgeText: activeCountry.nameAr,
              colorScheme: colorScheme,
              tooltip: isAr ? 'إجمالي المبيعات المحققة لمنتجات الحملة بالعُملة المحلية' : 'Total sales volume for verified promotional purchases',
              isCompact: layout.isCompact,
            ),

            // Card 3: Total Units Sold
            _buildStatKpiCard(
              title: isAr ? 'عدد المنتجات المباعة' : (isHi ? 'बेचे गए कुल उत्पाद' : 'Total Units Sold'),
              value: '$totalUnitsSold',
              subtitle: isAr
                  ? (effectiveFilterCompanyOnly ? 'إجمالي قطع منتجات الشركة بالفواتير' : 'إجمالي القطع المستخرجة بالفواتير')
                  : (isHi ? 'कुल उत्पाद इकाइयाँ' : 'Promotional items sold'),
              icon: Icons.inventory_2_rounded,
              accentColor: colorScheme.primary,
              badgeText: isAr ? 'قطع مباعة' : 'Units',
              colorScheme: colorScheme,
              tooltip: isAr
                  ? '${effectiveFilterCompanyOnly ? 'إجمالي كميات منتجات الشركة المعتمدة' : 'إجمالي كميات الأصناف المشتراة'} ${_isAllDays ? 'في كافة الفواتير' : 'في فواتير اليوم ده'}'
                  : 'Total quantity of items purchased',
              isCompact: layout.isCompact,
            ),

            // Card 4: Top Performing Product
            _buildStatKpiCard(
              title: isAr ? 'الأعلى مبيعاً وطلباً' : (isHi ? 'शीर्ष उत्पाद' : 'Top Performing Item'),
              value: topProductName,
              subtitle: isAr ? 'الصنف صاحب أعلى معدل شراء' : 'Highest quantity purchased item',
              icon: Icons.emoji_events_rounded,
              accentColor: colorScheme.onSecondaryFixedVariant,
              badgeText: '🏆 #1',
              colorScheme: colorScheme,
              tooltip: isAr ? 'المنتج الأكثر تكراراً وطلباً في الفواتير المقبولة' : 'The #1 most purchased product in this campaign',
              isCompact: layout.isCompact,
            ),
          ],
        );
      },
    );
  }

  Widget _buildStatKpiCard({
    required String title,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accentColor,
    required String badgeText,
    required ColorScheme colorScheme,
    required String tooltip,
    bool isCompact = false,
  }) {
    if (AdminScope.of(context)) {
      return Tooltip(
        message: tooltip,
        waitDuration: const Duration(milliseconds: 300),
        child: AdminStatCard(icon: icon, title: title, value: value, subtitle: subtitle, badge: badgeText, compact: isCompact),
      );
    }
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 300),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: isCompact ? 10 : 14, vertical: isCompact ? 8 : 12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(isCompact ? 16 : 20),
          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: EdgeInsets.all(isCompact ? 6 : 7),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: accentColor, size: isCompact ? 16 : 18),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeText,
                    style: adminText(
                      context,
                      fontSize: isCompact ? 9.5 : 10.5,
                      fontWeight: FontWeight.bold,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      value,
                      style: adminText(
                        context,
                        fontSize: isCompact ? 16 : 18,
                        fontWeight: FontWeight.w900,
                        color: colorScheme.onSurface,
                        letterSpacing: -0.3,
                        height: 1.1,
                      ),
                      maxLines: 1,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    title,
                    style: adminText(
                      context,
                      fontSize: isCompact ? 10.5 : 11.5,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant,
                      height: 1.15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  Text(
                    subtitle,
                    style: adminText(
                      context,
                      fontSize: isCompact ? 9.5 : 10,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
                      height: 1.15,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 4. Sticky Header Computation & Controls Section
  // ---------------------------------------------------------------------------
  double _computeStickyHeaderHeight({
    required double maxWidth,
    required int selectedTab,
  }) {
    if (maxWidth < 720) {
      return selectedTab == 1 ? 285.0 : 248.0;
    } else {
      return 168.0;
    }
  }

  Widget _buildStickyControlsSection({
    required BuildContext context,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required int productsCount,
    required int branchesCount,
    required int matchingInvoicesCount,
    required int totalInvoicesCount,
    required VoidCallback onExportExcel,
    required VoidCallback onExportCSV,
    required bool isMobile,
    required bool isCompact,
    required bool isLockedToCompany,
    required bool isPinned,
  }) {
    final now = DateTime.now();
    final isSelectedToday = !_isAllDays && _isDateToday(_selectedDate);
    final canGoForward = !_isAllDays &&
        (_selectedDate.year < now.year ||
            (_selectedDate.year == now.year &&
                (_selectedDate.month < now.month ||
                    (_selectedDate.month == now.month && _selectedDate.day < now.day))));

    Widget buildQuickToggleGroup({required bool isExpanded, double height = 38}) {
      return M3ConnectedButtonGroup<String>(
        height: height,
        borderRadius: 12,
        isExpanded: isExpanded,
        showCheckmark: false,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 0),
        segments: [
          M3ButtonSegment<String>(
            value: 'ALL',
            label: strings.totalLabel,
            icon: Icons.analytics_rounded,
            badgeText: '$totalInvoicesCount',
            tooltip: isAr ? 'عرض إجمالي مبيعات وفواتير كافة أيام الحملة' : 'View total sales across all campaign days',
          ),
          M3ButtonSegment<String>(
            value: 'DAYS',
            label: strings.daysLabel,
            icon: Icons.calendar_today_rounded,
            tooltip: isAr ? 'استعراض وفلترة التقارير حسب الأيام' : 'Filter reports by day',
          ),
        ],
        selectedValue: _isAllDays ? 'ALL' : 'DAYS',
        onSelected: (val) {
          setState(() {
            _isAllDays = (val == 'ALL');
            _productsCurrentPage = 0;
            _branchesCurrentPage = 0;
            _cachedMetrics = null;
            _lastMetricsCacheKey = null;
          });
        },
      );
    }

    Widget buildDateNavigator({double height = 38, bool isCompact = false}) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Previous Day Button
          IconButton.filledTonal(
            icon: Icon(isAr ? Icons.chevron_right_rounded : Icons.chevron_left_rounded, size: height <= 36 ? 17 : 19),
            tooltip: strings.previousDay,
            style: IconButton.styleFrom(
              backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              foregroundColor: colorScheme.onSurfaceVariant,
              minimumSize: Size(height, height),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            constraints: BoxConstraints.tightFor(width: height, height: height),
            onPressed: () {
              setState(() {
                if (_isAllDays) {
                  _selectedDate = now.subtract(const Duration(days: 1));
                } else {
                  _selectedDate = _selectedDate.subtract(const Duration(days: 1));
                }
                _isAllDays = false;
                _productsCurrentPage = 0;
                _branchesCurrentPage = 0;
                _cachedMetrics = null;
                _lastMetricsCacheKey = null;
              });
            },
          ),
          const SizedBox(width: 4),

          // Date Picker Button ("اختر اليوم" / التاريخ المحدد)
          InkWell(
            onTap: () => _pickReportDate(context),
            borderRadius: BorderRadius.circular(12),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: height,
              padding: const EdgeInsets.symmetric(horizontal: 10),
              decoration: BoxDecoration(
                color: _isAllDays
                    ? colorScheme.surfaceContainerHighest.withValues(alpha: 0.35)
                    : colorScheme.primaryContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _isAllDays
                      ? colorScheme.outlineVariant.withValues(alpha: 0.8)
                      : colorScheme.primary.withValues(alpha: 0.7),
                  width: 1.2,
                ),
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    size: height <= 36 ? 15 : 17,
                    color: _isAllDays ? colorScheme.onSurfaceVariant : colorScheme.primary,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isAllDays
                        ? strings.selectDay
                        : (isCompact ? _formatCompactDate(_selectedDate, isAr) : _formatDisplayDate(_selectedDate, isAr)),
                    style: adminText(
                      context,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: _isAllDays ? colorScheme.onSurfaceVariant : colorScheme.onPrimaryContainer,
                    ),
                  ),
                  if (!_isAllDays) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: colorScheme.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        isSelectedToday ? (isAr ? 'اليوم' : 'Today') : '$matchingInvoicesCount ${isAr ? 'فاتورة' : 'inv'}',
                        style: adminText(
                          context,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onPrimary,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),

          // Next Day Button
          IconButton.filledTonal(
            icon: Icon(isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded, size: height <= 36 ? 17 : 19),
            tooltip: strings.nextDay,
            style: IconButton.styleFrom(
              backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
              foregroundColor: colorScheme.onSurfaceVariant,
              minimumSize: Size(height, height),
              padding: EdgeInsets.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            constraints: BoxConstraints.tightFor(width: height, height: height),
            onPressed: canGoForward
                ? () {
                    setState(() {
                      _selectedDate = _selectedDate.add(const Duration(days: 1));
                      _isAllDays = false;
                      _productsCurrentPage = 0;
                      _branchesCurrentPage = 0;
                      _cachedMetrics = null;
                      _lastMetricsCacheKey = null;
                    });
                  }
                : null,
          ),
        ],
      );
    }

    Widget buildExcelButton({double height = 38}) {
      return FilledButton.tonalIcon(
        onPressed: _isExporting || _freshness.blocksExport ? null : onExportExcel,
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.6),
          foregroundColor: colorScheme.primary,
          minimumSize: Size(0, height),
          fixedSize: Size.fromHeight(height),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: _isExporting
            ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.primary),
              )
            : Icon(Icons.table_chart_rounded, size: 16),
        label: Text(
          strings.excelBtn,
          style: adminText(
            context,
            fontWeight: FontWeight.bold,
            fontSize: 11.5,
          ),
        ),
      );
    }

    Widget buildCsvButton({double height = 38}) {
      return FilledButton.tonalIcon(
        onPressed: _isExporting || _freshness.blocksExport ? null : onExportCSV,
        style: FilledButton.styleFrom(
          backgroundColor: colorScheme.secondaryContainer.withValues(alpha: 0.6),
          foregroundColor: colorScheme.secondary,
          minimumSize: Size(0, height),
          fixedSize: Size.fromHeight(height),
          padding: const EdgeInsets.symmetric(horizontal: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          elevation: 0,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
        icon: _isExporting
            ? SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.secondary),
              )
            : Icon(Icons.description_rounded, size: 16),
        label: Text(
          strings.csvBtn,
          style: adminText(
            context,
            fontWeight: FontWeight.bold,
            fontSize: 11.5,
          ),
        ),
      );
    }

    Widget buildDivider() {
      return Container(
        height: 24,
        width: 1,
        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
        margin: const EdgeInsets.symmetric(horizontal: 6),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        Widget cardContent;

        if (availableWidth >= 720) {
          // -------------------------------------------------------------
          // Desktop & Tablet (>= 720px): 3 Unified Master Rows
          // -------------------------------------------------------------
          cardContent = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Row 1: Global Date Scope Navigator & Report Exports
              Row(
                children: [
                  buildQuickToggleGroup(isExpanded: false, height: 38),
                  const SizedBox(width: 6),
                  buildDivider(),
                  const SizedBox(width: 4),
                  buildDateNavigator(height: 38, isCompact: availableWidth < 900),
                  const Spacer(),
                  buildExcelButton(height: 38),
                  const SizedBox(width: 6),
                  buildCsvButton(height: 38),
                ],
              ),
              const SizedBox(height: 8),

              // Row 2: Master Navigation Tabs
              Row(
                children: [
                  _buildTabsSelector(
                    colorScheme: colorScheme,
                    strings: strings,
                    isAr: isAr,
                    isHi: isHi,
                    productsCount: productsCount,
                    branchesCount: branchesCount,
                    isMobile: false,
                    height: 38,
                  ),
                ],
              ),
              const SizedBox(height: 8),

              // Row 3: Contextual Operational Toolbar
              if (_selectedTab == 0)
                _buildProductsToolbar(
                  colorScheme: colorScheme,
                  strings: strings,
                  isAr: isAr,
                  isHi: isHi,
                  isCompact: false,
                  isLockedToCompany: isLockedToCompany,
                  height: 38,
                )
              else
                _buildBranchesToolbar(
                  colorScheme: colorScheme,
                  strings: strings,
                  isAr: isAr,
                  isCompact: false,
                  height: 38,
                ),
            ],
          );
        } else {
          // -------------------------------------------------------------
          // Mobile (< 720px): Streamlined Compact Stack
          // -------------------------------------------------------------
          cardContent = Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Row 1: Full-width Tabs
              _buildTabsSelector(
                colorScheme: colorScheme,
                strings: strings,
                isAr: isAr,
                isHi: isHi,
                productsCount: productsCount,
                branchesCount: branchesCount,
                isMobile: true,
                height: 36,
              ),
              const SizedBox(height: 6),

              // Row 2: Full-width Quick Toggle
              buildQuickToggleGroup(isExpanded: true, height: 36),
              const SizedBox(height: 6),

              // Row 3: Date Navigator + Exports
              Row(
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: buildDateNavigator(height: 36, isCompact: true),
                    ),
                  ),
                  const SizedBox(width: 4),
                  buildExcelButton(height: 36),
                  const SizedBox(width: 4),
                  buildCsvButton(height: 36),
                ],
              ),
              const SizedBox(height: 6),

              // Row 4 & 5: Contextual Toolbar
              if (_selectedTab == 0)
                _buildProductsToolbar(
                  colorScheme: colorScheme,
                  strings: strings,
                  isAr: isAr,
                  isHi: isHi,
                  isCompact: true,
                  isLockedToCompany: isLockedToCompany,
                  height: 36,
                )
              else
                _buildBranchesToolbar(
                  colorScheme: colorScheme,
                  strings: strings,
                  isAr: isAr,
                  isCompact: true,
                  height: 36,
                ),
            ],
          );
        }

        return Container(
          color: colorScheme.surface,
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 12 : 20,
            vertical: 4,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                width: 1,
              ),
              boxShadow: AdminScope.of(context) ? null : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 10 : 14,
              vertical: isMobile ? 8 : 10,
            ),
            child: SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              child: cardContent,
            ),
          ),
        );
      },
    );
  }

  Widget _buildProductsToolbar({
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required bool isCompact,
    required bool isLockedToCompany,
    double height = 38,
  }) {
    final searchInputWidget = SizedBox(
      height: height,
      child: TextField(
        controller: _productSearchController,
        style: adminText(context, fontSize: 12),
        onChanged: (_) => setState(() {
          _productsCurrentPage = 0;
          _productsMobileLimit = _reportPageSize;
        }),
        decoration: InputDecoration(
          hintText: isAr ? 'بحث باسم الصنف أو الباركود...' : (isHi ? 'नाम या बारकोड से खोजें...' : 'Search item name or barcode...'),
          hintStyle: adminText(context, fontSize: 11.5, color: colorScheme.onSurfaceVariant),
          prefixIcon: Icon(Icons.search_rounded, size: 17, color: colorScheme.primary),
          suffixIcon: _productSearchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear_rounded, size: 15),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                  onPressed: () {
                    _productSearchController.clear();
                    setState(() {
                      _productsCurrentPage = 0;
                      _productsMobileLimit = _reportPageSize;
                    });
                  },
                )
              : null,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
          filled: true,
          fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.8), width: 1.2),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.8), width: 1.2),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(color: colorScheme.primary, width: 1.6),
          ),
        ),
      ),
    );

    final sortSelectorWidget = M3ConnectedButtonGroup<String>(
      height: height,
      borderRadius: 12,
      isExpanded: false,
      showCheckmark: true,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      segments: [
        M3ButtonSegment<String>(
          value: 'QTY',
          label: isAr ? 'الكمية' : (isHi ? 'मात्रा' : 'Qty'),
          icon: Icons.inventory_2_rounded,
          tooltip: isAr ? 'ترتيب تنازلي حسب الكمية المباعة' : (isHi ? 'मात्रा के अनुसार क्रमबद्ध करें' : 'Sort by sold quantity'),
        ),
        M3ButtonSegment<String>(
          value: 'REVENUE',
          label: isAr ? 'القيمة' : (isHi ? 'मूल्य' : 'Revenue'),
          icon: Icons.payments_rounded,
          tooltip: isAr ? 'ترتيب تنازلي حسب إجمالي القيمة والمبيعات' : (isHi ? 'मूल्य के अनुसार क्रमबद्ध करें' : 'Sort by total value'),
        ),
        M3ButtonSegment<String>(
          value: 'NAME',
          label: isAr ? 'الاسم' : (isHi ? 'नाम' : 'Name'),
          icon: Icons.sort_by_alpha_rounded,
          tooltip: isAr ? 'ترتيب أبجدي حسب اسم الصنف' : (isHi ? 'नाम के अनुसार क्रमबद्ध करें' : 'Sort alphabetically by item name'),
        ),
      ],
      selectedValue: _productSortBy,
      onSelected: (val) => setState(() => _productSortBy = val),
    );

    final companyFilterWidget = Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          setState(() {
            _onlyCompanyProductsFilter = !_onlyCompanyProductsFilter;
            _productsCurrentPage = 0;
            _productsMobileLimit = _reportPageSize;
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          height: height,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            color: _onlyCompanyProductsFilter
                ? colorScheme.primaryContainer.withValues(alpha: 0.7)
                : colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: _onlyCompanyProductsFilter
                  ? colorScheme.primary.withValues(alpha: 0.8)
                  : colorScheme.outlineVariant.withValues(alpha: 0.8),
              width: 1.2,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _onlyCompanyProductsFilter ? Icons.verified_rounded : Icons.all_inclusive_rounded,
                size: 16,
                color: _onlyCompanyProductsFilter ? colorScheme.primary : colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                _onlyCompanyProductsFilter
                    ? (isAr ? 'أصناف الشركة فقط' : (isHi ? 'केवल कंपनी आइटम' : 'Company Items Only'))
                    : (isAr ? 'كافة الأصناف' : (isHi ? 'सभी आइटम' : 'All Items')),
                style: adminText(
                  context,
                  fontSize: 11.5,
                  fontWeight: _onlyCompanyProductsFilter ? FontWeight.bold : FontWeight.w600,
                  color: _onlyCompanyProductsFilter ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          searchInputWidget,
          const SizedBox(height: 6),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                companyFilterWidget,
                const SizedBox(width: 8),
                sortSelectorWidget,
              ],
            ),
          ),
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: searchInputWidget),
        const SizedBox(width: 8),
        companyFilterWidget,
        const SizedBox(width: 8),
        sortSelectorWidget,
      ],
    );
  }

  Widget _buildBranchesToolbar({
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isCompact,
    double height = 38,
  }) {
    final viewModeGroup = M3ConnectedButtonGroup<String>(
      height: height,
      borderRadius: 12,
      isExpanded: isCompact,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      segments: [
        M3ButtonSegment<String>(
          value: 'DONUT',
          label: isAr ? 'مخطط دائري' : 'Donut',
          icon: Icons.pie_chart_rounded,
          tooltip: strings.chartViewDonut,
        ),
        M3ButtonSegment<String>(
          value: 'BAR',
          label: isAr ? 'مخطط أعمدة' : 'Bar Chart',
          icon: Icons.bar_chart_rounded,
          tooltip: strings.chartViewBar,
        ),
        M3ButtonSegment<String>(
          value: 'LIST',
          label: isAr ? 'بطاقات وترتيب' : 'Leaderboard',
          icon: Icons.format_list_numbered_rounded,
          tooltip: strings.chartViewList,
        ),
      ],
      selectedValue: _branchChartViewMode,
      onSelected: (val) => setState(() => _branchChartViewMode = val),
    );

    final aggregationGroup = M3ConnectedButtonGroup<String>(
      height: height,
      borderRadius: 12,
      isExpanded: isCompact,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      segments: [
        M3ButtonSegment<String>(
          value: 'BRANCH',
          label: isAr ? 'الفروع' : 'Branches',
          icon: Icons.store_rounded,
          tooltip: strings.aggregationBranches,
        ),
        M3ButtonSegment<String>(
          value: 'CHAIN',
          label: isAr ? 'السلاسل' : 'Chains',
          icon: Icons.corporate_fare_rounded,
          tooltip: strings.aggregationChains,
        ),
      ],
      selectedValue: _branchAggregationLevel,
      onSelected: (val) => setState(() {
        _branchAggregationLevel = val;
        _branchesCurrentPage = 0;
      }),
    );

    final metricGroup = M3ConnectedButtonGroup<String>(
      height: height,
      borderRadius: 12,
      isExpanded: isCompact,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
      segments: [
        M3ButtonSegment<String>(
          value: 'REVENUE',
          label: isAr ? 'المبيعات' : 'Revenue',
          icon: Icons.payments_rounded,
          tooltip: strings.metricRevenue,
        ),
        M3ButtonSegment<String>(
          value: 'COUNT',
          label: isAr ? 'الفواتير' : 'Receipts',
          icon: Icons.receipt_long_rounded,
          tooltip: strings.metricReceiptsCount,
        ),
      ],
      selectedValue: _branchMetricDimension,
      onSelected: (val) => setState(() => _branchMetricDimension = val),
    );

    if (isCompact) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          viewModeGroup,
          const SizedBox(height: 6),
          aggregationGroup,
          const SizedBox(height: 6),
          metricGroup,
        ],
      );
    }

    if (AdminScope.of(context)) {
      // The M3 labels are wider: a tablet scrolls the row instead of cutting it.
      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          spacing: 8,
          children: [viewModeGroup, aggregationGroup, metricGroup],
        ),
      );
    }

    return Row(
      children: [
        viewModeGroup,
        const SizedBox(width: 8),
        aggregationGroup,
        const SizedBox(width: 8),
        metricGroup,
        const Spacer(),
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // 5. M3 Navigation / Segmented Button Tabs
  // ---------------------------------------------------------------------------
  Widget _buildTabsSelector({
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required int productsCount,
    required int branchesCount,
    required bool isMobile,
    double height = 38,
  }) {
    final prodLabel = isMobile
        ? (isAr ? 'الأصناف' : (isHi ? 'उत्पाद' : 'Products'))
        : (isAr ? 'الأصناف الأكثر مبيعاً' : (isHi ? 'सर्वाधिक बिकने वाले उत्पाद' : 'Top Selling Products'));
    final branchLabel = isMobile
        ? (isAr ? 'الفروع' : (isHi ? 'शाखाएं' : 'Branches'))
        : (isAr ? 'توزيع الفروع والسلاسل' : (isHi ? 'शाखावार बिक्री' : 'Branch Distribution'));

    final tabsGroup = M3ConnectedButtonGroup<int>(
      height: height,
      borderRadius: 12,
      isExpanded: isMobile,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 0),
      segments: [
        M3ButtonSegment<int>(
          value: 0,
          label: prodLabel,
          icon: Icons.bar_chart_rounded,
          badgeText: '$productsCount',
          tooltip: isAr ? 'ترتيب الأصناف والمنتجات المباعة بحسب الكمية والقيمة الإجمالية' : 'Ranked product sales by quantity and revenue',
        ),
        M3ButtonSegment<int>(
          value: 1,
          label: branchLabel,
          icon: Icons.storefront_rounded,
          badgeText: '$branchesCount',
          tooltip: isAr ? 'توزيع المبيعات وعدد الفواتير حسب الفروع ومنافذ البيع' : 'Breakdown of sales by retail branch and supermarket chain',
        ),
      ],
      selectedValue: _selectedTab,
      onSelected: (val) => setState(() => _selectedTab = val),
    );

    if (isMobile) {
      return SizedBox(
        width: double.infinity,
        child: tabsGroup,
      );
    }

    return tabsGroup;
  }

  // ---------------------------------------------------------------------------
  // 6. Tab 1: Product Sales & Ranking Breakdown
  // ---------------------------------------------------------------------------
  Widget _buildProductsBreakdownTab({
    required List<_ProductStat> sortedProducts,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required CountryCurrency activeCountry,
    required bool isMobile,
    bool isLockedToCompany = false,
  }) {
    final query = _productSearchController.text.toLowerCase().trim();
    final displayedList = sortedProducts.where((p) {
      if (query.isEmpty) return true;
      return p.name.toLowerCase().contains(query) || p.barcode.contains(query);
    }).toList();

    if (sortedProducts.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                !_isAllDays ? Icons.event_busy_rounded : Icons.inventory_2_outlined,
                size: 56,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 16),
              Text(
                !_isAllDays
                    ? (isAr
                        ? 'لا توجد مبيعات أصناف مسجلة في هذا اليوم (${_formatDisplayDate(_selectedDate, isAr)})'
                        : 'No product sales recorded for this date (${_formatDisplayDate(_selectedDate, isAr)})')
                    : (isAr
                        ? 'لا توجد بيانات أصناف مباعة مسجلة لهذه الفعالية بعد.'
                        : 'No product sales recorded for this campaign yet.'),
                style: adminText(context, fontSize: 15, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                !_isAllDays
                    ? (isAr
                        ? 'يمكنك التبديل ليوم آخر أو استعراض إجمالي كافة أيام الفعالية.'
                        : 'You can navigate to another day or view all campaign days.')
                    : (isAr
                        ? 'بمجرد فحص وقبول فواتير العملاء، ستظهر هنا إحصائيات المنتجات بدقة.'
                        : 'Once receipts are scanned and validated, product statistics will populate automatically.'),
                style: adminText(context, fontSize: 12, color: colorScheme.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
              if (!_isAllDays) ...[
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  onPressed: () {
                    setState(() {
                      _isAllDays = true;
                      _productsCurrentPage = 0;
                      _branchesCurrentPage = 0;
                      _cachedMetrics = null;
                      _lastMetricsCacheKey = null;
                    });
                  },
                  icon: const Icon(Icons.all_inclusive_rounded, size: 18),
                  label: Text(
                    strings.allDays,
                    style: adminText(context, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final maxQty = sortedProducts.isNotEmpty ? sortedProducts.first.totalQty : 1;

    // Compute paginated items for display (25 items per page on desktop / lazy limit on mobile)
    final totalItems = displayedList.length;
    final totalPages = (totalItems / _reportPageSize).ceil();
    final safePage = _productsCurrentPage.clamp(0, totalPages > 0 ? totalPages - 1 : 0);
    final startIndex = safePage * _reportPageSize;
    final endIndex = (startIndex + _reportPageSize).clamp(0, totalItems);
    final pagedProducts = isMobile
        ? displayedList.take(_productsMobileLimit).toList()
        : (totalItems > 0 ? displayedList.sublist(startIndex, endIndex) : <_ProductStat>[]);

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 20),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [

          if (displayedList.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32.0),
              child: Center(
                child: Text(
                  isAr ? 'لا توجد نتائج مطابقة لبحثك.' : 'No matching items found.',
                  style: adminText(context, fontSize: 13, color: colorScheme.onSurfaceVariant),
                ),
              ),
            )
          else ...[
            // Product Ranking Cards
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: pagedProducts.length,
              separatorBuilder: (context, index) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final prod = pagedProducts[index];
                final double progress = maxQty > 0 ? (prod.totalQty / maxQty) : 0.0;
                final actualRank = isMobile ? index : (startIndex + index);

                // Color for medal ranks
                Color rankBadgeColor = colorScheme.surfaceContainerHighest;
                Color rankTextColor = colorScheme.onSurfaceVariant;
                String rankPrefix = '#${actualRank + 1}';

                if (actualRank == 0) {
                  rankBadgeColor = colorScheme.primaryContainer;
                  rankTextColor = colorScheme.primary;
                  rankPrefix = '🥇 #1';
                } else if (actualRank == 1) {
                  rankBadgeColor = colorScheme.surfaceContainer;
                  rankTextColor = colorScheme.onSurfaceVariant;
                  rankPrefix = '🥈 #2';
                } else if (actualRank == 2) {
                  rankBadgeColor = colorScheme.secondaryContainer;
                  rankTextColor = colorScheme.onSecondaryFixedVariant;
                  rankPrefix = '🥉 #3';
                }

                return Container(
                  padding: EdgeInsets.all(isMobile ? 12 : 16),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: actualRank == 0
                          ? colorScheme.primaryFixedDim.withValues(alpha: 0.5)
                          : colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Top: Rank + Product Name + Target Tag
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: rankBadgeColor,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              rankPrefix,
                              style: adminText(
                                context,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: rankTextColor,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prod.name,
                                  style: adminText(
                                    context,
                                    fontSize: isMobile ? 13 : 14,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (prod.barcode.isNotEmpty)
                                  Text(
                                    'Barcode: ${prod.barcode}',
                                    style: adminText(
                                      context,
                                      fontSize: 10,
                                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                                    ),
                                  ),
                              ],
                            ),
                          ),

                          // Target Company Tag
                          if (prod.isTargetCompany)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: colorScheme.tertiaryContainer,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: colorScheme.tertiaryFixedDim),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.verified_rounded, size: 12, color: colorScheme.tertiary),
                                  const SizedBox(width: 4),
                                  Text(
                                    isAr ? 'منتج العرض' : 'Target Item',
                                    style: adminText(
                                      context,
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onTertiaryFixedVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),

                      // Metrics Values
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.shopping_bag_outlined, size: 14, color: colorScheme.onSurfaceVariant),
                              const SizedBox(width: 4),
                              Text(
                                '${isAr ? "الكمية المباعة: " : "Quantity Sold: "}${prod.totalQty}',
                                style: adminText(
                                  context,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            '${prod.totalRevenue.toStringAsFixed(1)} ${activeCountry.currencySymbol}',
                            style: adminText(
                              context,
                              fontSize: isMobile ? 13 : 14,
                              fontWeight: FontWeight.w900,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // M3 Animated Linear Progress Bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 6,
                          backgroundColor: colorScheme.surfaceContainerHighest,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            actualRank == 0 ? (AdminScope.of(context) ? colorScheme.primary : colorScheme.primaryFixedDim) : (actualRank == 1 ? colorScheme.primary : colorScheme.secondary),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            // Pagination Controls / Mobile Load More Footer
            if (isMobile)
              _buildMobileLoadMoreFooter(
                totalItems: totalItems,
                currentLimit: _productsMobileLimit,
                colorScheme: colorScheme,
                isAr: isAr,
                itemTypeLabelAr: 'صنف',
                itemTypeLabelEn: 'products',
                onLoadMore: () => setState(() => _productsMobileLimit += _reportPageSize),
              )
            else
              _buildPaginationControls(
                totalItems: totalItems,
                currentPage: safePage,
                pageSize: _reportPageSize,
                colorScheme: colorScheme,
                strings: strings,
                isAr: isAr,
                onPageChanged: (newPage) => setState(() => _productsCurrentPage = newPage),
              ),
          ],
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // 7. Tab 2: Branches & Store Distribution
  // ---------------------------------------------------------------------------
  Widget _buildBranchesBreakdownTab({
    required List<_BranchStat> sortedBranches,
    required List<_BranchStat> sortedChains,
    required double totalSales,
    required int totalReceipts,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required CountryCurrency activeCountry,
    required bool isMobile,
  }) {
    final isChainMode = _branchAggregationLevel == 'CHAIN';
    final isByRevenue = _branchMetricDimension == 'REVENUE';
    final rawStats = isChainMode ? sortedChains : sortedBranches;

    if (rawStats.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(40),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                !_isAllDays ? Icons.event_busy_rounded : Icons.store_mall_directory_outlined,
                size: 56,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.6),
              ),
              const SizedBox(height: 16),
              Text(
                !_isAllDays
                    ? (isAr
                        ? 'لا توجد بيانات ${isChainMode ? "سلاسل" : "فروع"} مسجلة في هذا اليوم (${_formatDisplayDate(_selectedDate, isAr)})'
                        : 'No ${isChainMode ? "chain" : "branch"} data recorded for this date (${_formatDisplayDate(_selectedDate, isAr)})')
                    : (isAr
                        ? (isChainMode ? 'لا توجد بيانات سلاسل مسجلة حتى الآن.' : 'لا توجد بيانات فروع مسجلة حتى الآن.')
                        : (isHi
                            ? (isChainMode ? 'अभी तक कोई रिटेल चेन डेटा दर्ज नहीं किया गया है।' : 'अभी तक कोई शाखा डेटा दर्ज नहीं किया गया है।')
                            : (isChainMode ? 'No retail chain data recorded yet.' : 'No branch data recorded yet.'))),
                style: adminText(context, fontSize: 15, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                textAlign: TextAlign.center,
              ),
              if (!_isAllDays) ...[
                const SizedBox(height: 14),
                FilledButton.tonalIcon(
                  onPressed: () {
                    setState(() {
                      _isAllDays = true;
                      _productsCurrentPage = 0;
                      _branchesCurrentPage = 0;
                      _cachedMetrics = null;
                      _lastMetricsCacheKey = null;
                    });
                  },
                  icon: const Icon(Icons.all_inclusive_rounded, size: 18),
                  label: Text(
                    strings.allDays,
                    style: adminText(context, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    // Sort active dataset
    final currentStats = List<_BranchStat>.from(rawStats)..sort((a, b) {
      if (isByRevenue) {
        return b.totalRevenue.compareTo(a.totalRevenue);
      } else {
        return b.receiptCount.compareTo(a.receiptCount);
      }
    });

    final double maxRevenue = currentStats.isNotEmpty ? currentStats.first.totalRevenue : 1.0;
    final int activeEntitiesCount = currentStats.length;
    final String topEntityName = currentStats.isNotEmpty
        ? BranchChainBarChart.cleanBranchDisplayName(
            currentStats.first.branchName,
            isChain: isChainMode,
            isAr: isAr,
          )
        : '-';
    final double topEntityRevenue = currentStats.isNotEmpty ? currentStats.first.totalRevenue : 0.0;
    final double avgRevenue = activeEntitiesCount > 0 ? (totalSales / activeEntitiesCount) : 0.0;

    // Map to BranchChartItem
    final chartItems = currentStats.asMap().entries.map((entry) {
      final idx = entry.key;
      final stat = entry.value;
      final double pct = isByRevenue
          ? (totalSales > 0 ? (stat.totalRevenue / totalSales) * 100 : 0.0)
          : (totalReceipts > 0 ? (stat.receiptCount / totalReceipts) * 100 : 0.0);

      return BranchChartItem(
        name: BranchChainBarChart.cleanBranchDisplayName(
          stat.branchName,
          isChain: isChainMode,
          isAr: isAr,
        ),
        totalRevenue: stat.totalRevenue,
        receiptCount: stat.receiptCount,
        percentageOfTotal: pct,
        isChain: isChainMode,
        color: M3ChartPalette.getColor(idx, AdminScope.of(context) ? Theme.of(context).colorScheme : null),
      );
    }).toList();

    // Pagination for Leaderboard List (25 per page on desktop / lazy limit on mobile)
    final totalItems = chartItems.length;
    final totalPages = (totalItems / _reportPageSize).ceil();
    final safePage = _branchesCurrentPage.clamp(0, totalPages > 0 ? totalPages - 1 : 0);
    final startIndex = safePage * _reportPageSize;
    final endIndex = (startIndex + _reportPageSize).clamp(0, totalItems);
    final pagedChartItems = isMobile
        ? chartItems.take(_branchesMobileLimit).toList()
        : (totalItems > 0 ? chartItems.sublist(startIndex, endIndex) : <BranchChartItem>[]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Performance Summary KPI Row
        BranchPerformanceKpiRow(
          activeEntitiesCount: activeEntitiesCount,
          topEntityName: topEntityName,
          topEntityRevenue: topEntityRevenue,
          avgRevenuePerEntity: avgRevenue,
          activeCountry: activeCountry,
          colorScheme: colorScheme,
          isChainMode: isChainMode,
          isAr: isAr,
          isHi: isHi,
          isMobile: isMobile,
        ),
        const SizedBox(height: 14),

        // 2. Active Chart View / Leaderboard Container
        if (_branchChartViewMode == 'DONUT') ...[
          BranchChainDonutChart(
            items: chartItems,
            totalSales: totalSales,
            totalReceipts: totalReceipts,
            metricDimension: _branchMetricDimension,
            activeCountry: activeCountry,
            isAr: isAr,
            isHi: isHi,
          ),
        ] else if (_branchChartViewMode == 'BAR') ...[
          BranchChainBarChart(
            items: chartItems,
            metricDimension: _branchMetricDimension,
            activeCountry: activeCountry,
            isAr: isAr,
            isHi: isHi,
          ),
        ] else ...[
          Container(
            padding: EdgeInsets.all(isMobile ? 14 : 20),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isChainMode ? Icons.corporate_fare_rounded : Icons.storefront_rounded,
                      color: colorScheme.primary,
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        isChainMode
                            ? (isAr ? 'ترتيب وتوزيع السلاسل التجارية والماركت' : (isHi ? 'रिटेल चेन प्रदर्शन और रैंकिंग' : 'Retail Chains Performance & Ranking'))
                            : (isAr ? 'ترتيب وتوزيع مبيعات الفروع ومنافذ البيع' : (isHi ? 'शाखा बिक्री प्रदर्शन और रैंकिंग' : 'Store Outlets Performance & Ranking')),
                        style: adminText(
                          context,
                          fontSize: isMobile ? 13 : 15,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                BranchChainLeaderboardList(
                  items: pagedChartItems,
                  maxRevenue: maxRevenue,
                  activeCountry: activeCountry,
                  colorScheme: colorScheme,
                  isAr: isAr,
                  isHi: isHi,
                  isMobile: isMobile,
                ),

                // Pagination Controls / Mobile Load More Footer
                if (isMobile)
                  _buildMobileLoadMoreFooter(
                    totalItems: totalItems,
                    currentLimit: _branchesMobileLimit,
                    colorScheme: colorScheme,
                    isAr: isAr,
                    itemTypeLabelAr: isChainMode ? 'سلسلة' : 'فرع',
                    itemTypeLabelEn: isChainMode ? 'chains' : 'branches',
                    onLoadMore: () => setState(() => _branchesMobileLimit += _reportPageSize),
                  )
                else
                  _buildPaginationControls(
                    totalItems: totalItems,
                    currentPage: safePage,
                    pageSize: _reportPageSize,
                    colorScheme: colorScheme,
                    strings: strings,
                    isAr: isAr,
                    onPageChanged: (newPage) => setState(() => _branchesCurrentPage = newPage),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ---------------------------------------------------------------------------
  // Pagination & Mobile Lazy Load UI Components
  // ---------------------------------------------------------------------------
  Widget _buildPaginationControls({
    required int totalItems,
    required int currentPage,
    required int pageSize,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required ValueChanged<int> onPageChanged,
  }) {
    if (totalItems <= pageSize) return const SizedBox.shrink();

    final totalPages = (totalItems / pageSize).ceil();
    final startItem = (currentPage * pageSize) + 1;
    final endItem = ((currentPage + 1) * pageSize).clamp(1, totalItems);

    return Container(
      margin: const EdgeInsets.only(top: 18),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
        boxShadow: AdminScope.of(context) ? null : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Range & Total summary
          Text(
            isAr
                ? 'عرض $startItem-$endItem من إجمالي $totalItems'
                : 'Showing $startItem-$endItem of $totalItems',
            style: adminText(
              context,
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: colorScheme.onSurfaceVariant,
            ),
          ),

          // Navigation Controls
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // First Page
              Tooltip(
                message: isAr ? 'الصفحة الأولى' : 'First Page',
                child: IconButton.filledTonal(
                  icon: Icon(
                    isAr ? Icons.last_page_rounded : Icons.first_page_rounded,
                    size: 18,
                  ),
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                  onPressed: currentPage > 0 ? () => onPageChanged(0) : null,
                ),
              ),
              const SizedBox(width: 4),

              // Previous Page
              Tooltip(
                message: isAr ? 'الصفحة السابقة' : 'Previous Page',
                child: IconButton.filledTonal(
                  icon: Icon(
                    isAr ? Icons.chevron_right_rounded : Icons.chevron_left_rounded,
                    size: 18,
                  ),
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                  onPressed: currentPage > 0 ? () => onPageChanged(currentPage - 1) : null,
                ),
              ),
              const SizedBox(width: 8),

              // Current Page Badge
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: colorScheme.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: Text(
                  isAr
                      ? 'صفحة ${currentPage + 1} من $totalPages'
                      : 'Page ${currentPage + 1} of $totalPages',
                  style: adminText(
                    context,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Next Page
              Tooltip(
                message: isAr ? 'الصفحة التالية' : 'Next Page',
                child: IconButton.filledTonal(
                  icon: Icon(
                    isAr ? Icons.chevron_left_rounded : Icons.chevron_right_rounded,
                    size: 18,
                  ),
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                  onPressed: currentPage < totalPages - 1
                      ? () => onPageChanged(currentPage + 1)
                      : null,
                ),
              ),
              const SizedBox(width: 4),

              // Last Page
              Tooltip(
                message: isAr ? 'الصفحة الأخيرة' : 'Last Page',
                child: IconButton.filledTonal(
                  icon: Icon(
                    isAr ? Icons.first_page_rounded : Icons.last_page_rounded,
                    size: 18,
                  ),
                  padding: const EdgeInsets.all(6),
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                  onPressed: currentPage < totalPages - 1
                      ? () => onPageChanged(totalPages - 1)
                      : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMobileLoadMoreFooter({
    required int totalItems,
    required int currentLimit,
    required ColorScheme colorScheme,
    required bool isAr,
    required VoidCallback onLoadMore,
    required String itemTypeLabelAr,
    required String itemTypeLabelEn,
  }) {
    if (totalItems <= _reportPageSize) return const SizedBox.shrink();

    final hasMore = currentLimit < totalItems;
    final remaining = totalItems - currentLimit;

    if (hasMore) {
      return Container(
        margin: const EdgeInsets.only(top: 14),
        child: Center(
          child: FilledButton.tonalIcon(
            onPressed: onLoadMore,
            icon: const Icon(Icons.expand_more_rounded, size: 18),
            label: Text(
              isAr
                  ? 'عرض 25 $itemTypeLabelAr إضافية (متبقي $remaining من $totalItems)'
                  : 'Load 25 More $itemTypeLabelEn ($remaining of $totalItems remaining)',
              style: adminText(context, fontSize: 12, fontWeight: FontWeight.bold),
            ),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ),
      );
    } else {
      return Container(
        margin: const EdgeInsets.only(top: 14),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            isAr
                ? 'تم عرض كافة الـ $totalItems $itemTypeLabelAr بالكامل'
                : 'All $totalItems $itemTypeLabelEn displayed',
            style: adminText(
              context,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // 9. Export Analytics Excel (.xlsx)
  // ---------------------------------------------------------------------------
  void _exportAnalyticsExcel({
    required BuildContext context,
    required List<QueryDocumentSnapshot> filteredTransactions,
    required List<_ProductStat> sortedProducts,
    required List<_BranchStat> sortedBranches,
    required String effectiveCompanyName,
    required bool isAr,
    required CountryCurrency activeCountry,
  }) {
    if (_blockUnconfirmedExport(context, isAr)) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isExporting = true);
    try {
      final excel = Excel.createExcel();

      // Sheet 1: Top Selling Products (الأصناف الأكثر مبيعاً)
      final String productsSheetName = isAr ? 'الأصناف الأكثر مبيعاً' : 'Top Products';
      excel.rename('Sheet1', productsSheetName);
      final Sheet productsSheet = excel[productsSheetName];

      final branchRow = [
        if (_portalBranch != null) ...[
          TextCellValue(isAr ? 'الفرع' : 'Branch'),
          TextCellValue(_portalBranch!.branch.name),
        ],
      ];
      if (branchRow.isNotEmpty) productsSheet.appendRow(branchRow);
      productsSheet.appendRow([
        TextCellValue(isAr ? 'الترتيب' : 'Rank'),
        TextCellValue(isAr ? 'اسم الصنف' : 'Product Name'),
        TextCellValue(isAr ? 'الباركود' : 'Barcode'),
        TextCellValue(isAr ? 'الكمية المباعة' : 'Quantity Sold'),
        TextCellValue(isAr ? 'إجمالي المبيعات (${activeCountry.currencySymbol})' : 'Total Revenue (${activeCountry.currencySymbol})'),
        TextCellValue(isAr ? 'نوع المنتج' : 'Item Type'),
      ]);

      for (int i = 0; i < sortedProducts.length; i++) {
        final p = sortedProducts[i];
        productsSheet.appendRow([
          IntCellValue(i + 1),
          TextCellValue(p.name),
          TextCellValue(p.barcode),
          IntCellValue(p.totalQty),
          DoubleCellValue(double.parse(p.totalRevenue.toStringAsFixed(2))),
          TextCellValue(p.isTargetCompany ? (isAr ? 'منتج العرض' : 'Target Item') : (isAr ? 'منتج عام' : 'Regular Item')),
        ]);
      }

      // Sheet 2: Audited Invoices Log (سجل الفواتير والمرفوعات)
      final String receiptsSheetName = isAr ? 'سجل الفواتير' : 'Invoices Log';
      final Sheet receiptsSheet = excel[receiptsSheetName];

      if (branchRow.isNotEmpty) receiptsSheet.appendRow(branchRow);
      receiptsSheet.appendRow([
        TextCellValue(isAr ? 'رقم الفاتورة' : 'Receipt #'),
        TextCellValue(isAr ? 'تاريخ الفاتورة' : 'Receipt Date'),
        TextCellValue(isAr ? 'السلسلة التجارية' : 'Store Chain'),
        TextCellValue(isAr ? 'الفرع' : 'Branch'),
        TextCellValue(isAr ? 'اسم العميل' : 'Customer Name'),
        TextCellValue(isAr ? 'رقم الهاتف' : 'Phone Number'),
        TextCellValue(isAr ? 'قيمة المشتريات (${activeCountry.currencySymbol})' : 'Amount (${activeCountry.currencySymbol})'),
        TextCellValue(isAr ? 'حالة الفاتورة' : 'Status'),
        TextCellValue(isAr ? 'سبب الرفض إن وجد' : 'Rejection Reason'),
        TextCellValue(isAr ? 'تاريخ التسجيل' : 'Timestamp'),
      ]);

      for (final doc in filteredTransactions) {
        final data = doc.data() as Map<String, dynamic>;
        final recNum = data['receipt_number']?.toString() ?? '';
        final recDate = data['receipt_date']?.toString() ?? '';
        final chain = data['store_chain_detected']?.toString() ?? '';
        final branch = _portalBranch?.branch.name ?? data['branch_detected']?.toString() ?? '';
        final custName = data['customerName']?.toString() ?? '';
        final custPhone = data['customerPhone']?.toString() ?? '';
        final val = (data['target_company_total'] ?? data['total_value'] as num?)?.toDouble() ?? 0.0;
        final bool isValid = DailySalesAggregationService.isValidInvoice(data);
        final status = isValid ? (isAr ? 'مقبولة' : 'Accepted') : (isAr ? 'مرفوضة' : 'Rejected');
        final unfulfilled = (data['unfulfilled_conditions'] as List?)?.join(', ') ?? '';
        final rejectionReason = data['rejection_reason']?.toString() ?? unfulfilled;
        final ts = data['timestamp'] != null ? (data['timestamp'] as Timestamp).toDate().toString() : '';

        receiptsSheet.appendRow([
          TextCellValue(recNum),
          TextCellValue(recDate),
          TextCellValue(chain),
          TextCellValue(branch),
          TextCellValue(custName),
          TextCellValue(custPhone),
          DoubleCellValue(double.parse(val.toStringAsFixed(2))),
          TextCellValue(status),
          TextCellValue(rejectionReason),
          TextCellValue(ts),
        ]);
      }

      // Sheet 3: Branches Breakdown (توزيع الفروع)
      final String branchesSheetName = isAr ? 'توزيع الفروع' : 'Branches Breakdown';
      final Sheet branchesSheet = excel[branchesSheetName];

      if (branchRow.isNotEmpty) branchesSheet.appendRow(branchRow);
      branchesSheet.appendRow([
        TextCellValue(isAr ? 'اسم الفرع' : 'Branch Name'),
        TextCellValue(isAr ? 'عدد الفواتير' : 'Receipts Count'),
        TextCellValue(isAr ? 'إجمالي المبيعات (${activeCountry.currencySymbol})' : 'Total Revenue (${activeCountry.currencySymbol})'),
      ]);

      for (final b in sortedBranches) {
        branchesSheet.appendRow([
          TextCellValue(b.branchName),
          IntCellValue(b.receiptCount),
          DoubleCellValue(double.parse(b.totalRevenue.toStringAsFixed(2))),
        ]);
      }

      final fileBytes = excel.encode();
      if (fileBytes != null) {
        final now = DateTime.now();
        final datePart = _isAllDays
            ? '${now.year}_${now.month.toString().padLeft(2, '0')}_${now.day.toString().padLeft(2, '0')}'
            : 'Day_${_selectedDate.year}_${_selectedDate.month.toString().padLeft(2, '0')}_${_selectedDate.day.toString().padLeft(2, '0')}';
        final cleanName = effectiveCompanyName.replaceAll(RegExp(r'[^\w\s\u0600-\u06FF]'), '').replaceAll(' ', '_');
        final branchPart = _portalBranch == null ? '' : '${_portalBranch!.filePart}_';
        final fileName = 'Tashil_Report_${cleanName}_$branchPart$datePart.xlsx';

        downloadFileBytes(
          bytes: fileBytes,
          fileName: fileName,
        );

        final dateLabel = _isAllDays ? (isAr ? 'كافة الأيام' : 'All Days') : _formatDisplayDate(_selectedDate, isAr);
        messenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: _onNotice, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isAr
                        ? 'تم تنزيل شيت إكسيل بنجاح ($dateLabel)'
                        : 'Excel sheet downloaded successfully ($dateLabel)',
                    style: adminText(context, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: AdminScope.of(context) ? null : Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('${isAr ? "خطأ في تحميل Excel: " : "Excel export error: "}$e'),
          backgroundColor: colorScheme.onErrorContainer,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // 10. Export Analytics CSV (.csv)
  // ---------------------------------------------------------------------------
  void _exportAnalyticsCSV({
    required BuildContext context,
    required List<QueryDocumentSnapshot> filteredTransactions,
    required List<_ProductStat> sortedProducts,
    required List<_BranchStat> sortedBranches,
    required String effectiveCompanyName,
    required bool isAr,
    required CountryCurrency activeCountry,
  }) {
    if (_blockUnconfirmedExport(context, isAr)) return;
    final messenger = ScaffoldMessenger.of(context);
    final themeColor = Theme.of(context).colorScheme.primary;
    setState(() => _isExporting = true);
    try {
      final buffer = StringBuffer();

      if (_portalBranch != null) {
        buffer.writeln('${isAr ? "الفرع" : "Branch"},"${_portalBranch!.branch.name.replaceAll('"', '""')}"');
      }

      // Section 1: Invoices Log
      buffer.writeln(isAr ? 'سجل الفواتير والمرفوعات' : 'Invoices & Transactions Log');
      buffer.writeln(
        '${isAr ? "رقم الفاتورة" : "Receipt #"},'
        '${isAr ? "تاريخ الفاتورة" : "Receipt Date"},'
        '${isAr ? "السلسلة التجارية" : "Store Chain"},'
        '${isAr ? "الفرع" : "Branch"},'
        '${isAr ? "اسم العميل" : "Customer Name"},'
        '${isAr ? "رقم الهاتف" : "Phone Number"},'
        '${isAr ? "قيمة المشتريات (${activeCountry.currencySymbol})" : "Amount (${activeCountry.currencySymbol})"},'
        '${isAr ? "حالة الفاتورة" : "Status"},'
        '${isAr ? "سبب الرفض" : "Rejection Reason"},'
        '${isAr ? "تاريخ التسجيل" : "Timestamp"}',
      );

      for (final doc in filteredTransactions) {
        final data = doc.data() as Map<String, dynamic>;
        final recNum = data['receipt_number']?.toString().replaceAll('"', '""') ?? '';
        final recDate = data['receipt_date']?.toString().replaceAll('"', '""') ?? '';
        final chain = data['store_chain_detected']?.toString().replaceAll('"', '""') ?? '';
        final branch = (_portalBranch?.branch.name ?? data['branch_detected']?.toString() ?? '').replaceAll('"', '""');
        final custName = data['customerName']?.toString().replaceAll('"', '""') ?? '';
        final custPhone = data['customerPhone']?.toString().replaceAll('"', '""') ?? '';
        final val = (data['target_company_total'] ?? data['total_value'] as num?)?.toDouble() ?? 0.0;
        final bool isValid = DailySalesAggregationService.isValidInvoice(data);
        final status = isValid ? (isAr ? 'مقبولة' : 'Accepted') : (isAr ? 'مرفوضة' : 'Rejected');
        final unfulfilled = (data['unfulfilled_conditions'] as List?)?.join(' - ') ?? '';
        final rejectionReason = (data['rejection_reason']?.toString() ?? unfulfilled).replaceAll('"', '""');
        final ts = data['timestamp'] != null ? (data['timestamp'] as Timestamp).toDate().toString() : '';

        buffer.writeln('"$recNum","$recDate","$chain","$branch","$custName","$custPhone",${val.toStringAsFixed(2)},"$status","$rejectionReason","$ts"');
      }

      buffer.writeln();
      // Section 2: Top Selling Products
      buffer.writeln(isAr ? 'الأصناف الأكثر مبيعاً' : 'Top Selling Products');
      buffer.writeln(
        '${isAr ? "الترتيب" : "Rank"},'
        '${isAr ? "اسم الصنف" : "Product Name"},'
        '${isAr ? "الباركود" : "Barcode"},'
        '${isAr ? "الكمية المباعة" : "Quantity Sold"},'
        '${isAr ? "إجمالي المبيعات (${activeCountry.currencySymbol})" : "Total Revenue (${activeCountry.currencySymbol})"},'
        '${isAr ? "نوع المنتج" : "Item Type"}',
      );

      for (int i = 0; i < sortedProducts.length; i++) {
        final p = sortedProducts[i];
        final pName = p.name.replaceAll('"', '""');
        final pType = p.isTargetCompany ? (isAr ? 'منتج العرض' : 'Target Item') : (isAr ? 'منتج عام' : 'Regular Item');
        buffer.writeln('${i + 1},"$pName","${p.barcode}",${p.totalQty},${p.totalRevenue.toStringAsFixed(2)},"$pType"');
      }

      buffer.writeln();
      // Section 3: Branches Breakdown
      buffer.writeln(isAr ? 'توزيع الفروع' : 'Branches Breakdown');
      buffer.writeln(
        '${isAr ? "اسم الفرع" : "Branch Name"},'
        '${isAr ? "عدد الفواتير" : "Receipts Count"},'
        '${isAr ? "إجمالي المبيعات (${activeCountry.currencySymbol})" : "Total Revenue (${activeCountry.currencySymbol})"}',
      );

      for (final b in sortedBranches) {
        final bName = b.branchName.replaceAll('"', '""');
        buffer.writeln('"$bName",${b.receiptCount},${b.totalRevenue.toStringAsFixed(2)}');
      }

      // Encode UTF-8 with BOM (\uFEFF) for Arabic spreadsheet compatibility
      final bytes = utf8.encode('\uFEFF${buffer.toString()}');
      final now = DateTime.now();
      final datePart = _isAllDays
          ? '${now.year}_${now.month.toString().padLeft(2, '0')}_${now.day.toString().padLeft(2, '0')}'
          : 'Day_${_selectedDate.year}_${_selectedDate.month.toString().padLeft(2, '0')}_${_selectedDate.day.toString().padLeft(2, '0')}';
      final cleanName = effectiveCompanyName.replaceAll(RegExp(r'[^\w\s\u0600-\u06FF]'), '').replaceAll(' ', '_');
      final branchPart = _portalBranch == null ? '' : '${_portalBranch!.filePart}_';
      final fileName = 'Tashil_Report_${cleanName}_$branchPart$datePart.csv';

      downloadFileBytes(
        bytes: bytes,
        fileName: fileName,
        mimeType: 'text/csv;charset=utf-8',
      );

      final dateLabel = _isAllDays ? (isAr ? 'كافة الأيام' : 'All Days') : _formatDisplayDate(_selectedDate, isAr);
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: _onNotice, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isAr
                      ? 'تم تنزيل ملف CSV بنجاح ($dateLabel)'
                      : 'CSV file downloaded successfully ($dateLabel)',
                  style: adminText(context, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: AdminScope.of(context) ? null : themeColor,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('${isAr ? "خطأ في تحميل CSV: " : "CSV export error: "}$e'),
          backgroundColor: colorScheme.onErrorContainer,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }
}

class _ProductStat {
  final String name;
  int totalQty;
  double totalRevenue;
  final bool isTargetCompany;
  String barcode;

  _ProductStat({
    required this.name,
    required this.totalQty,
    required this.totalRevenue,
    required this.isTargetCompany,
    this.barcode = '',
  });
}

class _BranchStat {
  final String branchName;
  int receiptCount = 0;
  double totalRevenue = 0.0;

  _BranchStat({required this.branchName});
}

// =============================================================================
// Active Campaign Details Card (with Split Chains & Interactive Branches Drawer)
// =============================================================================
class _CampaignEventDetailsCard extends ConsumerStatefulWidget {
  final EventModel event;
  final ColorScheme colorScheme;
  final CountryCurrency activeCountry;
  final bool isAr;
  final bool isHi;
  final bool isMobile;

  const _CampaignEventDetailsCard({
    required this.event,
    required this.colorScheme,
    required this.activeCountry,
    required this.isAr,
    required this.isHi,
    required this.isMobile,
  });

  @override
  ConsumerState<_CampaignEventDetailsCard> createState() => _CampaignEventDetailsCardState();
}

class _CampaignEventDetailsCardState extends ConsumerState<_CampaignEventDetailsCard> {
  ColorScheme get colorScheme => Theme.of(context).colorScheme;

  bool _isBranchesExpanded = false;
  String? _selectedChainFilter; // null means 'ALL' (كافة السلاسل)
  String? _lastEventId;
  Stream<List<BranchModel>>? _branchesStream;

  Stream<List<BranchModel>> _ensureBranchesStream() {
    if (_branchesStream == null) {
      try {
        _branchesStream = ref.read(retailChainsServiceProvider).getAllBranchesStream();
      } catch (_) {
        _branchesStream = Stream.value([]);
      }
    }
    return _branchesStream!;
  }

  @override
  void initState() {
    super.initState();
    _lastEventId = widget.event.id;
  }

  @override
  void didUpdateWidget(covariant _CampaignEventDetailsCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.event.id != _lastEventId) {
      _lastEventId = widget.event.id;
      _isBranchesExpanded = false;
      _selectedChainFilter = null;
    }
  }

  List<String> _extractRetailChains(String rawChainName) {
    if (rawChainName.trim().isEmpty) return [];
    final parts = rawChainName
        .split(RegExp(r'[•,،|/\n]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    return parts.isNotEmpty ? parts : [rawChainName.trim()];
  }

  String? _getChainNameForBranch(
    String branch,
    Map<String, List<String>> chainToBranchesMap,
  ) {
    for (final entry in chainToBranchesMap.entries) {
      if (entry.value.contains(branch)) {
        return entry.key;
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final colorScheme = widget.colorScheme;
    final activeCountry = widget.activeCountry;
    final isAr = widget.isAr;
    final isMobile = widget.isMobile;

    final statusColor = event.isActive ? colorScheme.tertiary : colorScheme.secondary;
    final statusText = event.isActive
        ? (isAr ? 'حملة ترويجية نشطة' : 'Active Campaign')
        : (isAr ? 'حملة متوقفة / منتهية' : 'Inactive Campaign');

    final rawBranches = event.branchNames;
    final chainNames = _extractRetailChains(event.retailChainName);

    final branchesStream = _ensureBranchesStream();

    return StreamBuilder<List<BranchModel>>(
      stream: branchesStream,
      builder: (context, snapshot) {
        final dbBranches = snapshot.data ?? [];

        // Group branches by chain (ID-first; name matching only for legacy events)
        final Map<String, List<String>> chainToBranchesMap =
            BranchChainResolver.groupBranchesByChain(
          retailChainId: event.retailChainId,
          retailChainName: event.retailChainName,
          branchIds: event.branchIds,
          branchNames: rawBranches,
          dbBranches: dbBranches,
        );

        // Active filtered branches
        final List<String> activeBranches;
        if (_selectedChainFilter == null) {
          activeBranches = rawBranches;
        } else {
          activeBranches = chainToBranchesMap[_selectedChainFilter] ?? [];
        }

        final branchesCount = rawBranches.isNotEmpty ? rawBranches.length : (event.isAllBranches ? 1 : 0);

        return Container(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.5),
            ),
            boxShadow: AdminScope.of(context) ? null : [
              BoxShadow(
                color: colorScheme.shadow.withValues(alpha: 0.03),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. Top Header Row: Campaign Title, Status Badge & Key Meta Pills
              Padding(
                padding: EdgeInsets.all(isMobile ? 14 : 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Top line: Status + Campaign Name
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.campaign_rounded,
                            color: colorScheme.primary,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: 8,
                                    height: 8,
                                    decoration: BoxDecoration(
                                      color: statusColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    statusText,
                                    style: adminText(
                                      context,
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: statusColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(
                                event.eventName,
                                style: adminText(
                                  context,
                                  fontSize: isMobile ? 15 : 17,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                  height: 1.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Key Meta Pills: Target Company, Individual Chains, Min Spend, Total Branches
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // Target Company
                        _buildMetaPill(
                          icon: Icons.business_rounded,
                          label: event.targetCompany,
                          colorScheme: colorScheme,
                        ),

                        // Retail Chains (Each in its own distinct mini-card / badge)
                        for (final chain in chainNames)
                          _buildChainPill(
                            chainName: chain,
                            branchCount: chainToBranchesMap[chain]?.length ?? 0,
                            isSelected: _isBranchesExpanded && _selectedChainFilter == chain,
                            colorScheme: colorScheme,
                            isAr: isAr,
                            onTap: () {
                              if (event.isAllBranches) return;
                              setState(() {
                                if (_isBranchesExpanded && _selectedChainFilter == chain) {
                                  _isBranchesExpanded = false;
                                  _selectedChainFilter = null;
                                } else {
                                  _isBranchesExpanded = true;
                                  _selectedChainFilter = chain;
                                }
                              });
                            },
                          ),

                        // Minimum Spend
                        _buildMetaPill(
                          icon: Icons.monetization_on_outlined,
                          label: event.minimumSpend > 0
                              ? '${isAr ? "الحد الأدنى: " : "Min: "}${event.minimumSpend == event.minimumSpend.roundToDouble() ? event.minimumSpend.toInt() : event.minimumSpend.toStringAsFixed(0)} ${activeCountry.currencySymbol}'
                              : (isAr ? 'بدون حد أدنى' : 'No Min Spend'),
                          colorScheme: colorScheme,
                        ),

                        // Covered Branches Count Pill (Interactive Toggle)
                        _buildBranchesTogglePill(
                          branchesCount: branchesCount,
                          isAllBranches: event.isAllBranches,
                          isExpanded: _isBranchesExpanded && _selectedChainFilter == null,
                          isAnyExpanded: _isBranchesExpanded,
                          colorScheme: colorScheme,
                          isAr: isAr,
                          onTap: () {
                            if (event.isAllBranches) return;
                            setState(() {
                              if (_isBranchesExpanded && _selectedChainFilter == null) {
                                _isBranchesExpanded = false;
                              } else {
                                _isBranchesExpanded = true;
                                _selectedChainFilter = null; // Show all branches
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 2. Beautiful Collapsible Branches & Outlets List
              if (!event.isAllBranches && rawBranches.isNotEmpty && _isBranchesExpanded) ...[
                _buildExpandedBranchesSection(
                  activeBranches: activeBranches,
                  totalBranchesCount: rawBranches.length,
                  chainNames: chainNames,
                  chainToBranchesMap: chainToBranchesMap,
                  colorScheme: colorScheme,
                  isAr: isAr,
                  isMobile: isMobile,
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetaPill({
    required IconData icon,
    required String label,
    required ColorScheme colorScheme,
    bool isHighlighted = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: isHighlighted
            ? colorScheme.primaryContainer.withValues(alpha: 0.7)
            : colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHighlighted
              ? colorScheme.primary.withValues(alpha: 0.4)
              : colorScheme.outlineVariant.withValues(alpha: 0.5),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: isHighlighted ? colorScheme.primary : colorScheme.onSurfaceVariant,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: adminText(
              context,
              fontSize: 11,
              fontWeight: isHighlighted ? FontWeight.bold : FontWeight.w600,
              color: isHighlighted ? colorScheme.primary : colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChainPill({
    required String chainName,
    required int branchCount,
    required bool isSelected,
    required ColorScheme colorScheme,
    required bool isAr,
    required VoidCallback onTap,
  }) {
    final borderColor = isSelected
        ? colorScheme.primary
        : colorScheme.outlineVariant.withValues(alpha: 0.7);
    final bgColor = isSelected
        ? colorScheme.primaryContainer.withValues(alpha: 0.85)
        : colorScheme.surface;
    final textColor = isSelected ? colorScheme.primary : colorScheme.onSurface;
    final iconColor = colorScheme.primary;

    return Tooltip(
      message: isSelected
          ? (isAr ? 'اضغط لإخفاء قائمة الفروع' : 'Click to hide branches')
          : (isAr
              ? 'اضغط لعرض فروع $chainName (${branchCount > 0 ? "$branchCount فرع" : ""})'
              : 'Click to view $chainName branches'),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: isSelected ? 1.5 : 1.0),
            boxShadow: isSelected && !AdminScope.of(context)
                ? [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.15),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.store_mall_directory_rounded,
                size: 14,
                color: iconColor,
              ),
              const SizedBox(width: 6),
              Text(
                chainName,
                style: adminText(
                  context,
                  fontSize: 11,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
                  color: textColor,
                ),
              ),
              if (branchCount > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colorScheme.primary.withValues(alpha: 0.2)
                        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isSelected
                          ? colorScheme.primary.withValues(alpha: 0.4)
                          : colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                  child: Text(
                    '$branchCount',
                    style: adminText(
                      context,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(
                isSelected ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                size: 14,
                color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant.withValues(alpha: 0.7),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBranchesTogglePill({
    required int branchesCount,
    required bool isAllBranches,
    required bool isExpanded,
    required bool isAnyExpanded,
    required ColorScheme colorScheme,
    required bool isAr,
    required VoidCallback onTap,
  }) {
    final label = isAllBranches
        ? (isAr ? 'تغطية شاملة (كافة الفروع)' : 'All Branches Covered')
        : '$branchesCount ${isAr ? "فروع ومنافذ معتمدة" : "Covered Branches"}';

    if (isAllBranches) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer.withValues(alpha: 0.5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colorScheme.primary.withValues(alpha: 0.3),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.storefront_rounded,
              size: 14,
              color: colorScheme.primary,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: adminText(
                context,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: colorScheme.primary,
              ),
            ),
          ],
        ),
      );
    }

    final borderColor = isExpanded
        ? colorScheme.primary
        : (isAnyExpanded
            ? colorScheme.primary.withValues(alpha: 0.5)
            : colorScheme.outlineVariant.withValues(alpha: 0.6));
    final bgColor = isExpanded
        ? colorScheme.primaryContainer
        : colorScheme.primaryContainer.withValues(alpha: 0.65);

    return Tooltip(
      message: isAr
          ? (isExpanded ? 'اضغط لإخفاء قائمة الفروع' : 'اضغط لعرض كافة الفروع ($branchesCount فرع)')
          : (isExpanded ? 'Click to collapse branches' : 'Click to expand all branches ($branchesCount)'),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: borderColor, width: isExpanded ? 1.5 : 1.0),
            boxShadow: isExpanded && !AdminScope.of(context)
                ? [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.2),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    )
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.storefront_rounded,
                size: 14,
                color: colorScheme.primary,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: adminText(
                  context,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                size: 14,
                color: colorScheme.primary,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpandedBranchesSection({
    required List<String> activeBranches,
    required int totalBranchesCount,
    required List<String> chainNames,
    required Map<String, List<String>> chainToBranchesMap,
    required ColorScheme colorScheme,
    required bool isAr,
    required bool isMobile,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const M3InsetDivider(),
        Container(
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.25),
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(20),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 48dp M3Subheader with Outlets Title and Collapse Action
              M3Subheader(
                height: 48,
                icon: Icons.pin_drop_outlined,
                title: Text(
                  _selectedChainFilter == null
                      ? (isAr
                          ? 'المنافذ والفروع المعتمدة لكافة السلاسل ($totalBranchesCount فرع)'
                          : 'Authorized Outlets Across All Chains ($totalBranchesCount Branches)')
                      : (isAr
                          ? 'فروع ومنافذ "$_selectedChainFilter" المعتمدة (${activeBranches.length} فرع)'
                          : 'Authorized Outlets for "$_selectedChainFilter" (${activeBranches.length} Branches)'),
                  style: adminText(
                    context,
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurface,
                  ),
                ),
                trailing: InkWell(
                  onTap: () {
                    setState(() {
                      _isBranchesExpanded = false;
                    });
                  },
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.keyboard_arrow_up_rounded,
                          size: 14,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isAr ? 'إخفاء الفروع' : 'Hide',
                          style: adminText(
                            context,
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (chainNames.length > 1) ...[
                const M3InsetDivider(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _buildFilterChip(
                        label: isAr ? 'كافة السلاسل ($totalBranchesCount)' : 'All ($totalBranchesCount)',
                        isActive: _selectedChainFilter == null,
                        colorScheme: colorScheme,
                        onTap: () {
                          setState(() {
                            _selectedChainFilter = null;
                          });
                        },
                      ),
                      for (final c in chainNames)
                        _buildFilterChip(
                          label: '$c (${chainToBranchesMap[c]?.length ?? 0})',
                          isActive: _selectedChainFilter == c,
                          colorScheme: colorScheme,
                          onTap: () {
                            setState(() {
                              _selectedChainFilter = c;
                            });
                          },
                        ),
                    ],
                  ),
                ),
              ],

              const M3InsetDivider(),

              // Branches list / Wrap
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 14 : 18,
                  vertical: 12,
                ),
                child: activeBranches.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Text(
                          isAr ? 'لا توجد فروع مسجلة لهذه السلسلة في الحملة' : 'No branches registered for this chain in this campaign',
                          style: adminText(
                            context,
                            fontSize: 12,
                            color: colorScheme.onSurfaceVariant,
                            fontStyle: FontStyle.italic,
                          ),
                        ),
                      )
                    : Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final b in activeBranches)
                            _buildBranchPill(
                              branchName: b,
                              chainName: _getChainNameForBranch(b, chainToBranchesMap),
                              showChainTag: _selectedChainFilter == null && chainNames.length > 1,
                              colorScheme: colorScheme,
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFilterChip({
    required String label,
    required bool isActive,
    required ColorScheme colorScheme,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: isActive ? colorScheme.primary : colorScheme.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isActive ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.5),
          ),
        ),
        child: Text(
          label,
          style: adminText(
            context,
            fontSize: 11,
            fontWeight: isActive ? FontWeight.bold : FontWeight.w600,
            color: isActive ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildBranchPill({
    required String branchName,
    required String? chainName,
    required bool showChainTag,
    required ColorScheme colorScheme,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: colorScheme.outlineVariant.withValues(alpha: 0.6),
        ),
        boxShadow: AdminScope.of(context) ? null : [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.02),
            blurRadius: 4,
            offset: const Offset(0, 1),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.store_rounded,
            size: 13,
            color: colorScheme.primary,
          ),
          const SizedBox(width: 5),
          Text(
            branchName,
            style: adminText(
              context,
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: colorScheme.onSurface,
            ),
          ),
          if (showChainTag && chainName != null && chainName.isNotEmpty) ...[
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                chainName,
                style: adminText(
                  context,
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _StickyReportsHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  _StickyReportsHeaderDelegate({
    required this.height,
    required this.child,
  });

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    return SizedBox.expand(child: child);
  }

  @override
  bool shouldRebuild(covariant _StickyReportsHeaderDelegate oldDelegate) {
    return true;
  }
}
