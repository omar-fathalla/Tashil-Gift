import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/core/widgets/slow_load_placeholder.dart';
import 'package:al_mraay/core/config/ai_config.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:csv/csv.dart';
import 'package:fl_chart/fl_chart.dart';

import '../domain/campaign_menu_count.dart';
import '../../company_portal/domain/portal_branch_filter.dart';
import '../../company_portal/domain/portal_scope.dart';
import '../../company_portal/presentation/widgets/portal_branch_scope.dart';
import '../../../core/utils/canonical_branch_resolver.dart';
import '../../../core/services/live_data_freshness.dart';
import '../../../core/services/live_pace.dart';
import '../../../core/services/newest_first_source.dart';
import '../../../core/theme/admin_theme.dart';
import '../../../core/widgets/admin_scope.dart';
import '../../../core/widgets/admin_stat_card.dart';
import '../../../core/widgets/portal_data_error_view.dart';
import '../../../core/widgets/report_scope_line.dart';
import '../../../core/widgets/saved_data_notice.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/ai_receipt_service.dart';
import '../../../core/services/receipt_deduplication_helper.dart';
import '../../../core/services/accepted_copy_lookup.dart';
import '../../../core/services/receipt_deletion.dart';
import '../../../core/services/company_products_service.dart';
import '../../../core/services/retail_chains_service.dart';
import '../../admin/domain/retail_chain_model.dart';
import '../../../core/constants/country_currency_config.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../admin/data/campaign_content_repository.dart';
import '../../admin/domain/event_model.dart';
import '../../../core/utils/arabic_numbers_utils.dart';
import '../../../core/utils/file_download_helper.dart';
import '../../../core/utils/receipt_image_download.dart';
import '../../../core/utils/receipt_photo_upload.dart';
import '../../../core/widgets/portal_screen_header_card.dart';
import '../../../core/widgets/interactive_receipt_viewer_dialog.dart';
import '../../../core/services/multi_campaign_receipt_evaluator.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/superseded_refusals.dart';
import '../../company_portal/domain/daily_summary.dart';
import 'widgets/repeated_number_badge.dart';
import '../../../core/widgets/m3_adaptive_scaffold.dart';
import '../../../core/widgets/m3_date_range_picker_dialog.dart';
import '../../../core/widgets/m3_list_tile.dart';
import '../../../core/services/branch_stock_gate.dart';
import '../../../core/widgets/m3_action_menu.dart';
import '../../../core/widgets/m3_button_groups.dart';
import 'package:http/http.dart' as http;
import '../../games/presentation/choose_gift_screen.dart';
import '../../games/presentation/spin_the_wheel_screen.dart';
import '../../games/presentation/scratch_card_screen.dart';
import '../../games/presentation/direct_gift_claim_screen.dart';
import '../../admin/presentation/ai_brain_rules_screen.dart';
import '../../../core/theme/admin_look.dart';

enum DateFilterType { all, today, thisMonth, custom }

/// Where the totals of the screen come from (TAG-264).
enum _TotalsFrom {
  /// Every receipt is loaded and added up.
  receipts,

  /// Not known yet whether the server's daily summary is ready.
  waiting,

  /// The daily summary (TAG-263). Only the newest receipts are loaded.
  summary,
}

class InvoicesLogScreen extends ConsumerStatefulWidget {
  final String? lockedCompanySlug;
  final String? lockedCompanyName;
  final String? initialEventId;
  final String? lockedEventId;
  final bool isEmbedded;

  const InvoicesLogScreen({
    super.key,
    this.lockedCompanySlug,
    this.lockedCompanyName,
    this.initialEventId,
    this.lockedEventId,
    this.isEmbedded = false,
  });

  @override
  ConsumerState<InvoicesLogScreen> createState() => _InvoicesLogScreenState();
}

class _InvoicesLogScreenState extends ConsumerState<InvoicesLogScreen> with LivePace {
  /// The admin side has its own look; the portals keep theirs (TAG-332).
  bool get _admin => AdminScope.of(context);

  /// TAG-193: the brand portal's picked branch; null = all branches.
  PortalBranchFilter? _portalBranch;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _portalBranch = PortalBranchScope.maybeOf(context)?.filter;
  }

  ColorScheme get colorScheme => Theme.of(context).colorScheme;

  static const int _pageSize = 25;
  int _currentPage = 0;
  int _mobileLimit = 25;
  final ScrollController _scrollController = ScrollController();
  bool _isLoadingMore = false;

  final TextEditingController _searchController = TextEditingController();
  String _selectedCampaignId = 'all';
  String _selectedCompanySlug = 'all';
  String _selectedBranch = 'all';
  String _statusFilter = 'accepted'; // 'accepted', 'rejected', 'all'
  DateFilterType _dateFilter = DateFilterType.today;
  DateTimeRange? _customDateRange;
  final Set<String> _expandedDocIds = <String>{};
  final Set<String> _recheckingDocIds = <String>{};
  bool _isBranchChartExpanded = true;
  int _branchChartViewMode = 0; // 0: Ranked Bars, 1: fl_chart BarChart
  String? _selectedDocId; // Active selected invoice in M3ListDetailLayout
  final GlobalKey _feedKey = GlobalKey(); // Key to anchor sticky detail pane calculations

  // Golden Standard: Static Persistent In-Memory Caches for 0ms instant render across tab switches
  static final Map<String, List<QueryDocumentSnapshot>> _persistentInvoicesCache = {};
  static final Map<String, Map<String, EventModel>> _persistentEventsCache = {};

  // Memoized stream lifecycle outside build()
  String? _lastStreamsKey;
  Stream<QuerySnapshot>? _eventsStream;
  Stream<QuerySnapshot>? _transactionsStream;

  // TAG-192: are the receipts on screen confirmed by the server?
  late final LiveDataFreshness _freshness = LiveDataFreshness(onChanged: liveDataChanged);

  // The admin's own screens act on what they show (refuse, re-check, delete),
  // so there every update shows at once.
  @override
  bool get pacesUpdates => widget.isEmbedded;

  @override
  Object get liveStatus => (
        _freshness.state,
        _freshness.error,
        _freshness.isRefreshing,
        // The whole list replaced the newest receipts, or the other way round.
        _newestOnlyKeys.contains(_lastStreamsKey),
        _totalsFrom,
      );

  Future<void> _refreshFromServer(FirebaseFirestore firestore) async {
    final answered = await _freshness.refresh();
    if (answered && mounted) {
      setState(() => _ensureStreams(firestore, force: true));
    }
  }

  // TAG-235 (admin screen only): keys whose list is still incomplete, because
  // only the saved copy and the newest receipts arrived. Static like the lists
  // it describes, so a screen opened again does not take one for complete.
  static final Set<String> _newestOnlyKeys = {};

  // TAG-264 (portal): the newest receipts, listed until every receipt arrived.
  NewestWindow? _window;
  String? _windowKey;
  bool _loadingOlder = false;

  /// Keys whose whole list the server confirmed once.
  static final Set<String> _wholeKeys = {};

  /// The list on screen holds only the newest receipts.
  bool _partialList = false;

  /// Moves when the receipts or [_partialList] move. A window over the page
  /// is not rebuilt with it, so the number search listens here (TAG-376).
  final ValueNotifier<int> _listMoved = ValueNotifier(0);
  (String, bool)? _announcedList;

  void _announceList(String cacheKey) {
    final now = (cacheKey, _partialList);
    if (_announcedList == now) return;
    _announcedList = now;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _listMoved.value++;
    });
  }

  // TAG-264 step 2 (portal): with a ready daily summary the totals come from
  // it, and the whole list is loaded only when something needs it.
  _TotalsFrom _totalsFrom = _TotalsFrom.receipts;

  /// Is the summary of the picked campaign ready? Null until it is known.
  bool? _summaryReady = false;

  /// Lists that something on this screen needed whole. They stay whole.
  final Set<String> _wantWhole = {};

  /// Static like the receipts: the last totals show at once, as saved ones.
  static final Map<String, List<DailySummaryRow>> _summaryCache = {};

  /// An export that waits for the whole list, true for all receipts and false
  /// for the filtered ones.
  bool? _exportWhenWhole;

  /// The summary rows behind the cards on screen, when they come from it.
  List<DailySummaryRow>? _summaryRows;

  /// The summary and the newest receipts hold only what the screen opens with.
  bool get _needsWholeList =>
      _statusFilter != 'accepted' ||
      _selectedBranch != 'all' ||
      _portalBranch != null ||
      _exportWhenWhole != null ||
      _searchController.text.trim().isNotEmpty;

  DailySummaryScope? get _summaryScope {
    final campaignId = (widget.lockedEventId ?? '').isNotEmpty ? widget.lockedEventId! : _selectedCampaignId;
    // A campaign without its own branch list takes the branches of the menu and
    // the chart from the receipts, so it needs all of them.
    final event = _persistentEventsCache[widget.lockedCompanySlug ?? 'all']?[campaignId];
    if (event != null && event.branchNames.every((b) => b.trim().isEmpty)) return null;
    return DailySummary.scope(widget.lockedCompanySlug, campaignId);
  }

  /// The scope the open queries were chosen for.
  DailySummaryScope? _usedSummaryScope;

  // TAG-235: receipts opened from the search by number, which may be outside
  // the loaded period. A live query, so an edit or a delete shows here too.
  List<QueryDocumentSnapshot> _openedDocs = const [];
  StreamSubscription<QuerySnapshot>? _openedSubscription;

  // The large live query is closed while a receipt is looked up by number or
  // deleted, so those reads do not wait behind it on the shared connection.
  int _smallTasks = 0;

  bool get _isAdminView => (widget.lockedCompanySlug ?? '').trim().isEmpty;

  /// The period alone selects the receipts and the campaign is filtered on the
  /// device, so picking a campaign never loads its whole history.
  bool get _queriesPeriodOnly =>
      _isAdminView && (widget.lockedEventId ?? '').isEmpty && _serverDateRange() != null;

  /// Runs [task] while the period's large download, if it is still running, is
  /// closed. Otherwise every small read of [task] waits until it is complete.
  /// The download starts again afterwards.
  Future<T> _withoutLargeDownload<T>(
    Future<T> Function(LiveQuerySource source, FirebaseFirestore firestore) task,
  ) async {
    final loading = _freshness.blocksExport;
    final source = ref.read(liveQuerySourceProvider);
    final firestore = ref.read(firestoreProvider);
    setState(() => _smallTasks++);
    try {
      if (loading) {
        // The rebuild cancels the period's query, then its queued answer goes.
        await WidgetsBinding.instance.endOfFrame;
        await source.reconnect(firestore);
      }
      return await task(source, firestore);
    } finally {
      _smallTasks--;
      if (mounted) setState(() {});
    }
  }

  Future<List<QueryDocumentSnapshot>> _findByNumber(String trans, String pos) =>
      _withoutLargeDownload((source, firestore) async {
        final found = await Future.wait([
          for (final query in receiptNumberQueries(
            firestore.collection('receipts_transactions'),
            trans: trans,
            pos: pos,
          ))
            source.fetchFromServer(query),
        ]).timeout(const Duration(seconds: 30));
        return [for (final snapshot in found) ...snapshot.docs];
      });

  void _openFoundReceipt(QueryDocumentSnapshot doc) {
    _openedSubscription?.cancel();
    _openedDocs = [doc];
    _openedSubscription = ref
        .read(firestoreProvider)
        .collection('receipts_transactions')
        .where(FieldPath.documentId, isEqualTo: doc.id)
        .snapshots()
        .listen((snapshot) {
      // An empty copy from the device does not mean the receipt is gone.
      if (!mounted || (snapshot.docs.isEmpty && snapshot.metadata.isFromCache)) return;
      setState(() {
        _openedDocs = snapshot.docs;
        _invoicesRevisionCounter++;
      });
    }, onError: (Object e) => debugPrint('Opened receipt not followed: $e'));
  }

  /// The picked days when they ended before today; otherwise the newest receipts
  /// are the right ones to start from.
  DateTimeRange? _pastDays() {
    final range = _serverDateRange();
    final now = DateTime.now();
    return range != null && range.end.isBefore(DateTime(now.year, now.month, now.day)) ? range : null;
  }

  String _windowKeyOf(String listKey) => '$listKey|${_pastDays() ?? ''}';

  void _openWindow(LiveQuerySource source, Query receipts, String listKey) {
    _window?.close();
    final days = _pastDays();
    var newest = receipts;
    if (days != null) {
      newest = newest
          .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(days.start))
          .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(days.end));
    }
    _windowKey = _windowKeyOf(listKey);
    late final NewestWindow window;
    window = NewestWindow(
      source,
      newest.orderBy('timestamp', descending: true),
      onDocs: (docs) {
        if (!mounted || _window != window) return;
        final whole = _totalsFrom == _TotalsFrom.receipts;
        if (whole && _wholeKeys.contains(listKey)) return;
        final saved = _persistentInvoicesCache[listKey];
        setState(() {
          if (saved == null || !whole || _newestOnlyKeys.contains(listKey)) {
            _newestOnlyKeys.add(listKey);
            _persistentInvoicesCache[listKey] = docs;
          } else {
            _persistentInvoicesCache[listKey] = mergeDocs(saved, docs);
          }
          _invoicesRevisionCounter++;
        });
      },
      onFailed: () {
        if (!mounted || _window != window || _totalsFrom == _TotalsFrom.receipts) return;
        setState(() => _wantWhole.add(listKey));
      },
    );
    _window = window..open();
  }

  Future<void> _loadOlder() async {
    final window = _window;
    if (window == null || _loadingOlder) return;
    setState(() => _loadingOlder = true);
    try {
      await _withoutLargeDownload((_, _) => window.grow());
      if (mounted) setState(() => _mobileLimit += _pageSize);
    } catch (e) {
      debugPrint('Older receipts not loaded: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(ref.read(localeProvider).languageCode == 'ar'
              ? 'الفواتير الأقدم ما اتحمّلتش. حاول تاني.'
              : 'Older receipts did not load. Try again.'),
          behavior: SnackBarBehavior.floating,
        ));
      }
    } finally {
      if (mounted) setState(() => _loadingOlder = false);
    }
  }

  // Memoized computation caches
  String? _lastAllInvoicesCacheKey;
  List<Map<String, dynamic>>? _cachedAllInvoices;
  int _invoicesRevisionCounter = 0;

  void _ensureStreams(FirebaseFirestore? firestore, {bool force = false}) {
    if (firestore == null) return;
    final lockedSlug = (widget.lockedCompanySlug ?? '').trim().toLowerCase();
    final isLocked = lockedSlug.isNotEmpty;
    final isCampaignLocked = widget.lockedEventId != null && widget.lockedEventId!.isNotEmpty;
    final effectiveCampaignId = isCampaignLocked ? widget.lockedEventId! : _selectedCampaignId;
    final periodOnly = _queriesPeriodOnly;
    // TAG-260: the days are part of the key only where they are part of the
    // query. Elsewhere they filter on the device, and a new key would load the
    // same receipts again.
    final effectiveKey = '${widget.lockedCompanySlug ?? 'all'}_'
        '${periodOnly ? 'all' : effectiveCampaignId}_${periodOnly ? _serverDateKey() : 'any'}';
    if (isLocked && !WholeListSizes.isLoaded) {
      _lastStreamsKey = effectiveKey;
      _transactionsStream = null;
      WholeListSizes.load().whenComplete(() {
        if (mounted) setState(() {});
      });
      return;
    }
    // TAG-264: the portal starts from the newest receipts until the whole list
    // was confirmed once on this device. After that only the changes are
    // downloaded, and the saved list shows at once.
    if (_lastStreamsKey != effectiveKey) _exportWhenWhole = null;
    if (_needsWholeList) _wantWhole.add(effectiveKey);
    final totalsFrom = _summaryScope == null || _summaryReady == false || _wantWhole.contains(effectiveKey)
        ? _TotalsFrom.receipts
        : _summaryReady == null
        ? _TotalsFrom.waiting
        : _TotalsFrom.summary;
    final totalsMoved = _totalsFrom != totalsFrom;
    _totalsFrom = totalsFrom;
    final windowed = isLocked &&
        (totalsFrom != _TotalsFrom.receipts ||
            (!_wholeKeys.contains(effectiveKey) && !WholeListSizes.isKnown(effectiveKey)));
    if (_smallTasks > 0 && _freshness.blocksExport) {
      _lastStreamsKey = effectiveKey;
      _transactionsStream = null;
      return;
    }

    if (_lastStreamsKey != effectiveKey || totalsMoved || force || _transactionsStream == null) {
      _lastStreamsKey = effectiveKey;

      if (_eventsStream == null || force) {
        Query eventsQuery = firestore.collection('events');
        if (isLocked) {
          eventsQuery = eventsQuery.where('companySlug', isEqualTo: lockedSlug);
          // TAG-135: a session locked to one campaign may only read that campaign.
          if (isCampaignLocked) {
            eventsQuery = eventsQuery.where(FieldPath.documentId, isEqualTo: widget.lockedEventId!.trim());
          }
        }
        _eventsStream = eventsQuery.snapshots();
      }

      // Company users may only list receipts of their own company, so the
      // query must always carry the companySlug filter when locked; the
      // campaign filter is added on top of it.
      final campaignId = periodOnly || effectiveCampaignId.toLowerCase() == 'all' ? null : effectiveCampaignId;
      Query transactionsQuery = isLocked
          ? PortalScope.receipts(firestore, lockedSlug, campaignId: campaignId)
          : PortalScope.byCampaign(firestore.collection('receipts_transactions'), lockedEventId: campaignId);
      // 2.0.172: the unscoped super-admin view used to stream the WHOLE
      // receipts collection and filter dates client-side (>90s). Push the
      // date window to Firestore. Single-field range => no composite index.
      // Scoped (company/campaign) queries keep the old shape until the
      // companySlug/campaignId+timestamp indexes are deployed.
      final range = _serverDateRange();
      if (range != null && periodOnly) {
        transactionsQuery = transactionsQuery
            .where('timestamp', isGreaterThanOrEqualTo: Timestamp.fromDate(range.start))
            .where('timestamp', isLessThanOrEqualTo: Timestamp.fromDate(range.end));
      }
      final source = ref.read(liveQuerySourceProvider);
      if (!windowed) {
        _window?.close();
        _window = null;
      } else if (_window == null || force || _windowKey != _windowKeyOf(effectiveKey)) {
        _openWindow(source, transactionsQuery, effectiveKey);
      }
      if (totalsFrom == _TotalsFrom.waiting) {
        _transactionsStream = null;
        return;
      }
      if (totalsFrom == _TotalsFrom.summary) {
        // After the newest receipts, so «confirmed» covers the list too.
        _transactionsStream = _freshness.watch(
          AfterNewestSource(source, _window!),
          DailySummary.query(firestore, _summaryScope!, byUploadDay: true),
          onData: (snapshot) {
            if (snapshot.docs.isEmpty && snapshot.metadata.isFromCache) return;
            _summaryCache[effectiveKey] = DailySummary.rows(snapshot.docs);
          },
        );
        return;
      }
      _transactionsStream = _freshness.watch(
        isLocked
            ? (windowed ? AfterNewestSource(source, _window!) : source)
            : NewestFirstSource(
                source,
                orderField: 'timestamp',
                onEarly: (docs) {
                  _persistentInvoicesCache[effectiveKey] =
                      mergeDocs(_persistentInvoicesCache[effectiveKey] ?? const [], docs);
                  if (!mounted) return;
                  setState(() {
                    _newestOnlyKeys.add(effectiveKey);
                    _invoicesRevisionCounter++;
                  });
                },
              ),
        transactionsQuery,
        onData: (snapshot) {
          if (isLocked) {
            final docs = snapshot.docs;
            if (snapshot.metadata.isFromCache &&
                !_wholeKeys.contains(effectiveKey) &&
                !WholeListSizes.covers(effectiveKey, docs.length)) {
              // Receipts other queries left on this device, not a saved copy
              // of this list. Their totals would look final.
              if (docs.isNotEmpty && !_persistentInvoicesCache.containsKey(effectiveKey)) {
                _newestOnlyKeys.add(effectiveKey);
                _persistentInvoicesCache[effectiveKey] = docs;
              }
              return;
            }
            _newestOnlyKeys.remove(effectiveKey);
            if (!snapshot.metadata.isFromCache) {
              _wholeKeys.add(effectiveKey);
              WholeListSizes.save(effectiveKey, docs.length);
              _window?.close();
              _window = null;
            }
          }
          if (!snapshot.metadata.isFromCache) _newestOnlyKeys.remove(effectiveKey);
          // Zero-wipe invariant: an empty copy from the device never replaces
          // saved receipts, but an empty answer from the server does.
          if (snapshot.docs.isNotEmpty ||
              !snapshot.metadata.isFromCache ||
              !_persistentInvoicesCache.containsKey(effectiveKey)) {
            _persistentInvoicesCache[effectiveKey] = snapshot.docs;
          }
        },
      );
    } else if (windowed && _smallTasks == 0 && _windowKey != _windowKeyOf(effectiveKey)) {
      // Other days were picked while the whole list is still loading.
      _windowKey = _windowKeyOf(effectiveKey);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || _lastStreamsKey != effectiveKey) return;
        if (_totalsFrom == _TotalsFrom.receipts && _wholeKeys.contains(effectiveKey)) return;
        _withoutLargeDownload((source, firestore) {
          _openWindow(
            source,
            PortalScope.receipts(
              firestore,
              lockedSlug,
              campaignId: effectiveCampaignId.toLowerCase() == 'all' ? null : effectiveCampaignId,
            ),
            effectiveKey,
          );
          return _window!.started;
        });
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _selectedCompanySlug = widget.lockedCompanySlug ?? 'all';
    final effectiveInitialEventId = (widget.lockedEventId != null && widget.lockedEventId!.isNotEmpty)
        ? widget.lockedEventId
        : widget.initialEventId;
    if (effectiveInitialEventId != null && effectiveInitialEventId.isNotEmpty) {
      _selectedCampaignId = effectiveInitialEventId;
    }
    _scrollController.addListener(_onScroll);
  }

  @override
  void didUpdateWidget(covariant InvoicesLogScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    final effectiveEventId = (widget.lockedEventId != null && widget.lockedEventId!.isNotEmpty)
        ? widget.lockedEventId
        : widget.initialEventId;
    final oldEffectiveEventId = (oldWidget.lockedEventId != null && oldWidget.lockedEventId!.isNotEmpty)
        ? oldWidget.lockedEventId
        : oldWidget.initialEventId;
    if (effectiveEventId != oldEffectiveEventId &&
        effectiveEventId != null &&
        effectiveEventId.isNotEmpty) {
      setState(() {
        _selectedCampaignId = effectiveEventId;
      });
    }
  }

  @override
  void dispose() {
    _freshness.dispose();
    _listMoved.dispose();
    _window?.close();
    _openedSubscription?.cancel();
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_isLoadingMore) return;
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  void _loadMore() {
    if (_isLoadingMore) return;
    setState(() {
      _isLoadingMore = true;
    });
    Future.delayed(const Duration(milliseconds: 300), () {
      if (mounted) {
        setState(() {
          _mobileLimit += _pageSize;
          _isLoadingMore = false;
        });
      }
    });
  }

  void _resetPagination() {
    setState(() {
      _currentPage = 0;
      _mobileLimit = _pageSize;
      _isLoadingMore = false;
    });
    if (_scrollController.hasClients) {
      _scrollController.jumpTo(0);
    }
  }

  void _toggleExpand(String docId) {
    setState(() {
      if (_expandedDocIds.contains(docId)) {
        _expandedDocIds.remove(docId);
      } else {
        _expandedDocIds.add(docId);
      }
    });
  }

  void _copyToClipboard(String text, BuildContext context, AppStrings strings) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${strings.receiptNumberCopied}: $text'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _pickCustomDateRange(BuildContext context) async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final picked = await showM3DateRangePicker(
      context: context,
      initialStartDate: _customDateRange?.start,
      initialEndDate: _customDateRange?.end,
      firstDate: DateTime(2023),
      lastDate: DateTime.now().add(const Duration(days: 365)),
      isAr: isAr,
    );

    if (picked != null) {
      setState(() {
        _customDateRange = picked;
        _dateFilter = DateFilterType.custom;
      });
      _resetPagination();
    }
  }

  void _resetFilters() {
    setState(() {
      _searchController.clear();
      _selectedCampaignId = (widget.lockedEventId != null && widget.lockedEventId!.isNotEmpty)
          ? widget.lockedEventId!
          : 'all';
      _selectedCompanySlug = widget.lockedCompanySlug ?? 'all';
      _selectedBranch = 'all';
      _statusFilter = 'accepted';
      _dateFilter = DateFilterType.today;
      _customDateRange = null;
      _currentPage = 0;
      _mobileLimit = _pageSize;
    });
    _resetPagination();
  }

  static String _cleanBranchForComparison(String branch) {
    var s = branch.trim().toLowerCase().toEnglishDigits();
    // Diacritics
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
    // Alef normalization
    s = s.replaceAll(RegExp(r'[أإآ]'), 'ا');
    // Ta marbuta and ya
    s = s.replaceAll('ة', 'ه').replaceAll('ى', 'ي');
    // Remove city / governorate suffixes in parentheses
    s = s.replaceAll(RegExp(r'\((القاهرة|الإسكندرية|الاسكندرية|الجيزة|الغربية|الدقهلية|المنوفية|الشرقية|البحيرة|كفر الشيخ|دمياط|بورسعيد|السويس|الإسماعيلية|الفيوم|بني سويف|المنيا|أسيوط|سوهاج|قنا|الأقصر|أسوان|مطروح|cairo|alexandria|giza)\)', caseSensitive: false), ' ');
    // Punctuation, symbols, and brackets
    s = s.replaceAll(RegExp(r'[\(\)\[\]\{\}\-\_\,\.\:\/]'), ' ');
    // Remove prefixes and noise words
    s = s.replaceAll(RegExp(r'\b(فرع|سلسلة|store|branch|مفرع|pos|كود|محافظة|مدينة)\b', caseSensitive: false), ' ');
    // Extra spaces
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

    // 3. Precision Area / Branch matching
    // A. Gardenia
    if (cleanComp.contains('جاردينيا') || cleanComp.contains('gardenia')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('جاردينيا')) return canonical;
      }
    }

    // B. Agamy
    if (cleanComp.contains('عجمي') || cleanComp.contains('agamy') || cleanComp.contains('agami')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('عجمي')) return canonical;
      }
    }

    // C. Smouha
    if (cleanComp.contains('سموح') || cleanComp.contains('smouha')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('سموح')) return canonical;
      }
    }

    // D. Mahalla El Kubra
    if (cleanComp.contains('محله') || cleanComp.contains('mahalla')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('محله')) return canonical;
      }
    }

    // E. Shebin El Kom
    if (cleanComp.contains('شين') || cleanComp.contains('شبين') || cleanComp.contains('shebin')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('شبين') || c.contains('شين')) return canonical;
      }
    }

    // F. Tagmoo / Fifth Settlement / Park Mall
    if (cleanComp.contains('تجمع') || cleanComp.contains('tagmoo') || cleanComp.contains('park mall') || cleanComp.contains('fifth')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('تجمع') || c.contains('tagmoo')) return canonical;
      }
    }

    // G. 6th of October
    if (cleanComp.contains('اكتوبر') || cleanComp.contains('october') || cleanComp.contains('سادس')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('اكتوبر') || c.contains('october')) return canonical;
      }
    }

    // H. Mansoura
    if (cleanComp.contains('منصور') || cleanComp.contains('mansoura')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('منصور')) return canonical;
      }
    }

    // I. Obour / Salah Salem
    if (cleanComp.contains('صلاح سالم') || cleanComp.contains('عبور') || cleanComp.contains('obour')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('صلاح سالم') || c.contains('عبور')) return canonical;
      }
    }

    // J. Montazah (and Store 418)
    if (clean.contains('418') || cleanComp.contains('منتزه') || cleanComp.contains('montazah')) {
      for (final canonical in canonicalBranches) {
        final c = _cleanBranchForComparison(canonical);
        if (c.contains('منتزه') || c.contains('montazah') || canonical.contains('418')) return canonical;
      }
    }

    // K. Miami
    if (cleanComp.contains('ميامي') || cleanComp.contains('miami')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('ميامي')) return canonical;
      }
    }

    // L. Janaklis
    if (cleanComp.contains('جناكليس') || cleanComp.contains('janaklis')) {
      for (final canonical in canonicalBranches) {
        if (_cleanBranchForComparison(canonical).contains('جناكليس')) return canonical;
      }
    }

    // 4. Store Code Match (e.g. "Store: 418" / "Store 418" / "كود 418")
    final rawDigits = RegExp(r'\b\d+\b').allMatches(clean.toEnglishDigits()).map((m) => m.group(0)!).toSet();
    if (rawDigits.isNotEmpty) {
      for (final canonical in canonicalBranches) {
        final canonDigits = RegExp(r'\b\d+\b').allMatches(canonical.toEnglishDigits()).map((m) => m.group(0)!).toSet();
        if (rawDigits.intersection(canonDigits).isNotEmpty) {
          return canonical;
        }
      }
    }

    // 5. Exact, then the one longest name fully contained in the detected
    // text. A shorter sibling is not selected just because it is listed first.
    return CanonicalBranchResolver.pickCampaignName(clean, canonicalBranches) ?? clean;
  }

  /// Server-side window for the current date filter (null = no bound).
  DateTimeRange? _serverDateRange() {
    final now = DateTime.now();
    switch (_dateFilter) {
      case DateFilterType.all:
        return null;
      case DateFilterType.today:
        return DateTimeRange(
            start: DateTime(now.year, now.month, now.day),
            end: DateTime(now.year, now.month, now.day, 23, 59, 59, 999));
      case DateFilterType.thisMonth:
        return DateTimeRange(
            start: DateTime(now.year, now.month, 1),
            end: DateTime(now.year, now.month + 1, 1).subtract(const Duration(milliseconds: 1)));
      case DateFilterType.custom:
        if (_customDateRange == null) return null;
        final st = _customDateRange!.start, en = _customDateRange!.end;
        return DateTimeRange(
            start: DateTime(st.year, st.month, st.day),
            end: DateTime(en.year, en.month, en.day, 23, 59, 59, 999));
    }
  }

  String _serverDateKey() {
    final r = _serverDateRange();
    return r == null ? 'any' : '${r.start.millisecondsSinceEpoch}-${r.end.millisecondsSinceEpoch}';
  }

  /// The days the cards cover, from the date filter.
  String _periodText(bool isAr) {
    String day(DateTime d) =>
        '${d.year}-${'${d.month}'.padLeft(2, '0')}-${'${d.day}'.padLeft(2, '0')}';
    switch (_dateFilter) {
      case DateFilterType.all:
        return isAr ? 'كل الأيام' : 'All days';
      case DateFilterType.today:
        return isAr ? 'فواتير النهارده بس' : "Today's receipts only";
      case DateFilterType.thisMonth:
        return isAr ? 'فواتير الشهر ده بس' : "This month's receipts only";
      case DateFilterType.custom:
        final range = _customDateRange;
        if (range == null) return isAr ? 'كل الأيام' : 'All days';
        final from = day(range.start), to = day(range.end);
        if (from == to) return isAr ? 'يوم $from بس' : 'Only $from';
        return isAr ? 'من $from لـ $to بس' : 'Only $from to $to';
    }
  }

  void _showAllDays() {
    setState(() {
      _dateFilter = DateFilterType.all;
      _customDateRange = null;
    });
    _resetPagination();
  }

  bool _passesDateFilter(DateTime? date) {
    if (_dateFilter == DateFilterType.all || date == null) return true;
    final now = DateTime.now();

    switch (_dateFilter) {
      case DateFilterType.today:
        return date.year == now.year && date.month == now.month && date.day == now.day;
      case DateFilterType.thisMonth:
        return date.year == now.year && date.month == now.month;
      case DateFilterType.custom:
        if (_customDateRange == null) return true;
        final start = DateTime(_customDateRange!.start.year, _customDateRange!.start.month, _customDateRange!.start.day);
        final end = DateTime(_customDateRange!.end.year, _customDateRange!.end.month, _customDateRange!.end.day, 23, 59, 59);
        return date.isAfter(start.subtract(const Duration(seconds: 1))) && date.isBefore(end.add(const Duration(seconds: 1)));
      case DateFilterType.all:
        return true;
    }
  }

  Future<void> _exportInvoicesToCsv(
    List<Map<String, dynamic>> filteredInvoices,
    AppStrings strings, {
    bool all = false,
  }) async {
    if (_totalsFrom != _TotalsFrom.receipts) {
      setState(() => _exportWhenWhole = all);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ref.read(localeProvider).languageCode == 'ar'
              ? 'بنحمّل كل الفواتير. الملف هينزل لوحده لما تكمل.'
              : 'Loading every receipt. The file downloads by itself when they are here.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (_freshness.blocksExport) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(SavedDataNotice.exportBlockedText(ref.read(localeProvider).languageCode == 'ar')),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (filteredInvoices.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.noMatchingInvoices),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final headers = [
      strings.receiptNumberCol,
      strings.receiptDateCol,
      strings.eventsTitle,
      strings.companyField,
      strings.retailChainField,
      strings.branchField,
      strings.receiptAmountCol,
      strings.productNameCol,
      strings.barcodeCol,
      strings.quantityCol,
      strings.unitPriceCol,
      strings.totalPriceCol,
      strings.itemCategoryCol,
      strings.customerNameField,
      strings.customerPhoneField,
    ];

    final rows = <List<dynamic>>[
      if (_portalBranch != null) [strings.branchField, _portalBranch!.branch.name],
      headers,
    ];

    for (final inv in filteredInvoices) {
      final receiptNumber = inv['receipt_number'] ?? 'N/A';
      final receiptDate = inv['formattedDate'] ?? 'N/A';
      final eventName = inv['eventName'] ?? 'N/A';
      final company = inv['targetCompany'] ?? 'N/A';
      final store = inv['store_chain_detected'] ?? inv['retail_chain_name'] ?? 'N/A';
      final branch = inv['branch_detected'] ?? '';
      final total = inv['target_company_total'] ?? inv['total_value'] ?? 0;
      final custName = inv['customerName'] ?? '';
      final custPhone = inv['customerPhone'] ?? '';

      final products = (inv['extracted_products'] as List?) ?? [];
      if (products.isEmpty) {
        rows.add([
          receiptNumber,
          receiptDate,
          eventName,
          company,
          store,
          branch,
          total,
          'N/A',
          'N/A',
          'N/A',
          'N/A',
          'N/A',
          'N/A',
          custName,
          custPhone,
        ]);
      } else {
        for (final p in products) {
          final pMap = p is Map ? Map<String, dynamic>.from(p) : <String, dynamic>{};
          final pName = pMap['name'] ?? 'N/A';
          final pBarcode = pMap['barcode'] ?? 'N/A';
          final pQty = pMap['quantity'] ?? 1;
          final pPrice = pMap['price'] ?? 0;
          final lineLabel = ExtractedProductItem.lineTotalLabel(pMap, arabic: strings.isAr);
          final pTotal = lineLabel.grossNote == null
              ? lineLabel.primary
              : '${lineLabel.primary} (${lineLabel.grossNote})';
          final isPromo = pMap['isTargetCompany'] == true;

          rows.add([
            receiptNumber,
            receiptDate,
            eventName,
            company,
            store,
            branch,
            total,
            pName,
            pBarcode,
            pQty,
            pPrice,
            pTotal,
            isPromo ? strings.includedInPromo : strings.generalItem,
            custName,
            custPhone,
          ]);
        }
      }
    }

    final csvData = const ListToCsvConverter().convert(rows);
    final utf8Bom = [0xEF, 0xBB, 0xBF];
    final bytes = Uint8List.fromList([...utf8Bom, ...utf8.encode(csvData)]);

    final branchPart = _portalBranch == null ? '' : '${_portalBranch!.filePart}_';
    downloadFileBytes(
      bytes: bytes,
      fileName: 'Tashil_Invoices_$branchPart${DateTime.now().toIso8601String().substring(0, 10)}.csv',
      mimeType: 'text/csv;charset=utf-8',
    );
    if (!kIsWeb) {
      Clipboard.setData(ClipboardData(text: csvData));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.isAr ? 'تم نسخ البيانات بصيغة CSV للحافظة بنجاح' : 'Invoices data copied as CSV to clipboard'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Universal image builder supporting both Firebase Storage (HTTPS) and Base64 Data URIs
  Widget _buildReceiptImage(
    String imageUrl, {
    BoxFit fit = BoxFit.cover,
    double? width,
    double? height,
    Widget Function(BuildContext, Object, StackTrace?)? errorBuilder,
  }) {
    if (imageUrl.isEmpty) {
      return Container(
        width: width,
        height: height,
        color: colorScheme.surfaceContainerLow,
        child: Center(
          child: Icon(Icons.receipt_long_rounded, size: 28, color: colorScheme.outline),
        ),
      );
    }

    // Handle Base64 Data URI or raw base64 string
    if (imageUrl.startsWith('data:image') || imageUrl.contains(';base64,')) {
      try {
        final base64String = imageUrl.contains(',') ? imageUrl.split(',').last : imageUrl;
        final bytes = base64Decode(base64String.trim());
        return Image.memory(
          bytes,
          fit: fit,
          width: width,
          height: height,
          errorBuilder: (context, error, stack) => errorBuilder != null
              ? errorBuilder(context, error, stack)
              : Container(
                  width: width,
                  height: height,
                  color: colorScheme.surfaceContainerLow,
                  child: Center(child: Icon(Icons.broken_image_rounded, size: 28, color: colorScheme.outline)),
                ),
        );
      } catch (_) {
        return Container(
          width: width,
          height: height,
          color: colorScheme.surfaceContainerLow,
          child: Center(child: Icon(Icons.broken_image_rounded, size: 28, color: colorScheme.outline)),
        );
      }
    }

    // Handle Network URL (Firebase Storage / HTTP / HTTPS)
    return Image.network(
      imageUrl,
      fit: fit,
      width: width,
      height: height,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              value: loadingProgress.expectedTotalBytes != null
                  ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                  : null,
            ),
          ),
        );
      },
      errorBuilder: (context, error, stackTrace) => errorBuilder != null
          ? errorBuilder(context, error, stackTrace)
          : Container(
              width: width,
              height: height,
              color: colorScheme.surfaceContainerLow,
              child: Center(child: Icon(Icons.broken_image_rounded, size: 28, color: colorScheme.outline)),
            ),
    );
  }

  Future<void> _confirmAndDeleteInvoice({
    required BuildContext context,
    required String docId,
    required String receiptNumber,
    required dynamic totalValue,
    required String currencySymbol,
    required String? storagePath,
    required String imageUrl,
    required AppStrings strings,
    required ColorScheme colorScheme,
  }) async {
    // 1. Guard check: only true admin can delete
    final isAdmin = ref.read(isAdminProvider);
    if (!isAdmin || widget.isEmbedded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.unauthorizedError),
          backgroundColor: colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          icon: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: colorScheme.errorContainer.withValues(alpha: 0.3),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.delete_forever_rounded,
              color: colorScheme.error,
              size: 32,
            ),
          ),
          title: Text(
            strings.confirmDeleteInvoiceTitle,
            style: adminText(
              context,
              fontWeight: FontWeight.bold,
              fontSize: 18,
              color: colorScheme.onSurface,
            ),
            textAlign: TextAlign.center,
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      '#$receiptNumber',
                      style: adminStyle(context, const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                    ),
                    Text(
                      '$totalValue $currencySymbol',
                      style: adminStyle(context, TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 14,
                        color: colorScheme.primary,
                      )),
                    ),
                  ],
                ),
              ),
              Text(
                strings.confirmDeleteInvoiceMsg,
                style: adminText(
                  context,
                  fontSize: 13,
                  color: colorScheme.onSurfaceVariant,
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
          actionsAlignment: MainAxisAlignment.spaceBetween,
          actionsPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx, false),
              child: Text(strings.cancelBtn, style: adminText(context)),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: colorScheme.error,
                foregroundColor: colorScheme.onError,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onPressed: () => Navigator.pop(dialogCtx, true),
              icon: const Icon(Icons.delete_rounded, size: 18),
              label: Text(
                strings.deleteInvoiceBtn,
                style: adminText(context, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;
    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(this.context);

    // Show in-progress feedback
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            const SizedBox(width: 12),
            Expanded(child: Text(strings.deletingInvoiceProgress)),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );

    try {
      // Read now: the page may be closed before the receipt is deleted.
      final deletion = ref.read(receiptDeletionProvider);
      final storage = ref.read(firebaseStorageProvider);
      Future<void> delete({bool withoutReturn = false}) => _withoutLargeDownload(
            (_, firestore) => deletion.run(
              firestore: firestore,
              deleteFile: (path) => storage.ref().child(path).delete(),
              docId: docId,
              storagePath: storagePath,
              imageUrl: imageUrl,
              withoutReturn: withoutReturn,
              onDeleted: () {
                // The live query drops it too, but it may still be loading (TAG-235).
                _openedDocs = [for (final d in _openedDocs) if (d.id != docId) d];
                _persistentInvoicesCache
                    .updateAll((_, docs) => [for (final d in docs) if (d.id != docId) d]);
              },
            ),
          );
      try {
        await delete();
      } on ReceiptStockRowMissing catch (e) {
        if (!mounted) return;
        messenger.hideCurrentSnackBar();
        if (!await _confirmDeleteWithoutReturn(e.gifts, strings, colorScheme)) return;
        await delete(withoutReturn: true);
      }

      if (!mounted) return;

      setState(() {
        _invoicesRevisionCounter++;
        _cachedAllInvoices = null;
        _lastAllInvoicesCacheKey = null;
      });

      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle_rounded, color: _admin ? colorScheme.onInverseSurface : Colors.white),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  strings.invoiceDeletedSuccess,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          backgroundColor: _admin ? null : colorScheme.onTertiaryFixedVariant,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline_rounded, color: _admin ? colorScheme.onInverseSurface : Colors.white),
              const SizedBox(width: 10),
              Expanded(child: Text(strings.invoiceDeletedError)),
            ],
          ),
          backgroundColor: _admin ? null : colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// The receipt's branch has no stock row for these gifts any more.
  Future<bool> _confirmDeleteWithoutReturn(
    List<String> gifts,
    AppStrings strings,
    ColorScheme colorScheme,
  ) async {
    final agreed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        icon: Icon(Icons.inventory_2_rounded, color: colorScheme.error),
        title: Text(strings.deleteInvoiceNoStockRowTitle, textAlign: TextAlign.center),
        content: Text(strings.deleteInvoiceNoStockRowMsg(gifts.join('، ')), textAlign: TextAlign.center),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: Text(strings.cancelBtn),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.error,
              foregroundColor: colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(dialogCtx, true),
            child: Text(strings.deleteInvoiceBtn),
          ),
        ],
      ),
    );
    return agreed == true;
  }

  // ===========================================================================
  // Smart Receipt Re-verification Engine (إعادة الفحص الذكي للفواتير المرفوضة)
  // ===========================================================================

  void _promptRecheckOptions({
    required BuildContext context,
    required Map<String, dynamic> inv,
    required EventModel? event,
    required Map<String, EventModel> eventsMap,
    required AppStrings strings,
    required ColorScheme colorScheme,
    required CountryCurrency activeCountry,
    required bool isAr,
  }) {
    if (widget.isEmbedded || !ref.read(isAdminProvider)) return;

    final receiptNumber = inv['receipt_number']?.toString() ?? 'N/A';
    final hasImage = (inv['image_url']?.toString().isNotEmpty ?? false) ||
        (inv['storage_path']?.toString().isNotEmpty ?? false);

    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.sync_rounded, color: colorScheme.primary, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${strings.recheckInvoiceAction} (#$receiptNumber)',
                    style: adminText(context, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    isAr ? 'اختر أسلوب إعادة التحقق بعد تحديث الشروط أو الكتالوج:' : 'Select re-verification mode:',
                    style: adminStyle(context, TextStyle(fontSize: 11.5, color: colorScheme.onSurfaceVariant)),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Option 1: Quick Rule Re-match
            InkWell(
              onTap: () {
                Navigator.pop(dialogCtx);
                _executeRecheck(
                  inv: inv,
                  event: event,
                  eventsMap: eventsMap,
                  isFullAiScan: false,
                  strings: strings,
                  colorScheme: colorScheme,
                  activeCountry: activeCountry,
                  isAr: isAr,
                );
              },
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.secondaryContainer.withValues(alpha: 0.7),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: colorScheme.primaryFixedDim),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colorScheme.secondaryContainer,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.bolt_rounded, color: colorScheme.onSecondaryContainer, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  strings.quickRecheckTitle,
                                  style: adminStyle(context, TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSecondaryContainer,
                                  )),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                decoration: BoxDecoration(
                                  color: colorScheme.secondaryFixedDim,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  isAr ? '⚡ فوري' : '⚡ Instant',
                                  style: adminStyle(context, TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: colorScheme.onSecondaryContainer)),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 3),
                          Text(
                            isAr
                                ? 'إعادة التحقق الذكي الفوري من شروط الحملة وعروض الشركة المرتبطة وفق القواعد'
                                : strings.quickRecheckSubtitle,
                            style: adminStyle(context, TextStyle(fontSize: 11, color: colorScheme.onSecondaryContainer, height: 1.3)),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 10),

            // Option 2: Full AI Re-Scan
            InkWell(
              onTap: hasImage
                  ? () {
                      Navigator.pop(dialogCtx);
                      _executeRecheck(
                        inv: inv,
                        event: event,
                        eventsMap: eventsMap,
                        isFullAiScan: true,
                        strings: strings,
                        colorScheme: colorScheme,
                        activeCountry: activeCountry,
                        isAr: isAr,
                      );
                    }
                  : null,
              borderRadius: BorderRadius.circular(14),
              child: Opacity(
                opacity: hasImage ? 1.0 : 0.45,
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer.withValues(alpha: 0.25),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.psychology_rounded, color: colorScheme.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    strings.fullAiRecheckTitle,
                                    style: adminStyle(context, TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurface,
                                    )),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    AiConfig.fastTierModel,
                                    style: adminStyle(context, TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: colorScheme.primary)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              hasImage
                                  ? (isAr
                                      ? 'إعادة قراءة صورة الفاتورة بالكامل بذكاء ${AiConfig.fastTierModel} والتحقق الشامل من كافة عروض الشركة'
                                      : strings.fullAiRecheckSubtitle)
                                  : (isAr ? 'غير متاح: لا توجد صورة مرفقة لهذه الفاتورة' : 'Not available: No image attached'),
                              style: adminStyle(context, TextStyle(
                                fontSize: 11,
                                color: hasImage ? colorScheme.onSurfaceVariant : colorScheme.error,
                                height: 1.3,
                              )),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            if (!widget.isEmbedded && ref.read(isAdminProvider)) ...[
              const SizedBox(height: 10),

              // Option 3: Interactive AI Brain Co-Pilot Studio
              InkWell(
                onTap: () {
                  Navigator.pop(dialogCtx);
                  _openAiBrainCoPilotForInvoice(
                    context: context,
                    inv: inv,
                    event: event,
                    strings: strings,
                    isAr: isAr,
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colorScheme.primary.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: colorScheme.primary.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(Icons.psychology_rounded, color: colorScheme.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Flexible(
                                  child: Text(
                                    isAr ? 'تشخيص في استوديو عقل الذكاء الاصطناعي' : 'Diagnose in AI Brain Studio',
                                    style: adminStyle(context, TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.primary,
                                    )),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                  decoration: BoxDecoration(
                                    color: colorScheme.primary.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    isAr ? '🧠 تفاعلي' : '🧠 Co-Pilot',
                                    style: adminStyle(context, TextStyle(fontSize: 9.5, fontWeight: FontWeight.bold, color: colorScheme.primary)),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 3),
                            Text(
                              isAr
                                  ? 'فتح شات تفاعلي مباشر مع ${AiConfig.fastTierModel} لتشخيص سبب الرفض وتدريب الذكاء فوراً واعتماد المعيار'
                                  : 'Interactive chat with ${AiConfig.fastTierModel} to diagnose rejections and deploy new directives',
                              style: adminStyle(context, TextStyle(fontSize: 11, color: colorScheme.onPrimaryFixedVariant, height: 1.3)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: Text(isAr ? 'إلغاء' : 'Cancel'),
          ),
        ],
      ),
    );
  }

  Future<void> _openAiBrainCoPilotForInvoice({
    required BuildContext context,
    required Map<String, dynamic> inv,
    required EventModel? event,
    required AppStrings strings,
    required bool isAr,
  }) async {
    final receiptNumber = inv['receipt_number']?.toString() ?? 'N/A';
    final storeChain = (inv['store_chain_detected'] ?? inv['retail_chain_name'] ?? '').toString();
    final branch = (inv['branch_detected'] ?? '').toString();
    final eventName = event?.eventName ?? inv['eventName']?.toString() ?? '';
    final reasons = (inv['unfulfilled_conditions'] as List?)?.join('\n- ') ?? inv['rejection_reason']?.toString() ?? '';
    final rawProducts = (inv['extracted_products'] as List?) ?? [];
    final productsStr = rawProducts.map((p) {
      if (p is Map) {
        return '${p['name']} (${p['quantity']} × ${p['price']} ج.م)';
      }
      return p.toString();
    }).join('\n- ');
    final imageUrls = await _readablePhotoUrls((inv['id'] ?? '').toString(), inv);
    if (!context.mounted) return;

    final invoiceContext = '''
رقم الفاتورة: #$receiptNumber
السلسلة والفرع: $storeChain ($branch)
الحملة: $eventName
أسباب الرفض المسجلة:
- ${reasons.isNotEmpty ? reasons : 'غير محددة'}
المنتجات المستخرجة في الفاتورة:
${productsStr.isNotEmpty ? '- $productsStr' : 'لا توجد منتجات مستخرجة'}
''';

    Widget studio(BuildContext _) => AiBrainRulesScreen(
          initialTabIndex: 1, // Open AI Brain Co-Pilot Studio Tab directly
          initialInvoiceContext: invoiceContext,
          initialInvoiceImageUrl: imageUrls.firstOrNull,
          initialInvoiceImageUrls: imageUrls.isNotEmpty ? imageUrls : null,
        );
    Navigator.of(context).push(
      AdminScope.of(context)
          ? adminRoute(studio)
          : MaterialPageRoute(builder: studio),
    );
  }

  Future<void> _executeRecheck({
    required Map<String, dynamic> inv,
    required EventModel? event,
    required Map<String, EventModel> eventsMap,
    required bool isFullAiScan,
    required AppStrings strings,
    required ColorScheme colorScheme,
    required CountryCurrency activeCountry,
    required bool isAr,
  }) async {
    final docId = inv['id'] as String;
    setState(() => _recheckingDocIds.add(docId));

    try {
      if (await _stopRecheck(
        docId: docId, inv: inv, activeCountry: activeCountry, strings: strings, colorScheme: colorScheme, isAr: isAr,
      )) {
        return;
      }
      EventModel? activeEvent = event;
      final firestore = ref.read(firestoreProvider);

      final campaignId = (inv['campaignId'] ?? '').toString();
      if (campaignId.isNotEmpty && activeEvent == null) {
        if (eventsMap.containsKey(campaignId)) {
          activeEvent = eventsMap[campaignId];
        } else {
          try {
            final evtDoc = await firestore.collection('events').doc(campaignId).get();
            if (evtDoc.exists) {
              activeEvent = EventModel.fromFirestore(evtDoc);
            }
          } catch (_) {}
        }
      }

      // 1. Resolve Company Identity
      final String companySlug = (inv['companySlug'] ??
              inv['company_slug'] ??
              activeEvent?.companySlug ??
              '')
          .toString()
          .trim();
      final String targetCompany = (inv['targetCompany'] ??
              activeEvent?.targetCompany ??
              '')
          .toString()
          .trim();

      // 2. Discover all active candidate campaigns for this company
      List<EventModel> companyEvents = [];
      if (companySlug.isNotEmpty || targetCompany.isNotEmpty) {
        companyEvents = eventsMap.values.where((e) {
          final matchSlug = companySlug.isNotEmpty &&
              e.companySlug.trim().toLowerCase() == companySlug.toLowerCase();
          final matchTarget = targetCompany.isNotEmpty &&
              e.targetCompany.trim().toLowerCase() == targetCompany.toLowerCase();
          return (matchSlug || matchTarget) && e.isActive && !e.isExpired;
        }).toList();
      }

      // If empty in memory cache, query Firestore
      if (companyEvents.isEmpty && companySlug.isNotEmpty) {
        try {
          final snap = await firestore
              .collection('events')
              .where('companySlug', isEqualTo: companySlug)
              .where('isActive', isEqualTo: true)
              .get();
          companyEvents = snap.docs
              .map((d) => EventModel.fromFirestore(d))
              .where((e) => !e.isExpired)
              .toList();
        } catch (_) {}
      }

      // Ensure activeEvent is in companyEvents (preferably at front)
      if (activeEvent != null) {
        final currentEvent = activeEvent;
        if (!companyEvents.any((e) => e.id == currentEvent.id)) {
          companyEvents.insert(0, currentEvent);
        }
      }

      if (companyEvents.isEmpty && activeEvent == null) {
        throw Exception(isAr
            ? 'تعذر العثور على بيانات الحملة الترويجية المرتبطة.'
            : 'Associated campaign data not found.');
      }
      activeEvent ??= companyEvents.first;

      if (!isFullAiScan) {
        await _runQuickRuleRecheck(
          docId: docId,
          inv: inv,
          activeEvent: activeEvent,
          companyEvents: companyEvents,
          eventsMap: eventsMap,
          activeCountry: activeCountry,
          strings: strings,
          colorScheme: colorScheme,
          isAr: isAr,
        );
      } else {
        await _runFullAiRecheck(
          docId: docId,
          inv: inv,
          activeEvent: activeEvent,
          companyEvents: companyEvents,
          eventsMap: eventsMap,
          activeCountry: activeCountry,
          strings: strings,
          colorScheme: colorScheme,
          isAr: isAr,
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(isAr ? 'حدث خطأ أثناء إعادة الفحص: $e' : 'Error re-checking invoice: $e'),
            backgroundColor: colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _recheckingDocIds.remove(docId));
      }
    }
  }

  /// Test hook (TAG-207): the quick recheck of [inv].
  @visibleForTesting
  Future<void> debugRecheck(Map<String, dynamic> inv, EventModel event) => _executeRecheck(
        inv: inv,
        event: event,
        eventsMap: {event.id: event},
        isFullAiScan: false,
        strings: AppStrings.of(ref),
        colorScheme: Theme.of(context).colorScheme,
        activeCountry: ref.read(activeCountryProvider),
        isAr: true,
      );

  /// TAG-207: true when the recheck must stop, because this paper is already
  /// accepted (another record of it, or this one with its game played). It
  /// throws when the server does not answer, so nothing is accepted blindly.
  Future<bool> _stopRecheck({
    required String docId,
    required Map<String, dynamic> inv,
    required CountryCurrency activeCountry,
    required AppStrings strings,
    required ColorScheme colorScheme,
    required bool isAr,
    String campaignId = '',
    AiReceiptAnalysisResult? read,
    String? branchId,
  }) async {
    final found = await ref.read(acceptedCopyLookupProvider).find(
          docId,
          campaignId: campaignId,
          read: read,
          branchId: branchId,
        );
    final refused = inv['status'] == 'rejected' || inv['is_valid'] == false;
    final stop = RecheckStop.of(found, refused: refused);
    if (stop == null) return false;

    final firestore = ref.read(firestoreProvider);
    final receipts = firestore.collection('receipts_transactions');
    if (refused && stop.onCopy) {
      await AcceptedCopyLookup.markSuperseded(firestore, docId, stop.receipt.receiptId);
    } else if (refused) {
      await AcceptedCopyLookup.restorePlayed(firestore, docId);
    }
    if (mounted) {
      setState(() {
        _invoicesRevisionCounter++;
        _cachedAllInvoices = null;
        _lastAllInvoicesCacheKey = null;
      });
    }
    if (!mounted) return true;
    if (!stop.canPlay) {
      _showRecheckStopDialog(stop, isAr);
      return true;
    }

    final accepted = (await receipts.doc(stop.receipt.receiptId).get()).data();
    final event = accepted == null
        ? null
        : await firestore.collection('events').doc((accepted['campaignId'] ?? '').toString()).get();
    if (!mounted) return true;
    if (accepted == null || event == null || !event.exists) {
      _showRecheckStopDialog(stop, isAr, gameUnavailable: true);
      return true;
    }
    final campaign = EventModel.fromFirestore(event);
    await _runQuickRuleRecheck(
      docId: stop.receipt.receiptId,
      inv: {...accepted, 'id': stop.receipt.receiptId},
      activeEvent: campaign,
      companyEvents: [campaign],
      eventsMap: {campaign.id: campaign},
      activeCountry: activeCountry,
      strings: strings,
      colorScheme: colorScheme,
      isAr: isAr,
      playOnly: stop,
    );
    return true;
  }

  void _showRecheckStopDialog(RecheckStop stop, bool isAr, {bool gameUnavailable = false}) {
    final text = gameUnavailable ? stop.gameUnavailableMessage(isAr) : stop.message(isAr);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: const ValueKey('recheck_stop_dialog'),
        icon: Icon(Icons.info_outline_rounded, color: Theme.of(ctx).colorScheme.primary),
        title: Text(stop.title(isAr), textAlign: TextAlign.center),
        content: Text(text, textAlign: TextAlign.center),
        actions: [
          FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(isAr ? 'تمام' : 'OK')),
        ],
      ),
    );
  }

  Future<void> _runQuickRuleRecheck({
    required String docId,
    required Map<String, dynamic> inv,
    required EventModel activeEvent,
    required List<EventModel> companyEvents,
    required Map<String, EventModel> eventsMap,
    required CountryCurrency activeCountry,
    required AppStrings strings,
    required ColorScheme colorScheme,
    required bool isAr,
    RecheckStop? playOnly,
  }) async {
    final firestore = ref.read(firestoreProvider);
    final currentUser = ref.read(firebaseAuthProvider).currentUser;

    // Check if products exist
    final rawProducts = (inv['extracted_products'] as List?) ?? [];
    final bool hasImage = (inv['image_url']?.toString().isNotEmpty ?? false) ||
        (inv['storage_path']?.toString().isNotEmpty ?? false);

    // If zero products are saved in the rejected record and an image exists,
    // quick rule matching on an empty list is impossible. Auto-fallback to Full AI Recheck!
    if (playOnly == null && rawProducts.isEmpty && hasImage) {
      await _runFullAiRecheck(
        docId: docId,
        inv: inv,
        activeEvent: activeEvent,
        companyEvents: companyEvents,
        eventsMap: eventsMap,
        activeCountry: activeCountry,
        strings: strings,
        colorScheme: colorScheme,
        isAr: isAr,
      );
      return;
    }

    final List<ExtractedProductItem> products = rawProducts.map((p) {
      if (p is Map<String, dynamic>) return ExtractedProductItem.fromJson(p);
      if (p is Map) return ExtractedProductItem.fromJson(Map<String, dynamic>.from(p));
      return ExtractedProductItem(
        name: p.toString(),
        price: 0,
        quantity: 1,
        isTargetCompany: false,
      );
    }).toList();

    final rawBranch = (inv['raw_branch'] ?? inv['branch_detected'] ?? '').toString();
    final storeChain = (inv['store_chain_detected'] ?? inv['retail_chain_name'] ?? '').toString();
    final receiptNumber = (inv['receipt_number'] ?? '').toString();
    final receiptDate = (inv['date'] is DateTime)
        ? (inv['date'] as DateTime).toIso8601String()
        : (inv['receipt_date'] ?? inv['formattedDate'] ?? '').toString();

    final double computedTotal = products.fold<double>(0.0, (acc, p) => acc + p.actualLineSpend);
    final double targetTotal = (inv['target_company_total'] is num && (inv['target_company_total'] as num) > 0)
        ? (inv['target_company_total'] as num).toDouble()
        : (computedTotal > 0 ? computedTotal : (inv['total_value'] is num ? (inv['total_value'] as num).toDouble() : 0.0));

    final synthesizedResult = AiReceiptAnalysisResult(
      isValid: true,
      receiptNumber: receiptNumber,
      targetCompanyTotal: targetTotal,
      receiptDate: receiptDate,
      extractedProducts: products,
      storeChainDetected: storeChain,
      branchDetected: rawBranch,
      isBranchMatched: true,
      message: 'Quick rule recheck evaluation',
      unfulfilledConditions: const [],
      durationMs: 0,
      durationSeconds: 0.0,
      kpiRating: 'A+',
      kpiColorHex: '#4CAF50',
      chancesEarned: 1,
      matchedRuleId: '',
      matchedRuleIds: const [],
      matchedRuleTitle: '',
      matchedRewardValue: '',
      matchedRewardAmount: 0.0,
      matchedRewardType: '',
      isHandwritten: false,
    );

    // Test activeEvent first, then sister company events
    final orderedCampaigns = <EventModel>[
      activeEvent,
      ...companyEvents.where((e) => e.id != activeEvent.id),
    ];

    final summary = MultiCampaignReceiptEvaluator.evaluateAll(
      result: synthesizedResult,
      campaigns: orderedCampaigns,
    );

    if (playOnly != null && summary.qualifiedCampaigns.isEmpty) {
      _showRecheckStopDialog(playOnly, isAr, gameUnavailable: true);
      return;
    }

    if (summary.qualifiedCampaigns.isNotEmpty) {
      final winningEval = summary.qualifiedCampaigns.firstWhere(
        (e) => e.campaign.id == activeEvent.id,
        orElse: () => summary.qualifiedCampaigns.first,
      );
      final winningCampaign = winningEval.campaign;

      final int chances = winningEval.totalChances > 0 ? winningEval.totalChances : 1;

      final canonical = winningEval.resolvedBranchName ?? _normalizeBranchName(rawBranch, winningCampaign.branchNames, isAr);

      // TAG-207: the accepted record of this paper is only opened for its game.
      if (playOnly != null) {
        if (!mounted) return;
        _showRecheckSuccessDialog(
          context: context,
          isAr: isAr,
          strings: strings,
          winningCampaign: winningCampaign,
          isReassignedToSisterCampaign: winningCampaign.id != activeEvent.id,
          prizeTitle: winningEval.designatedPrize,
          docId: docId,
          totalChances: (inv['chances_earned'] as num?)?.toInt() ?? playOnly.receipt.chancesLeft,
          acceptedNotice: playOnly.message(isAr),
          resolvedBranchId: winningEval.resolvedBranchId,
          resolvedBranchName: canonical,
          resolvedLinkedGifts: winningEval.resolvedLinkedGifts,
          appliedRules: [for (final m in winningEval.matchedRules) m.rule],
          awardRounds: winningCampaign.spendLadderMode == 'consuming'
              ? SpendAwardRound.expand(winningEval.matchedRules)
              : const [],
          resolvedUnitValue: winningEval.resolvedUnitValue,
          resolvedIsVoucher: winningEval.resolvedIsVoucher,
          onViewAccepted: () {
            setState(() {
              _invoicesRevisionCounter++;
              _cachedAllInvoices = null;
              _lastAllInvoicesCacheKey = null;
              _statusFilter = 'accepted';
              _selectedCampaignId = winningCampaign.id;
            });
          },
        );
          return;
      }
      final spend = PromotionalRuleMatcher.spendTotals(
        products: products,
        rules: winningCampaign.promotionalRules,
        spendLadderMode: winningCampaign.spendLadderMode,
      );
      final double promoSpend = winningCampaign.spendLadderMode == 'consuming'
          ? spend.eligibleNet
          : (winningEval.qualifyingSpend > 0 ? winningEval.qualifyingSpend : targetTotal);
      final double invoiceSpend = winningCampaign.spendLadderMode == 'consuming' ? spend.invoiceNet : promoSpend;

      if (winningCampaign.id != (inv['campaignId'] ?? '').toString() &&
          await _stopRecheck(
            docId: docId, inv: inv, campaignId: winningCampaign.id,
            activeCountry: activeCountry, strings: strings, colorScheme: colorScheme, isAr: isAr,
          )) {
        return;
      }

      final accepted = await AcceptedCopyLookup.acceptUnlessPlayed(firestore, docId, {
        'is_valid': true,
        'status': 'accepted',
        'campaignId': winningCampaign.id,
        'campaign_name': winningCampaign.eventName,
        'eventName': winningCampaign.eventName,
        'unfulfilled_conditions': <String>[],
        'rejection_reason': FieldValue.delete(),
        'is_updated_via_ai': true,
        'rechecked_at': FieldValue.serverTimestamp(),
        'rechecked_by': currentUser?.email ?? 'admin',
        'recheck_type': winningCampaign.id == activeEvent.id ? 'quick_rule_match' : 'quick_multi_campaign_match',
        'target_company_total': promoSpend,
        'total_value': invoiceSpend,
        'chances_earned': chances,
        'canonical_branch': canonical,
        'branch_detected': canonical,
        if ((inv['branch_id'] ?? '').toString().trim().isEmpty && (winningEval.resolvedBranchId ?? '').isNotEmpty)
          'branch_id': winningEval.resolvedBranchId,
      });
      if (!accepted) {
        await _stopRecheck(docId: docId, inv: inv, activeCountry: activeCountry, strings: strings, colorScheme: colorScheme, isAr: isAr);
        return;
      }
      inv['is_valid'] = true;
      inv['status'] = 'accepted';
      inv['unfulfilled_conditions'] = <String>[];
      inv['rejection_reason'] = null;
      inv['target_company_total'] = promoSpend;
      inv['total_value'] = invoiceSpend;
      inv['campaignId'] = winningCampaign.id;
      inv['campaign_name'] = winningCampaign.eventName;
      inv['eventName'] = winningCampaign.eventName;
      inv['chances_earned'] = chances;
      inv['canonical_branch'] = canonical;
      inv['branch_detected'] = canonical;

      if (mounted) {
        setState(() {
          _invoicesRevisionCounter++;
          _cachedAllInvoices = null;
          _lastAllInvoicesCacheKey = null;
          _statusFilter = 'accepted';
          _selectedCampaignId = winningCampaign.id;
        });

        _showRecheckSuccessDialog(
          context: context,
          isAr: isAr,
          strings: strings,
          winningCampaign: winningCampaign,
          isReassignedToSisterCampaign: winningCampaign.id != activeEvent.id,
          prizeTitle: winningEval.designatedPrize,
          docId: docId,
          totalChances: chances,
          resolvedBranchId: winningEval.resolvedBranchId,
          resolvedBranchName: canonical,
          resolvedLinkedGifts: winningEval.resolvedLinkedGifts,
          appliedRules: [for (final m in winningEval.matchedRules) m.rule],
          awardRounds: winningCampaign.spendLadderMode == 'consuming'
              ? SpendAwardRound.expand(winningEval.matchedRules)
              : const [],
          resolvedUnitValue: winningEval.resolvedUnitValue,
          resolvedIsVoucher: winningEval.resolvedIsVoucher,
          onViewAccepted: () {
            setState(() {
              _invoicesRevisionCounter++;
              _cachedAllInvoices = null;
              _lastAllInvoicesCacheKey = null;
              _statusFilter = 'accepted';
              _selectedCampaignId = winningCampaign.id;
            });
          },
        );
      }
    } else {
      final unfulfilled = <String>[];
      for (final u in summary.unfulfilledCampaigns) {
        if (u.unfulfilledConditions.isNotEmpty) {
          unfulfilled.addAll(u.unfulfilledConditions);
        } else if (u.rejectionReason != null && u.rejectionReason!.isNotEmpty) {
          unfulfilled.add(u.rejectionReason!);
        }
      }
      if (unfulfilled.isEmpty) {
        unfulfilled.add(isAr ? 'الفاتورة غير مستوفية لشروط عروض الشركة' : 'Receipt conditions not met for company offers');
      }

      await firestore.collection('receipts_transactions').doc(docId).update({
        'unfulfilled_conditions': unfulfilled,
        'rejection_reason': unfulfilled.join(' • '),
        'rechecked_at': FieldValue.serverTimestamp(),
        'rechecked_by': currentUser?.email ?? 'admin',
        'recheck_type': 'quick_rule_match_failed',
      });

      if (mounted) {
        _showRecheckStillRejectedDialog(
          context,
          unfulfilled,
          isAr,
          strings,
          canRunFullAi: hasImage,
          inv: inv,
          activeEvent: activeEvent,
          onRunFullAi: () {
            Navigator.pop(context);
            _executeRecheck(
              inv: inv,
              event: activeEvent,
              eventsMap: eventsMap,
              isFullAiScan: true,
              strings: strings,
              colorScheme: colorScheme,
              activeCountry: activeCountry,
              isAr: isAr,
            );
          },
        );
      }
    }
  }

  Future<void> _runFullAiRecheck({
    required String docId,
    required Map<String, dynamic> inv,
    required EventModel activeEvent,
    required List<EventModel> companyEvents,
    required Map<String, EventModel> eventsMap,
    required CountryCurrency activeCountry,
    required AppStrings strings,
    required ColorScheme colorScheme,
    required bool isAr,
  }) async {
    final firestore = ref.read(firestoreProvider);
    final currentUser = ref.read(firebaseAuthProvider).currentUser;
    final aiService = ref.read(aiReceiptServiceProvider);
    final productsService = ref.read(companyProductsServiceProvider);
    // TAG-62: products/prompt may be in events/{id}/content (no read when inline).
    final contentRepo = CampaignContentRepository(firestore);
    activeEvent = await contentRepo.hydrate(activeEvent);
    companyEvents = await contentRepo.hydrateAll(companyEvents);
    final retailChainsService = ref.read(retailChainsServiceProvider);

    // Collect all image URLs & storage paths (supporting multi-part receipts)
    final photoInv = await PendingReceiptPhotos.resolve(firestore, docId, inv);
    final List<String> rawUrls = [];
    if (photoInv['image_urls'] is List && (photoInv['image_urls'] as List).isNotEmpty) {
      rawUrls.addAll((photoInv['image_urls'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty));
    }
    if (rawUrls.isEmpty && (photoInv['image_url'] ?? '').toString().isNotEmpty) {
      rawUrls.add(photoInv['image_url'].toString());
    }

    final List<String> rawPaths = [];
    if (photoInv['storage_paths'] is List && (photoInv['storage_paths'] as List).isNotEmpty) {
      rawPaths.addAll((photoInv['storage_paths'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty));
    }
    if (rawPaths.isEmpty && (photoInv['storage_path'] ?? '').toString().isNotEmpty) {
      rawPaths.add(photoInv['storage_path'].toString());
    }

    if (rawUrls.isEmpty && rawPaths.isEmpty) {
      throw Exception(isAr ? 'لا توجد صورة مسجلة لهذه الفاتورة لإعادة الفحص بالذكاء الاصطناعي.' : 'No receipt image found for full AI scan.');
    }

    final int imageCount = rawUrls.length > rawPaths.length ? rawUrls.length : rawPaths.length;
    final List<MapEntry<String, String?>> imageTargets = [];
    for (int i = 0; i < imageCount; i++) {
      final u = i < rawUrls.length ? rawUrls[i] : '';
      final p = i < rawPaths.length ? rawPaths[i] : null;
      imageTargets.add(MapEntry(u, p));
    }

    // Sort naturally so part1 comes before part2
    imageTargets.sort((a, b) {
      final aKey = (a.value ?? a.key).toLowerCase();
      final bKey = (b.value ?? b.key).toLowerCase();
      final aPart = RegExp(r'part(\d+)').firstMatch(aKey)?.group(1);
      final bPart = RegExp(r'part(\d+)').firstMatch(bKey)?.group(1);
      if (aPart != null && bPart != null) {
        return int.parse(aPart).compareTo(int.parse(bPart));
      }
      return aKey.compareTo(bKey);
    });

    final downloadedBytesList = (await Future.wait(
      imageTargets.map((target) => _downloadReceiptImageBytes(target.key, target.value)),
    )).whereType<Uint8List>().where((b) => b.isNotEmpty).toList();

    if (downloadedBytesList.isEmpty) {
      throw Exception(isAr ? 'تعذر تنزيل صور الفاتورة من السيرفر.' : 'Failed to download receipt image(s).');
    }

    final Uint8List imageBytes = downloadedBytesList.first;
    final List<Uint8List> additionalImagesBytes = downloadedBytesList.length > 1
        ? downloadedBytesList.sublist(1)
        : const [];

    // Load knowledge context for retail chains & products
    List<String> registeredBarcodes = [];
    Map<String, String> catalogBarcodeMap = {};
    List<CatalogProductRef> catalogProducts = [];
    List<BranchModel> chainBranches = [];

    final companySlug = activeEvent.companySlug.isNotEmpty
        ? activeEvent.companySlug
        : (inv['companySlug'] ?? '').toString();

    try {
      final results = await Future.wait([
        productsService.getProductsForCompany(companySlug).catchError((_) => <CompanyProductItem>[]),
        retailChainsService.getBranchesForEvent(
          retailChainId: activeEvent.retailChainId,
          branchIds: activeEvent.branchIds,
          branchNames: activeEvent.branchNames,
        ).catchError((_) => <BranchModel>[]),
      ]);

      final catalogItems = results[0] as List<CompanyProductItem>;
      chainBranches = results[1] as List<BranchModel>;

      registeredBarcodes = catalogItems.map((e) => "${e.productName} (${e.barcode})").toList();
      catalogBarcodeMap = {
        for (final item in catalogItems)
          if (item.productName.isNotEmpty && item.barcode.isNotEmpty)
            item.productName: item.barcode,
      };
      // TAG-126: every product (two may share a name). TAG-158: products
      // with no barcode too (matched by name).
      catalogProducts = [
        for (final item in catalogItems)
          if (item.productName.isNotEmpty)
            CatalogProductRef(name: item.productName, barcode: item.barcode),
      ];
    } catch (_) {}

    // Combine required products, promotional rules, and branches across all active company events
    final Set<String> combinedReqProds = {};
    final Set<String> ruleIdSet = {};
    final Set<String> combinedBranches = {};
    bool combinedIsAllBranches = false;
    final List<PromotionalRuleItem> combinedPromotionalRules = [];

    for (final ev in companyEvents) {
      if (ev.isAllBranches) combinedIsAllBranches = true;
      for (final b in ev.branchNames) {
        if (b.trim().isNotEmpty) combinedBranches.add(b.trim());
      }
      for (final p in ev.requiredProducts) {
        if (p.trim().isNotEmpty) combinedReqProds.add(p.trim());
      }
      for (final r in ev.promotionalRules) {
        final key = '${ev.id}_${r.id.isNotEmpty ? r.id : r.ruleTitle}';
        if (ruleIdSet.add(key)) {
          combinedPromotionalRules.add(r);
        }
        // TAG-101: a set-backed rule gives the prompt its brand words only.
        for (final sp in r.isSetBacked ? r.productSet!.brandHints : r.selectedProductNames) {
          if (sp.trim().isNotEmpty) combinedReqProds.add(sp.trim());
        }
        for (final rb in r.requiredBrands) {
          if (rb.trim().isNotEmpty) combinedReqProds.add(rb.trim());
        }
      }
    }

    final result = await aiService.analyzeReceiptImage(
      imageBytes,
      'image/jpeg',
      additionalImagesBytes: additionalImagesBytes,
      additionalMimeTypes: List.filled(additionalImagesBytes.length, 'image/jpeg'),
      targetCompany: activeEvent.targetCompany,
      minimumSpend: 0.0,
      requiredProducts: combinedReqProds.toList(),
      registeredBarcodes: registeredBarcodes,
      catalogBarcodeMap: catalogBarcodeMap,
      catalogProducts: catalogProducts,
      retailChainName: activeEvent.retailChainName,
      allowedBranches: combinedBranches.toList(),
      isAllBranches: combinedIsAllBranches || activeEvent.isAllBranches,
      registeredBranches: chainBranches,
      startDate: null,
      endDate: null,
      customPrompt: activeEvent.customPrompt,
      allowMultipleChances: activeEvent.allowMultipleChances,
      multiplierBasis: activeEvent.multiplierBasis,
      maxChancesPerReceipt: activeEvent.maxChancesPerReceipt,
      promotionalRules: combinedPromotionalRules,
      spendLadderMode: activeEvent.spendLadderMode,
      allowComplementaryReceipts: activeEvent.allowComplementaryReceipts,
    );

    // Multi-campaign evaluation
    final orderedCampaigns = <EventModel>[
      activeEvent,
      ...companyEvents.where((e) => e.id != activeEvent.id),
    ];

    final summary = MultiCampaignReceiptEvaluator.evaluateAll(
      result: result,
      campaigns: orderedCampaigns,
    );

    // TAG-207: the new read may show a number, date or branch the refused
    // photo did not, so the accepted record is looked up again with them.
    if (result.receiptNumber.trim().isNotEmpty) {
      final best = summary.qualifiedCampaigns.isEmpty
          ? null
          : summary.qualifiedCampaigns.firstWhere(
              (e) => e.campaign.id == activeEvent.id,
              orElse: () => summary.qualifiedCampaigns.first,
            );
      if (await _stopRecheck(
        docId: docId, inv: inv, campaignId: best?.campaign.id ?? activeEvent.id,
        read: result, branchId: best?.resolvedBranchId,
        activeCountry: activeCountry, strings: strings, colorScheme: colorScheme, isAr: isAr,
      )) {
        return;
      }
    }

    if (summary.qualifiedCampaigns.isNotEmpty) {
      final winningEval = summary.qualifiedCampaigns.firstWhere(
        (e) => e.campaign.id == activeEvent.id,
        orElse: () => summary.qualifiedCampaigns.first,
      );
      final winningCampaign = winningEval.campaign;
      final int chances = winningEval.totalChances > 0 ? winningEval.totalChances : 1;

      final fullTotals = PromotionalRuleMatcher.spendTotals(
        products: result.extractedProducts,
        rules: winningCampaign.promotionalRules,
        spendLadderMode: winningCampaign.spendLadderMode,
      );
      final double computedTotal = result.extractedProducts.fold<double>(0.0, (acc, p) => acc + p.actualLineSpend);
      final double totalSpend = winningCampaign.spendLadderMode == 'consuming'
          ? fullTotals.invoiceNet
          : (computedTotal > 0 ? computedTotal : result.targetCompanyTotal);
      final double eligibleSpend = winningCampaign.spendLadderMode == 'consuming'
          ? fullTotals.eligibleNet
          : (winningEval.qualifyingSpend > 0 ? winningEval.qualifyingSpend : result.targetCompanyTotal);
      final canonical = winningEval.resolvedBranchName ?? _normalizeBranchName(result.branchDetected, winningCampaign.branchNames, isAr);

      final accepted = await AcceptedCopyLookup.acceptUnlessPlayed(firestore, docId, {
        'is_valid': true,
        'status': 'accepted',
        'campaignId': winningCampaign.id,
        'campaign_name': winningCampaign.eventName,
        'eventName': winningCampaign.eventName,
        'unfulfilled_conditions': <String>[],
        'rejection_reason': FieldValue.delete(),
        'is_updated_via_ai': true,
        'rechecked_at': FieldValue.serverTimestamp(),
        'rechecked_by': currentUser?.email ?? 'admin',
        'recheck_type': winningCampaign.id == activeEvent.id ? 'full_ai_scan' : 'full_ai_multi_campaign_match',
        'extracted_products': result.extractedProducts.map((p) => p.toJson()).toList(),
        'target_company_total': eligibleSpend,
        'total_value': totalSpend,
        if (result.receiptNumber.isNotEmpty) 'receipt_number': result.receiptNumber,
        ...ReceiptDeduplicationHelper.componentFields(result.receiptNumber),
        if (result.receiptDate.trim().isNotEmpty) 'receipt_date': result.receiptDate,
        if (result.receiptTime.isNotEmpty) 'receipt_time': result.receiptTime,
        if ((winningEval.resolvedBranchId ?? '').isNotEmpty) 'branch_id': winningEval.resolvedBranchId,
        if (result.storeChainDetected.isNotEmpty) 'store_chain_detected': result.storeChainDetected,
        if (canonical.trim().isNotEmpty) 'branch_detected': canonical,
        'canonical_branch': canonical,
        'analysis_duration_seconds': result.durationSeconds,
        'ai_kpi_rating': result.kpiRating,
        'chances_earned': chances,
      });
      if (!accepted) {
        await _stopRecheck(docId: docId, inv: inv, activeCountry: activeCountry, strings: strings, colorScheme: colorScheme, isAr: isAr);
        return;
      }
      inv['is_valid'] = true;
      inv['status'] = 'accepted';
      inv['unfulfilled_conditions'] = <String>[];
      inv['rejection_reason'] = null;
      inv['target_company_total'] = eligibleSpend;
      inv['total_value'] = totalSpend;
      inv['campaignId'] = winningCampaign.id;
      inv['campaign_name'] = winningCampaign.eventName;
      inv['eventName'] = winningCampaign.eventName;
      inv['chances_earned'] = chances;
      inv['canonical_branch'] = canonical;
      inv['branch_detected'] = canonical;
      if (result.extractedProducts.isNotEmpty) {
        inv['extracted_products'] = result.extractedProducts.map((p) => p.toJson()).toList();
      }

      if (mounted) {
        setState(() {
          _invoicesRevisionCounter++;
          _cachedAllInvoices = null;
          _lastAllInvoicesCacheKey = null;
          _statusFilter = 'accepted';
          _selectedCampaignId = winningCampaign.id;
        });

        _showRecheckSuccessDialog(
          context: context,
          isAr: isAr,
          strings: strings,
          winningCampaign: winningCampaign,
          isReassignedToSisterCampaign: winningCampaign.id != activeEvent.id,
          prizeTitle: winningEval.designatedPrize,
          docId: docId,
          totalChances: chances,
          resolvedBranchId: winningEval.resolvedBranchId,
          resolvedBranchName: canonical,
          resolvedLinkedGifts: winningEval.resolvedLinkedGifts,
          appliedRules: [for (final m in winningEval.matchedRules) m.rule],
          awardRounds: winningCampaign.spendLadderMode == 'consuming'
              ? SpendAwardRound.expand(winningEval.matchedRules)
              : const [],
          resolvedUnitValue: winningEval.resolvedUnitValue,
          resolvedIsVoucher: winningEval.resolvedIsVoucher,
          onViewAccepted: () {
            setState(() {
              _invoicesRevisionCounter++;
              _cachedAllInvoices = null;
              _lastAllInvoicesCacheKey = null;
              _statusFilter = 'accepted';
              _selectedCampaignId = winningCampaign.id;
            });
          },
        );
      }
    } else {
      final unfulfilledList = result.unfulfilledConditions.isNotEmpty
          ? result.unfulfilledConditions
          : (summary.unfulfilledCampaigns.isNotEmpty
              ? summary.unfulfilledCampaigns.expand((u) => u.unfulfilledConditions).toList()
              : [result.message.trim().isNotEmpty ? result.message.trim() : (isAr ? 'الفاتورة غير مطابقة لشروط عروض الشركة' : 'Receipt does not qualify for company offers')]);

      final rejectedTotals = PromotionalRuleMatcher.spendTotals(
        products: result.extractedProducts,
        rules: activeEvent.promotionalRules,
        spendLadderMode: activeEvent.spendLadderMode,
      );
      final double computedTotal = result.extractedProducts.fold<double>(0.0, (acc, p) => acc + p.actualLineSpend);
      final double totalSpend = activeEvent.spendLadderMode == 'consuming'
          ? rejectedTotals.invoiceNet
          : (computedTotal > 0 ? computedTotal : result.targetCompanyTotal);
      final double eligibleSpend = activeEvent.spendLadderMode == 'consuming'
          ? rejectedTotals.eligibleNet
          : result.targetCompanyTotal;

      await firestore.collection('receipts_transactions').doc(docId).update({
        'is_valid': false,
        'status': 'rejected',
        'unfulfilled_conditions': unfulfilledList,
        'rejection_reason': unfulfilledList.join(' • '),
        'extracted_products': result.extractedProducts.map((p) => p.toJson()).toList(),
        'target_company_total': eligibleSpend,
        'total_value': totalSpend,
        'rechecked_at': FieldValue.serverTimestamp(),
        'rechecked_by': currentUser?.email ?? 'admin',
        'recheck_type': 'full_ai_scan_rejected',
        'analysis_duration_seconds': result.durationSeconds,
        'ai_kpi_rating': result.kpiRating,
      });

      if (mounted) {
        _showRecheckStillRejectedDialog(
          context,
          unfulfilledList,
          isAr,
          strings,
          inv: inv,
          activeEvent: activeEvent,
        );
      }
    }
  }

  /// The photo links of [inv]; a part still on its way to Storage is read
  /// from its own document (TAG-221).
  Future<List<String>> _readablePhotoUrls(String docId, Map<String, dynamic> inv) async =>
      PendingReceiptPhotos.urlsOf(
        await PendingReceiptPhotos.resolve(ref.read(firestoreProvider), docId, inv),
      );

  Future<void> _downloadReceiptPhoto(
    String docId,
    Map<String, dynamic> inv,
    String receiptNumber,
    bool isAr,
  ) async {
    final saved = (inv['image_url'] ?? '').toString();
    final url = saved.isNotEmpty ? saved : (await _readablePhotoUrls(docId, inv)).firstOrNull ?? '';
    if (!mounted) return;
    await downloadReceiptImage(context, url: url, receiptNumber: receiptNumber, isAr: isAr);
  }

  Future<Uint8List?> _downloadReceiptImageBytes(String imageUrl, String? storagePath) async {
    if (imageUrl.startsWith('data:image') || imageUrl.contains(';base64,')) {
      final base64String = imageUrl.contains(',') ? imageUrl.split(',').last : imageUrl;
      return base64Decode(base64String.trim());
    }

    if (storagePath != null && storagePath.isNotEmpty) {
      try {
        final storage = ref.read(firebaseStorageProvider);
        final bytes = await storage.ref(storagePath).getData(10 * 1024 * 1024);
        if (bytes != null && bytes.isNotEmpty) return bytes;
      } catch (e) {
        debugPrint('Error fetching image from storagePath: $e');
      }
    }

    if (imageUrl.startsWith('http')) {
      try {
        final response = await http.get(Uri.parse(imageUrl));
        if (response.statusCode == 200 && response.bodyBytes.isNotEmpty) {
          return response.bodyBytes;
        }
      } catch (e) {
        debugPrint('Error downloading image from URL: $e');
      }
    }

    return null;
  }

  /// Test hook (TAG-185): opens the recheck success dialog.
  @visibleForTesting
  void debugShowRecheckSuccess({
    required EventModel winningCampaign,
    required String docId,
    String? resolvedBranchId,
    String? resolvedBranchName,
    List<PromotionalRuleItem> appliedRules = const [],
  }) =>
      _showRecheckSuccessDialog(
        context: context,
        isAr: true,
        strings: AppStrings.of(ref),
        winningCampaign: winningCampaign,
        docId: docId,
        resolvedBranchId: resolvedBranchId,
        resolvedBranchName: resolvedBranchName,
        appliedRules: appliedRules,
      );

  void _showRecheckSuccessDialog({
    required BuildContext context,
    required bool isAr,
    required AppStrings strings,
    EventModel? winningCampaign,
    bool isReassignedToSisterCampaign = false,
    String? prizeTitle,
    String? docId,
    int totalChances = 1,
    String? resolvedBranchId,
    String? resolvedBranchName,
    List<LinkedGiftAllocation> resolvedLinkedGifts = const [],
    List<SpendAwardRound> awardRounds = const [],
    List<PromotionalRuleItem> appliedRules = const [],
    double? resolvedUnitValue,
    bool resolvedIsVoucher = false,
    VoidCallback? onViewAccepted,
    String? acceptedNotice,
  }) {
    final gameType = winningCampaign?.gameType.trim().toLowerCase() ?? '';
    final isChooseGift = gameType == 'choosegift' || (resolvedLinkedGifts.length > 1 && gameType != 'directgift');
    final isWheel = gameType == 'wheel' || gameType == 'spinthewheel';
    final isScratch = gameType == 'scratch' || gameType == 'scratchcard';
    final isDirect = gameType == 'directgift' || (!isChooseGift && !isWheel && !isScratch);

    final branchIdOrName = (resolvedBranchName != null && resolvedBranchName.trim().isNotEmpty)
        ? resolvedBranchName.trim()
        : resolvedBranchId;
    final bool consumingLadder = winningCampaign?.spendLadderMode == 'consuming';
    final effectiveRounds = consumingLadder ? awardRounds : const <SpendAwardRound>[];

    // Extract available candidate prizes. A consuming ladder never falls back
    // to every gift in the branch.
    List<String> candidatePrizes = [];
    if (consumingLadder) {
      candidatePrizes = [
        for (final round in effectiveRounds)
          for (final name in round.prizeNames) name,
      ];
    } else if (resolvedLinkedGifts.isNotEmpty) {
      candidatePrizes = resolvedLinkedGifts.map((g) => g.giftName.trim()).where((n) => n.isNotEmpty).toSet().toList();
    }
    // TAG-183: on the wheel the met rules decide the gifts. An empty list means
    // their gifts ran out in this branch, never "any other gift".
    final bool byRule = isWheel && !isChooseGift &&
        !consumingLadder &&
        appliedRules.isNotEmpty &&
        (winningCampaign?.giftsDependOnRule ?? false);
    if (winningCampaign != null && !consumingLadder) {
      if (candidatePrizes.isNotEmpty || byRule) {
        final filtered = winningCampaign.filterGiftsByBranchStock(
          candidateGifts: candidatePrizes,
          branch: branchIdOrName,
          appliedRules: byRule ? appliedRules : const [],
        );
        if (filtered.isNotEmpty || byRule) {
          candidatePrizes = filtered;
        }
      } else {
        candidatePrizes = winningCampaign.availablePrizeNamesForBranch(branchIdOrName);
      }
    }
    final bool noRuleStock = byRule && candidatePrizes.isEmpty;

    // Clean display title for choice campaigns
    String effectiveTitle = prizeTitle ?? '';
    if (isChooseGift && consumingLadder && effectiveRounds.isNotEmpty) {
      effectiveTitle = isAr
          ? 'سلم الإنفاق: ${effectiveRounds.length} جولات، وكل جولة تعرض هدايا شريحتها فقط'
          : 'Spend ladder: ${effectiveRounds.length} rounds, each with its own gifts';
    } else if (isChooseGift) {
      effectiveTitle = isAr
          ? 'عرض ترويجي بنظام اختيار الهدية (${candidatePrizes.length} خيارات متاحة)'
          : 'Promotional Choice Reward (${candidatePrizes.length} Options)';
    }

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.tertiaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.check_circle_rounded, size: 48, color: colorScheme.onTertiaryFixedVariant),
        ),
        title: Text(
          isReassignedToSisterCampaign
              ? (isAr ? 'تم استيفاء الشروط وتأهيل الفاتورة!' : 'Receipt Qualified for Campaign!')
              : acceptedNotice != null
                  ? (isAr ? 'الفاتورة دي مقبولة قبل كده' : 'This receipt is already accepted')
                  : strings.recheckSuccessTitle,
          textAlign: TextAlign.center,
          style: adminText(context, fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                isReassignedToSisterCampaign
                    ? (isAr
                        ? 'تبيّن بعد التدقيق أن الفاتورة مطابقة ومستوفاة لشروط حملة (${winningCampaign?.eventName ?? ""}) وتم اعتمادها بنجاح!'
                        : 'Receipt matches campaign (${winningCampaign?.eventName ?? ""}) and has been successfully approved!')
                    : acceptedNotice ?? strings.recheckSuccessMessage,
                textAlign: TextAlign.center,
                style: adminText(context, color: colorScheme.onSurfaceVariant, fontSize: 13.5),
              ),
              const SizedBox(height: 12),

              // Interactive Game / Gift Selection Banner
              if (isChooseGift) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer.withValues(alpha: 0.8),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: colorScheme.primaryFixedDim),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: colorScheme.secondaryFixedDim,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.touch_app_rounded, color: colorScheme.onSecondaryContainer, size: 18),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr ? 'نظام اختيار الهدية (Choice Reward) 🎁' : 'Choice Reward System 🎁',
                                  style: adminText(context, fontWeight: FontWeight.bold, fontSize: 13, color: colorScheme.onSecondaryContainer),
                                ),
                                Text(
                                  isAr ? 'يحق للعميل اختيار هديته من بين الخيارات التالية:' : 'Customer can pick a gift from available choices:',
                                  style: adminStyle(context, TextStyle(fontSize: 11, color: colorScheme.onSecondaryContainer)),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (consumingLadder && effectiveRounds.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        ...effectiveRounds.asMap().entries.map((entry) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            entry.value.roundLine(entry.key, effectiveRounds.length, arabic: isAr),
                            style: adminText(context, fontSize: 12, fontWeight: FontWeight.bold, color: colorScheme.onSecondaryContainer),
                          ),
                        )),
                      ] else if (candidatePrizes.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: candidatePrizes.map((p) => Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: _admin ? colorScheme.surface : Colors.white,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(color: colorScheme.primaryFixedDim),
                              boxShadow: [
                                BoxShadow(color: colorScheme.secondaryContainer.withValues(alpha: 0.5), blurRadius: 3, offset: const Offset(0, 1)),
                              ],
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.card_giftcard_rounded, size: 13, color: colorScheme.onSecondaryContainer),
                                const SizedBox(width: 5),
                                Text(
                                  p,
                                  style: adminText(context, fontSize: 11.5, fontWeight: FontWeight.bold, color: colorScheme.onSecondaryContainer),
                                ),
                              ],
                            ),
                          )).toList(),
                        ),
                      ],
                    ],
                  ),
                ),
              ] else if (isWheel) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.primaryFixedDim),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.rotate_right_rounded, color: colorScheme.onSecondaryContainer, size: 24),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr ? 'آلية الجائزة: عجلة الحظ 🎡 (قم بتدوير العجلة لتحديد الهدية)' : 'Wheel of Fortune 🎡 (Spin wheel to pick gift)',
                          style: adminText(context, fontWeight: FontWeight.bold, fontSize: 12.5, color: colorScheme.onSecondaryContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else if (isScratch) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.primaryFixedDim),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.auto_awesome_rounded, color: colorScheme.primary, size: 24),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          isAr ? 'آلية الجائزة: كارت الخربشة ✨ (قم بالخربشة لكشف الهدية)' : 'Scratch Card ✨ (Scratch to reveal gift)',
                          style: adminText(context, fontWeight: FontWeight.bold, fontSize: 12.5, color: colorScheme.onPrimaryContainer),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Direct Gift
                if (effectiveTitle.isNotEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: colorScheme.primaryFixedDim),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.card_giftcard_rounded, color: colorScheme.primary, size: 20),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            effectiveTitle,
                            style: adminText(
                              context,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                              color: colorScheme.onPrimaryContainer,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],

              const SizedBox(height: 10),
              if (acceptedNotice == null)
                Text(
                isAr
                    ? 'تم تحديث حالة الفاتورة ونقلها تلقائياً إلى قسم "الفواتير المقبولة" وحذف سبب الرفض.'
                    : 'Status updated: Moved automatically to "Accepted Invoices" and rejection reason cleared.',
                textAlign: TextAlign.center,
                style: adminStyle(context, TextStyle(fontSize: 11.5, color: colorScheme.outline)),
              ),
            ],
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          // Primary Action Button (Game / Choice / Direct Claim)
          if (noRuleStock)
            Text(
              isAr ? BranchStockGate.noStockMessage : 'No gift stock left in this branch for this offer.',
              key: const ValueKey('recheck_no_rule_stock'),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).colorScheme.error),
            )
          else if (docId != null && docId.isNotEmpty && winningCampaign != null) ...[
            if ((consumingLadder && effectiveRounds.isNotEmpty) || (isChooseGift && !consumingLadder))
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ChooseGiftScreen(
                        transactionId: docId,
                        eventId: winningCampaign.id,
                        companySlug: winningCampaign.companySlug,
                        prizes: effectiveRounds.isNotEmpty ? effectiveRounds.first.prizeNames : candidatePrizes,
                        roundPrizeNames: [for (final round in effectiveRounds) round.prizeNames],
                        roundGiftIds: [for (final round in effectiveRounds) round.giftIds],
                        roundUnitValues: [for (final round in effectiveRounds) round.unitValues],
                        roundRuleIds: [for (final round in effectiveRounds) round.ruleId],
                        roundTierMinSpends: [for (final round in effectiveRounds) round.tierMinSpend],
                        totalChances: effectiveRounds.isNotEmpty
                            ? effectiveRounds.length
                            : (totalChances > 0 ? totalChances : 1),
                        branchId: resolvedBranchId,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.card_giftcard_rounded, size: 18),
                label: Text(
                  isAr ? '🎁 اختيار وتسليم الهدية للعميل الآن' : '🎁 Pick & Claim Gift Now',
                  style: adminText(context, fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                ),
              )
            else if (!consumingLadder && isWheel)
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => SpinTheWheelScreen(
                        transactionId: docId,
                        eventId: winningCampaign.id,
                        prizes: candidatePrizes,
                        totalChances: totalChances > 0 ? totalChances : 1,
                        branchId: resolvedBranchId ?? branchIdOrName,
                        branchName: resolvedBranchName,
                        brandColor: winningCampaign.brandColor,
                        wheelLogoUrls: winningCampaign.wheelLogoUrls,
                        appliedRules: appliedRules,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.rotate_right_rounded, size: 18),
                label: Text(
                  isAr ? '🎡 تدوير العجلة لتحديد الهدية' : '🎡 Spin Wheel for Gift',
                  style: adminText(context, fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.onSecondaryFixedVariant,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                ),
              )
            else if (!consumingLadder && isScratch)
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => ScratchCardScreen(
                        transactionId: docId,
                        eventId: winningCampaign.id,
                        prizes: candidatePrizes,
                        totalChances: totalChances > 0 ? totalChances : 1,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.auto_awesome_rounded, size: 18),
                label: Text(
                  isAr ? '✨ خربشة الكارت لكشف الهدية' : '✨ Scratch Card for Gift',
                  style: adminText(context, fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.primary,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                ),
              )
            else if (!consumingLadder && isDirect)
              FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => DirectGiftClaimScreen(
                        transactionId: docId,
                        eventId: winningCampaign.id,
                        prizeName: prizeTitle ?? 'هدية معتمدة',
                        quantity: 1,
                        branchId: resolvedBranchId,
                        unitValue: resolvedUnitValue,
                        isVoucher: resolvedIsVoucher,
                        linkedGifts: resolvedLinkedGifts,
                        requireVoucherSerials: winningCampaign.requireVoucherSerials, voucherSerialMode: winningCampaign.voucherSerialMode,
                      ),
                    ),
                  );
                },
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                label: Text(
                  isAr ? '📦 صرف وتسليم الهدية للعميل' : '📦 Deliver Gift to Customer',
                  style: adminText(context, fontWeight: FontWeight.bold),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: colorScheme.onTertiaryFixedVariant,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
                ),
              ),
          ],

          if (onViewAccepted != null)
            OutlinedButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                onViewAccepted();
              },
              icon: const Icon(Icons.visibility_outlined, size: 16),
              label: Text(
                isAr ? 'عرض في المقبولة' : 'View in Accepted',
                style: adminText(context, fontWeight: FontWeight.bold),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: colorScheme.onTertiaryFixedVariant,
                side: BorderSide(color: colorScheme.tertiaryFixedDim),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(isAr ? 'إغلاق' : 'Close', style: adminText(context)),
          ),
        ],
      ),
    );
  }

  void _showRecheckStillRejectedDialog(
    BuildContext context,
    List<String> reasons,
    bool isAr,
    AppStrings strings, {
    bool canRunFullAi = false,
    VoidCallback? onRunFullAi,
    Map<String, dynamic>? inv,
    EventModel? activeEvent,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: colorScheme.secondaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.warning_amber_rounded, size: 48, color: colorScheme.onSecondaryFixedVariant),
        ),
        title: Text(
          strings.recheckStillRejectedMessage,
          textAlign: TextAlign.center,
          style: adminText(context, fontWeight: FontWeight.bold, fontSize: 16),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ...reasons.map(
                (r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 5),
                        child: Icon(Icons.circle, size: 6, color: colorScheme.onSecondaryFixedVariant),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          r,
                          style: adminStyle(context, TextStyle(fontSize: 12.5, color: colorScheme.onSurface, height: 1.3)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          if (canRunFullAi && onRunFullAi != null)
            FilledButton.icon(
              onPressed: onRunFullAi,
              icon: const Icon(Icons.psychology_rounded, size: 18),
              label: Text(isAr ? 'مسح شامل بالذكاء الاصطناعي' : 'Full AI Re-Scan', style: adminText(context, fontWeight: FontWeight.bold)),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          if (inv != null && !widget.isEmbedded && ref.read(isAdminProvider))
            FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                _openAiBrainCoPilotForInvoice(
                  context: context,
                  inv: inv,
                  event: activeEvent,
                  strings: strings,
                  isAr: isAr,
                );
              },
              icon: const Icon(Icons.psychology_rounded, size: 18),
              label: Text(
                isAr ? 'تشخيص في عقل الذكاء' : 'Diagnose in AI Brain',
                style: adminText(context, fontWeight: FontWeight.bold),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.primary,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            ),
          OutlinedButton(
            onPressed: () => Navigator.pop(ctx),
            style: OutlinedButton.styleFrom(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Text(isAr ? 'إغلاق' : 'Close', style: adminText(context)),
          ),
        ],
      ),
    );
  }

  void _showImagePreviewDialog({
    required BuildContext context,
    required String imageUrl,
    List<String>? imageUrls,
    required String receiptNumber,
    required String store,
    required dynamic totalValue,
    required String date,
    required String currencySymbol,
    required ColorScheme colorScheme,
    required AppStrings strings,
    String? docId,
    String? storagePath,
    bool canDelete = false,
    Map<String, dynamic>? inv,
  }) {
    InteractiveReceiptViewerDialog.show(
      context,
      imageUrl: imageUrl,
      imageUrls: imageUrls,
      loadImageUrls: inv != null && docId != null && PendingReceiptPhotos.isPending(inv)
          ? () => _readablePhotoUrls(docId, inv)
          : null,
      receiptNumber: receiptNumber,
      storeName: store,
      totalValue: totalValue,
      date: date,
      currencySymbol: currencySymbol,
      docId: docId,
      storagePath: storagePath,
      canDelete: canDelete,
      onDelete: (canDelete && docId != null)
          ? () => _confirmAndDeleteInvoice(
                context: context,
                docId: docId,
                receiptNumber: receiptNumber,
                totalValue: totalValue,
                currencySymbol: currencySymbol,
                storagePath: storagePath,
                imageUrl: imageUrl,
                strings: strings,
                colorScheme: colorScheme,
              )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    // Out of [paced]: a hidden screen does not compute, and keeps the answer.
    final summary = _summaryScope;
    if (summary != null) ref.watch(dailySummaryReadyProvider(summary));
    return paced(context, () => _compute(context));
  }

  Widget _compute(BuildContext context) {
    FirebaseFirestore? firestore;
    try {
      firestore = ref.watch(firestoreProvider);
    } catch (_) {
      firestore = null;
    }
    final activeCountry = ref.watch(activeCountryProvider);
    final isAr = ref.isArabic;
    final strings = AppStrings.of(ref);
    final theme = Theme.of(context);
    final colorScheme = adminColors(context);
    final textTheme = theme.textTheme;

    if (firestore == null) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: _buildInvoicesView(
          context: context,
          activeCountry: activeCountry,
          isAr: isAr,
          strings: strings,
          theme: theme,
          colorScheme: colorScheme,
          textTheme: textTheme,
          eventsMap: const {},
          rawDocs: const [],
        ),
      );
    }

    final activeFirestore = firestore;
    final summaryScope = _usedSummaryScope = _summaryScope;
    if (summaryScope == null) {
      _summaryReady = false;
    } else {
      final ready = ref.watch(dailySummaryReadyProvider(summaryScope));
      _summaryReady = ready.hasError ? false : ready.valueOrNull;
    }
    final summaryError = _freshness.error;
    if (_totalsFrom == _TotalsFrom.summary &&
        _freshness.state == DataFreshness.failed &&
        summaryError is FirebaseException &&
        summaryError.code != 'unavailable') {
      _wantWhole.add(_lastStreamsKey!);
    }
    _ensureStreams(activeFirestore);

    final isCampaignLocked = widget.lockedEventId != null && widget.lockedEventId!.isNotEmpty;
    if (isCampaignLocked && _selectedCampaignId != widget.lockedEventId) {
      _selectedCampaignId = widget.lockedEventId!;
    }
    final eventsKey = widget.lockedCompanySlug ?? 'all';
    final txKey = _lastStreamsKey!;

    // Clean M3 Scaffold with NO duplicate AppBar & 0ms instant cached rendering
    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: PacedStreamBuilder<QuerySnapshot>(
        pacesUpdates: pacesUpdates,
        stream: _eventsStream,
        builder: (context, eventsSnapshot) {
          if (eventsSnapshot.hasData && eventsSnapshot.data!.docs.isNotEmpty) {
            final eventDocs = eventsSnapshot.data!.docs;
            final map = <String, EventModel>{};
            for (final doc in eventDocs) {
              try {
                map[doc.id] = EventModel.fromFirestore(doc);
              } catch (_) {}
            }
            _persistentEventsCache[eventsKey] = map;
            if (_summaryScope != _usedSummaryScope) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) setState(() {});
              });
            }
          }
          final rawEventsMap = _persistentEventsCache[eventsKey] ?? const {};
          final eventsMap = isCampaignLocked
              ? <String, EventModel>{
                  if (rawEventsMap.containsKey(widget.lockedEventId))
                    widget.lockedEventId!: rawEventsMap[widget.lockedEventId]!,
                }
              : rawEventsMap;

          return PacedStreamBuilder<QuerySnapshot>(
            pacesUpdates: pacesUpdates,
            stream: _transactionsStream,
            builder: (context, _) {
              // The stream writes the receipts of its own query here, so a
              // snapshot left over from the previous query is never shown.
              final cachedDocs = _persistentInvoicesCache[txKey];
              if (cachedDocs == null) {
                if (_freshness.state == DataFreshness.failed) {
                  return PortalDataErrorView(
                    error: _freshness.error,
                    onRetry: () => setState(() => _ensureStreams(activeFirestore, force: true)),
                  );
                }
                return SlowLoadPlaceholder(
                  onRetry: () => setState(() => _ensureStreams(activeFirestore, force: true)),
                );
              }

              final unFilteredDocs = cachedDocs;
              final rawDocs = isCampaignLocked
                  ? unFilteredDocs.where((d) {
                      final data = d.data() as Map<String, dynamic>?;
                      return data?['campaignId']?.toString() == widget.lockedEventId;
                    }).toList()
                  : _queriesPeriodOnly && _selectedCampaignId != 'all'
                  ? unFilteredDocs
                      .where((d) => (d.data() as Map<String, dynamic>)['campaignId']?.toString() == _selectedCampaignId)
                      .toList()
                  : unFilteredDocs;
              return _buildInvoicesView(
                context: context,
                activeCountry: activeCountry,
                isAr: isAr,
                strings: strings,
                theme: theme,
                colorScheme: colorScheme,
                textTheme: textTheme,
                eventsMap: eventsMap,
                rawDocs: _openedDocs.isEmpty || _searchController.text.trim().isEmpty
                    ? rawDocs
                    : mergeDocs(_openedDocs, rawDocs),
                newestOnly: _totalsFrom != _TotalsFrom.receipts ||
                    (_newestOnlyKeys.contains(txKey) && _freshness.blocksExport),
                summary: _summaryReady == true ? _summaryCache[txKey] : null,
                onRefresh: () => _refreshFromServer(activeFirestore),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildInvoicesView({
    required BuildContext context,
    required CountryCurrency activeCountry,
    required bool isAr,
    required AppStrings strings,
    required ThemeData theme,
    required ColorScheme colorScheme,
    required TextTheme textTheme,
    required Map<String, EventModel> eventsMap,
    required List<QueryDocumentSnapshot> rawDocs,
    bool newestOnly = false,
    List<DailySummaryRow>? summary,
    VoidCallback? onRefresh,
  }) {
    _partialList = newestOnly;
    final portalBranch = _portalBranch;
    var unknownBranch = 0, unknownBranchAccepted = 0;
    if (portalBranch != null) {
      // The portal's branch replaces this screen's own branch filter.
      _selectedBranch = 'all';
      final shown = portalBranch.split(rawDocs.where((d) {
        final data = d.data() as Map<String, dynamic>;
        if (_selectedCampaignId != 'all' && data['campaignId']?.toString() != _selectedCampaignId) return false;
        final ts = data['timestamp'];
        return _passesDateFilter(ts is Timestamp ? ts.toDate() : DateTime.tryParse(ts?.toString() ?? ''));
      }));
      if (!newestOnly) {
        unknownBranch = shown.unknown;
        unknownBranchAccepted = shown.unknownAccepted;
      }
      rawDocs = portalBranch.split(rawDocs).mine;
    }
    // The summary knows days and branches only, for the accepted receipts.
    if (!newestOnly ||
        _statusFilter != 'accepted' ||
        _selectedBranch != 'all' ||
        _searchController.text.trim().isNotEmpty) {
      summary = null;
    }
    _summaryRows = null;
    if (summary != null) {
      summary = [for (final r in summary) if (_passesDateFilter(DateTime.tryParse(r.day))) r];
      if (portalBranch != null) {
        final split = DailySummary.split(summary, portalBranch);
        unknownBranch = split.unknown;
        unknownBranchAccepted = split.unknownAccepted;
        summary = split.mine;
      }
      _summaryRows = summary;
    }
    // 1. Scoped Events by locked company & locked campaign
    final scopedEvents = eventsMap.values.where((e) {
      if (widget.lockedEventId != null && widget.lockedEventId!.isNotEmpty && e.id != widget.lockedEventId) {
        return false;
      }
      if (widget.lockedCompanySlug != null && widget.lockedCompanySlug!.isNotEmpty) {
        final slug = e.companySlug.toLowerCase();
        final name = e.targetCompany.toLowerCase();
        return slug == widget.lockedCompanySlug!.toLowerCase() ||
            (widget.lockedCompanyName != null && name == widget.lockedCompanyName!.toLowerCase());
      }
      return true;
    }).toList();

    final bool branchMissing = PortalBranchMissing.applies(
      portalBranch,
      _selectedCampaignId != 'all' && eventsMap.containsKey(_selectedCampaignId)
          ? [eventsMap[_selectedCampaignId]!]
          : scopedEvents,
    );

    // 2. Official Canonical Branches from campaign definitions
    final List<String> canonicalBranches;
    if (portalBranch != null) {
      canonicalBranches = [portalBranch.branch.name];
    } else if (_selectedCampaignId != 'all' && eventsMap.containsKey(_selectedCampaignId)) {
      final selEvt = eventsMap[_selectedCampaignId]!;
      canonicalBranches = selEvt.branchNames.where((b) => b.trim().isNotEmpty).toList();
    } else {
      canonicalBranches = scopedEvents
          .expand((e) => e.branchNames)
          .map((b) => b.trim())
          .where((b) => b.isNotEmpty)
          .toSet()
          .toList();
    }

    // Map documents to enriched representations with canonical branch resolution (O(1) memoized cache)
    final allInvoicesCacheKey = '${rawDocs.length}_${rawDocs.isEmpty ? "" : rawDocs.first.id}_${rawDocs.isEmpty ? "" : rawDocs.last.id}_${eventsMap.length}_${canonicalBranches.length}_${_freshness.revision}_${_invoicesRevisionCounter}_${isAr}_${portalBranch?.cacheKey ?? ''}_$_selectedCampaignId';
    final List<Map<String, dynamic>> allInvoices;
    if (_lastAllInvoicesCacheKey == allInvoicesCacheKey && _cachedAllInvoices != null) {
      allInvoices = _cachedAllInvoices!;
    } else {
      // A paper that was accepted shows as accepted only (TAG-206).
      allInvoices = withoutSupersededRefusals(rawDocs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        final campaignId = data['campaignId']?.toString() ?? '';
        final event = eventsMap[campaignId];
        final eventName = event?.eventName ?? (data['campaignName']?.toString() ?? (isAr ? 'حملة عامة' : 'General Campaign'));

        final eventBranches = (event != null && event.branchNames.isNotEmpty)
            ? event.branchNames
            : canonicalBranches;

        final rawBranch = (data['branch_detected'] ?? data['branch'] ?? '').toString().trim();
        final storedBranchId = (data['branch_id'] ?? '').toString().trim();
        final receiptNo = (data['receipt_number'] ?? '').toString();
        final identity = CanonicalBranchResolver.resolve(
          branchIds: event?.branchIds ?? const [],
          branchNames: eventBranches,
          branchId: storedBranchId,
          detectedName: rawBranch,
          receiptNumber: receiptNo,
        );
        // A known id or a unique store code corrects a stored short sibling.
        // An uncertain row keeps the text it already has.
        final canonicalBranch = portalBranch != null
            ? portalBranch.branch.name
            : identity.certain && identity.name.trim().isNotEmpty
            ? identity.name.trim()
            : (rawBranch.isNotEmpty ? rawBranch : _normalizeBranchName(rawBranch, eventBranches, isAr));

        DateTime? date;
        if (data['timestamp'] is Timestamp) {
          date = (data['timestamp'] as Timestamp).toDate();
        } else if (data['timestamp'] is String) {
          date = DateTime.tryParse(data['timestamp']);
        }

        String formattedDate = 'N/A';
        if (date != null) {
          formattedDate = DateFormat('yyyy-MM-dd hh:mm a').format(date);
        } else if (data['receipt_date'] != null) {
          final rawStr = data['receipt_date'].toString().trim();
          final parsed = DateTime.tryParse(rawStr);
          if (parsed != null) {
            formattedDate = DateFormat('yyyy-MM-dd hh:mm a').format(parsed);
          } else {
            formattedDate = rawStr;
          }
        }

        return {
          'id': doc.id,
          ...data,
          'date': date,
          'formattedDate': formattedDate,
          'eventName': eventName,
          'campaignId': campaignId,
          'raw_branch': rawBranch,
          'canonical_branch': canonicalBranch,
          'branch_detected': canonicalBranch,
        };
      }).toList())
        ..sort((a, b) {
          final tsA = a['date'] as DateTime?;
          final tsB = b['date'] as DateTime?;
          if (tsA == null) return 1;
          if (tsB == null) return -1;
          return tsB.compareTo(tsA);
        });

      _cachedAllInvoices = allInvoices;
      _lastAllInvoicesCacheKey = allInvoicesCacheKey;
    }
    _announceList(allInvoicesCacheKey);

    // 3. Dropdown list of branches: STRICTLY CANONICAL BRANCHES
    final List<String> sortedBranches;
    if (canonicalBranches.isNotEmpty) {
      sortedBranches = List<String>.from(canonicalBranches);
    } else {
      final dynamicBranches = <String>{};
      for (final inv in allInvoices) {
        final b = inv['canonical_branch']?.toString().trim() ?? '';
        if (b.isNotEmpty) dynamicBranches.add(b);
      }
      sortedBranches = dynamicBranches.toList()..sort();
    }

    // TAG-264: the summary knows no text for a branch that is not certain, so
    // the portal shows those receipts in one row, wherever the totals come from.
    final knownBranches = !_isAdminView && _selectedCampaignId != 'all' && canonicalBranches.isNotEmpty
        ? {for (final b in canonicalBranches) b.trim()}
        : null;
    String shownBranch(String name) => knownBranches == null || knownBranches.contains(name.trim())
        ? name
        : _normalizeBranchName('', const [], isAr);

    // Apply Filters
    final rawQuery = _searchController.text.trim();
    final query = rawQuery.toEnglishDigits().toLowerCase();
    final filteredInvoices = allInvoices.where((inv) {
      // 1. Campaign Filter
      if (_selectedCampaignId != 'all' && inv['campaignId'] != _selectedCampaignId) {
        return false;
      }

      // 2. Company Filter
      if (_selectedCompanySlug != 'all') {
        final slug = (inv['companySlug'] ?? '').toString().toLowerCase();
        final target = (inv['targetCompany'] ?? '').toString().toLowerCase();
        if (slug != _selectedCompanySlug.toLowerCase() && !target.contains(_selectedCompanySlug.toLowerCase())) {
          return false;
        }
      }

      // 3. Branch Filter
      if (_selectedBranch != 'all') {
        final invCanonical = (inv['canonical_branch'] ?? '').toString();
        if (shownBranch(invCanonical) != _selectedBranch) {
          return false;
        }
      }

      // TAG-235: a receipt opened by its number shows whatever its day or status.
      final openedByNumber = query.isNotEmpty && _openedDocs.any((d) => d.id == inv['id']);

      // 4. Date Filter
      if (!openedByNumber && !_passesDateFilter(inv['date'] as DateTime?)) {
        return false;
      }

      // 5. Status Filter (all / accepted / rejected)
      final bool isExplicitlyValid = inv['is_valid'] == true || inv['status'] == 'accepted' || inv['isValid'] == true;
      final bool isExplicitlyRejected = inv['is_valid'] == false || inv['status'] == 'rejected' || inv['isValid'] == false || ((inv['unfulfilled_conditions'] as List?)?.isNotEmpty ?? false);
      final bool isValid = isExplicitlyValid || (!isExplicitlyRejected && ((inv['unfulfilled_conditions'] as List?)?.isEmpty ?? true));

      if (!openedByNumber && _statusFilter == 'accepted' && !isValid) return false;
      if (!openedByNumber && _statusFilter == 'rejected' && isValid) return false;

      // 6. Search Query (Receipt Number, Branch, Store, Customer, Doc ID, Delimiter-Insensitive)
      if (query.isNotEmpty) {
        final receiptNum = (inv['receipt_number'] ?? '').toString().toLowerCase();
        final docId = (inv['id'] ?? '').toString().toLowerCase();
        final store = (inv['store_chain_detected'] ?? inv['retail_chain_name'] ?? '').toString().toLowerCase();
        final branch = (inv['branch_detected'] ?? '').toString().toLowerCase();
        final eventName = (inv['eventName'] ?? '').toString().toLowerCase();
        final targetComp = (inv['targetCompany'] ?? '').toString().toLowerCase();
        final custName = (inv['customerName'] ?? '').toString().toLowerCase();
        final custPhone = (inv['customerPhone'] ?? '').toString().toLowerCase();

        bool matches = receiptNum.contains(query) ||
            docId.contains(query) ||
            store.contains(query) ||
            branch.contains(query) ||
            eventName.contains(query) ||
            targetComp.contains(query) ||
            custName.contains(query) ||
            custPhone.contains(query);

        // Delimiter-insensitive matching for receipt numbers & segment token matching
        if (!matches && query.contains(RegExp(r'\d'))) {
          final cleanReceipt = receiptNum.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
          final cleanDocId = docId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
          final cleanQuery = query.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
          if (cleanQuery.isNotEmpty && (cleanReceipt.contains(cleanQuery) || cleanDocId.contains(cleanQuery))) {
            matches = true;
          }
          if (!matches) {
            final segments = receiptNum.split(RegExp(r'[/\\-_ ]+'));
            if (segments.any((seg) => seg == query)) {
              matches = true;
            }
          }
        }

        if (!matches) return false;
      }

      return true;
    }).toList();

    // Calculate Metrics
    final totalInvoicesCount = filteredInvoices.length;
    int totalAcceptedInvoices = 0;
    double totalPromoSales = 0.0;
    int totalExtractedItems = 0;
    double totalDurationSec = 0.0;
    int durationCount = 0;

    // Distinct companies for company filter
    final availableCompanies = <String, String>{};
    for (final inv in allInvoices) {
      final slug = inv['companySlug']?.toString().trim() ?? '';
      final name = inv['targetCompany']?.toString().trim() ?? '';
      if (name.isNotEmpty) {
        availableCompanies[slug.isNotEmpty ? slug : name] = name;
      }
    }

    for (final inv in filteredInvoices) {
      final bool isExplicitlyValid = inv['is_valid'] == true || inv['status'] == 'accepted' || inv['isValid'] == true;
      final bool isExplicitlyRejected = inv['is_valid'] == false || inv['status'] == 'rejected' || inv['isValid'] == false || ((inv['unfulfilled_conditions'] as List?)?.isNotEmpty ?? false);
      final bool isValid = isExplicitlyValid || (!isExplicitlyRejected && ((inv['unfulfilled_conditions'] as List?)?.isEmpty ?? true));

      if (isValid) {
        totalAcceptedInvoices++;
        final promoTotal = (inv['target_company_total'] ?? inv['total_value'] ?? 0);
        if (promoTotal is num) totalPromoSales += promoTotal.toDouble();

        final products = (inv['extracted_products'] as List?) ?? [];
        for (final p in products) {
          if (p is Map) {
            final qty = p['quantity'];
            totalExtractedItems += (qty is num ? qty.toInt() : 1);
          }
        }
      }

      final dur = inv['analysis_duration_seconds'];
      if (dur is num && dur > 0) {
        totalDurationSec += dur.toDouble();
        durationCount++;
      }
    }

    if (summary != null) {
      totalAcceptedInvoices = summary.fold(0, (n, r) => n + r.accepted);
      totalPromoSales = summary.fold(0.0, (n, r) => n + r.sales);
      totalExtractedItems = summary.fold(0, (n, r) => n + r.units);
      totalDurationSec = summary.fold(0.0, (n, r) => n + r.acceptedSeconds);
      durationCount = summary.fold(0, (n, r) => n + r.acceptedTimed);
    }

    final waitingExport = _exportWhenWhole;
    if (waitingExport != null &&
        !newestOnly &&
        _totalsFrom == _TotalsFrom.receipts &&
        _freshness.state == DataFreshness.confirmed) {
      _exportWhenWhole = null;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _exportInvoicesToCsv(waitingExport ? allInvoices : filteredInvoices, strings, all: waitingExport);
      });
    }

    final avgAiSpeed = durationCount > 0 ? (totalDurationSec / durationCount) : 0.0;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 750;
    final stickyFilterHeight = _calculateStickyFilterHeight(
      screenWidth: screenWidth,
    );

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: M3ContentBoundary(
        maxWidth: 1440.0,
        child: CustomScrollView(
          controller: _scrollController,
          slivers: [
          // 1. SCROLLABLE TOP HEADER & 4 KPI SUMMARY CARDS (تختفي بسلاسة مع التمرير لأسفل)
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!widget.isEmbedded)
                  PortalScreenHeaderCard(
                    icon: Icons.receipt_long_rounded,
                    title: strings.invoicesAuditTitle,
                    subtitle: strings.invoicesAuditSubtitle,
                    events: eventsMap.values.toList(),
                    selectedEventId: _selectedCampaignId == 'all' ? null : _selectedCampaignId,
                    onEventChanged: (val) {
                      setState(() {
                        _selectedCampaignId = val ?? 'all';
                        _resetPagination();
                      });
                    },
                    lockedCompanySlug: widget.lockedCompanySlug,
                    isMobile: isMobile,
                    actions: [
                      M3ActionMenu(
                        tooltip: isAr ? 'تصدير البيانات (CSV)' : 'Export CSV',
                        anchorBuilder: (context, controller, child) {
                          return FilledButton.tonalIcon(
                            onPressed: () {
                              if (controller.isOpen) {
                                controller.close();
                              } else {
                                controller.open();
                              }
                            },
                            icon: const Icon(Icons.file_download_outlined, size: 18),
                            label: Text(strings.exportCsvBtn, style: adminStyle(context, const TextStyle(fontSize: 12))),
                          );
                        },
                        children: [
                          M3ActionMenu.header(
                            context: context,
                            title: isAr ? 'خيارات التصدير والتقارير' : 'Export & Report Options',
                            icon: Icons.download_rounded,
                          ),
                          M3ActionMenu.item(
                            context: context,
                            label: isAr ? 'تصدير جدول الفواتير (CSV)' : 'Export Invoices Table (CSV)',
                            icon: Icons.table_chart_rounded,
                            onPressed: withLatest('csv', () => _exportInvoicesToCsv(filteredInvoices, strings)),
                          ),
                          M3ActionMenu.submenu(
                            context: context,
                            label: isAr ? 'تنسيقات إضافية ومتقدمة' : 'Advanced Formats',
                            icon: Icons.tune_rounded,
                            children: [
                              M3ActionMenu.item(
                                context: context,
                                label: isAr ? 'ملف إكسيل شامل (Excel / CSV)' : 'Full Excel Data (.csv)',
                                icon: Icons.description_rounded,
                                onPressed: withLatest('csv', () => _exportInvoicesToCsv(filteredInvoices, strings)),
                              ),
                              M3ActionMenu.item(
                                context: context,
                                label: isAr ? 'طباعة / حفظ بتنسيق PDF' : 'Print / Export PDF',
                                icon: Icons.print_rounded,
                                onPressed: withLatest('csv', () => _exportInvoicesToCsv(filteredInvoices, strings)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                if (!branchMissing) SavedDataNotice(
                  freshness: _freshness,
                  isAr: isAr,
                  newestOnly: newestOnly && summary == null,
                  onRefresh: onRefresh ?? () {},
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                ),
                // TAG-194: the screen opens on today only, so the cards say so.
                if (portalBranch == null || _dateFilter != DateFilterType.all)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: ReportScopeLine(
                      text: _periodText(isAr),
                      icon: _dateFilter == DateFilterType.all ? Icons.analytics_outlined : Icons.today_rounded,
                      actionLabel: _dateFilter == DateFilterType.all ? null : (isAr ? 'اعرض كل الأيام' : 'Show all days'),
                      onAction: _dateFilter == DateFilterType.all ? null : _showAllDays,
                    ),
                  ),
                if (!branchMissing) PortalBranchLine(
                  strings: strings,
                  period: _dateFilter == DateFilterType.all ? strings.portalAllDays : null,
                  unknown: unknownBranch,
                  unknownAccepted: unknownBranchAccepted,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                ),
                if (!branchMissing) _buildKpiSummaryBar(
                  colorScheme: colorScheme,
                  strings: strings,
                  isAr: isAr,
                  isHi: ref.isHindi,
                  activeCountry: activeCountry,
                  totalInvoices: totalInvoicesCount,
                  totalAcceptedInvoices: totalAcceptedInvoices,
                  totalPromoSales: totalPromoSales,
                  totalItems: totalExtractedItems,
                  avgSpeed: avgAiSpeed,
                  pending: newestOnly && summary == null,
                  onExportCsv: withLatest('csv', () => _exportInvoicesToCsv(filteredInvoices, strings)),
                ),
              ],
            ),
          ),

          // 2. SEARCH & FILTER CONTROLS TOOLBAR
          // On mobile: smoothly flows inside SliverToBoxAdapter with natural height (no nested scroll, no height clipping).
          // On desktop/tablet: pinned in SliverPersistentHeader.
          if (isMobile)
            SliverToBoxAdapter(
              child: Container(
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border(
                    bottom: BorderSide(
                      color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                      width: 1,
                    ),
                  ),
                ),
                child: _buildFilterControls(
                  colorScheme: colorScheme,
                  strings: strings,
                  isAr: isAr,
                  eventsMap: eventsMap,
                  availableCompanies: availableCompanies,
                  availableBranches: sortedBranches,
                  allInvoices: allInvoices,
                ),
              ),
            )
          else
            SliverPersistentHeader(
              pinned: true,
              delegate: _StickyInvoicesFilterDelegate(
                height: stickyFilterHeight,
                child: Container(
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    border: Border(
                      bottom: BorderSide(
                        color: colorScheme.outlineVariant.withValues(alpha: 0.4),
                        width: 1,
                      ),
                    ),
                    boxShadow: _admin ? null : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 6,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: _buildFilterControls(
                    colorScheme: colorScheme,
                    strings: strings,
                    isAr: isAr,
                    eventsMap: eventsMap,
                    availableCompanies: availableCompanies,
                    availableBranches: sortedBranches,
                    allInvoices: allInvoices,
                  ),
                ),
              ),
            ),

          // 2.5. BRANCH INVOICES DISTRIBUTION & ANALYTICS CHART
          if (portalBranch == null && (!newestOnly || summary != null)) SliverToBoxAdapter(
            child: _buildBranchInvoicesChartCard(
              allInvoices: allInvoices,
              canonicalBranches: sortedBranches,
              shownBranch: shownBranch,
              colorScheme: colorScheme,
              strings: strings,
              activeCountry: activeCountry,
              isAr: isAr,
              isMobile: isMobile,
            ),
          ),

          // 3. SCROLLABLE INVOICES FEED / DATA ROWS
          if (branchMissing)
            SliverToBoxAdapter(child: PortalBranchMissing(strings: strings))
          else if (filteredInvoices.isEmpty)
            SliverToBoxAdapter(
              child: newestOnly && !_isAdminView
                  ? _buildNoneInNewest(isAr, theme)
                  : _buildEmptyState(strings, colorScheme),
            )
          else
            SliverToBoxAdapter(
              child: _buildInvoicesFeed(
                filteredInvoices: filteredInvoices,
                colorScheme: colorScheme,
                activeCountry: activeCountry,
                strings: strings,
                isAr: isAr,
                isMobile: isMobile,
                eventsMap: eventsMap,
              ),
            ),
          if (!branchMissing &&
              newestOnly &&
              (_window?.isFull ?? false) &&
              _isLastLoadedPage(filteredInvoices.length, isMobile: isMobile))
            SliverToBoxAdapter(child: _buildOlderButton(isAr)),
        ],
      ),
    ),
  );
}

  bool _isLastLoadedPage(int count, {required bool isMobile}) =>
      isMobile ? _mobileLimit >= count : (_currentPage + 1) * _pageSize >= count;

  Widget _buildNoneInNewest(bool isAr, ThemeData theme) {
    final count = _persistentInvoicesCache[_lastStreamsKey]?.length ?? 0;
    // From the summary nothing else is on its way: «older receipts» asks.
    final loading = _totalsFrom == _TotalsFrom.receipts;
    return Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        isAr
            ? 'مفيش فاتورة بالاختيارات دي في أحدث $count فاتورة.${loading ? ' الباقي لسه بيتحمّل.' : ''}'
            : 'None of the newest $count receipts match.${loading ? ' The rest is still loading.' : ''}',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge,
      ),
    );
  }

  /// A number of receipts in the menus; «…» while it is loading and «—» when
  /// only the newest receipts are here and nothing else is coming.
  String _countText(int count, {int? fromSummary, String unit = ''}) {
    if (!_partialList) return '$count $unit'.trim();
    if (fromSummary != null && _summaryRows != null) return '$fromSummary $unit'.trim();
    return _totalsFrom == _TotalsFrom.summary ? '—' : '…';
  }

  Widget _buildOlderButton(bool isAr) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
        child: Center(
          child: FilledButton.tonalIcon(
            onPressed: _loadingOlder ? null : _loadOlder,
            icon: _loadingOlder
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.expand_more_rounded),
            label: Text(isAr ? 'فواتير أقدم' : 'Older receipts'),
          ),
        ),
      );

  Widget _buildKpiSummaryBar({
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required CountryCurrency activeCountry,
    required int totalInvoices,
    required int totalAcceptedInvoices,
    required double totalPromoSales,
    required int totalItems,
    required double avgSpeed,
    bool pending = false,
    required VoidCallback onExportCsv,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final bool isMobile = width < 600;

        int crossAxisCount = 4;
        double childAspectRatio = 1.65;
        if (width < 600) {
          crossAxisCount = 2;
          childAspectRatio = 1.25;
        } else if (width < 960) {
          crossAxisCount = 2;
          childAspectRatio = 1.85;
        } else if (width < 1200) {
          crossAxisCount = 2;
          childAspectRatio = 2.1;
        }

        final List<Widget> cards = [
          _buildStatKpiCard(
            title: isAr ? 'إجمالي الفواتير المقبولة' : (isHi ? 'स्वीकृत चालान' : 'Total Accepted Invoices'),
            value: pending ? '…' : '$totalAcceptedInvoices',
            subtitle: isAr ? 'الفواتير المستوفية للشروط والمعتمدة' : (isHi ? 'स्वीकृत और वैध रसीदें' : 'Qualified & approved invoices'),
            icon: Icons.task_alt_rounded,
            accentColor: colorScheme.primary,
            badgeText: isAr ? 'فاتورة مقبولة' : (isHi ? 'स्वीकृत' : 'Accepted'),
            colorScheme: colorScheme,
            tooltip: isAr ? 'إجمالي عدد الفواتير المقبولة والمطابقة لشروط الحملة' : 'Total accepted invoices meeting campaign rules',
            isMobile: isMobile,
          ),
          _buildStatKpiCard(
            title: strings.totalPromotionalSales,
            value: pending ? '…' : '${totalPromoSales.toStringAsFixed(1)} ${activeCountry.currencySymbol}',
            subtitle: isAr ? 'قيمة مشتريات المنتجات المعتمدة' : (isHi ? 'प्रचार बिक्री' : 'Verified promotional purchases'),
            icon: Icons.payments_rounded,
            accentColor: colorScheme.onTertiaryFixedVariant,
            badgeText: activeCountry.nameAr,
            colorScheme: colorScheme,
            tooltip: isAr ? 'إجمالي المبيعات المحققة لمنتجات الحملة بالعُملة المحلية' : 'Total promotional sales volume',
            isMobile: isMobile,
          ),
          _buildStatKpiCard(
            title: strings.totalItemsPurchased,
            value: pending ? '…' : '$totalItems',
            subtitle: isAr ? 'الكميات المستخرجة من الفواتير' : (isHi ? 'कुल उत्पाद' : 'Total items detected in receipts'),
            icon: Icons.inventory_2_rounded,
            accentColor: colorScheme.primary,
            badgeText: isAr ? 'قطع مباعة' : (isHi ? 'उत्पाद' : 'Units'),
            colorScheme: colorScheme,
            tooltip: isAr ? 'إجمالي عدد القطع والمنتجات المستخرجة بالفحص' : 'Total product units extracted from receipts',
            isMobile: isMobile,
          ),
          _buildStatKpiCard(
            title: strings.avgAiSpeed,
            value: pending ? '…' : avgSpeed > 0 ? '${avgSpeed.toStringAsFixed(2)}s' : '⚡ <2.0s',
            subtitle: isAr ? 'زمن فحص الفاتورة' : (isHi ? 'एआई गति' : 'Receipt check time'),
            icon: Icons.bolt_rounded,
            accentColor: colorScheme.onSecondaryFixedVariant,
            badgeText: isAr ? '⚡ السرعة' : (isHi ? '⚡ गति' : '⚡ Speed'),
            colorScheme: colorScheme,
            tooltip: isAr ? 'متوسط الوقت المستغرق لتحليل الفاتورة ومطابقة الأصناف' : 'Average AI processing latency',
            isMobile: isMobile,
          ),
        ];

        return Padding(
          padding: EdgeInsets.fromLTRB(isMobile ? 12 : 20, isMobile ? 8 : 16, isMobile ? 12 : 20, isMobile ? 8 : 12),
          child: GridView(
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: isMobile ? 10 : 14,
              mainAxisSpacing: isMobile ? 10 : 14,
              childAspectRatio: childAspectRatio,
              mainAxisExtent: _admin ? AdminStatCard.heightOf(context, compact: isMobile) : null,
            ),
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            children: cards,
          ),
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
    bool isMobile = false,
  }) {
    if (_admin) {
      return Tooltip(
        message: tooltip,
        waitDuration: const Duration(milliseconds: 300),
        child: AdminStatCard(icon: icon, title: title, value: value, subtitle: subtitle, badge: badgeText, compact: isMobile),
      );
    }
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 300),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: isMobile ? 10 : 14, vertical: isMobile ? 10 : 12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(isMobile ? 16 : 20),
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
                  padding: EdgeInsets.all(isMobile ? 5 : 7),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: accentColor, size: isMobile ? 16 : 18),
                ),
                Flexible(
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: isMobile ? 6 : 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText,
                      style: adminText(
                        context,
                        fontSize: isMobile ? 9 : 10,
                        fontWeight: FontWeight.bold,
                        color: accentColor,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 2),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                value,
                style: adminText(
                  context,
                  fontSize: isMobile ? 17 : 18,
                  fontWeight: FontWeight.w900,
                  color: colorScheme.onSurface,
                  letterSpacing: -0.3,
                ),
                maxLines: 1,
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: adminText(
                    context,
                    fontSize: isMobile ? 11 : 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  subtitle,
                  style: adminText(
                    context,
                    fontSize: isMobile ? 8.5 : 9.5,
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterControls({
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required Map<String, EventModel> eventsMap,
    required Map<String, String> availableCompanies,
    required List<String> availableBranches,
    required List<Map<String, dynamic>> allInvoices,
  }) {
    final isHi = ref.isHindi;
    final isMobile = Responsive.isMobile(context);
    final hasActiveFilters = _searchController.text.isNotEmpty ||
        _selectedCampaignId != 'all' ||
        _selectedCompanySlug != 'all' ||
        _selectedBranch != 'all' ||
        _statusFilter != 'accepted' ||
        _dateFilter != DateFilterType.today;

    final baseScopedEventsMap = (widget.lockedCompanySlug != null && widget.lockedCompanySlug!.isNotEmpty)
        ? Map.fromEntries(eventsMap.entries.where((e) {
            final slug = e.value.companySlug.toLowerCase();
            final name = e.value.targetCompany.toLowerCase();
            return slug == widget.lockedCompanySlug!.toLowerCase() ||
                (widget.lockedCompanyName != null && name == widget.lockedCompanyName!.toLowerCase());
          }))
        : eventsMap;

    // Sort scopedEventsMap so active campaigns appear first in quick chips & selectors
    final sortedScopedEntries = baseScopedEventsMap.entries.toList()
      ..sort((a, b) {
        final aActive = (a.value.isActive && !a.value.isExpired) ? 0 : 1;
        final bActive = (b.value.isActive && !b.value.isExpired) ? 0 : 1;
        if (aActive != bActive) return aActive.compareTo(bActive);
        return a.value.eventName.compareTo(b.value.eventName);
      });
    final scopedEventsMap = Map<String, EventModel>.fromEntries(sortedScopedEntries);

    Widget buildReceiptLookupButton({bool isMobile = false}) {
      return Tooltip(
        message: isAr
            ? 'فتح نافذة البحث المفصل برقم الحركة والكاشير (Trans / POS)'
            : (isHi ? 'विस्तृत रसीद खोज' : 'Detailed Receipt Search (Trans / POS)'),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : 14,
              vertical: isMobile ? 12 : 10,
            ),
            shape: _admin ? const StadiumBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            side: _admin
                ? BorderSide(color: colorScheme.outline)
                : BorderSide(
                    color: colorScheme.primary.withValues(alpha: 0.5),
                    width: 1.2,
                  ),
            backgroundColor: _admin ? null : colorScheme.primary.withValues(alpha: 0.04),
          ),
          icon: Icon(
            Icons.receipt_long_rounded,
            size: isMobile ? 20 : 18,
            color: colorScheme.primary,
          ),
          label: Text(
            isAr
                ? 'بحث مفصل بالفاتورة'
                : (isHi ? 'विस्तृत रसीद खोज' : 'Detailed Receipt Lookup'),
            style: adminText(
              context,
              fontWeight: FontWeight.bold,
              fontSize: isMobile ? 13 : 12,
              color: colorScheme.primary,
            ),
          ),
          onPressed: () => _openReceiptLookupDialog(
            context: context,
            isAr: isAr,
            strings: strings,
            allInvoices: allInvoices,
            eventsMap: eventsMap,
          ),
        ),
      );
    }

    Widget buildActiveSearchChip() {
      if (_searchController.text.isEmpty) return const SizedBox.shrink();
      return InputChip(
        avatar: Icon(Icons.receipt_rounded, size: 16, color: colorScheme.primary),
        label: Text(
          isAr
              ? 'تصفية: #${_searchController.text}'
              : 'Filter: #${_searchController.text}',
          style: adminText(
            context,
            fontSize: 11.5,
            fontWeight: FontWeight.bold,
            color: colorScheme.primary,
          ),
        ),
        backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.4),
        side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.3)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        onDeleted: () {
          setState(() {
            _searchController.clear();
            _resetPagination();
          });
        },
        deleteIcon: const Icon(Icons.close_rounded, size: 16),
        deleteButtonTooltipMessage: isAr ? 'إلغاء تصفية الفاتورة' : 'Clear receipt filter',
      );
    }

    final statusFilterWidget = SegmentedButton<String>(
      segments: [
        ButtonSegment<String>(
          value: 'accepted',
          label: Text(
            isAr ? 'المقبولة' : (isHi ? 'स्वीकृत' : 'Accepted'),
            softWrap: !_admin,
            style: adminText(
              context,
              fontSize: isMobile ? 11.5 : 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          icon: const Icon(Icons.check_circle_rounded, size: 16),
        ),
        ButtonSegment<String>(
          value: 'rejected',
          label: Text(
            isAr ? 'المرفوضة' : (isHi ? 'अस्वीकृत' : 'Rejected'),
            softWrap: !_admin,
            style: adminText(
              context,
              fontSize: isMobile ? 11.5 : 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          icon: const Icon(Icons.cancel_rounded, size: 16),
        ),
        ButtonSegment<String>(
          value: 'all',
          label: Text(
            isAr ? 'الكل' : (isHi ? 'सभी' : 'All'),
            softWrap: !_admin,
            style: adminText(
              context,
              fontSize: isMobile ? 11.5 : 12,
              fontWeight: FontWeight.bold,
            ),
          ),
          icon: const Icon(Icons.format_list_bulleted_rounded, size: 16),
        ),
      ],
      selected: {_statusFilter},
      onSelectionChanged: (set) {
        setState(() => _statusFilter = set.first);
        _resetPagination();
      },
      showSelectedIcon: true,
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: colorScheme.primaryContainer,
        selectedForegroundColor: colorScheme.onPrimaryContainer,
        backgroundColor: colorScheme.surfaceContainerLow,
        foregroundColor: colorScheme.onSurfaceVariant,
        side: BorderSide(color: _admin ? colorScheme.outline : colorScheme.outlineVariant.withValues(alpha: 0.7)),
        shape: _admin ? const StadiumBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        visualDensity: VisualDensity.compact,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );

    // Filter invoices by campaign, company, date, and status to compute accurate branch counts matching the active date/filter selection
    final dateScopedInvoices = allInvoices.where((inv) {
      if (_selectedCampaignId != 'all' && inv['campaignId'] != _selectedCampaignId) return false;
      if (_selectedCompanySlug != 'all') {
        final slug = (inv['companySlug'] ?? '').toString().toLowerCase();
        final target = (inv['targetCompany'] ?? '').toString().toLowerCase();
        if (slug != _selectedCompanySlug.toLowerCase() && !target.contains(_selectedCompanySlug.toLowerCase())) {
          return false;
        }
      }
      if (!_passesDateFilter(inv['date'] as DateTime?)) return false;

      final bool isExplicitlyValid = inv['is_valid'] == true || inv['status'] == 'accepted' || inv['isValid'] == true;
      final bool isExplicitlyRejected = inv['is_valid'] == false || inv['status'] == 'rejected' || inv['isValid'] == false || ((inv['unfulfilled_conditions'] as List?)?.isNotEmpty ?? false);
      final bool isValid = isExplicitlyValid || (!isExplicitlyRejected && ((inv['unfulfilled_conditions'] as List?)?.isEmpty ?? true));
      if (_statusFilter == 'accepted' && !isValid) return false;
      if (_statusFilter == 'rejected' && isValid) return false;

      return true;
    }).toList();

    // Pre-calculate count per campaign for O(1) lookups in the dropdown
    final Map<String, int> campaignInvoiceCounts = {};
    for (final e in scopedEventsMap.keys) {
      campaignInvoiceCounts[e] = 0;
    }
    for (final inv in allInvoices) {
      final cid = (inv['campaignId'] ?? '').toString();
      if (cid.isNotEmpty && campaignInvoiceCounts.containsKey(cid)) {
        campaignInvoiceCounts[cid] = (campaignInvoiceCounts[cid] ?? 0) + 1;
      }
    }

    final allCount = campaignMenuCount(selectedCampaignId: _selectedCampaignId, loaded: allInvoices.length);

    Widget buildCampaignPickerWidget({bool isMobile = false}) {
      final String campaignLabel;
      final bool isCampaignActive = _selectedCampaignId != 'all' || _selectedCompanySlug != 'all';

      if (_selectedCampaignId == 'all') {
        if (_selectedCompanySlug != 'all') {
          final compName = availableCompanies[_selectedCompanySlug] ?? _selectedCompanySlug;
          campaignLabel = compName;
        } else {
          campaignLabel = isMobile
              ? (isAr ? 'الفعاليات' : (isHi ? 'अभियान' : 'Campaigns'))
              : (isAr
                  ? 'كافة الفعاليات (${scopedEventsMap.length})'
                  : 'All Campaigns (${scopedEventsMap.length})');
        }
      } else {
        final activeEvent = scopedEventsMap[_selectedCampaignId];
        final eventTitle = activeEvent?.eventName ?? _selectedCampaignId;
        campaignLabel = isMobile
            ? (eventTitle.length > 13 ? '${eventTitle.substring(0, 13)}…' : eventTitle)
            : (eventTitle.length > 20 ? '${eventTitle.substring(0, 20)}…' : eventTitle);
      }

      final screenWidth = MediaQuery.sizeOf(context).width;
      final double campaignMenuWidth = isMobile ? (screenWidth - 32).clamp(300.0, 420.0) : 480.0;

      return M3ActionMenu(
        tooltip: isAr ? 'تصفية حسب الفعالية والمهرجان' : 'Filter by Campaign / Festival',
        minWidth: campaignMenuWidth,
        maxWidth: campaignMenuWidth,
        maxHeight: 520.0,
        crossAxisUnconstrained: false,
        anchorBuilder: (context, controller, child) {
          return InkWell(
            onTap: () {
              if (controller.isOpen) {
                controller.close();
              } else {
                controller.open();
              }
            },
            borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 12, vertical: isMobile ? 8 : 10),
              decoration: BoxDecoration(
                color: isCampaignActive
                    ? colorScheme.primaryContainer
                    : (_admin ? colorScheme.surface : colorScheme.surfaceContainerHighest),
                borderRadius: BorderRadius.circular(_admin ? 8 : (isMobile ? 10 : 12)),
                border: Border.all(
                  color: isCampaignActive
                      ? colorScheme.primary
                      : (_admin ? colorScheme.outline : colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.campaign_rounded,
                    size: isMobile ? 16 : 18,
                    color: isCampaignActive ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      campaignLabel,
                      style: adminStyle(context, TextStyle(
                        fontSize: isMobile ? 11.5 : 12,
                        fontWeight: FontWeight.w600,
                        color: isCampaignActive ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                      )),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isCampaignActive) ...[
                    const SizedBox(width: 4),
                    InkWell(
                      onTap: () {
                        setState(() {
                          _selectedCampaignId = 'all';
                          _selectedCompanySlug = 'all';
                          _resetPagination();
                        });
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: Padding(
                        padding: const EdgeInsets.all(2),
                        child: Icon(
                          Icons.close_rounded,
                          size: isMobile ? 14 : 16,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ] else ...[
                    const SizedBox(width: 2),
                    Icon(
                      Icons.arrow_drop_down_rounded,
                      size: isMobile ? 16 : 18,
                      color: isCampaignActive ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
        children: [
          M3ActionMenu.header(
            context: context,
            title: isAr ? 'الفعاليات والمهرجانات' : 'Campaigns & Festivals',
            icon: Icons.campaign_rounded,
            badge: '${scopedEventsMap.length} ${isAr ? "حملة" : "events"}',
          ),
          M3ActionMenu.item(
            context: context,
            label: isAr
                ? 'كافة الفعاليات والحملات (${scopedEventsMap.length})'
                : 'All Campaigns (${scopedEventsMap.length})',
            leading: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: _selectedCampaignId == 'all' && _selectedCompanySlug == 'all'
                    ? colorScheme.primary.withValues(alpha: 0.15)
                    : colorScheme.surfaceContainerHighest,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.all_inclusive_rounded,
                size: 15,
                color: _selectedCampaignId == 'all' && _selectedCompanySlug == 'all'
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ),
            isSelected: _selectedCampaignId == 'all' && _selectedCompanySlug == 'all',
            trailing: allCount == null ? null : Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
              decoration: BoxDecoration(
                color: _selectedCampaignId == 'all' && _selectedCompanySlug == 'all'
                    ? colorScheme.primary.withValues(alpha: 0.18)
                    : colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _countText(allCount, unit: isAr ? 'فاتورة' : ''),
                style: adminStyle(context, TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: _selectedCampaignId == 'all' && _selectedCompanySlug == 'all'
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                )),
              ),
            ),
            onPressed: () {
              setState(() {
                _selectedCampaignId = 'all';
                _selectedCompanySlug = 'all';
                _resetPagination();
              });
            },
          ),
          if (availableCompanies.length > 1 && (widget.lockedCompanySlug == null || widget.lockedCompanySlug!.isEmpty))
            M3ActionMenu.submenu(
              context: context,
              label: isAr
                  ? (_selectedCompanySlug != 'all'
                      ? 'الشركة: ${availableCompanies[_selectedCompanySlug] ?? _selectedCompanySlug}'
                      : 'تصفية حسب الشركة')
                  : (_selectedCompanySlug != 'all'
                      ? 'Company: ${availableCompanies[_selectedCompanySlug] ?? _selectedCompanySlug}'
                      : 'Filter by Company'),
              leading: Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: _selectedCompanySlug != 'all'
                      ? colorScheme.primary.withValues(alpha: 0.15)
                      : colorScheme.surfaceContainerHighest,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.business_rounded,
                  size: 15,
                  color: _selectedCompanySlug != 'all'
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              children: [
                M3ActionMenu.item(
                  context: context,
                  label: strings.allCampaigns,
                  isSelected: _selectedCompanySlug == 'all',
                  onPressed: () {
                    setState(() {
                      _selectedCompanySlug = 'all';
                      _resetPagination();
                    });
                  },
                ),
                for (final comp in availableCompanies.entries)
                  M3ActionMenu.item(
                    context: context,
                    label: comp.value,
                    isSelected: _selectedCompanySlug == comp.key,
                    onPressed: () {
                      setState(() {
                        _selectedCompanySlug = comp.key;
                        _resetPagination();
                      });
                    },
                  ),
              ],
            ),
          M3ActionMenu.divider(),
          for (final entry in scopedEventsMap.entries)
            () {
              final event = entry.value;
              final count = campaignMenuCount(
                selectedCampaignId: _selectedCampaignId,
                campaignId: event.id,
                loaded: campaignInvoiceCounts[event.id] ?? 0,
              );
              final isSel = _selectedCampaignId == event.id;
              final isActive = event.isActive && !event.isExpired;

              return M3ActionMenu.item(
                context: context,
                label: event.eventName,
                subtitle: '${event.targetCompany} • ${event.retailChainName}',
                leading: Container(
                  padding: const EdgeInsets.all(5),
                  decoration: BoxDecoration(
                    color: isSel
                        ? colorScheme.primary.withValues(alpha: 0.15)
                        : (isActive
                            ? colorScheme.tertiary.withValues(alpha: 0.12)
                            : colorScheme.outline.withValues(alpha: 0.15)),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    isActive ? Icons.campaign_rounded : Icons.history_rounded,
                    size: 15,
                    color: isSel
                        ? colorScheme.primary
                        : (isActive ? colorScheme.onTertiaryFixedVariant : colorScheme.outline),
                  ),
                ),
                isSelected: isSel,
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (!isActive)
                      Container(
                        margin: const EdgeInsetsDirectional.only(end: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                        decoration: BoxDecoration(
                          color: colorScheme.outline.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          isAr ? 'منتهية' : 'Ended',
                          style: adminStyle(context, TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.outline,
                          )),
                        ),
                      ),
                    if (count != null) Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                      decoration: BoxDecoration(
                        color: isSel
                            ? colorScheme.primary.withValues(alpha: 0.18)
                            : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _countText(count, unit: isAr ? 'فاتورة' : ''),
                        style: adminStyle(context, TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: isSel ? colorScheme.primary : colorScheme.onSurfaceVariant,
                        )),
                      ),
                    ),
                  ],
                ),
                onPressed: () {
                  setState(() {
                    _selectedCampaignId = event.id;
                    _resetPagination();
                  });
                },
              );
            }(),
          M3ActionMenu.divider(),
          M3ActionMenu.item(
            context: context,
            label: isAr ? 'بحث متقدم وتصفية شاملة...' : 'Advanced Search & Dialog...',
            icon: Icons.tune_rounded,
            onPressed: () => _showCampaignSelectorDialog(
              context: context,
              colorScheme: colorScheme,
              strings: strings,
              isAr: isAr,
              eventsMap: scopedEventsMap,
              availableCompanies: availableCompanies,
              allInvoices: allInvoices,
            ),
          ),
        ],
      );
    }

    // Pre-calculate count per branch for O(1) lookups in the dropdown
    final Map<String, int> branchInvoiceCounts = {};
    for (final b in availableBranches) {
      branchInvoiceCounts[b] = 0;
    }
    if (_summaryRows case final rows?) {
      for (final r in rows) {
        final b = r.branch?.name ?? '';
        if (branchInvoiceCounts.containsKey(b)) branchInvoiceCounts[b] = branchInvoiceCounts[b]! + r.accepted;
      }
    } else {
      for (final inv in dateScopedInvoices) {
        final b = (inv['canonical_branch'] ?? '').toString().trim();
        if (b.isNotEmpty && branchInvoiceCounts.containsKey(b)) {
          branchInvoiceCounts[b] = (branchInvoiceCounts[b] ?? 0) + 1;
        }
      }
    }

    Widget buildBranchPickerWidget({bool isMobile = false}) {
      final String branchLabel;
      if (_selectedBranch == 'all') {
        branchLabel = isMobile
            ? (isAr ? 'الفروع' : (isHi ? 'शाखाएं' : 'Branches'))
            : (isAr ? 'كافة الفروع (${availableBranches.length})' : 'All Branches (${availableBranches.length})');
      } else {
        branchLabel = _selectedBranch;
      }

      final screenWidth = MediaQuery.sizeOf(context).width;
      final double branchMenuWidth = isMobile ? (screenWidth - 32).clamp(260.0, 340.0) : 320.0;

      return M3ActionMenu(
        tooltip: isAr ? 'تصفية حسب الفرع' : 'Filter by Branch',
        minWidth: branchMenuWidth,
        maxWidth: branchMenuWidth,
        maxHeight: 480.0,
        crossAxisUnconstrained: false,
        anchorBuilder: (context, controller, child) {
          return InkWell(
            onTap: () {
              if (controller.isOpen) {
                controller.close();
              } else {
                controller.open();
              }
            },
            borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 12, vertical: isMobile ? 8 : 10),
              decoration: BoxDecoration(
                color: _selectedBranch != 'all'
                    ? colorScheme.primaryContainer
                    : (_admin ? colorScheme.surface : colorScheme.surfaceContainerHighest),
                borderRadius: BorderRadius.circular(_admin ? 8 : (isMobile ? 10 : 12)),
                border: Border.all(
                  color: _selectedBranch != 'all'
                      ? colorScheme.primary
                      : (_admin ? colorScheme.outline : colorScheme.outlineVariant),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.storefront_rounded,
                    size: isMobile ? 16 : 18,
                    color: _selectedBranch != 'all' ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      branchLabel,
                      style: adminStyle(context, TextStyle(
                        fontSize: isMobile ? 11.5 : 12,
                        fontWeight: FontWeight.w600,
                        color: _selectedBranch != 'all' ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                      )),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    size: isMobile ? 16 : 18,
                    color: _selectedBranch != 'all' ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          );
        },
        children: [
          M3ActionMenu.header(
            context: context,
            title: isAr
                ? (_dateFilter != DateFilterType.all
                    ? 'الفروع المعتمدة (${_getDateFilterLabel(strings)})'
                    : 'الفروع المعتمدة')
                : (_dateFilter != DateFilterType.all
                    ? 'Campaign Branches (${_getDateFilterLabel(strings)})'
                    : 'Campaign Branches'),
            icon: Icons.store_mall_directory_rounded,
            badge: '${availableBranches.length} ${isAr ? "فرع" : "branches"}',
          ),
          M3ActionMenu.item(
            context: context,
            label: isAr ? 'كافة الفروع (${availableBranches.length})' : 'All Branches (${availableBranches.length})',
            icon: Icons.store_mall_directory_rounded,
            isSelected: _selectedBranch == 'all',
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _selectedBranch == 'all'
                    ? colorScheme.primary.withValues(alpha: 0.15)
                    : colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                _countText(dateScopedInvoices.length, fromSummary: _summaryRows?.fold<int>(0, (n, r) => n + r.accepted)),
                style: adminStyle(context, TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: _selectedBranch == 'all' ? colorScheme.primary : colorScheme.onSurfaceVariant,
                )),
              ),
            ),
            onPressed: () {
              setState(() => _selectedBranch = 'all');
              _resetPagination();
            },
          ),
          if (availableBranches.isNotEmpty) M3ActionMenu.divider(),
          for (final b in availableBranches)
            () {
              final count = branchInvoiceCounts[b] ?? 0;
              final isCurrent = _selectedBranch == b;
              return M3ActionMenu.item(
                context: context,
                label: b,
                icon: Icons.storefront_rounded,
                isSelected: isCurrent,
                trailing: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isCurrent
                        ? colorScheme.primary.withValues(alpha: 0.15)
                        : (count > 0 ? colorScheme.tertiary.withValues(alpha: 0.12) : colorScheme.surfaceContainerHighest),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _countText(count, fromSummary: count),
                    style: adminStyle(context, TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: isCurrent
                          ? colorScheme.primary
                          : (count > 0 ? colorScheme.onTertiaryFixedVariant : colorScheme.onSurfaceVariant),
                    )),
                  ),
                ),
                onPressed: () {
                  setState(() => _selectedBranch = b);
                  _resetPagination();
                },
              );
            }(),
        ],
      );
    }

    // 2.0.165: one-tap اليوم / الكل toggle next to the date menu. Stays in sync
    // with the menu: shows no selection for هذا الشهر / مخصص.
    Widget buildQuickDateToggle({bool isMobile = false}) {
      Widget lbl(String t) => Text(
            t,
            style: adminText(context, fontSize: isMobile ? 11.5 : 12, fontWeight: FontWeight.bold),
            softWrap: !_admin,
          );
      final selected = <String>{
        if (_dateFilter == DateFilterType.today) 'today',
        if (_dateFilter == DateFilterType.all) 'all',
      };
      return SegmentedButton<String>(
        key: const ValueKey('invoices_quick_date_toggle'),
        segments: [
          ButtonSegment<String>(
            value: 'today',
            label: lbl(isAr ? 'اليوم' : (isHi ? 'आज' : 'Today')),
            icon: isMobile ? null : const Icon(Icons.today_rounded, size: 16),
          ),
          ButtonSegment<String>(
            value: 'all',
            label: lbl(isAr ? 'الكل' : (isHi ? 'सभी' : 'All')),
            icon: isMobile ? null : const Icon(Icons.calendar_today_rounded, size: 16),
          ),
        ],
        selected: selected,
        emptySelectionAllowed: true,
        onSelectionChanged: (set) {
          if (set.isEmpty) return; // tapping the selected one keeps it
          setState(() {
            _dateFilter = set.first == 'all' ? DateFilterType.all : DateFilterType.today;
            _customDateRange = null;
          });
          _resetPagination();
        },
        showSelectedIcon: !isMobile,
        style: SegmentedButton.styleFrom(
          selectedBackgroundColor: colorScheme.primaryContainer,
          selectedForegroundColor: colorScheme.onPrimaryContainer,
          backgroundColor: colorScheme.surfaceContainerLow,
          foregroundColor: colorScheme.onSurfaceVariant,
          side: BorderSide(color: _admin ? colorScheme.outline : colorScheme.outlineVariant.withValues(alpha: 0.7)),
          shape: _admin ? const StadiumBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          visualDensity: VisualDensity.compact,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        ),
      );
    }

    Widget buildDatePickerWidget({bool isMobile = false}) {
      final String dateLabel = _getDateFilterLabel(strings);

      return M3ActionMenu(
        tooltip: isAr ? 'تصفية حسب التاريخ' : (isHi ? 'तिथि द्वारा फ़िल्टर करें' : 'Filter by Date'),
        anchorBuilder: (context, controller, child) {
          return InkWell(
            onTap: () {
              if (controller.isOpen) {
                controller.close();
              } else {
                controller.open();
              }
            },
            borderRadius: BorderRadius.circular(isMobile ? 10 : 12),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: isMobile ? 8 : 12, vertical: isMobile ? 8 : 10),
              decoration: BoxDecoration(
                color: _dateFilter != DateFilterType.all
                    ? colorScheme.primaryContainer
                    : (_admin ? colorScheme.surface : colorScheme.surfaceContainerHighest),
                borderRadius: BorderRadius.circular(_admin ? 8 : (isMobile ? 10 : 12)),
                border: Border.all(color: _dateFilter != DateFilterType.all
                      ? colorScheme.primary
                      : (_admin ? colorScheme.outline : colorScheme.outlineVariant)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.calendar_month_rounded,
                    size: isMobile ? 16 : 18,
                    color: _dateFilter != DateFilterType.all ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      dateLabel,
                      style: adminStyle(context, TextStyle(
                        fontSize: isMobile ? 11.5 : 12,
                        fontWeight: FontWeight.w600,
                        color: _dateFilter != DateFilterType.all ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                      )),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.arrow_drop_down_rounded,
                    size: isMobile ? 16 : 18,
                    color: _dateFilter != DateFilterType.all ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          );
        },
        children: [
          M3ActionMenu.header(
            context: context,
            title: isAr ? 'الفترة الزمنية' : (isHi ? 'समय अवधि' : 'Time Period'),
            icon: Icons.date_range_rounded,
          ),
          M3ActionMenu.item(
            context: context,
            label: strings.filterToday,
            icon: Icons.today_rounded,
            isSelected: _dateFilter == DateFilterType.today,
            onPressed: () {
              setState(() {
                _dateFilter = DateFilterType.today;
                _customDateRange = null;
              });
              _resetPagination();
            },
          ),
          M3ActionMenu.item(
            context: context,
            label: strings.filterThisMonth,
            icon: Icons.calendar_view_month_rounded,
            isSelected: _dateFilter == DateFilterType.thisMonth,
            onPressed: () {
              setState(() {
                _dateFilter = DateFilterType.thisMonth;
                _customDateRange = null;
              });
              _resetPagination();
            },
          ),
          M3ActionMenu.item(
            context: context,
            label: strings.filterCustomDate,
            icon: Icons.date_range_rounded,
            isSelected: _dateFilter == DateFilterType.custom,
            onPressed: () => _pickCustomDateRange(context),
          ),
          M3ActionMenu.divider(),
          M3ActionMenu.item(
            context: context,
            label: isAr ? 'كافة الفترات (الكل)' : (isHi ? 'सभी समय' : 'All Time'),
            icon: Icons.calendar_today_rounded,
            isSelected: _dateFilter == DateFilterType.all,
            onPressed: () {
              setState(() {
                _dateFilter = DateFilterType.all;
                _customDateRange = null;
              });
              _resetPagination();
            },
          ),
        ],
      );
    }

    Widget buildMobileActionsGroup() {
      return Container(
        height: 38,
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
        ),
        child: IntrinsicHeight(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 1. CSV Button (Icon + "CSV")
              Tooltip(
                message: strings.exportCsvBtn,
                child: InkWell(
                  onTap: () => _exportInvoicesToCsv(allInvoices, strings, all: true),
                  borderRadius: isAr
                      ? const BorderRadius.horizontal(right: Radius.circular(9))
                      : const BorderRadius.horizontal(left: Radius.circular(9)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.file_download_outlined, size: 15, color: colorScheme.primary),
                        const SizedBox(width: 3),
                        Text(
                          'CSV',
                          style: adminText(
                            context,
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            color: colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              VerticalDivider(width: 1, thickness: 1, color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
              // 2. Filter Campaigns / Festivals (Icon only)
              Tooltip(
                message: isAr ? 'تصفية الفعاليات والمهرجانات' : (isHi ? 'अभियान फ़िल्टर' : 'Filter Campaigns'),
                child: InkWell(
                  onTap: () => _showCampaignSelectorDialog(
                    context: context,
                    colorScheme: colorScheme,
                    strings: strings,
                    isAr: isAr,
                    eventsMap: scopedEventsMap,
                    availableCompanies: availableCompanies,
                    allInvoices: allInvoices,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                    child: Icon(
                      Icons.tune_rounded,
                      size: 16,
                      color: _selectedCampaignId != 'all' ? colorScheme.primary : colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              VerticalDivider(width: 1, thickness: 1, color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
              // 3. Clear Filters (Icon only)
              Tooltip(
                message: strings.clearFiltersBtn,
                child: InkWell(
                  onTap: hasActiveFilters ? _resetFilters : null,
                  borderRadius: isAr
                      ? const BorderRadius.horizontal(left: Radius.circular(9))
                      : const BorderRadius.horizontal(right: Radius.circular(9)),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 6),
                    child: Icon(
                      Icons.filter_alt_off_rounded,
                      size: 16,
                      color: hasActiveFilters ? colorScheme.error : colorScheme.outlineVariant.withValues(alpha: 0.4),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final exportCsvButton = M3ActionMenu(
      tooltip: isAr ? 'تصدير البيانات (CSV)' : 'Export CSV',
      anchorBuilder: (context, controller, child) {
        return FilledButton.tonalIcon(
          onPressed: () {
            if (controller.isOpen) {
              controller.close();
            } else {
              controller.open();
            }
          },
          icon: const Icon(Icons.file_download_outlined, size: 18),
          label: Text(strings.exportCsvBtn, style: adminStyle(context, const TextStyle(fontSize: 12))),
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: _admin ? const StadiumBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      },
      children: [
        M3ActionMenu.header(
          context: context,
          title: isAr ? 'خيارات التصدير والتقارير' : 'Export & Report Options',
          icon: Icons.download_rounded,
        ),
        M3ActionMenu.item(
          context: context,
          label: isAr ? 'تصدير جدول الفواتير (CSV)' : 'Export Invoices Table (CSV)',
          icon: Icons.table_chart_rounded,
          onPressed: () => _exportInvoicesToCsv(allInvoices, strings, all: true),
        ),
        M3ActionMenu.submenu(
          context: context,
          label: isAr ? 'تنسيقات إضافية ومتقدمة' : 'Advanced Formats',
          icon: Icons.tune_rounded,
          children: [
            M3ActionMenu.item(
              context: context,
              label: isAr ? 'ملف إكسيل شامل (Excel / CSV)' : 'Full Excel Data (.csv)',
              icon: Icons.description_rounded,
              onPressed: () => _exportInvoicesToCsv(allInvoices, strings, all: true),
            ),
            M3ActionMenu.item(
              context: context,
              label: isAr ? 'طباعة / حفظ بتنسيق PDF' : 'Print / Export PDF',
              icon: Icons.print_rounded,
              onPressed: () => _exportInvoicesToCsv(allInvoices, strings, all: true),
            ),
          ],
        ),
      ],
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobileLayout = constraints.maxWidth < 600;

        return Container(
          padding: EdgeInsets.fromLTRB(isMobileLayout ? 12 : 20, 8, isMobileLayout ? 12 : 20, 8),
          color: colorScheme.surface,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (!isMobileLayout) ...[
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      buildReceiptLookupButton(isMobile: false),
                      if (_searchController.text.isNotEmpty) ...[
                        const SizedBox(width: 8),
                        buildActiveSearchChip(),
                      ],
                      const SizedBox(width: 10),
                      buildCampaignPickerWidget(isMobile: false),
                      const SizedBox(width: 10),
                      statusFilterWidget,
                      const SizedBox(width: 10),
                      if (_portalBranch == null) ...[
                        buildBranchPickerWidget(isMobile: false),
                        const SizedBox(width: 10),
                      ],
                      buildQuickDateToggle(isMobile: false),
                      const SizedBox(width: 6),
                      buildDatePickerWidget(isMobile: false),
                      const SizedBox(width: 10),
                      exportCsvButton,
                      if (hasActiveFilters) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          tooltip: strings.clearFiltersBtn,
                          icon: Icon(Icons.filter_alt_off_rounded, color: colorScheme.error),
                          onPressed: _resetFilters,
                        ),
                      ],
                    ],
                  ),
                ),
              ] else ...[
                // Row 1: Full-Width Receipt Lookup Button
                SizedBox(
                  width: double.infinity,
                  child: buildReceiptLookupButton(isMobile: true),
                ),
                if (_searchController.text.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: isAr ? Alignment.centerRight : Alignment.centerLeft,
                    child: buildActiveSearchChip(),
                  ),
                ],
                const SizedBox(height: 8),

                // Row 2: Full-Width Segmented Status Controls
                SizedBox(
                  width: double.infinity,
                  child: statusFilterWidget,
                ),
                const SizedBox(height: 8),

                // Row 3: All-In-One Unified Mobile Row (الفعاليات + الفروع)
                Row(
                  children: [
                    Expanded(child: buildCampaignPickerWidget(isMobile: true)),
                    if (_portalBranch == null) ...[
                      const SizedBox(width: 6),
                      Expanded(child: buildBranchPickerWidget(isMobile: true)),
                    ],
                  ],
                ),
                const SizedBox(height: 8),

                // 2.0.165: quick اليوم / الكل toggle on its own row (fits 360px).
                SizedBox(
                  width: double.infinity,
                  child: buildQuickDateToggle(isMobile: true),
                ),
                const SizedBox(height: 8),
                // Row 4: (التاريخ + مجموعة أزرار الإجراءات CSV/فلترة/مسح)
                Row(
                  children: [
                    Expanded(child: buildDatePickerWidget(isMobile: true)),
                    const SizedBox(width: 6),
                    buildMobileActionsGroup(),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Future<void> _showCampaignSelectorDialog({
    required BuildContext context,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required Map<String, EventModel> eventsMap,
    required Map<String, String> availableCompanies,
    required List<Map<String, dynamic>> allInvoices,
  }) async {
    final searchModalController = TextEditingController();
    String filterStatus = 'active';
    String filterCompany = 'all';

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            final allCount = campaignMenuCount(selectedCampaignId: _selectedCampaignId, loaded: allInvoices.length);
            final query = searchModalController.text.trim().toLowerCase();

            final filteredEvents = eventsMap.values.where((event) {
              if (filterStatus == 'active' && (!event.isActive || event.isExpired)) return false;
              if (filterStatus == 'expired' && !event.isExpired) return false;

              if (filterCompany != 'all') {
                final slug = event.companySlug.toLowerCase();
                final name = event.targetCompany.toLowerCase();
                if (slug != filterCompany.toLowerCase() && name != filterCompany.toLowerCase()) {
                  return false;
                }
              }

              if (query.isNotEmpty) {
                final name = event.eventName.toLowerCase();
                final comp = event.targetCompany.toLowerCase();
                final store = event.retailChainName.toLowerCase();
                final branches = event.branchNames.join(' ').toLowerCase();
                if (!name.contains(query) &&
                    !comp.contains(query) &&
                    !store.contains(query) &&
                    !branches.contains(query)) {
                  return false;
                }
              }
              return true;
            }).toList();

            return Container(
              height: MediaQuery.of(context).size.height * 0.85,
              decoration: BoxDecoration(
                color: colorScheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                children: [
                  const SizedBox(height: 12),
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: colorScheme.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 12),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(Icons.campaign_rounded, color: colorScheme.onPrimaryContainer, size: 24),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isAr ? 'اختيار وتصفية الفعاليات والمهرجانات' : 'Select Campaign & Festival',
                                style: adminStyle(context, const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                              ),
                              Text(
                                isAr
                                    ? 'استعراض والبحث في كافة الفعاليات (${eventsMap.length} فعالية مسجلة)'
                                    : 'Browse and search across ${eventsMap.length} registered events',
                                style: adminStyle(context, TextStyle(fontSize: 11.5, color: colorScheme.onSurfaceVariant)),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          icon: const Icon(Icons.close_rounded, size: 20),
                          onPressed: () => Navigator.of(modalContext).pop(),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: TextField(
                      controller: searchModalController,
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        hintText: isAr
                            ? 'ابحث باسم الفعالية، المهرجان، الشركة الراعية، أو الفرع...'
                            : 'Search by festival, campaign, company or branch...',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: searchModalController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded, size: 18),
                                onPressed: () => setModalState(() => searchModalController.clear()),
                              )
                            : null,
                        filled: true,
                        fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: BorderSide(color: colorScheme.outlineVariant),
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 10),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20.0),
                    child: SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          ChoiceChip(
                            label: Text(isAr ? 'كافة الفعاليات (${eventsMap.length})' : 'All (${eventsMap.length})'),
                            selected: filterStatus == 'all' && filterCompany == 'all',
                            onSelected: (_) => setModalState(() {
                              filterStatus = 'all';
                              filterCompany = 'all';
                            }),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            avatar: Icon(Icons.check_circle_rounded, size: 15, color: colorScheme.tertiary),
                            label: Text(isAr ? 'النشطة حالياً' : 'Active Now'),
                            selected: filterStatus == 'active',
                            onSelected: (_) => setModalState(() => filterStatus = filterStatus == 'active' ? 'all' : 'active'),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            avatar: Icon(Icons.history_rounded, size: 15, color: colorScheme.outline),
                            label: Text(isAr ? 'المنتهية' : 'Ended'),
                            selected: filterStatus == 'expired',
                            onSelected: (_) => setModalState(() => filterStatus = filterStatus == 'expired' ? 'all' : 'expired'),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                          ),
                          if (availableCompanies.length > 1) ...[
                            const SizedBox(width: 8),
                            for (final comp in availableCompanies.entries) ...[
                              Padding(
                                padding: const EdgeInsetsDirectional.only(end: 8),
                                child: ChoiceChip(
                                  label: Text(comp.value),
                                  selected: filterCompany == comp.key,
                                  onSelected: (_) => setModalState(() => filterCompany = filterCompany == comp.key ? 'all' : comp.key),
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                ),
                              ),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 12),
                  const Divider(height: 1),

                  ListTile(
                    leading: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: _selectedCampaignId == 'all' ? colorScheme.primary : colorScheme.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.select_all_rounded,
                        color: _selectedCampaignId == 'all' ? colorScheme.onPrimary : colorScheme.onSurfaceVariant,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      isAr ? 'كافة الحملات والفعاليات (عرض شامل لكافة الفواتير)' : 'All Campaigns & Festivals',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: _selectedCampaignId == 'all' ? colorScheme.primary : null,
                      ),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'عرض جميع الفواتير المسجلة عبر كافة المهرجانات${allCount == null ? '' : ' (${_countText(allCount, unit: 'فاتورة')})'}'
                          : 'Show all receipts across all events${allCount == null ? '' : ' (${_countText(allCount, unit: 'receipts')})'}',
                      style: adminStyle(context, const TextStyle(fontSize: 11)),
                    ),
                    trailing: _selectedCampaignId == 'all'
                        ? Icon(Icons.check_circle_rounded, color: colorScheme.primary)
                        : null,
                    onTap: () {
                      setState(() {
                        _selectedCampaignId = 'all';
                        _resetPagination();
                      });
                      Navigator.of(modalContext).pop();
                    },
                  ),
                  const Divider(height: 1),

                  Expanded(
                    child: filteredEvents.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.search_off_rounded, size: 44, color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5)),
                                const SizedBox(height: 8),
                                Text(
                                  isAr ? 'لم يتم العثور على فعاليات مطابقة للبحث' : 'No matching campaigns found',
                                  style: TextStyle(color: colorScheme.onSurfaceVariant),
                                ),
                              ],
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            itemCount: filteredEvents.length,
                            separatorBuilder: (context, index) => const SizedBox(height: 10),
                            itemBuilder: (context, index) {
                              final event = filteredEvents[index];
                              final isSelected = _selectedCampaignId == event.id;
                              final count = campaignMenuCount(
                                selectedCampaignId: _selectedCampaignId,
                                campaignId: event.id,
                                loaded: allInvoices.where((inv) => inv['campaignId'] == event.id).length,
                              );
                              final isActive = event.isActive && !event.isExpired;

                              String gameTypeLabel = isAr ? 'عجلة الحظ' : 'Wheel';
                              IconData gameIcon = Icons.stars_rounded;
                              if (event.gameType == 'scratch') {
                                gameTypeLabel = isAr ? 'كرت الخربشة' : 'Scratch Card';
                                gameIcon = Icons.style_rounded;
                              } else if (event.gameType == 'directGift' || event.gameType == 'direct_gift') {
                                gameTypeLabel = isAr ? 'هدية فورية' : 'Direct Gift';
                                gameIcon = Icons.card_giftcard_rounded;
                              } else if (event.gameType == 'chooseGift') {
                                gameTypeLabel = isAr ? 'اختر هديتك' : 'Choose Gift';
                                gameIcon = Icons.grid_view_rounded;
                              }

                              return InkWell(
                                onTap: () {
                                  setState(() {
                                    _selectedCampaignId = event.id;
                                    _resetPagination();
                                  });
                                  Navigator.of(modalContext).pop();
                                },
                                borderRadius: BorderRadius.circular(16),
                                child: Container(
                                  padding: const EdgeInsets.all(14),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? colorScheme.primaryContainer.withValues(alpha: 0.4)
                                        : colorScheme.surface,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color: isSelected
                                          ? colorScheme.primary
                                          : colorScheme.outlineVariant.withValues(alpha: 0.6),
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          color: isSelected
                                              ? colorScheme.primary
                                              : colorScheme.secondaryContainer,
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Center(
                                          child: Icon(
                                            gameIcon,
                                            color: isSelected
                                              ? colorScheme.onPrimary
                                              : colorScheme.onSecondaryContainer,
                                            size: 22,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              children: [
                                                Expanded(
                                                  child: Text(
                                                    event.eventName,
                                                    style: adminStyle(context, TextStyle(
                                                      fontSize: 14,
                                                      fontWeight: FontWeight.bold,
                                                      color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                                                    )),
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: isActive ? colorScheme.tertiaryContainer : colorScheme.surfaceContainerLow,
                                                    borderRadius: BorderRadius.circular(8),
                                                    border: Border.all(
                                                      color: isActive ? colorScheme.tertiaryFixedDim : colorScheme.outlineVariant,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Container(
                                                        width: 6,
                                                        height: 6,
                                                        decoration: BoxDecoration(
                                                          color: isActive ? colorScheme.onTertiaryFixedVariant : colorScheme.outline,
                                                          shape: BoxShape.circle,
                                                        ),
                                                      ),
                                                      const SizedBox(width: 4),
                                                      Text(
                                                        isActive ? (isAr ? 'نشطة' : 'Active') : (isAr ? 'منتهية' : 'Ended'),
                                                        style: adminStyle(context, TextStyle(
                                                          fontSize: 10,
                                                          fontWeight: FontWeight.bold,
                                                          color: isActive ? colorScheme.onTertiaryContainer : colorScheme.onSurfaceVariant,
                                                        )),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Icon(Icons.business_rounded, size: 13, color: colorScheme.onSurfaceVariant),
                                                const SizedBox(width: 4),
                                                Text(
                                                  event.targetCompany,
                                                  style: adminStyle(context, TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: colorScheme.onSurfaceVariant,
                                                  )),
                                                ),
                                                if (event.retailChainName.isNotEmpty) ...[
                                                  Text(' • ', style: TextStyle(color: colorScheme.onSurfaceVariant)),
                                                  Icon(Icons.storefront_rounded, size: 13, color: colorScheme.onSurfaceVariant),
                                                  const SizedBox(width: 2),
                                                  Flexible(
                                                    child: Text(
                                                      event.retailChainName,
                                                      style: adminStyle(context, TextStyle(fontSize: 11, color: colorScheme.onSurfaceVariant)),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ],
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            Wrap(
                                              spacing: 6,
                                              runSpacing: 4,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: colorScheme.surfaceContainerHighest,
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      Icon(gameIcon, size: 12, color: colorScheme.primary),
                                                      const SizedBox(width: 4),
                                                      Text(gameTypeLabel, style: adminStyle(context, const TextStyle(fontSize: 10, fontWeight: FontWeight.bold))),
                                                    ],
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: colorScheme.surfaceContainerHighest,
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    '${isAr ? "الحد الأدنى:" : "Min spend:"} ${event.minimumSpend.toStringAsFixed(0)}',
                                                    style: adminStyle(context, const TextStyle(fontSize: 10, fontWeight: FontWeight.w600)),
                                                  ),
                                                ),
                                                if (count != null) Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                                  decoration: BoxDecoration(
                                                    color: isSelected ? colorScheme.primary : colorScheme.secondaryContainer,
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    _countText(count, unit: isAr ? 'فاتورة' : 'receipts'),
                                                    style: adminStyle(context, TextStyle(
                                                      fontSize: 10,
                                                      fontWeight: FontWeight.bold,
                                                      color: isSelected ? colorScheme.onPrimary : colorScheme.onSecondaryContainer,
                                                    )),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (isSelected) ...[
                                        const SizedBox(width: 8),
                                        Icon(Icons.check_circle_rounded, color: colorScheme.primary, size: 22),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openReceiptLookupDialog({
    required BuildContext context,
    required bool isAr,
    required AppStrings strings,
    required List<Map<String, dynamic>> allInvoices,
    required Map<String, EventModel> eventsMap,
  }) async {
    final transController = TextEditingController();
    final posController = TextEditingController();
    final colorScheme = adminColors(context);

    // TAG-235: receipts the server found for the number typed when asked.
    var foundOnServer = const <QueryDocumentSnapshot>[];
    var askedFor = '';
    var asking = false;
    var askFailed = false;

    // The number may be on any receipt, not only the newest.
    if (_totalsFrom != _TotalsFrom.receipts) setState(() => _wantWhole.add(_lastStreamsKey!));

    await showDialog(
      context: context,
      builder: (dialogCtx) {
        return ListenableBuilder(
          listenable: _listMoved,
          builder: (_, _) => StatefulBuilder(
          builder: (context, setDialogState) {
            final transRaw = transController.text.trim().toEnglishDigits();
            final posRaw = posController.text.trim().toEnglishDigits();

            // Auto-parse if user typed or pasted the full barcode e.g. 263/2/243/021026
            String effectiveTrans = transRaw;
            String effectivePos = posRaw;
            if (transRaw.contains('/')) {
              final parts = transRaw.split('/');
              effectiveTrans = parts[0].trim();
              if (parts.length > 1 && effectivePos.isEmpty) {
                effectivePos = parts[1].trim();
              }
            }

            final List<Map<String, dynamic>> matchingInvoices;
            if (effectiveTrans.isEmpty && effectivePos.isEmpty) {
              matchingInvoices = [];
            } else {
              // The list may have grown since this window was opened.
              matchingInvoices = (_cachedAllInvoices ?? allInvoices).where((inv) {
                final receiptNum = (inv['receipt_number'] ?? '').toString();
                final docId = (inv['id'] ?? '').toString();
                final segments = receiptNum.split(RegExp(r'[/\\-_ ]+'));

                bool transMatches = false;
                if (effectiveTrans.isNotEmpty) {
                  if (segments.isNotEmpty && segments[0] == effectiveTrans) {
                    transMatches = true;
                  } else if (segments.contains(effectiveTrans)) {
                    transMatches = true;
                  } else if (receiptNum.contains(effectiveTrans) || docId.contains(effectiveTrans)) {
                    transMatches = true;
                  }
                } else {
                  transMatches = true;
                }

                bool posMatches = false;
                if (effectivePos.isNotEmpty) {
                  if (segments.length > 1 && segments[1] == effectivePos) {
                    posMatches = true;
                  } else if (receiptNum.contains('/$effectivePos/') || receiptNum.contains('-$effectivePos-')) {
                    posMatches = true;
                  }
                } else {
                  posMatches = true;
                }

                return transMatches && posMatches;
              }).toList();
            }

            final number = '$effectiveTrans/$effectivePos';
            if (askedFor == number) {
              final listed = matchingInvoices.map((inv) => inv['id']).toSet();
              for (final doc in foundOnServer) {
                if (!listed.add(doc.id)) continue;
                final data = doc.data() as Map<String, dynamic>;
                final ts = data['timestamp'];
                final date = ts is Timestamp ? ts.toDate() : null;
                matchingInvoices.add({
                  'id': doc.id,
                  ...data,
                  'date': date,
                  'formattedDate': date == null ? 'N/A' : DateFormat('yyyy-MM-dd hh:mm a').format(date),
                  'eventName': eventsMap[data['campaignId']?.toString()]?.eventName ?? (data['campaignName'] ?? '').toString(),
                });
              }
            }

            Future<void> askServer() async {
              setDialogState(() {
                asking = true;
                askFailed = false;
              });
              var docs = const <QueryDocumentSnapshot>[];
              var failed = false;
              try {
                docs = await _findByNumber(effectiveTrans, effectivePos);
              } catch (e) {
                debugPrint('Receipt number lookup failed: $e');
                failed = true;
              }
              if (!dialogCtx.mounted) return;
              setDialogState(() {
                asking = false;
                askFailed = failed;
                foundOnServer = docs;
                askedFor = failed ? '' : number;
              });
            }

            final narrow = MediaQuery.sizeOf(context).width < 600;
            return Dialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              backgroundColor: colorScheme.surfaceContainer,
              insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 580, maxHeight: 680),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Header
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.receipt_long_rounded, color: colorScheme.primary, size: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr ? 'البحث المفصل عن الفاتورة' : 'Detailed Receipt Search',
                                  style: adminText(
                                    context,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  isAr
                                      ? 'أدخل رقم الحركة (Trans) ورقم الكاشير (PoS) المطبوعين بالفاتورة'
                                      : 'Enter Trans and PoS numbers printed on the receipt',
                                  style: adminStyle(context, TextStyle(
                                    fontSize: 11.5,
                                    color: colorScheme.onSurfaceVariant,
                                  )),
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () => Navigator.of(dialogCtx).pop(),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      // Visual Receipt Diagram Box
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                        ),
                        child: Column(
                          children: [
                            // On a phone the name goes under the question (TAG-384).
                            SizedBox(
                              width: double.infinity,
                              child: Wrap(
                                alignment: WrapAlignment.spaceBetween,
                                crossAxisAlignment: WrapCrossAlignment.center,
                                spacing: 8,
                                children: [
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.info_outline_rounded, size: 14, color: colorScheme.primary),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          isAr ? 'أين تجد هذه الأرقام في الفاتورة الورقية؟' : 'Where to find them on receipt:',
                                          style: adminStyle(context, TextStyle(
                                            fontSize: 11,
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.primary,
                                          )),
                                        ),
                                      ),
                                    ],
                                  ),
                                  Text(
                                    'Fathalla / Retail POS',
                                    style: adminStyle(context, TextStyle(fontSize: 10, color: colorScheme.outline)),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Directionality(
                              textDirection: TextDirection.ltr,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.04),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  narrow
                                      ? 'Trans: [263]   PoS: [2]\nStore: [243]   Date: 02/10/26\nBarcode: [263/2/243/021026]'
                                      : 'Trans: [263]   PoS: [2]   Store: [243]   Date: 02/10/26\nBarcode: [ 263 / 2 / 243 / 021026 ]',
                                  textAlign: TextAlign.center,
                                  style: adminStyle(context, TextStyle(
                                    fontFamily: 'monospace',
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                    letterSpacing: 0.5,
                                  )),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Form Inputs Row
                      Row(
                        children: [
                          Expanded(
                            flex: narrow ? 1 : 3,
                            child: TextField(
                              controller: transController,
                              autofocus: true,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.left,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                const ArabicToEnglishDigitsFormatter.digitsOnly(),
                              ],
                              onChanged: (_) => setDialogState(() {}),
                              decoration: InputDecoration(
                                labelText: narrow
                                    ? (isAr ? 'رقم الحركة' : 'Trans')
                                    : (isAr ? 'رقم الحركة (Trans #)' : 'Trans Number'),
                                hintText: 'مثال: 263',
                                prefixIcon: const Icon(Icons.tag_rounded, size: 18),
                                isDense: true,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            flex: narrow ? 1 : 2,
                            child: TextField(
                              controller: posController,
                              textDirection: TextDirection.ltr,
                              textAlign: TextAlign.left,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                const ArabicToEnglishDigitsFormatter.digitsOnly(),
                              ],
                              onChanged: (_) => setDialogState(() {}),
                              decoration: InputDecoration(
                                labelText: narrow
                                    ? (isAr ? 'الكاشير' : 'PoS')
                                    : (isAr ? 'الكاشير (PoS #)' : 'PoS Number'),
                                hintText: 'مثال: 2',
                                prefixIcon: const Icon(Icons.point_of_sale_rounded, size: 18),
                                isDense: true,
                                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),

                      if (_isAdminView && effectiveTrans.isNotEmpty && askedFor != number) ...[
                        FilledButton.tonalIcon(
                          onPressed: asking ? null : askServer,
                          icon: asking
                              ? const SizedBox.square(
                                  dimension: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.travel_explore_rounded),
                          label: Text(
                            askFailed
                                ? (isAr ? 'السيرفر ما ردش، حاول تاني' : 'No answer from the server, try again')
                                : (isAr ? 'دوّر في كل الأيام' : 'Search all days'),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],

                      // Live Results Section
                      Expanded(
                        child: effectiveTrans.isEmpty && effectivePos.isEmpty
                            ? Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.search_rounded, size: 40, color: colorScheme.outlineVariant),
                                    const SizedBox(height: 8),
                                    Text(
                                      isAr
                                          ? 'اكتب رقم الحركة (Trans) للبحث التلقائي في أجزاء من الثانية'
                                          : 'Type Trans number to instantly search matching invoices',
                                      style: adminStyle(context, TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
                                    ),
                                  ],
                                ),
                              )
                            : matchingInvoices.isEmpty
                                ? Center(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.search_off_rounded, size: 40, color: colorScheme.secondary),
                                        const SizedBox(height: 8),
                                        Text(
                                          _partialList
                                              ? (isAr
                                                  ? 'مش في الفواتير اللي ظهرت لحد دلوقتي. الباقي لسه بيتحمّل، والنتيجة هتظهر لوحدها.'
                                                  : 'Not in the receipts listed so far. The rest is still loading, the result will show by itself.')
                                              : isAr
                                              ? 'لم يتم العثور على فاتورة برقم حركة ($effectiveTrans)${effectivePos.isNotEmpty ? " وكاشير ($effectivePos)" : ""}'
                                              : 'No receipt found matching Trans ($effectiveTrans)',
                                          style: adminStyle(context, TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: colorScheme.onSurface)),
                                        ),
                                      ],
                                    ),
                                  )
                                : ListView.separated(
                                    itemCount: matchingInvoices.length,
                                    separatorBuilder: (context, index) => const SizedBox(height: 8),
                                    itemBuilder: (context, index) {
                                      final inv = matchingInvoices[index];
                                      final docId = inv['id'] as String;
                                      final receiptNum = inv['receipt_number']?.toString() ?? 'N/A';
                                      final branch = inv['canonical_branch']?.toString() ?? inv['branch_detected']?.toString() ?? '';
                                      final dateStr = inv['formattedDate']?.toString() ?? '';
                                      final campaignId = inv['campaignId']?.toString() ?? '';
                                      final event = eventsMap[campaignId];
                                      final eventTitle = event?.eventName ?? inv['eventName']?.toString() ?? '';
                                      final totalValue = (inv['target_company_total'] ?? inv['total_value'] ?? 0);
                                      final chances = (inv['chances_earned'] ?? 1) as int;
                                      final isValid = inv['is_valid'] == true || inv['status'] == 'accepted' || inv['isValid'] == true;

                                      return Container(
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: colorScheme.surface,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(
                                            color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: [
                                                Flexible(
                                                  child: Directionality(
                                                    textDirection: TextDirection.ltr,
                                                    child: Text(
                                                      '#$receiptNum',
                                                      style: adminStyle(context, const TextStyle(
                                                        fontSize: 14,
                                                        fontWeight: FontWeight.bold,
                                                        letterSpacing: 0.5,
                                                      )),
                                                      overflow: TextOverflow.ellipsis,
                                                    ),
                                                  ),
                                                ),
                                                Container(
                                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color: isValid
                                                        ? colorScheme.tertiary.withValues(alpha: 0.12)
                                                        : colorScheme.error.withValues(alpha: 0.12),
                                                    borderRadius: BorderRadius.circular(6),
                                                  ),
                                                  child: Text(
                                                    isValid
                                                        ? (isAr ? 'مقبولة ($chances كارت)' : 'Accepted ($chances cards)')
                                                        : (isAr ? 'مرفوضة' : 'Rejected'),
                                                    style: adminStyle(context, TextStyle(
                                                      fontSize: 11,
                                                      fontWeight: FontWeight.bold,
                                                      color: isValid ? colorScheme.onTertiaryFixedVariant : colorScheme.onErrorContainer,
                                                    )),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 6),
                                            Row(
                                              children: [
                                                Icon(Icons.storefront_rounded, size: 14, color: colorScheme.onSurfaceVariant),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    branch.isNotEmpty ? branch : (isAr ? 'غير محدد' : 'Unknown'),
                                                    style: adminStyle(context, TextStyle(fontSize: 11.5, color: colorScheme.onSurfaceVariant)),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                                Column(
                                                  crossAxisAlignment: CrossAxisAlignment.end,
                                                  children: [
                                                    Text(
                                                      '$totalValue ج.م',
                                                      style: adminStyle(context, TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: colorScheme.primary)),
                                                    ),
                                                    if (inv['total_value'] is num &&
                                                        inv['target_company_total'] is num &&
                                                        ((inv['total_value'] as num) - (inv['target_company_total'] as num)).abs() > 0.49)
                                                      Text(
                                                        isAr ? 'صافي الفاتورة ${inv['total_value']}' : 'Invoice net ${inv['total_value']}',
                                                        style: adminStyle(context, TextStyle(fontSize: 9, color: colorScheme.outline)),
                                                      ),
                                                  ],
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 4),
                                            Row(
                                              children: [
                                                Icon(Icons.event_note_rounded, size: 14, color: colorScheme.outline),
                                                const SizedBox(width: 4),
                                                Expanded(
                                                  child: Text(
                                                    '$eventTitle • $dateStr',
                                                    style: adminStyle(context, TextStyle(fontSize: 10.5, color: colorScheme.outline)),
                                                    overflow: TextOverflow.ellipsis,
                                                  ),
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 8),
                                            SizedBox(
                                              width: double.infinity,
                                              child: FilledButton.icon(
                                                style: FilledButton.styleFrom(
                                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                                ),
                                                icon: const Icon(Icons.open_in_new_rounded, size: 16),
                                                label: Text(
                                                  isAr ? 'فتح وفحص الفاتورة فوراً (0ms)' : 'Open & Inspect Receipt',
                                                  style: adminText(context, fontWeight: FontWeight.bold, fontSize: 12),
                                                ),
                                                onPressed: () {
                                                  Navigator.of(dialogCtx).pop();
                                                  setState(() {
                                                    if (campaignId.isNotEmpty && _selectedCampaignId != campaignId) {
                                                      _selectedCampaignId = campaignId;
                                                    }
                                                    _selectedDocId = docId;
                                                    _searchController.text = receiptNum;
                                                    for (final doc in foundOnServer) {
                                                      if (doc.id == docId) _openFoundReceipt(doc);
                                                    }
                                                    _resetPagination();
                                                  });
                                                  ScaffoldMessenger.of(context).showSnackBar(
                                                    SnackBar(
                                                      content: Row(
                                                        children: [
                                                          Icon(Icons.check_circle_rounded, color: colorScheme.tertiaryFixedDim),
                                                          const SizedBox(width: 8),
                                                          Text(
                                                            isAr
                                                                ? 'تم فتح الفاتورة #$receiptNum بنجاح'
                                                                : 'Receipt #$receiptNum opened successfully',
                                                            style: adminText(context, fontWeight: FontWeight.bold),
                                                          ),
                                                        ],
                                                      ),
                                                      duration: const Duration(seconds: 2),
                                                      behavior: SnackBarBehavior.floating,
                                                    ),
                                                  );
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    },
                                  ),
                      ),
                      const SizedBox(height: 12),

                      // Bottom actions
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          TextButton(
                            onPressed: () => Navigator.of(dialogCtx).pop(),
                            child: Text(isAr ? 'إغلاق' : 'Close'),
                          ),
                          if (matchingInvoices.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            FilledButton.tonal(
                              onPressed: () {
                                Navigator.of(dialogCtx).pop();
                                setState(() {
                                  _searchController.text = effectiveTrans;
                                  _resetPagination();
                                });
                              },
                              child: Text(
                                isAr
                                    ? 'تطبيق كفلتر (${matchingInvoices.length} نتيجة)'
                                    : 'Apply Filter (${matchingInvoices.length})',
                                style: adminText(context, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
          ),
        );
      },
    );
  }

  String _getDateFilterLabel(AppStrings strings) {
    final isAr = ref.isArabic;
    final isHi = ref.isHindi;
    switch (_dateFilter) {
      case DateFilterType.all:
        return isAr ? 'كافة الفترات' : (isHi ? 'सभी समय' : 'All Time');
      case DateFilterType.today:
        return strings.filterToday;
      case DateFilterType.thisMonth:
        return strings.filterThisMonth;
      case DateFilterType.custom:
        if (_customDateRange != null) {
          final fmt = DateFormat('MM/dd');
          return '${fmt.format(_customDateRange!.start)} - ${fmt.format(_customDateRange!.end)}';
        }
        return strings.filterCustomDate;
    }
  }

  Widget _buildEmptyState(AppStrings strings, ColorScheme colorScheme) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.3),
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.receipt_long_outlined, size: 44, color: colorScheme.primary),
            ),
            const SizedBox(height: 12),
            Text(
              strings.noMatchingInvoices,
              style: adminStyle(context, const TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              strings.invoicesAuditSubtitle,
              style: adminStyle(context, TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _resetFilters,
              icon: const Icon(Icons.filter_alt_off_rounded, size: 16),
              label: Text(strings.clearFiltersBtn, style: adminStyle(context, const TextStyle(fontSize: 12))),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Branch Invoices Distribution & Analytics Chart (البيان الإحصائي لتوزيع فواتير الفروع)
  // Dynamic visual reporting by date filter, branch ranking, and interactive fl_chart
  // ---------------------------------------------------------------------------

  Widget _buildBranchInvoicesChartCard({
    required List<Map<String, dynamic>> allInvoices,
    required List<String> canonicalBranches,
    required String Function(String name) shownBranch,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required CountryCurrency activeCountry,
    required bool isAr,
    required bool isMobile,
  }) {
    if (canonicalBranches.isEmpty && allInvoices.isEmpty) {
      return const SizedBox.shrink();
    }

    // 1. Filter invoices strictly by campaign, company, date, and status (ignoring _selectedBranch for the chart)
    final periodInvoices = allInvoices.where((inv) {
      if (_selectedCampaignId != 'all' && inv['campaignId'] != _selectedCampaignId) return false;
      if (_selectedCompanySlug != 'all') {
        final slug = (inv['companySlug'] ?? '').toString().toLowerCase();
        final target = (inv['targetCompany'] ?? '').toString().toLowerCase();
        if (slug != _selectedCompanySlug.toLowerCase() && !target.contains(_selectedCompanySlug.toLowerCase())) {
          return false;
        }
      }
      if (!_passesDateFilter(inv['date'] as DateTime?)) return false;

      final bool isExplicitlyValid = inv['is_valid'] == true || inv['status'] == 'accepted' || inv['isValid'] == true;
      final bool isExplicitlyRejected = inv['is_valid'] == false || inv['status'] == 'rejected' || inv['isValid'] == false || ((inv['unfulfilled_conditions'] as List?)?.isNotEmpty ?? false);
      final bool isValid = isExplicitlyValid || (!isExplicitlyRejected && ((inv['unfulfilled_conditions'] as List?)?.isEmpty ?? true));
      if (_statusFilter == 'accepted' && !isValid) return false;
      if (_statusFilter == 'rejected' && isValid) return false;

      return true;
    }).toList();

    final rows = _summaryRows;
    final totalPeriodInvoices = rows?.fold<int>(0, (n, r) => n + r.accepted) ?? periodInvoices.length;

    // 2. Aggregate per canonical branch
    final Map<String, int> branchInvoiceCounts = {};
    final Map<String, double> branchSalesMap = {};
    final Map<String, int> branchItemsMap = {};

    for (final b in canonicalBranches) {
      branchInvoiceCounts[b] = 0;
      branchSalesMap[b] = 0.0;
      branchItemsMap[b] = 0;
    }

    for (final r in rows ?? const <DailySummaryRow>[]) {
      if (r.accepted == 0) continue;
      final b = shownBranch(r.branch?.name ?? '');
      branchInvoiceCounts[b] = (branchInvoiceCounts[b] ?? 0) + r.accepted;
      branchSalesMap[b] = (branchSalesMap[b] ?? 0.0) + r.sales;
      branchItemsMap[b] = (branchItemsMap[b] ?? 0) + r.units;
    }
    for (final inv in rows == null ? periodInvoices : const <Map<String, dynamic>>[]) {
      final b = shownBranch((inv['canonical_branch'] ?? '').toString().trim());
      if (b.isNotEmpty) {
        branchInvoiceCounts[b] = (branchInvoiceCounts[b] ?? 0) + 1;
        final total = (inv['target_company_total'] ?? inv['total_value'] ?? 0);
        if (total is num) {
          branchSalesMap[b] = (branchSalesMap[b] ?? 0.0) + total.toDouble();
        }
        final products = (inv['extracted_products'] as List?) ?? [];
        for (final p in products) {
          if (p is Map) {
            final qty = p['quantity'];
            branchItemsMap[b] = (branchItemsMap[b] ?? 0) + (qty is num ? qty.toInt() : 1);
          }
        }
      }
    }

    // Build branch stats
    final List<_BranchStat> branchStats = [];
    for (final entry in branchInvoiceCounts.entries) {
      final count = entry.value;
      final sales = branchSalesMap[entry.key] ?? 0.0;
      final items = branchItemsMap[entry.key] ?? 0;
      final pct = totalPeriodInvoices > 0 ? (count / totalPeriodInvoices) * 100 : 0.0;
      branchStats.add(_BranchStat(
        branchName: entry.key,
        invoicesCount: count,
        promoSales: sales,
        extractedItems: items,
        percentage: pct,
      ));
    }

    // Sort descending by invoices count
    branchStats.sort((a, b) {
      final cmp = b.invoicesCount.compareTo(a.invoicesCount);
      if (cmp != 0) return cmp;
      return b.promoSales.compareTo(a.promoSales);
    });

    // The row of the uncertain receipts is not a branch.
    final noBranch = _normalizeBranchName('', const [], isAr);
    final activeBranchesCount =
        branchStats.where((b) => b.invoicesCount > 0 && b.branchName != noBranch).length;
    final maxInvoices = branchStats.isNotEmpty ? branchStats.first.invoicesCount : 0;
    final currency = activeCountry.currencySymbol;
    final dateFilterLabel = _getDateFilterLabel(strings);

    return Container(
      margin: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 20,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(_admin ? 24 : 20),
        border: _admin
            ? null
            : Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.5),
              ),
        boxShadow: _admin ? null : [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header Bar
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: isMobile
                ? Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Row 1: Icon + Title ("توزيع فواتير الفروع") + Subtitle
                      Row(
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: colorScheme.primaryContainer,
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(
                              Icons.bar_chart_rounded,
                              color: colorScheme.primary,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isAr ? 'توزيع فواتير الفروع' : strings.branchInvoicesChartTitle,
                                  style: adminText(
                                    context,
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: colorScheme.onSurface,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text(
                                  isAr
                                      ? 'إجمالي الفروع النشطة: $activeBranchesCount من أصل ${canonicalBranches.length} فرع معتمد'
                                      : 'Active Branches: $activeBranchesCount of ${canonicalBranches.length} canonical branches',
                                  style: adminText(
                                    context,
                                    fontSize: 10.5,
                                    color: colorScheme.onSurfaceVariant,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (_selectedBranch != 'all')
                            ActionChip(
                              avatar: Icon(Icons.check_circle_rounded, size: 14, color: colorScheme.primary),
                              label: Text(
                                '$_selectedBranch ✕',
                                style: adminText(
                                  context,
                                  fontSize: 11,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                              ),
                              backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.3),
                              side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.4)),
                              onPressed: () {
                                setState(() {
                                  _selectedBranch = 'all';
                                  _resetPagination();
                                });
                              },
                              tooltip: strings.showAllBranchesBtn,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      // Row 2: Dynamic Period Badge + View Mode Switcher + Collapse Button (كلهم في نفس الصف في الموبايل)
                      Row(
                        children: [
                          // Dynamic Period Badge (نطاق التاريخ • 111 فاتورة)
                          Expanded(
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: colorScheme.primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: colorScheme.primary.withValues(alpha: 0.25),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.event_note_rounded,
                                    size: 13,
                                    color: colorScheme.primary,
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      '$dateFilterLabel • $totalPeriodInvoices ${isAr ? "فاتورة" : "Invoices"}',
                                      style: adminText(
                                        context,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.primary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),

                          // View Mode Switcher: Ranked Bars vs BarChart
                          Container(
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(8),
                            ),
                            padding: const EdgeInsets.all(2),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                _buildChartModeOption(
                                  icon: Icons.view_headline_rounded,
                                  isSelected: _branchChartViewMode == 0,
                                  tooltip: isAr ? 'أشرطة الحصص والتفوق' : 'Ranked Share Bars',
                                  colorScheme: colorScheme,
                                  onTap: () => setState(() => _branchChartViewMode = 0),
                                ),
                                _buildChartModeOption(
                                  icon: Icons.bar_chart_rounded,
                                  isSelected: _branchChartViewMode == 1,
                                  tooltip: isAr ? 'مخطط الأعمدة' : 'Bar Chart',
                                  colorScheme: colorScheme,
                                  onTap: () => setState(() => _branchChartViewMode = 1),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),

                          // Expand / Collapse
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: Icon(
                              _isBranchChartExpanded
                                  ? Icons.keyboard_arrow_up_rounded
                                  : Icons.keyboard_arrow_down_rounded,
                              color: colorScheme.onSurfaceVariant,
                              size: 20,
                            ),
                            tooltip: _isBranchChartExpanded
                                ? (isAr ? 'طي البيان البياني' : 'Collapse Chart')
                                : (isAr ? 'توسيع البيان البياني' : 'Expand Chart'),
                            onPressed: () {
                              setState(() {
                                _isBranchChartExpanded = !_isBranchChartExpanded;
                              });
                            },
                          ),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      // Desktop Header: Icon + Title + Period Badge
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.bar_chart_rounded,
                          color: colorScheme.primary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isAr ? 'توزيع فواتير الفروع' : strings.branchInvoicesChartTitle,
                                style: adminText(
                                  context,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.onSurface,
                                ),
                              ),
                              const SizedBox(width: 8),
                              // Dynamic Period Badge
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: colorScheme.primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: colorScheme.primary.withValues(alpha: 0.25),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.event_note_rounded,
                                      size: 13,
                                      color: colorScheme.primary,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      dateFilterLabel,
                                      style: adminText(
                                        context,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                    Text(
                                      ' • $totalPeriodInvoices ${isAr ? "فاتورة" : "Invoices"}',
                                      style: adminText(
                                        context,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          Text(
                            isAr
                                ? 'إجمالي الفروع النشطة: $activeBranchesCount من أصل ${canonicalBranches.length} فرع معتمد'
                                : 'Active Branches: $activeBranchesCount of ${canonicalBranches.length} canonical branches',
                            style: adminText(
                              context,
                              fontSize: 11,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),

                      // Controls: Filtered branch pill + View mode toggle + Collapse button
                      if (_selectedBranch != 'all')
                        Container(
                          margin: const EdgeInsetsDirectional.only(end: 8),
                          child: ActionChip(
                            avatar: Icon(Icons.check_circle_rounded, size: 16, color: colorScheme.primary),
                            label: Text(
                              '$_selectedBranch ✕',
                              style: adminText(
                                context,
                                fontSize: 11.5,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                            backgroundColor: colorScheme.primaryContainer.withValues(alpha: 0.25),
                            side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.4)),
                            onPressed: () {
                              setState(() {
                                _selectedBranch = 'all';
                                _resetPagination();
                              });
                            },
                            tooltip: strings.showAllBranchesBtn,
                          ),
                        ),

                      // View Mode Switcher: Ranked Bars vs BarChart
                      Container(
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        padding: const EdgeInsets.all(2),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _buildChartModeOption(
                              icon: Icons.view_headline_rounded,
                              isSelected: _branchChartViewMode == 0,
                              tooltip: isAr ? 'أشرطة الحصص والتفوق' : 'Ranked Share Bars',
                              colorScheme: colorScheme,
                              onTap: () => setState(() => _branchChartViewMode = 0),
                            ),
                            _buildChartModeOption(
                              icon: Icons.bar_chart_rounded,
                              isSelected: _branchChartViewMode == 1,
                              tooltip: isAr ? 'مخطط الأعمدة' : 'Bar Chart',
                              colorScheme: colorScheme,
                              onTap: () => setState(() => _branchChartViewMode = 1),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(width: 6),

                      // Expand / Collapse
                      IconButton(
                        icon: Icon(
                          _isBranchChartExpanded
                              ? Icons.keyboard_arrow_up_rounded
                              : Icons.keyboard_arrow_down_rounded,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        tooltip: _isBranchChartExpanded
                            ? (isAr ? 'طي البيان البياني' : 'Collapse Chart')
                            : (isAr ? 'توسيع البيان البياني' : 'Expand Chart'),
                        onPressed: () {
                          setState(() {
                            _isBranchChartExpanded = !_isBranchChartExpanded;
                          });
                        },
                      ),
                    ],
                  ),
          ),

          // Body: when expanded
          if (_isBranchChartExpanded) ...[
            const Divider(height: 1, thickness: 1),
            if (totalPeriodInvoices == 0)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.event_busy_rounded,
                      size: 36,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.5),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${strings.noInvoicesForSelectedPeriod} ($dateFilterLabel)',
                      style: adminText(
                        context,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              )
            else if (_branchChartViewMode == 0)
              _buildBranchRankedBarsView(
                branchStats: branchStats,
                maxInvoices: maxInvoices,
                currency: currency,
                colorScheme: colorScheme,
                strings: strings,
                isAr: isAr,
              )
            else
              _buildBranchFlBarChartView(
                branchStats: branchStats,
                currency: currency,
                colorScheme: colorScheme,
                strings: strings,
                isAr: isAr,
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildChartModeOption({
    required IconData icon,
    required bool isSelected,
    required String tooltip,
    required ColorScheme colorScheme,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? colorScheme.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
            boxShadow: isSelected && !_admin
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          child: Icon(
            icon,
            size: 18,
            color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _buildBranchRankedBarsView({
    required List<_BranchStat> branchStats,
    required int maxInvoices,
    required String currency,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
  }) {
    final displayStats = branchStats.where((b) => b.invoicesCount > 0).toList();
    final effectiveStats = displayStats.isEmpty ? branchStats : displayStats;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth > 850;
        final halfLength = (effectiveStats.length / 2).ceil();
        final col1 = isWide ? effectiveStats.take(halfLength).toList() : effectiveStats;
        final col2 = isWide ? effectiveStats.skip(halfLength).toList() : <_BranchStat>[];

        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: isWide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        children: col1.asMap().entries.map((entry) {
                          return _buildBranchRowCard(
                            stat: entry.value,
                            rank: entry.key + 1,
                            maxInvoices: maxInvoices,
                            currency: currency,
                            colorScheme: colorScheme,
                            strings: strings,
                            isAr: isAr,
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        children: col2.asMap().entries.map((entry) {
                          return _buildBranchRowCard(
                            stat: entry.value,
                            rank: halfLength + entry.key + 1,
                            maxInvoices: maxInvoices,
                            currency: currency,
                            colorScheme: colorScheme,
                            strings: strings,
                            isAr: isAr,
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                )
              : Column(
                  children: effectiveStats.asMap().entries.map((entry) {
                    return _buildBranchRowCard(
                      stat: entry.value,
                      rank: entry.key + 1,
                      maxInvoices: maxInvoices,
                      currency: currency,
                      colorScheme: colorScheme,
                      strings: strings,
                      isAr: isAr,
                    );
                  }).toList(),
                ),
        );
      },
    );
  }

  Widget _buildBranchRowCard({
    required _BranchStat stat,
    required int rank,
    required int maxInvoices,
    required String currency,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
  }) {
    final isSelected = _selectedBranch == stat.branchName;
    final progress = maxInvoices > 0 ? (stat.invoicesCount / maxInvoices).clamp(0.0, 1.0) : 0.0;

    String rankPrefix;
    Color rankColor;
    if (rank == 1) {
      rankPrefix = '🥇 #1';
      rankColor = _admin ? colorScheme.primary : colorScheme.primaryFixedDim;
    } else if (rank == 2) {
      rankPrefix = '🥈 #2';
      rankColor = colorScheme.outline;
    } else if (rank == 3) {
      rankPrefix = '🥉 #3';
      rankColor = colorScheme.secondary;
    } else {
      rankPrefix = '#$rank';
      rankColor = colorScheme.onSurfaceVariant;
    }

    return Tooltip(
      message: strings.filterByThisBranchTooltip,
      child: InkWell(
        onTap: () {
          setState(() {
            if (_selectedBranch == stat.branchName) {
              _selectedBranch = 'all';
            } else {
              _selectedBranch = stat.branchName;
            }
            _resetPagination();
          });
        },
        borderRadius: BorderRadius.circular(12),
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: isSelected
                ? colorScheme.primaryContainer.withValues(alpha: 0.25)
                : (_admin ? null : colorScheme.surfaceContainerLowest),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? colorScheme.primary
                  : (_admin ? Colors.transparent : colorScheme.outlineVariant.withValues(alpha: 0.4)),
              width: isSelected ? 1.8 : 1,
            ),
            boxShadow: isSelected && !_admin
                ? [
                    BoxShadow(
                      color: colorScheme.primary.withValues(alpha: 0.12),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header: Rank + Branch Name + Badges
              Row(
                children: [
                  // Rank badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: rankColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: rankColor.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      rankPrefix,
                      style: adminText(
                        context,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: rankColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),

                  // Branch Name
                  Expanded(
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: Text(
                            stat.branchName,
                            style: adminText(
                              context,
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isSelected) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                            decoration: BoxDecoration(
                              color: colorScheme.primary,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isAr ? 'محدد' : 'Selected',
                              style: adminText(
                                context,
                                fontSize: 9.5,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onPrimary,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  // Invoices count badge
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: _admin ? colorScheme.secondaryContainer : colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                      border: _admin ? null : Border.all(color: colorScheme.primary.withValues(alpha: 0.25)),
                    ),
                    child: Text(
                      '${stat.invoicesCount} ${isAr ? "فاتورة" : "Invoices"}',
                      style: adminText(
                        context,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.primary,
                      ),
                    ),
                  ),

                  const SizedBox(width: 6),

                  // Share %
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${stat.percentage.toStringAsFixed(1)}%',
                      style: adminText(
                        context,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 6,
                  backgroundColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.6),
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isSelected
                        ? colorScheme.primary
                        : (_admin || rank == 1 ? colorScheme.primary : colorScheme.secondary),
                  ),
                ),
              ),

              if (stat.promoSales > 0) ...[
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      '${isAr ? "مبيعات" : "Sales"}: ${NumberFormat('#,##0').format(stat.promoSales)} $currency',
                      style: adminText(
                        context,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBranchFlBarChartView({
    required List<_BranchStat> branchStats,
    required String currency,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
  }) {
    final activeStats = branchStats.where((b) => b.invoicesCount > 0).toList();
    final effectiveStats = activeStats.isEmpty ? branchStats.take(6).toList() : activeStats.take(12).toList();
    final maxInvoices = effectiveStats.fold<int>(0, (prev, e) => math.max(prev, e.invoicesCount));
    final maxY = (maxInvoices * 1.25).ceilToDouble().clamp(5.0, 999999.0);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 220,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    getTooltipColor: (_) => colorScheme.surfaceContainerHighest,
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      final item = effectiveStats[groupIndex];
                      final formattedSales = NumberFormat.compact().format(item.promoSales);
                      return BarTooltipItem(
                        '${item.branchName}\n',
                        adminText(
                          context,
                          color: colorScheme.onSurface,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                        children: [
                          TextSpan(
                            text: '${item.invoicesCount} ${isAr ? "فاتورة" : "Invoices"} (${item.percentage.toStringAsFixed(1)}%)\n',
                            style: adminText(
                              context,
                              color: colorScheme.primary,
                              fontWeight: FontWeight.w700,
                              fontSize: 11.5,
                            ),
                          ),
                          TextSpan(
                            text: '$formattedSales $currency',
                            style: adminText(
                              context,
                              color: colorScheme.secondary,
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  touchCallback: (event, response) {
                    if (event is FlTapUpEvent && response?.spot != null) {
                      final idx = response!.spot!.touchedBarGroupIndex;
                      if (idx >= 0 && idx < effectiveStats.length) {
                        final clickedBranch = effectiveStats[idx].branchName;
                        setState(() {
                          if (_selectedBranch == clickedBranch) {
                            _selectedBranch = 'all';
                          } else {
                            _selectedBranch = clickedBranch;
                          }
                          _resetPagination();
                        });
                      }
                    }
                  },
                ),
                titlesData: FlTitlesData(
                  show: true,
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  leftTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (value, meta) {
                        if (value == 0 || value == (maxY / 2).roundToDouble() || value == maxY) {
                          return Text(
                            value.toInt().toString(),
                            style: adminText(
                              context,
                              fontSize: 9.5,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 32,
                      getTitlesWidget: (value, meta) {
                        final idx = value.toInt();
                        if (idx >= 0 && idx < effectiveStats.length) {
                          final item = effectiveStats[idx];
                          final isSelected = _selectedBranch == item.branchName;
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              '#${idx + 1}',
                              style: adminText(
                                context,
                                fontSize: 11,
                                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                                color: isSelected ? colorScheme.primary : colorScheme.onSurfaceVariant,
                              ),
                            ),
                          );
                        }
                        return const SizedBox.shrink();
                      },
                    ),
                  ),
                ),
                gridData: FlGridData(
                  show: true,
                  drawVerticalLine: false,
                  getDrawingHorizontalLine: (val) => FlLine(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.25),
                    strokeWidth: 1,
                  ),
                ),
                borderData: FlBorderData(show: false),
                barGroups: List.generate(effectiveStats.length, (idx) {
                  final item = effectiveStats[idx];
                  final isSelected = _selectedBranch == item.branchName;
                  return BarChartGroupData(
                    x: idx,
                    barRods: [
                      BarChartRodData(
                        toY: item.invoicesCount.toDouble(),
                        color: isSelected ? colorScheme.primary : colorScheme.secondary,
                        width: effectiveStats.length > 8 ? 16 : 22,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 10),
          // Legend below chart showing ranks and names
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: List.generate(effectiveStats.length, (idx) {
              final item = effectiveStats[idx];
              final isSelected = _selectedBranch == item.branchName;
              return InkWell(
                onTap: () {
                  setState(() {
                    if (_selectedBranch == item.branchName) {
                      _selectedBranch = 'all';
                    } else {
                      _selectedBranch = item.branchName;
                    }
                    _resetPagination();
                  });
                },
                borderRadius: BorderRadius.circular(6),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? colorScheme.primaryContainer.withValues(alpha: 0.5)
                        : colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: isSelected ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Text(
                    '#${idx + 1} ${item.branchName} (${item.invoicesCount})',
                    style: adminText(
                      context,
                      fontSize: 10.5,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected ? colorScheme.primary : colorScheme.onSurface,
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopCompactInvoiceTile({
    required BuildContext context,
    required Map<String, dynamic> inv,
    required bool isSelected,
    required ColorScheme colorScheme,
    required CountryCurrency activeCountry,
    required AppStrings strings,
    required bool isAr,
    required bool isAdmin,
    required Map<String, EventModel> eventsMap,
    required VoidCallback onTap,
  }) {
    final docId = inv['id'] as String;
    final receiptNumber = inv['receipt_number']?.toString() ?? 'N/A';
    final totalValue = inv['target_company_total'] ?? inv['total_value'] ?? 0;
    final storeChain = (inv['store_chain_detected'] ?? inv['retail_chain_name'] ?? '').toString();
    final branch = (inv['branch_detected'] ?? '').toString();
    final formattedDate = inv['formattedDate']?.toString() ?? '';
    final durationSec = inv['analysis_duration_seconds'] is num
        ? (inv['analysis_duration_seconds'] as num).toDouble()
        : null;
    final products = (inv['extracted_products'] as List?) ?? [];

    final imageUrl = inv['image_url']?.toString() ?? '';
    final List<String> allReceiptUrls = [];
    if (inv['image_urls'] is List && (inv['image_urls'] as List).isNotEmpty) {
      allReceiptUrls.addAll((inv['image_urls'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty));
    }
    if (allReceiptUrls.isEmpty && imageUrl.isNotEmpty) {
      allReceiptUrls.add(imageUrl);
    }
    final isRechecking = _recheckingDocIds.contains(docId);
    final campaignId = (inv['campaignId'] ?? '').toString();
    final event = eventsMap[campaignId];

    final bool isExplicitlyValid = inv['is_valid'] == true || inv['status'] == 'accepted' || inv['isValid'] == true;
    final bool isExplicitlyRejected = inv['is_valid'] == false || inv['status'] == 'rejected' || inv['isValid'] == false || ((inv['unfulfilled_conditions'] as List?)?.isNotEmpty ?? false);
    final bool isValid = isExplicitlyValid || (!isExplicitlyRejected && ((inv['unfulfilled_conditions'] as List?)?.isEmpty ?? true));

    final statusColor = isValid ? colorScheme.tertiary : colorScheme.error;
    final statusText = isValid
        ? (isAr ? 'مقبولة' : 'Accepted')
        : (isAr ? 'مرفوضة' : 'Rejected');
    final statusIcon = isValid ? Icons.check_circle_rounded : Icons.cancel_rounded;

    final avatarWidget = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: isValid
            ? colorScheme.primary.withValues(alpha: 0.12)
            : colorScheme.error.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isValid
              ? colorScheme.primary.withValues(alpha: 0.3)
              : colorScheme.error.withValues(alpha: 0.3),
        ),
      ),
      child: Center(
        child: Icon(
          Icons.storefront_rounded,
          color: isValid ? colorScheme.primary : colorScheme.error,
          size: 20,
        ),
      ),
    );

    final headlineWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            '#$receiptNumber',
            style: adminText(
              context,
              fontSize: 13.5,
              fontWeight: FontWeight.bold,
              letterSpacing: 0.2,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        RepeatedNumberBadge(docId: docId, isAr: isAr),
        if (durationSec != null) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            decoration: BoxDecoration(
              color: durationSec <= 2.0
                  ? colorScheme.tertiaryContainer
                  : (durationSec <= 3.5 ? colorScheme.tertiaryContainer : colorScheme.secondaryContainer),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '⚡${durationSec.toStringAsFixed(1)}s',
              style: adminStyle(context, TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.bold,
                color: durationSec <= 2.0 ? colorScheme.onTertiaryContainer : colorScheme.onSecondaryContainer,
              )),
            ),
          ),
        ],
      ],
    );

    final subtitleWidget = Text(
      storeChain.isNotEmpty
          ? (branch.isNotEmpty ? '$storeChain - $branch' : storeChain)
          : (branch.isNotEmpty ? branch : (isAr ? 'متجر غير محدد' : 'Unknown Store')),
      style: adminText(
        context,
        fontSize: 11.5,
        color: colorScheme.onSurfaceVariant,
      ),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

    final supportingWidget = Row(
      children: [
        if (formattedDate.isNotEmpty) ...[
          Icon(Icons.access_time_rounded, size: 11, color: colorScheme.outline),
          const SizedBox(width: 3),
          Flexible(
            // The portals never shrink it (TAG-332).
            flex: _admin ? 1 : 0,
            child: Text(
              formattedDate,
              maxLines: _admin ? 1 : null,
              overflow: _admin ? TextOverflow.ellipsis : null,
              style: adminStyle(context, TextStyle(fontSize: 10, color: colorScheme.outline)),
            ),
          ),
          const SizedBox(width: 8),
        ],
        Text(
          '${products.length} ${isAr ? "صنف" : "items"}',
          style: adminStyle(context, TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: colorScheme.outline,
          )),
        ),
      ],
    );

    final trailingWidget = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          '$totalValue ${activeCountry.currencySymbol}',
          style: adminText(
            context,
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isSelected ? colorScheme.primary : colorScheme.onSurface,
          ),
        ),
        if (inv['total_value'] is num &&
            inv['target_company_total'] is num &&
            ((inv['total_value'] as num) - (inv['target_company_total'] as num)).abs() > 0.49)
          Text(
            isAr ? 'صافي الفاتورة ${inv['total_value']}' : 'Invoice net ${inv['total_value']}',
            style: adminStyle(context, TextStyle(fontSize: 9, color: colorScheme.outline)),
          ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(statusIcon, size: 10, color: statusColor),
              const SizedBox(width: 3),
              Text(
                statusText,
                style: adminStyle(context, TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                )),
              ),
            ],
          ),
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: M3ListTile.threeLine(
        leading: avatarWidget,
        headline: headlineWidget,
        subtitle: subtitleWidget,
        supportingText: supportingWidget,
        trailing: trailingWidget,
        trailingActions: [
          M3ActionMenu(
            tooltip: isAr ? 'خيارات الفاتورة' : 'Invoice options',
            children: [
              M3ActionMenu.header(
                context: context,
                title: isAr ? 'إجراءات الفاتورة' : 'Invoice Actions',
                icon: Icons.receipt_long_rounded,
              ),
              M3ActionMenu.item(
                context: context,
                label: isAr ? 'عرض التفاصيل والصورة' : 'View Details & Image',
                icon: Icons.visibility_rounded,
                onPressed: () {
                  onTap();
                  if (allReceiptUrls.isNotEmpty || (inv['storage_path']?.toString().isNotEmpty ?? false)) {
                    _showImagePreviewDialog(
                      context: context,
                      imageUrl: imageUrl,
                      imageUrls: allReceiptUrls,
                      receiptNumber: receiptNumber,
                      store: storeChain,
                      totalValue: totalValue,
                      date: formattedDate,
                      currencySymbol: activeCountry.currencySymbol,
                      colorScheme: colorScheme,
                      strings: strings,
                      docId: docId,
                      storagePath: inv['storage_path']?.toString(),
                      canDelete: isAdmin,
                      inv: inv,
                    );
                  }
                },
              ),
              M3ActionMenu.item(
                context: context,
                label: isAr ? 'تحميل صورة الفاتورة' : 'Download Receipt Image',
                icon: Icons.download_rounded,
                enabled: imageUrl.isNotEmpty || PendingReceiptPhotos.isPending(inv),
                onPressed: () => _downloadReceiptPhoto(docId, inv, receiptNumber, isAr),
              ),
              if (isAdmin) ...[
                M3ActionMenu.item(
                  context: context,
                  label: isAr ? 'إعادة فحص OCR بالذكاء الاصطناعي' : 'Re-run AI OCR Scan',
                  icon: Icons.sync_rounded,
                  enabled: !isRechecking,
                  onPressed: () => _promptRecheckOptions(
                    context: context,
                    inv: inv,
                    event: event,
                    eventsMap: eventsMap,
                    strings: strings,
                    colorScheme: colorScheme,
                    activeCountry: activeCountry,
                    isAr: isAr,
                  ),
                ),
                M3ActionMenu.divider(),
                M3ActionMenu.item(
                  context: context,
                  label: isAr ? 'إلغاء وحذف الفاتورة' : 'Cancel & Delete Invoice',
                  icon: Icons.delete_rounded,
                  isDestructive: true,
                  onPressed: () => _confirmAndDeleteInvoice(
                    context: context,
                    docId: docId,
                    receiptNumber: receiptNumber,
                    totalValue: totalValue,
                    currencySymbol: activeCountry.currencySymbol,
                    storagePath: inv['storage_path']?.toString(),
                    imageUrl: imageUrl,
                    strings: strings,
                    colorScheme: colorScheme,
                  ),
                ),
              ],
            ],
          ),
        ],
        isSelected: isSelected,
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        backgroundColor: colorScheme.surfaceContainerLow,
        semanticsLabel: isAr
            ? 'فاتورة رقم $receiptNumber، $statusText، الإجمالي $totalValue ${activeCountry.currencySymbol}'
            : 'Invoice $receiptNumber, $statusText, Total $totalValue ${activeCountry.currencySymbol}',
      ),
    );
  }

  Widget _buildInvoicesFeed({
    required List<Map<String, dynamic>> filteredInvoices,
    required ColorScheme colorScheme,
    required CountryCurrency activeCountry,
    required AppStrings strings,
    required bool isAr,
    required bool isMobile,
    required Map<String, EventModel> eventsMap,
  }) {
    final isAdmin = ref.watch(isAdminProvider) && !widget.isEmbedded;
    final totalItems = filteredInvoices.length;

    // Desktop fixed-page slicing (25 items) vs Mobile progressive batch limit
    final int safePage;
    final int totalPages;
    final List<Map<String, dynamic>> visibleInvoices;

    if (isMobile) {
      safePage = 0;
      totalPages = (totalItems / _pageSize).ceil();
      visibleInvoices = filteredInvoices.take(_mobileLimit).toList();
    } else {
      totalPages = (totalItems / _pageSize).ceil();
      safePage = _currentPage.clamp(0, totalPages > 0 ? totalPages - 1 : 0);
      final startIndex = safePage * _pageSize;
      final endIndex = (startIndex + _pageSize).clamp(0, totalItems);
      visibleInvoices = filteredInvoices.sublist(startIndex, endIndex);
    }

    // Material Design 3 Dual-Pane List-Detail Layout on Desktop (≥ 960dp)
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktopMultiPane = !isMobile && screenWidth >= 960;

    if (isDesktopMultiPane) {
      if (_selectedDocId == null || !visibleInvoices.any((i) => i['id'] == _selectedDocId)) {
        if (visibleInvoices.isNotEmpty) {
          _selectedDocId = visibleInvoices.first['id'] as String?;
        }
      }

      final selectedInv = visibleInvoices.firstWhere(
        (i) => i['id'] == _selectedDocId,
        orElse: () => visibleInvoices.isNotEmpty ? visibleInvoices.first : <String, dynamic>{},
      );

      final selectedEvent = selectedInv.isNotEmpty
          ? eventsMap[(selectedInv['campaignId'] ?? '').toString()]
          : null;

      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
        child: KeyedSubtree(
          key: _feedKey,
          child: M3ListDetailLayout(
            listPaneWidth: 420.0,
            showDivider: false,
            crossAxisAlignment: CrossAxisAlignment.start,
            listPane: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...visibleInvoices.map((inv) {
                  final docId = inv['id'] as String;
                  final isSelected = _selectedDocId == docId;
                  return _buildDesktopCompactInvoiceTile(
                    context: context,
                    inv: inv,
                    isSelected: isSelected,
                    colorScheme: colorScheme,
                    activeCountry: activeCountry,
                    strings: strings,
                    isAr: isAr,
                    isAdmin: isAdmin,
                    eventsMap: eventsMap,
                    onTap: () => setState(() => _selectedDocId = docId),
                  );
                }),
                if (totalPages > 1) ...[
                  const SizedBox(height: M3Spacing.sm),
                  _buildPaginationControls(
                    totalItems: totalItems,
                    currentPage: safePage,
                    pageSize: _pageSize,
                    colorScheme: colorScheme,
                    strings: strings,
                    isAr: isAr,
                    onPageChanged: (newPage) {
                      setState(() {
                        _currentPage = newPage;
                        _selectedDocId = null;
                      });
                      if (_scrollController.hasClients) {
                        _scrollController.animateTo(
                          0,
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        );
                      }
                    },
                  ),
                ],
              ],
            ),
            detailPane: selectedInv.isNotEmpty
                ? AnimatedBuilder(
                    animation: _scrollController,
                    builder: (context, child) {
                      double topOffset = 0.0;
                      if (_feedKey.currentContext != null) {
                        final renderBox = _feedKey.currentContext!.findRenderObject() as RenderBox?;
                        if (renderBox != null && renderBox.hasSize) {
                          final feedViewportY = renderBox.localToGlobal(Offset.zero).dy;
                          const targetTopInViewport = 72.0;
                          if (feedViewportY < targetTopInViewport) {
                            final diff = targetTopInViewport - feedViewportY;
                            final maxOffset = (renderBox.size.height - 700.0).clamp(0.0, double.infinity);
                            topOffset = diff.clamp(0.0, maxOffset);
                          }
                        }
                      }

                      return Padding(
                        padding: EdgeInsetsDirectional.only(
                          start: M3Spacing.md,
                          top: topOffset,
                        ),
                        child: child,
                      );
                    },
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxHeight: MediaQuery.of(context).size.height - 90.0,
                      ),
                      child: SingleChildScrollView(
                        physics: const ClampingScrollPhysics(),
                        child: _buildInvoiceCard(
                          context: context,
                          inv: selectedInv,
                          event: selectedEvent,
                          eventsMap: eventsMap,
                          colorScheme: colorScheme,
                          activeCountry: activeCountry,
                          strings: strings,
                          isAr: isAr,
                          isMobile: false,
                          isAdmin: isAdmin,
                          isDesktopDetailPane: true,
                        ),
                      ),
                    ),
                  )
                : null,
          ),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(isMobile ? 12 : 20, 12, isMobile ? 12 : 20, isMobile ? 96 : 32),
      itemCount: visibleInvoices.length + 1,
      itemBuilder: (context, index) {
        if (index == visibleInvoices.length) {
          if (isMobile) {
            return _buildMobileLoadMoreFooter(
              totalItems: totalItems,
              currentLimit: _mobileLimit,
              colorScheme: colorScheme,
              isAr: isAr,
              onLoadMore: () => setState(() => _mobileLimit += _pageSize),
            );
          } else {
            return _buildPaginationControls(
              totalItems: totalItems,
              currentPage: safePage,
              pageSize: _pageSize,
              colorScheme: colorScheme,
              strings: strings,
              isAr: isAr,
              onPageChanged: (newPage) {
                setState(() => _currentPage = newPage);
                if (_scrollController.hasClients) {
                  _scrollController.animateTo(
                    0,
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeOut,
                  );
                }
              },
            );
          }
        }

        final inv = visibleInvoices[index];
        final campaignId = (inv['campaignId'] ?? '').toString();
        final event = eventsMap[campaignId];
        return _buildInvoiceCard(
          context: context,
          inv: inv,
          event: event,
          eventsMap: eventsMap,
          colorScheme: colorScheme,
          activeCountry: activeCountry,
          strings: strings,
          isAr: isAr,
          isMobile: isMobile,
          isAdmin: isAdmin,
        );
      },
    );
  }

  Widget _buildInvoiceCard({
    required BuildContext context,
    required Map<String, dynamic> inv,
    required EventModel? event,
    required Map<String, EventModel> eventsMap,
    required ColorScheme colorScheme,
    required CountryCurrency activeCountry,
    required AppStrings strings,
    required bool isAr,
    required bool isMobile,
    required bool isAdmin,
    bool isDesktopDetailPane = false,
  }) {
    final docId = inv['id'] as String;
    final isExpanded = isDesktopDetailPane || _expandedDocIds.contains(docId);
    final isRechecking = _recheckingDocIds.contains(docId);

    final receiptNumber = inv['receipt_number']?.toString() ?? 'N/A';
    final totalValue = inv['target_company_total'] ?? inv['total_value'] ?? 0;
    final imageUrl = inv['image_url']?.toString() ?? '';
    final List<String> allReceiptUrls = [];
    if (inv['image_urls'] is List && (inv['image_urls'] as List).isNotEmpty) {
      allReceiptUrls.addAll((inv['image_urls'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty));
    }
    if (allReceiptUrls.isEmpty && imageUrl.isNotEmpty) {
      allReceiptUrls.add(imageUrl);
    }
    if (allReceiptUrls.length > 1) {
      allReceiptUrls.sort((a, b) {
        final aPart = RegExp(r'part(\d+)').firstMatch(a.toLowerCase())?.group(1);
        final bPart = RegExp(r'part(\d+)').firstMatch(b.toLowerCase())?.group(1);
        if (aPart != null && bPart != null) {
          return int.parse(aPart).compareTo(int.parse(bPart));
        }
        return a.compareTo(b);
      });
    }
    final int partsCount = (inv['parts_count'] is num)
        ? (inv['parts_count'] as num).toInt()
        : allReceiptUrls.length;
    final storeChain = (inv['store_chain_detected'] ?? inv['retail_chain_name'] ?? '').toString();
    final branch = (inv['branch_detected'] ?? '').toString();
    final eventName = inv['eventName']?.toString() ?? '';
    final targetCompany = inv['targetCompany']?.toString() ?? (isAr ? 'الشركة الراعية' : 'Sponsor Company');
    final formattedDate = inv['formattedDate']?.toString() ?? 'N/A';
    final durationSec = inv['analysis_duration_seconds'] is num ? (inv['analysis_duration_seconds'] as num).toDouble() : null;
    final kpiRating = inv['ai_kpi_rating'] as String?;
    final customerName = inv['customerName']?.toString();
    final customerPhone = inv['customerPhone']?.toString();
    final products = (inv['extracted_products'] as List?) ?? [];

    final bool isExplicitlyValid = inv['is_valid'] == true || inv['status'] == 'accepted' || inv['isValid'] == true;
    final bool isExplicitlyRejected = inv['is_valid'] == false || inv['status'] == 'rejected' || inv['isValid'] == false || ((inv['unfulfilled_conditions'] as List?)?.isNotEmpty ?? false);
    final bool isValid = isExplicitlyValid || (!isExplicitlyRejected && ((inv['unfulfilled_conditions'] as List?)?.isEmpty ?? true));

    final List<String> displayReasons = [];
    if (!isValid) {
      final rawConditions = (inv['unfulfilled_conditions'] as List?)?.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList() ?? <String>[];
      final rawRejectionReason = (inv['rejection_reason'] ?? '').toString().trim();
      final rawFraudReasons = (inv['fraud_reasons'] as List?)?.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList() ?? <String>[];
      final rawAiMessage = (inv['aiMessage'] ?? '').toString().trim();

      for (final c in rawConditions) {
        if (!displayReasons.contains(c)) displayReasons.add(c);
      }
      if (rawRejectionReason.isNotEmpty && !displayReasons.contains(rawRejectionReason)) {
        if (rawRejectionReason.contains(' • ')) {
          for (final part in rawRejectionReason.split(' • ')) {
            final p = part.trim();
            if (p.isNotEmpty && !displayReasons.contains(p)) displayReasons.add(p);
          }
        } else {
          displayReasons.add(rawRejectionReason);
        }
      }
      for (final f in rawFraudReasons) {
        if (!displayReasons.contains(f)) displayReasons.add(f);
      }

      // Dynamic rule deduction if no explicit reason was logged
      if (displayReasons.isEmpty) {
        if (event != null) {
          final promoRules = event.promotionalRules;
          final minSpend = event.minimumSpend;
          final targetTotal = (inv['target_company_total'] ?? inv['total_value'] ?? 0) is num
              ? (inv['target_company_total'] ?? inv['total_value'] as num).toDouble()
              : 0.0;

          if (event.isExpired) {
            displayReasons.add(isAr ? 'انتهت فترة سريان الحملة الترويجية.' : 'Campaign has expired.');
          }
          if (event.isNotStartedYet) {
            displayReasons.add(isAr ? 'لم تبدأ فترة هذه الحملة الترويجية بعد.' : 'Campaign has not started yet.');
          }

          final rawBranch = (inv['raw_branch'] ?? inv['branch_detected'] ?? '').toString();
          final canonical = _normalizeBranchName(rawBranch, event.branchNames, isAr);
          final bool isBranchMatched = event.isAllBranches || event.branchNames.isEmpty ||
              event.branchNames.any((b) => _cleanBranchForComparison(b) == _cleanBranchForComparison(canonical));
          if (!isBranchMatched) {
            displayReasons.add(isAr
                ? 'الفرع ($canonical) غير مسجل ضمن الفروع المعتمدة للحملة.'
                : 'Branch ($canonical) is not among approved campaign branches.');
          }

          if (promoRules.isNotEmpty) {
            final rawProducts = (inv['extracted_products'] as List?) ?? [];
            final items = rawProducts
                .map((p) => p is Map ? ExtractedProductItem.fromJson(Map<String, dynamic>.from(p)) : null)
                .whereType<ExtractedProductItem>()
                .toList();
            final unfulfilled = PromotionalRuleMatcher.getUnfulfilledPromotionReasons(
              extractedProducts: items,
              promotionalRules: promoRules,
            );
            displayReasons.addAll(unfulfilled);
          } else if (minSpend > 0 && targetTotal < minSpend) {
            displayReasons.add(isAr
                ? 'إجمالي مشتريات منتجات الحملة ($targetTotal ${activeCountry.currencySymbol}) أقل من الحد الأدنى المطلوب (${minSpend.toInt()} ${activeCountry.currencySymbol}).'
                : 'Target purchases ($targetTotal) is below minimum spend ($minSpend).');
          }
        }

        if (displayReasons.isEmpty) {
          if (rawAiMessage.isNotEmpty && (rawAiMessage.contains('غير') || rawAiMessage.contains('رفض') || rawAiMessage.contains('نقص') || rawAiMessage.contains('لا '))) {
            displayReasons.add(rawAiMessage);
          } else {
            displayReasons.add(isAr ? 'الفاتورة غير مستوفية للشروط والأحكام الخاصة بالعرض.' : 'Receipt does not satisfy campaign promotional conditions.');
          }
        }
      }
    }

    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 14),
      color: colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isExpanded ? colorScheme.primary : colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: isExpanded ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isDesktopDetailPane)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(15)),
                border: Border(
                  bottom: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
                ),
              ),
              child: Row(
                children: [
                  Icon(Icons.rate_review_rounded, size: 16, color: colorScheme.primary),
                  const SizedBox(width: 8),
                  Text(
                    isAr ? 'لوحة الفحص والتدقيق الفوري (0ms)' : 'Real-time Inspection Pane (0ms)',
                    style: adminStyle(context, TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.primary,
                    )),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: colorScheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '#$receiptNumber',
                      style: adminStyle(context, TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.primary,
                      )),
                    ),
                  ),
                ],
              ),
            ),
          // Header Row
          Padding(
            padding: const EdgeInsets.all(14.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Thumbnail with M3 Zoom Badge
                GestureDetector(
                  onTap: () => _showImagePreviewDialog(
                    context: context,
                    imageUrl: allReceiptUrls.isNotEmpty ? allReceiptUrls.first : imageUrl,
                    imageUrls: allReceiptUrls.length > 1 ? allReceiptUrls : null,
                    receiptNumber: receiptNumber,
                    store: storeChain.isNotEmpty ? (branch.isNotEmpty ? '$storeChain - $branch' : storeChain) : '',
                    totalValue: totalValue,
                    date: formattedDate,
                    currencySymbol: activeCountry.currencySymbol,
                    colorScheme: colorScheme,
                    strings: strings,
                    docId: docId,
                    storagePath: inv['storage_path']?.toString(),
                    canDelete: isAdmin,
                    inv: inv,
                  ),
                  child: Tooltip(
                    message: (imageUrl.isNotEmpty || allReceiptUrls.isNotEmpty)
                        ? (partsCount > 1
                            ? (isAr ? 'فاتورة متعددة الأجزاء ($partsCount أجزاء) - انقر للمعاينة والتقليب' : 'Multi-part receipt ($partsCount parts) - Click to inspect')
                            : (isAr ? 'انقر لمعاينة وتكبير صورة الفاتورة' : 'Click to preview'))
                        : PendingReceiptPhotos.isPending(inv)
                            ? (isAr ? 'الصورة لسه بتترفع، دوس لعرضها' : 'The photo is still uploading, click to view it')
                            : (isAr ? 'لا توجد صورة مسجلة' : 'No image recorded'),
                    child: MouseRegion(
                      cursor: SystemMouseCursors.click,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _buildReceiptImage(allReceiptUrls.isNotEmpty ? allReceiptUrls.first : imageUrl, fit: BoxFit.cover),
                              if (partsCount > 1 || allReceiptUrls.length > 1)
                                Positioned(
                                  top: 3,
                                  left: 3,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.75),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.collections_rounded, size: 9, color: Colors.white),
                                        const SizedBox(width: 2),
                                        Text(
                                          '${partsCount > allReceiptUrls.length ? partsCount : allReceiptUrls.length}',
                                          style: adminStyle(context, const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                          )),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              if (imageUrl.isNotEmpty || allReceiptUrls.isNotEmpty)
                                Positioned(
                                  bottom: 3,
                                  right: 3,
                                  child: Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.65),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(Icons.zoom_in_rounded, size: 13, color: Colors.white),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                // Middle Column: Receipt #, Speed Badge, Store, Status, Customer Info, Date
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Row 1: Receipt Number with Copy Action & Speed Badge
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: InkWell(
                              onTap: () => _copyToClipboard(receiptNumber, context, strings),
                              borderRadius: BorderRadius.circular(6),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      '#$receiptNumber',
                                      style: adminStyle(context, const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.3,
                                      )),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Icon(Icons.copy_rounded, size: 14, color: colorScheme.onSurfaceVariant),
                                ],
                              ),
                            ),
                          ),
                          RepeatedNumberBadge(docId: docId, isAr: isAr),
                          if (durationSec != null) ...[
                            const SizedBox(width: 6),
                            Tooltip(
                              message: kpiRating ?? (durationSec <= 2.0 ? '⚡ فائق السرعة' : '🟢 ممتاز'),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: durationSec <= 2.0
                                      ? colorScheme.primaryContainer.withValues(alpha: 0.7)
                                      : (durationSec <= 3.5
                                          ? colorScheme.secondaryContainer.withValues(alpha: 0.7)
                                          : colorScheme.tertiaryContainer.withValues(alpha: 0.7)),
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: durationSec <= 2.0
                                        ? colorScheme.primary.withValues(alpha: 0.3)
                                        : (durationSec <= 3.5
                                            ? colorScheme.secondary.withValues(alpha: 0.3)
                                            : colorScheme.tertiary.withValues(alpha: 0.3)),
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.bolt_rounded,
                                      size: 12,
                                      color: durationSec <= 2.0
                                          ? colorScheme.primary
                                          : (durationSec <= 3.5 ? colorScheme.secondary : colorScheme.tertiary),
                                    ),
                                    const SizedBox(width: 2),
                                    Text(
                                      '${durationSec.toStringAsFixed(2)}s',
                                      style: adminStyle(context, TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.bold,
                                        color: durationSec <= 2.0
                                            ? colorScheme.onPrimaryContainer
                                            : (durationSec <= 3.5
                                                ? colorScheme.onSecondaryContainer
                                                : colorScheme.onTertiaryContainer),
                                      )),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),

                      // Row 2: Store / Branch Tag
                      if (storeChain.isNotEmpty || branch.isNotEmpty) ...[
                        const SizedBox(height: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.7),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.storefront_rounded, size: 12, color: colorScheme.primary),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  branch.isNotEmpty ? '$storeChain - $branch' : storeChain,
                                  style: adminStyle(context, TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                  )),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 5),

                      // Row 3: Event & Company & Status Chips Row
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: isValid
                                  ? colorScheme.primaryContainer.withValues(alpha: 0.7)
                                  : colorScheme.errorContainer.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isValid
                                    ? colorScheme.primary.withValues(alpha: 0.3)
                                    : colorScheme.error.withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  isValid ? Icons.check_circle_rounded : Icons.cancel_rounded,
                                  size: 12,
                                  color: isValid ? colorScheme.primary : colorScheme.error,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  isValid ? (isAr ? 'مقبولة' : 'Valid') : (isAr ? 'مرفوضة' : 'Rejected'),
                                  style: adminStyle(context, TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.bold,
                                    color: isValid ? colorScheme.onPrimaryContainer : colorScheme.onErrorContainer,
                                  )),
                                ),
                              ],
                            ),
                          ),

                          if (eventName.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                              ),
                              child: Text(
                                eventName,
                                style: adminStyle(context, TextStyle(
                                  fontSize: 10.5,
                                  color: colorScheme.onSurfaceVariant,
                                  fontWeight: FontWeight.w500,
                                )),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                        ],
                      ),

                      const SizedBox(height: 5),

                      // Row 4: Customer Info (if available) & Date
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (customerName != null && customerName.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.person_rounded, size: 12, color: colorScheme.onSurfaceVariant),
                                const SizedBox(width: 3),
                                Text(
                                  customerName,
                                  style: adminStyle(context, TextStyle(fontSize: 10.5, color: colorScheme.onSurfaceVariant)),
                                ),
                              ],
                            ),
                          if (customerPhone != null && customerPhone.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.phone_rounded, size: 12, color: colorScheme.onSurfaceVariant),
                                const SizedBox(width: 3),
                                Text(
                                  customerPhone,
                                  style: adminStyle(context, TextStyle(fontSize: 10.5, color: colorScheme.onSurfaceVariant)),
                                ),
                              ],
                            ),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.access_time_rounded, size: 12, color: colorScheme.onSurfaceVariant),
                              const SizedBox(width: 3),
                              Text(
                                formattedDate,
                                style: adminStyle(context, TextStyle(fontSize: 10.5, color: colorScheme.onSurfaceVariant)),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // Row 5: Rejection Reason Alert Box (When !isValid)
                      if (!isValid) ...[
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          decoration: BoxDecoration(
                            color: colorScheme.errorContainer.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: colorScheme.error.withValues(alpha: 0.25)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Icon(Icons.report_problem_rounded, size: 16, color: colorScheme.error),
                                  const SizedBox(width: 6),
                                  Text(
                                    strings.rejectionReasonLabel,
                                    style: adminStyle(context, TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onErrorContainer,
                                    )),
                                  ),
                                  if (isAdmin) ...[
                                    const Spacer(),
                                    // Connected Action Group for Quick Re-check and AI Brain
                                    M3ConnectedActionGroup(
                                      height: 30,
                                      borderRadius: 8,
                                      fontSize: 11,
                                      iconSize: 14,
                                      padding: const EdgeInsets.symmetric(horizontal: 8),
                                      actions: [
                                        M3ConnectedActionItem(
                                          label: isRechecking ? strings.recheckingReceiptLoading : strings.recheckInvoiceAction,
                                          iconWidget: isRechecking
                                              ? SizedBox(
                                                  width: 12,
                                                  height: 12,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2,
                                                    color: colorScheme.error,
                                                  ),
                                                )
                                              : null,
                                          icon: isRechecking ? null : Icons.sync_rounded,
                                          isDestructive: true,
                                          onPressed: isRechecking
                                              ? null
                                              : () => _promptRecheckOptions(
                                                    context: context,
                                                    inv: inv,
                                                    event: event,
                                                    eventsMap: eventsMap,
                                                    strings: strings,
                                                    colorScheme: colorScheme,
                                                    activeCountry: activeCountry,
                                                    isAr: isAr,
                                                  ),
                                        ),
                                        M3ConnectedActionItem(
                                          label: isAr ? 'عقل الذكاء' : 'AI Brain',
                                          icon: Icons.psychology_rounded,
                                          isPrimary: true,
                                          onPressed: () => _openAiBrainCoPilotForInvoice(
                                            context: context,
                                            inv: inv,
                                            event: event,
                                            strings: strings,
                                            isAr: isAr,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 8),
                              ...displayReasons.map(
                                (reason) => Padding(
                                  padding: const EdgeInsets.only(top: 2, bottom: 2),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.only(top: 5),
                                        child: Icon(Icons.fiber_manual_record_rounded, size: 6, color: colorScheme.error),
                                      ),
                                      const SizedBox(width: 6),
                                      Expanded(
                                        child: Text(
                                          reason,
                                          style: adminStyle(context, TextStyle(
                                            fontSize: 11.5,
                                            color: colorScheme.onErrorContainer,
                                            fontWeight: FontWeight.w500,
                                            height: 1.35,
                                          )),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Bottom Action Bar: Spend Total + Expand Button + Admin Delete Action
          Builder(
            builder: (context) {
              final isCardMobile = MediaQuery.of(context).size.width < 680;
              final itemsBtnLabel = isCardMobile
                  ? '${isAr ? "الأصناف" : "Items"} (${products.length})'
                  : '${strings.viewReceiptProducts} (${products.length} ${strings.itemsCountLabel})';

              return Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isCardMobile ? 10 : 14,
                  vertical: isCardMobile ? 8 : 10,
                ),
                decoration: BoxDecoration(
                  color: colorScheme.surfaceContainerLow,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                ),
                child: Row(
                  children: [
                    // Total Spend Highlight
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${strings.targetCompanyField}: $targetCompany',
                            style: adminStyle(context, TextStyle(
                              fontSize: isCardMobile ? 10 : 11,
                              color: colorScheme.onSurfaceVariant,
                            )),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            '$totalValue ${activeCountry.currencySymbol}',
                            style: adminStyle(context, TextStyle(
                              fontSize: isCardMobile ? 14 : 16,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            )),
                          ),
                        ],
                      ),
                    ),

                    // Action Buttons using M3ConnectedActionGroup
                    if (!isDesktopDetailPane) ...[
                      const SizedBox(width: 8),
                      M3ConnectedActionGroup(
                        height: isCardMobile ? 32 : 36,
                        borderRadius: 10,
                        fontSize: isCardMobile ? 11 : 12,
                        iconSize: isCardMobile ? 15 : 17,
                        actions: [
                          if (!isValid && isAdmin)
                            M3ConnectedActionItem(
                              label: strings.recheckInvoiceAction,
                              iconWidget: isRechecking
                                  ? SizedBox(
                                      width: 13,
                                      height: 13,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: colorScheme.error,
                                      ),
                                    )
                                  : null,
                              icon: isRechecking ? null : Icons.sync_rounded,
                              isDestructive: true,
                              onPressed: isRechecking
                                  ? null
                                  : () => _promptRecheckOptions(
                                        context: context,
                                        inv: inv,
                                        event: event,
                                        eventsMap: eventsMap,
                                        strings: strings,
                                        colorScheme: colorScheme,
                                        activeCountry: activeCountry,
                                        isAr: isAr,
                                      ),
                            ),
                          M3ConnectedActionItem(
                            label: itemsBtnLabel,
                            icon: isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                            isPrimary: isValid || !isAdmin,
                            onPressed: () => _toggleExpand(docId),
                          ),
                        ],
                      ),
                    ] else ...[
                      if (!isValid && isAdmin) ...[
                        const SizedBox(width: 8),
                        M3ConnectedActionGroup(
                          height: 36,
                          borderRadius: 10,
                          fontSize: 12,
                          iconSize: 16,
                          actions: [
                            M3ConnectedActionItem(
                              label: strings.recheckInvoiceAction,
                              iconWidget: isRechecking
                                  ? SizedBox(
                                      width: 13,
                                      height: 13,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: colorScheme.error,
                                      ),
                                    )
                                  : null,
                              icon: isRechecking ? null : Icons.sync_rounded,
                              isDestructive: true,
                              onPressed: isRechecking
                                  ? null
                                  : () => _promptRecheckOptions(
                                        context: context,
                                        inv: inv,
                                        event: event,
                                        eventsMap: eventsMap,
                                        strings: strings,
                                        colorScheme: colorScheme,
                                        activeCountry: activeCountry,
                                        isAr: isAr,
                                      ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer.withValues(alpha: 0.5),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: colorScheme.primary.withValues(alpha: 0.25)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.inventory_2_rounded, size: 15, color: colorScheme.onPrimaryContainer),
                            const SizedBox(width: 6),
                            Text(
                              '${products.length} ${strings.itemsCountLabel}',
                              style: adminStyle(context, TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onPrimaryContainer,
                              )),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // Material Design 3 Invoice Action Menu
                    const SizedBox(width: 8),
                    M3ActionMenu(
                      tooltip: isAr ? 'خيارات الفاتورة' : 'Invoice Options',
                      children: [
                        M3ActionMenu.header(
                          context: context,
                          title: isAr ? 'خيارات الفاتورة' : 'Invoice Options',
                          icon: Icons.receipt_long_rounded,
                        ),
                        M3ActionMenu.item(
                          context: context,
                          label: isAr ? 'عرض الفاتورة والصورة' : 'View Receipt & Details',
                          icon: Icons.visibility_outlined,
                          onPressed: () {
                            if (allReceiptUrls.isNotEmpty || (inv['storage_path']?.toString().isNotEmpty ?? false)) {
                              _showImagePreviewDialog(
                                context: context,
                                imageUrl: imageUrl,
                                imageUrls: allReceiptUrls,
                                receiptNumber: receiptNumber,
                                store: storeChain,
                                totalValue: totalValue,
                                date: formattedDate,
                                currencySymbol: activeCountry.currencySymbol,
                                colorScheme: colorScheme,
                                strings: strings,
                                docId: docId,
                                storagePath: inv['storage_path']?.toString(),
                                canDelete: isAdmin,
                                inv: inv,
                              );
                            }
                          },
                        ),
                        M3ActionMenu.item(
                          context: context,
                          label: isAr ? 'تحميل صورة الفاتورة' : 'Download Receipt Image',
                          icon: Icons.download_rounded,
                          enabled: imageUrl.isNotEmpty || PendingReceiptPhotos.isPending(inv),
                          onPressed: () => _downloadReceiptPhoto(docId, inv, receiptNumber, isAr),
                        ),
                        if (isAdmin) ...[
                          M3ActionMenu.item(
                            context: context,
                            label: isAr ? 'إعادة فحص OCR بالذكاء الاصطناعي' : 'Re-run AI OCR Scan',
                            icon: Icons.sync_rounded,
                            enabled: !isRechecking,
                            onPressed: () => _promptRecheckOptions(
                              context: context,
                              inv: inv,
                              event: event,
                              eventsMap: eventsMap,
                              strings: strings,
                              colorScheme: colorScheme,
                              activeCountry: activeCountry,
                              isAr: isAr,
                            ),
                          ),
                          M3ActionMenu.divider(),
                          M3ActionMenu.item(
                            context: context,
                            label: isAr ? 'إلغاء وحذف الفاتورة' : 'Cancel & Delete Invoice',
                            icon: Icons.delete_outline_rounded,
                            isDestructive: true,
                            onPressed: () => _confirmAndDeleteInvoice(
                              context: context,
                              docId: docId,
                              receiptNumber: receiptNumber,
                              totalValue: totalValue,
                              currencySymbol: activeCountry.currencySymbol,
                              storagePath: inv['storage_path']?.toString(),
                              imageUrl: imageUrl,
                              strings: strings,
                              colorScheme: colorScheme,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              );
            },
          ),

          // Expanded Itemized Products Table with Barcodes
          if (isExpanded) ...[
            const Divider(height: 1),
            _buildItemizedProductsTable(
              products: products,
              colorScheme: colorScheme,
              activeCountry: activeCountry,
              strings: strings,
              targetCompany: targetCompany,
              isAr: isAr,
            ),
          ],
        ],
      ),
    );
  }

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
    final endItem = ((currentPage + 1) * pageSize).clamp(0, totalItems);
    // Older receipts exist but are not listed yet.
    final listed = _partialList && (_window?.isFull ?? false) ? '$totalItems+' : '$totalItems';

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 460;

        if (isCompact) {
          return Container(
            margin: const EdgeInsets.only(top: 14, bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: colorScheme.outlineVariant.withValues(alpha: 0.6),
              ),
              boxShadow: _admin ? null : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Top row: Range summary & Page indicator
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        isAr
                            ? 'عرض $startItem-$endItem من $listed'
                            : 'Showing $startItem-$endItem of $listed',
                        style: adminText(
                          context,
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(8),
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
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Bottom row: Centered navigation action buttons
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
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
                    const SizedBox(width: 8),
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
                    const SizedBox(width: 16),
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
                    const SizedBox(width: 8),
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

        return Container(
          margin: const EdgeInsets.only(top: 16, bottom: 8),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
            ),
            boxShadow: _admin ? null : [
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
              Flexible(
                child: Text(
                  isAr
                      ? 'عرض $startItem-$endItem من إجمالي $listed'
                      : 'Showing $startItem-$endItem of $listed',
                  style: adminText(
                    context,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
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
      },
    );
  }

  Widget _buildMobileLoadMoreFooter({
    required int totalItems,
    required int currentLimit,
    required ColorScheme colorScheme,
    required bool isAr,
    required VoidCallback onLoadMore,
  }) {
    if (totalItems <= _pageSize) return const SizedBox.shrink();

    final hasMore = currentLimit < totalItems;
    // The «older receipts» button follows instead.
    if (!hasMore && _partialList) return const SizedBox.shrink();
    final remaining = totalItems - currentLimit;

    if (hasMore) {
      return Container(
        margin: const EdgeInsets.only(top: 14, bottom: 24),
        child: Center(
          child: FilledButton.tonalIcon(
            onPressed: onLoadMore,
            icon: const Icon(Icons.expand_more_rounded, size: 18),
            label: Text(
              _partialList
                  ? (isAr ? 'عرض 25 فاتورة إضافية' : 'Load 25 More Invoices')
                  : isAr
                  ? 'عرض 25 فاتورة إضافية (متبقي $remaining من $totalItems)'
                  : 'Load 25 More Invoices ($remaining of $totalItems remaining)',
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
        margin: const EdgeInsets.only(top: 14, bottom: 24),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.check_circle_rounded, size: 16, color: colorScheme.onTertiaryFixedVariant),
            const SizedBox(width: 8),
            Text(
              isAr
                  ? 'تم عرض كافة الـ $totalItems فاتورة بالكامل'
                  : 'All $totalItems invoices displayed',
              style: adminText(
                context,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            if (totalItems > 5) ...[
              const SizedBox(width: 12),
              TextButton.icon(
                onPressed: () {
                  if (_scrollController.hasClients) {
                    _scrollController.animateTo(
                      0,
                      duration: const Duration(milliseconds: 400),
                      curve: Curves.easeOut,
                    );
                  }
                },
                icon: const Icon(Icons.arrow_upward_rounded, size: 14),
                label: Text(
                  isAr ? 'الرجوع للأعلى' : 'Back to top',
                  style: adminStyle(context, const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  visualDensity: VisualDensity.compact,
                ),
              ),
            ],
          ],
        ),
      );
    }
  }

  Widget _buildItemizedProductsTable({
    required List<dynamic> products,
    required ColorScheme colorScheme,
    required CountryCurrency activeCountry,
    required AppStrings strings,
    required String targetCompany,
    required bool isAr,
  }) {
    if (products.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Center(
          child: Text(
            strings.noMatchingInvoices,
            style: adminStyle(context, TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(14.0),
      color: colorScheme.surface,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.format_list_bulleted_rounded, size: 16, color: colorScheme.primary),
              const SizedBox(width: 6),
              Text(
                strings.receiptDetailsTitle,
                style: adminStyle(context, const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
              ),
              const Spacer(),
              Text(
                '${products.length} ${strings.itemsCountLabel}',
                style: adminStyle(context, TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Responsive Data Table for Items & Barcodes
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.7)),
                borderRadius: BorderRadius.circular(10),
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: DataTable(
                  headingRowColor: WidgetStatePropertyAll(colorScheme.surfaceContainerHighest.withValues(alpha: 0.6)),
                  columnSpacing: 18,
                  horizontalMargin: 12,
                  headingRowHeight: 38,
                  dataRowMinHeight: 40,
                  dataRowMaxHeight: 64,
                  columns: [
                    DataColumn(label: Text('#', style: adminStyle(context, const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))),
                    DataColumn(label: Text(strings.productNameCol, style: adminStyle(context, const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))),
                    DataColumn(label: Text(strings.barcodeCol, style: adminStyle(context, const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))),
                    DataColumn(label: Text(strings.quantityCol, style: adminStyle(context, const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))),
                    DataColumn(label: Text('${strings.unitPriceCol} (${activeCountry.currencySymbol})', style: adminStyle(context, const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))),
                    DataColumn(label: Text('${strings.totalPriceCol} (${activeCountry.currencySymbol})', style: adminStyle(context, const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))),
                    DataColumn(label: Text(strings.itemCategoryCol, style: adminStyle(context, const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)))),
                  ],
                  rows: List.generate(products.length, (index) {
                    final item = products[index];
                    final itemMap = item is Map ? Map<String, dynamic>.from(item) : <String, dynamic>{};
                    final name = itemMap['name']?.toString() ?? 'N/A';
                    final barcode = itemMap['barcode']?.toString().trim() ?? '';
                    final qty = itemMap['quantity'] is num ? (itemMap['quantity'] as num).toInt() : 1;
                    final price = itemMap['price'] is num ? (itemMap['price'] as num).toDouble() : 0.0;
                    final lineLabel = ExtractedProductItem.lineTotalLabel(itemMap, arabic: isAr);
                    final isPromo = itemMap['isTargetCompany'] == true;

                    return DataRow(
                      cells: [
                        DataCell(Text('${index + 1}', style: adminStyle(context, const TextStyle(fontSize: 11, fontWeight: FontWeight.w600)))),
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 220),
                            child: Text(
                              name,
                              style: adminStyle(context, TextStyle(
                                fontSize: 12,
                                fontWeight: isPromo ? FontWeight.bold : FontWeight.normal,
                                color: isPromo ? colorScheme.primary : colorScheme.onSurface,
                              )),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                        DataCell(
                          barcode.isNotEmpty
                              ? InkWell(
                                  onTap: () => _copyToClipboard(barcode, context, strings),
                                  borderRadius: BorderRadius.circular(4),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: colorScheme.surfaceContainerHighest,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(color: colorScheme.outlineVariant),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.qr_code_rounded, size: 12),
                                        const SizedBox(width: 4),
                                        Text(
                                          barcode,
                                          style: adminStyle(context, const TextStyle(
                                            fontFamily: 'monospace',
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600,
                                          )),
                                        ),
                                      ],
                                    ),
                                  ),
                                )
                              : Text(
                                  '-',
                                  style: adminStyle(context, TextStyle(fontSize: 12, color: colorScheme.onSurfaceVariant)),
                                ),
                        ),
                        DataCell(Text('$qty', style: adminStyle(context, const TextStyle(fontSize: 12)))),
                        DataCell(Text(price.toStringAsFixed(2), style: adminStyle(context, const TextStyle(fontSize: 12)))),
                        DataCell(Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(lineLabel.primary, style: adminStyle(context, const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                            if (lineLabel.grossNote != null)
                              Text(lineLabel.grossNote!, style: adminStyle(context, TextStyle(fontSize: 9, color: colorScheme.outline))),
                          ],
                        )),
                        DataCell(
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(
                              color: isPromo ? colorScheme.primaryContainer : colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isPromo
                                    ? colorScheme.primary.withValues(alpha: 0.3)
                                    : colorScheme.outlineVariant.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (isPromo) ...[
                                  Icon(Icons.stars_rounded, size: 12, color: colorScheme.primary),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  isPromo ? strings.includedInPromo : strings.generalItem,
                                  style: adminStyle(context, TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isPromo ? colorScheme.onPrimaryContainer : colorScheme.onSurfaceVariant,
                                  )),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  static double _calculateStickyFilterHeight({
    required double screenWidth,
  }) {
    return 66.0;
  }
}

class _StickyInvoicesFilterDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  _StickyInvoicesFilterDelegate({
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
  bool shouldRebuild(covariant _StickyInvoicesFilterDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}

class _BranchStat {
  final String branchName;
  final int invoicesCount;
  final double promoSales;
  final int extractedItems;
  final double percentage;

  const _BranchStat({
    required this.branchName,
    required this.invoicesCount,
    required this.promoSales,
    required this.extractedItems,
    required this.percentage,
  });
}
