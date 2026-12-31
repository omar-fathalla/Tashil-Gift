import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart' hide Bidi, TextDirection;
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;

import 'receipt_issue_dialog.dart' show ReceiptIssueKind, classifyReceiptException, refusalTitles;
import '../../../../core/utils/receipt_photo_upload.dart';
import '../../../../core/widgets/report_scope_line.dart';
import '../../../../core/widgets/rep_app_scope.dart';
import '../../../../core/widgets/saved_data_notice.dart';
import '../../../../core/design/m3_scope.dart';
import '../../../../core/design/tokens.dart';
import '../../../../core/design/bidi.dart';
import '../../../../core/design/widgets/button_group.dart';
import '../../../../core/design/widgets/dialogs.dart';
import '../../../../core/design/widgets/pos_widgets.dart' show EmptyState;
import '../../../../core/design/widgets/search.dart';
import '../../../../core/design/widgets/sheets.dart';
import '../../../../core/design/widgets/snackbars.dart';
import '../../../../core/design/widgets/summary_card.dart';
import '../../../../core/services/firebase_service.dart';
import '../../../../core/services/live_data_freshness.dart';
import '../../../../core/services/ai_receipt_service.dart';
import '../../../../core/services/receipt_deduplication_helper.dart';
import '../../../../core/services/receipt_save_failure.dart' show receiptErrorCode;
import '../../../../core/services/accepted_copy_lookup.dart';
import '../../../../core/services/company_products_service.dart';
import '../../../../core/services/retail_chains_service.dart';
import '../../../../core/localization/app_strings.dart';
import '../../../../core/localization/rep_label.dart';
import '../../../../core/constants/country_currency_config.dart';
import '../../../../core/utils/arabic_numbers_utils.dart';
import '../../../../core/utils/canonical_branch_resolver.dart';
import '../../../../core/utils/error_handler.dart';
import '../../../../core/utils/superseded_refusals.dart';
import '../../../../core/widgets/interactive_receipt_viewer_dialog.dart';
import '../../../../core/services/multi_campaign_receipt_evaluator.dart';
import '../../../admin/data/campaign_content_repository.dart';
import '../../../admin/domain/event_model.dart';
import '../../../company_portal/domain/portal_branch_filter.dart';
import '../../domain/branch_history.dart';
import '../../domain/branch_logs.dart';
import '../../domain/receipt_items.dart';
import '../../domain/rep_branch_store.dart';
import '../../domain/staff_receipts.dart';
import 'branch_first.dart';
import 'receipt_items_view.dart';
import '../../../admin/domain/retail_chain_model.dart';
import '../../../games/presentation/choose_gift_screen.dart';
import '../../../games/presentation/spin_the_wheel_screen.dart';
import '../../../games/presentation/scratch_card_screen.dart';
import '../../../games/presentation/direct_gift_claim_screen.dart';
import '../../../../core/services/branch_stock_gate.dart';

enum PromoterDateFilter { today, custom, all }
enum PromoterStatusFilter { all, accepted, rejected }

/// The delegate's invoices log (TAG-110, M3 kit; see `docs/m3-catalog.md`).
///
/// Built only from the kit, top to bottom:
/// * Container: C-27 dialog opened with [showTashilDialog] (F-17). Full
///   screen with a C-21 app bar on compact (< 600dp), a basic dialog from
///   600dp. The close button keeps the tooltip «إغلاق» (Maestro taps it) and
///   the key `promoter_invoices_close` (Patrol taps it).
/// * Numbers: P-07 [SummaryCard] facts (count, rejected, sales).
/// * Branch: with no pinned branch the log opens on [BranchPickView] and
///   reads nothing until one is picked; then [BranchHeader] (TAG-236). The
///   brand portal's preview keeps its branch chips.
/// * In the rep app (TAG-314): C-09 [TashilSearch], one connected C-05 button
///   group for the date and two C-11 chips for the status.
/// * Filters: C-11 chips (date, status), C-09 search bar, a C-28
///   action sheet for «يوم / فترة» and the C-14 date and date range pickers.
/// * List: C-22 outlined cards; each invoice is a C-23 row (number, time,
///   amount), status and details as `labelMedium` texts in role colours,
///   rejection reasons on `errorContainer`, the image as a C-01 button.
/// * Recheck (admins only, unchanged guards): C-01 tonal button, disabled
///   while that receipt is being rechecked; C-27 dialogs for the options,
///   the success (one primary action chosen by the campaign's game type)
///   and «still rejected».
/// * Messages: C-30 [showTashilSnackBar] inside the dialog's own messenger.
/// * Empty and error: P-06 [EmptyState].
///
/// Staff read the picked branch and period only ([StaffReceipts], TAG-236). A
/// rep reads this phone's receipts and the branch history (TAG-219). The gift
/// screens keep the app's old theme. The dialog adds its own [M3Scope] because its route is built
/// outside the receipt page's scope.
class PromoterInvoicesDialog extends ConsumerStatefulWidget {
  final EventModel event;

  /// The rep page shown inside the brand portal (TAG-193): it starts on the
  /// portal's branch and never reads or changes the rep's own pinned branch.
  final bool isPortalPreview;
  final PortalBranchOption? portalBranch;

  /// TAG-385: reads the campaign's branches, for a campaign of a whole chain
  /// that names a few of them only.
  final Future<PortalBranchIndex> Function()? branches;

  const PromoterInvoicesDialog({
    super.key,
    required this.event,
    this.isPortalPreview = false,
    this.portalBranch,
    this.branches,
  });

  /// Opens the log with the M3 enter and exit transition.
  static Future<void> show(
    BuildContext context,
    EventModel event, {
    bool isPortalPreview = false,
    PortalBranchOption? portalBranch,
    Future<PortalBranchIndex> Function()? branches,
  }) {
    return showTashilDialog<void>(
      context: context,
      builder: (ctx) => PromoterInvoicesDialog(
        event: event,
        isPortalPreview: isPortalPreview,
        portalBranch: portalBranch,
        branches: branches,
      ),
    );
  }

  @override
  ConsumerState<PromoterInvoicesDialog> createState() => _PromoterInvoicesDialogState();
}

class _PromoterInvoicesDialogState extends ConsumerState<PromoterInvoicesDialog> {
  ColorScheme get colorScheme => Theme.of(context).colorScheme;

  /// TAG-279: the rep app has short texts; the web link keeps its own.
  bool get _app => RepAppScope.of(context);

  final SearchController _searchController = SearchController();
  final ScrollController _scrollController = ScrollController();

  String? _selectedBranch; // null or empty string means 'All Branches'

  /// The portal's picked branch is not in this campaign, until the user picks
  /// one here by hand.
  bool _portalBranchMissing = false;
  String? _pinnedBranch;
  PromoterDateFilter _dateFilter = PromoterDateFilter.today; // Defaults to Today per user request
  PromoterStatusFilter _statusFilter = PromoterStatusFilter.all;
  DateTime? _customSelectedDate;
  DateTimeRange? _customSelectedRange;
  final Set<String> _recheckingDocIds = <String>{};
  final Set<String> _expandedDocIds = <String>{};

  static const int _pageSize = 25;
  int _displayedCount = _pageSize;

  /// TAG-236: the saved branch was looked up.
  bool _branchReady = false;

  /// The branch list is on screen, and nothing is read.
  bool _picking = false;

  /// The branch was picked here and nothing was said about pinning it yet.
  bool _offersPin = false;

  /// What staff see; null for a rep and in the portal's preview.
  StaffReceipts? _staff;

  // Stale-While-Revalidate Persistent In-Memory Cache (0ms Instant Render)
  static final Map<String, List<Map<String, dynamic>>> _cachedCampaignInvoices = {};
  Stream<QuerySnapshot<Map<String, dynamic>>>? _invoicesStream;

  // Branch history from the listBranchReceipts callable (anonymous reps only).
  // The rep's anonymous uid changes with a new device / private tab / cleared
  // storage, so the uid-scoped stream alone can show 0 for a branch that has
  // receipts; these rows fill that gap (read-only projection).
  BranchHistory? _history;
  bool _olderFailed = false;
  Timer? _branchRefreshTimer;

  /// TAG-383: the lists kept by the rep app; null on the web link.
  late final BranchLogs? _logs = ref.read(branchLogsProvider);
  AppLifecycleListener? _lifecycle;

  /// The last refresh of [_history] failed.
  bool _refreshFailed = false;

  /// It failed because the phone is offline (TAG-400).
  bool _refreshOffline = false;

  bool get _isAnonymousRep {
    final user = ref.read(firebaseAuthProvider).currentUser;
    return user != null && user.isAnonymous;
  }

  /// The history of the picked branch, or null (all branches, staff, or not
  /// answered yet).
  BranchHistory? get _shownHistory {
    final h = _history;
    return h != null && h.isLoaded && h.branchName == _selectedBranch ? h : null;
  }

  Future<void> _readHistory(BranchHistory history, Future<void> Function() read, {bool older = false}) async {
    var failed = false;
    var offline = false;
    try {
      await read();
    } catch (e) {
      debugPrint('listBranchReceipts unavailable: $e');
      failed = true;
      offline = classifyReceiptException(e) == ReceiptIssueKind.network;
      // The campaign was closed, or the branch left it: nothing saved is shown.
      if (const {'permission-denied', 'not-found'}.contains(receiptErrorCode(e))) unawaited(_logs?.drop(history));
    }
    if (identical(history, _history) && !older) {
      _refreshFailed = failed;
      _refreshOffline = offline;
    }
    // A refresh that worked lets the older page be tried again.
    if (identical(history, _history) && (older || !failed)) _olderFailed = failed;
    if (mounted && identical(history, _history)) setState(() {});
  }

  /// TAG-383: the saved list first, then what the server has.
  Future<void> _openHistory(BranchHistory history) async {
    await _logs?.restore(history);
    if (mounted && identical(history, _history)) setState(() {});
    await _readHistory(history, history.refresh);
  }

  /// Every minute, on «حاول تاني», and when the phone is opened again.
  void _refreshHistory({bool reopened = false}) {
    final h = _history;
    if (!mounted || h == null || h.branchName != _selectedBranch || h.isLoading) return;
    if (reopened) h.reopened();
    final read = _readHistory(h, h.refresh);
    if (_logs != null) setState(() {}); // says that it is updating
    unawaited(read);
  }

  void _loadOlder(BranchHistory history) {
    if (history.isLoading) return;
    final read = _readHistory(history, history.loadOlder, older: true);
    setState(() => _olderFailed = false); // shows the progress
    unawaited(read);
  }

  /// The first day the picked date filter needs, or null when it needs none
  /// («الكل» loads older receipts only when the rep asks).
  DateTime? get _oldestDayNeeded {
    switch (_dateFilter) {
      case PromoterDateFilter.all:
        return null;
      case PromoterDateFilter.today:
        final now = DateTime.now();
        return DateTime(now.year, now.month, now.day);
      case PromoterDateFilter.custom:
        final d = _customSelectedDate ?? _customSelectedRange?.start;
        return d == null ? null : DateTime(d.year, d.month, d.day);
    }
  }

  /// The picked days may have receipts that are not listed yet.
  bool _needsOlder(BranchHistory history) {
    final need = _oldestDayNeeded;
    final oldest = history.oldest;
    return history.hasMore && (need == null || (oldest != null && !oldest.isBefore(need)));
  }

  void _ensureBranchHistory() {
    final b = _selectedBranch;
    if (b == null || b.isEmpty || !_isAnonymousRep || widget.event.id.isEmpty) return;
    var history = _history;
    if (history == null || history.branchName != b || history.campaignId != widget.event.id) {
      final call = ref.read(branchReceiptsCallProvider);
      history = _history = _logs?.open((
            uid: ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
            companySlug: widget.event.companySlug.trim().toLowerCase(),
            campaignId: widget.event.id,
            branchName: b,
          ), call) ??
          BranchHistory(campaignId: widget.event.id, branchName: b, call: call);
      _olderFailed = _refreshFailed = false;
      final h = history;
      WidgetsBinding.instance.addPostFrameCallback((_) => _openHistory(h));
      return;
    }
    // A picked day older than the listed receipts: read back to it.
    if (_oldestDayNeeded != null && _needsOlder(history) && !history.isUnconfirmed && !history.isLoading && !_olderFailed) {
      final h = history;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && identical(h, _history)) _loadOlder(h);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    if (widget.isPortalPreview) {
      _selectedBranch = widget.portalBranch?.nameIn(widget.event);
      _portalBranchMissing = widget.portalBranch != null && _selectedBranch == null;
      _branchReady = true;
    } else {
      _loadPinnedBranch();
    }
    _scrollController.addListener(_onScroll);
    _searchController.addListener(_onSearchText);
    _branchRefreshTimer = Timer.periodic(const Duration(seconds: 60), (_) => _refreshHistory());
    if (_logs != null) _lifecycle = AppLifecycleListener(onResume: () => _refreshHistory(reopened: true));
  }

  @override
  void didUpdateWidget(covariant PromoterInvoicesDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.event.id != oldWidget.event.id ||
        widget.event.companySlug != oldWidget.event.companySlug) {
      _invoicesStream = null; // build opens the new one
    }
  }

  /// Staff of this campaign's company list. The claims may still be loading.
  bool get _isStaffLog => !widget.isPortalPreview && widget.event.id.isNotEmpty && ref.watch(isAdminProvider);

  bool get _roleUnknown {
    final user = ref.read(firebaseAuthProvider).currentUser;
    return !widget.isPortalPreview &&
        user != null &&
        !user.isAnonymous &&
        !ref.watch(isAdminProvider) &&
        ref.watch(authClaimsProvider).isLoading;
  }

  late List<PortalBranchOption> _pickable =
      pickableBranches(widget.event.branchNames, widget.event.branchIds);

  /// TAG-385: the saved branch, when the campaign runs in it without naming it.
  PortalBranchOption? _unnamedBranch;

  /// The ids receipts of the branch [name] are saved with. Empty when the
  /// campaign was saved without ids: then the name decides, on the device.
  List<String> _idsOf(String name) => {
        for (final (i, n) in widget.event.branchNames.indexed)
          if (n.trim() == name && i < widget.event.branchIds.length && widget.event.branchIds[i].trim().isNotEmpty)
            widget.event.branchIds[i].trim(),
        if (_unnamedBranch case final own? when own.name == name && own.id.isNotEmpty) own.id,
      }.toList();

  /// Every branch of the campaign has an id, so a receipt without one is of no
  /// known branch.
  late final bool _branchesHaveIds = _pickable.isNotEmpty && _pickable.every((b) => b.id.isNotEmpty);

  StaffReceiptsView get _staffView {
    final branch = _selectedBranch;
    DateTime? from, until;
    DateTime day(DateTime d, [int plus = 0]) => DateTime(d.year, d.month, d.day + plus);
    switch (_dateFilter) {
      case PromoterDateFilter.today:
        final now = DateTime.now();
        (from, until) = (day(now), day(now, 1));
      case PromoterDateFilter.custom:
        final start = _customSelectedDate ?? _customSelectedRange?.start;
        final end = _customSelectedDate ?? _customSelectedRange?.end;
        if (start != null && end != null) (from, until) = (day(start), day(end, 1));
      case PromoterDateFilter.all:
        break;
    }
    return StaffReceiptsView(
      campaignId: widget.event.id,
      branchIds: branch == null || branch.isEmpty ? const [] : _idsOf(branch),
      from: from,
      until: until,
    );
  }

  StaffReceipts _ensureStaff() {
    final view = _staffView;
    final current = _staff;
    if (current != null && current.view == view) return current;
    current?.close();
    return _staff = StaffReceipts(
      firestore: ref.read(firestoreProvider),
      source: ref.read(liveQuerySourceProvider),
      view: view,
      onChanged: () {
        if (mounted) setState(() {});
      },
    );
  }

  void _pickBranch(String? name) {
    if (_scrollController.hasClients) _scrollController.jumpTo(0);
    setState(() {
      _selectedBranch = name;
      _picking = false;
      _offersPin = name != null && _pinnedBranch == null;
      _displayedCount = _pageSize;
    });
  }

  /// A branch chip of the portal's preview.
  void _pickChip(String? name) => setState(() {
        _selectedBranch = name;
        _portalBranchMissing = false;
        _displayedCount = _pageSize;
      });

  void _initStream() {
    if (_invoicesStream != null) return;
    final firestore = ref.read(firestoreProvider);
    Query<Map<String, dynamic>> query = firestore.collection('receipts_transactions');
    if (widget.event.id.isNotEmpty) {
      query = query.where('campaignId', isEqualTo: widget.event.id);
    } else if (widget.event.companySlug.isNotEmpty) {
      query = query.where('companySlug', isEqualTo: widget.event.companySlug.trim());
    }
    // Anonymous field reps may only read receipts they submitted
    // (firestore.rules: submittedByUid == request.auth.uid).
    final user = ref.read(firebaseAuthProvider).currentUser;
    if (user != null && user.isAnonymous) {
      query = query.where('submittedByUid', isEqualTo: user.uid);
    }
    _invoicesStream = query.snapshots();
  }

  @override
  void dispose() {
    _branchRefreshTimer?.cancel();
    _lifecycle?.dispose();
    _staff?.close();
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.hasClients &&
        _scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 200) {
      setState(() {
        _displayedCount += _pageSize;
      });
    }
  }

  static String _cleanBranchForComparison(String branch) {
    var s = branch.trim().toLowerCase().toEnglishDigits();
    s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '');
    s = s.replaceAll(RegExp(r'[أإآ]'), 'ا');
    s = s.replaceAll('ة', 'ه').replaceAll('ى', 'ي');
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

    // 3. The one longest name fully contained in the detected text. A branch is
    // never chosen by an area word or a number it shares (TAG-343).
    return CanonicalBranchResolver.pickCampaignName(clean, canonicalBranches) ?? clean;
  }

  /// TAG-278, the rep app: the branch was chosen at sign-in, so the log shows
  /// that branch and offers no other.
  bool get _onOwnBranch =>
      RepAppScope.of(context) && _pinnedBranch != null && _pinnedBranch == _selectedBranch;

  // TAG-198: the same saved choice as the page and «الرصيد».
  final RepBranchStore _branchStore = RepBranchStore();
  late PortalBranchIndex _branchIndex = RepBranchStore.indexFor([widget.event]);

  PortalBranchOption _branchFor(String name) => _unnamedBranch?.name == name ? _unnamedBranch! : _branchIndex.branches.firstWhere(
        (b) => b.nameIn(widget.event) == name,
        orElse: () => PortalBranchOption(name: name),
      );

  Future<void> _loadPinnedBranch() async {
    final event = widget.event;
    // Any other campaign says itself which branches it has.
    if (widget.branches != null && _pickable.isNotEmpty && RepBranchStore.needsBranchList(event)) {
      final known = _branchIndex;
      _branchIndex = await widget.branches!().timeout(const Duration(seconds: 5), onTimeout: () => known);
    }
    final saved = await _branchStore.load(_branchIndex, [event]);
    final name = saved == null ? null : repBranchName(_branchIndex, saved, event);
    if (!mounted) return;
    setState(() {
      if (name != null && _pickable.isNotEmpty && saved!.nameIn(event) == null) {
        final own = _unnamedBranch = PortalBranchOption(id: saved.id, name: name);
        _pickable = [own, ..._pickable];
      }
      _branchReady = true;
      if (name != null && _pickable.any((b) => b.name == name)) {
        _pinnedBranch = name;
        _selectedBranch = name;
      } else if (_pickable.length == 1) {
        _selectedBranch = _pickable.single.name;
      } else {
        _picking = _pickable.length > 1;
      }
    });
  }

  /// Test hook (TAG-110): opens the recheck success dialog with these
  /// arguments, so tests can check its one primary action per game type.
  @visibleForTesting
  void debugShowRecheckSuccess({
    required EventModel winningCampaign,
    required String docId,
    String? prizeTitle,
    int totalChances = 1,
    String? resolvedBranchId,
    String? resolvedBranchName,
    List<LinkedGiftAllocation> resolvedLinkedGifts = const [],
    List<SpendAwardRound> awardRounds = const [],
    List<PromotionalRuleItem> appliedRules = const [],
    VoidCallback? onViewAccepted,
  }) {
    _showRecheckSuccessDialog(
      context: context,
      isAr: true,
      strings: AppStrings.of(ref),
      winningCampaign: winningCampaign,
      docId: docId,
      prizeTitle: prizeTitle,
      totalChances: totalChances,
      resolvedBranchId: resolvedBranchId,
      resolvedBranchName: resolvedBranchName,
      resolvedLinkedGifts: resolvedLinkedGifts,
      awardRounds: awardRounds,
      appliedRules: appliedRules,
      onViewAccepted: onViewAccepted,
    );
  }

  /// Test hook (TAG-110): marks a receipt as being rechecked, the state the
  /// recheck button shows while [_executeRecheck] runs.
  @visibleForTesting
  void debugMarkRechecking(String docId) => setState(() => _recheckingDocIds.add(docId));

  /// Messages shown inside the dialog (the app's own messenger is behind it).
  /// On the Scaffold, not on its messenger: the message is looked up from below it.
  final GlobalKey _scaffoldKey = GlobalKey();

  void _snack(String message) {
    final ctx = _scaffoldKey.currentContext;
    if (ctx == null) return;
    showTashilSnackBar(ctx, message);
  }

  Future<void> _togglePinBranch(String branchName) async {
    final strings = AppStrings.of(ref);
    final unpin = _pinnedBranch == branchName;
    if (unpin) {
      await _branchStore.clear(_branchFor(branchName), [widget.event]);
    } else {
      await _branchStore.save(_branchFor(branchName), _branchIndex, [widget.event]);
    }
    if (!mounted) return;
    setState(() {
      _pinnedBranch = unpin ? null : branchName;
      _offersPin = false;
    });
    _snack(unpin ? strings.branchUnpinnedSuccess : '${strings.branchPinnedSuccess}: $branchName');
  }

  /// TAG-382: the items of the receipts opened in the app, by receipt.
  final Map<String, ReceiptItems> _items = {};

  /// Asked for once, the first time the card is opened, and again only when
  /// the receipt itself changed.
  ReceiptItems _itemsOf(String docId, Map<String, dynamic> data) {
    final campaign = '${data['campaignId'] ?? ''}'.trim();
    final branch = _selectedBranch;
    final version = '$branch|${data['status']}|${data['target_company_total']}|${data['total_value']}';
    final known = _items[docId];
    if (known != null && known.version == version) return known;
    final items = _items[docId] = ReceiptItems(
      call: ref.read(branchReceiptsCallProvider),
      campaignId: campaign.isEmpty ? widget.event.id : campaign,
      branchName: branch,
      receiptId: docId,
      version: version,
      savedLines: data['extracted_products'],
    );
    unawaited(items.load());
    return items;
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

  void _copyText(String text, String message) {
    Clipboard.setData(ClipboardData(text: text));
    _snack(message);
  }

  bool _matchesDateFilter(DateTime? dt) {
    if (_dateFilter == PromoterDateFilter.all || dt == null) return true;
    final now = DateTime.now();

    switch (_dateFilter) {
      case PromoterDateFilter.today:
        return dt.year == now.year && dt.month == now.month && dt.day == now.day;
      case PromoterDateFilter.custom:
        if (_customSelectedDate != null) {
          return dt.year == _customSelectedDate!.year &&
              dt.month == _customSelectedDate!.month &&
              dt.day == _customSelectedDate!.day;
        }
        if (_customSelectedRange != null) {
          final start = DateTime(
            _customSelectedRange!.start.year,
            _customSelectedRange!.start.month,
            _customSelectedRange!.start.day,
          );
          final end = DateTime(
            _customSelectedRange!.end.year,
            _customSelectedRange!.end.month,
            _customSelectedRange!.end.day,
            23,
            59,
            59,
          );
          return dt.isAfter(start.subtract(const Duration(seconds: 1))) &&
              dt.isBefore(end.add(const Duration(seconds: 1)));
        }
        return true;
      case PromoterDateFilter.all:
        return true;
    }
  }

  /// [accepted] is null while a receipt is under review: it is only in «الكل».
  bool _matchesStatusFilter(bool? accepted) {
    switch (_statusFilter) {
      case PromoterStatusFilter.all:
        return true;
      case PromoterStatusFilter.accepted:
        return accepted == true;
      case PromoterStatusFilter.rejected:
        return accepted == false;
    }
  }

  DateTime? _parseDateTime(dynamic timestampVal, dynamic dateStrVal) {
    if (timestampVal is Timestamp) {
      return timestampVal.toDate();
    }
    if (timestampVal is DateTime) {
      return timestampVal;
    }
    if (dateStrVal != null && dateStrVal.toString().isNotEmpty) {
      try {
        final raw = dateStrVal.toString().trim();
        final parts = raw.split(RegExp(r'[/.-]'));
        if (parts.length == 3) {
          final p0 = int.tryParse(parts[0]) ?? 1;
          final p1 = int.tryParse(parts[1]) ?? 1;
          final p2 = int.tryParse(parts[2]) ?? 2026;
          if (p2 > 1000) {
            // d/m/y or y/m/d
            if (p0 > 1000) {
              return DateTime(p0, p1, p2);
            } else {
              return DateTime(p2, p1, p0);
            }
          }
        }
      } catch (_) {}
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(ref);
    final isAr = strings.isAr;
    final activeCountry = ref.watch(activeCountryProvider);
    final currencySymbol = activeCountry.currencySymbolFor(strings.languageCode);

    final roleUnknown = _roleUnknown;
    final isStaff = _isStaffLog;

    return M3Scope(
      child: Directionality(
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
        // The kit's theme is read from a context inside the scope.
        child: Builder(
          builder: (context) => _buildBody(
            context,
            strings,
            isAr,
            activeCountry,
            currencySymbol,
            roleUnknown: roleUnknown,
            isStaff: isStaff,
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AppStrings strings,
    bool isAr,
    CountryCurrency activeCountry,
    String currencySymbol, {
    required bool roleUnknown,
    required bool isStaff,
  }) {
    if (!_branchReady || roleUnknown) {
      return _buildFrame(
        context: context,
        strings: strings,
        isAr: isAr,
        summary: null,
        filters: null,
        slivers: const [_loadingSliver],
      );
    }
    if (_picking) {
      return _buildFrame(
        context: context,
        strings: strings,
        isAr: isAr,
        summary: null,
        filters: null,
        showDeviceNote: false,
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
            sliver: SliverToBoxAdapter(
              child: BranchPickView(
                strings: strings,
                branches: _pickable,
                selected: _selectedBranch,
                // A rep's own receipts are on this phone: not slower.
                allLabel: isStaff ? strings.branchFirstAllSlower : strings.branchFirstAll,
                onPicked: _pickBranch,
              ),
            ),
          ),
        ],
      );
    }
    if (isStaff) {
      return _buildStaffLog(context, strings, isAr, activeCountry, currencySymbol);
    }
    _initStream();
    _ensureBranchHistory();
    return _buildRepLog(context, strings, isAr, activeCountry, currencySymbol);
  }

  static const Widget _loadingSliver = SliverFillRemaining(
    hasScrollBody: false,
    child: Center(child: CircularProgressIndicator()),
  );

  /// TAG-236: staff see the receipts of the picked branch and period, live.
  Widget _buildStaffLog(
    BuildContext context,
    AppStrings strings,
    bool isAr,
    CountryCurrency activeCountry,
    String currencySymbol,
  ) {
    final staff = _ensureStaff();
    final failed = staff.freshness.state == DataFreshness.failed;
    if (failed && staff.docs.isEmpty) {
      return _buildFrame(
        context: context,
        strings: strings,
        isAr: isAr,
        summary: null,
        filters: null,
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: _buildErrorState(context, strings, staff.freshness.error, onRetry: staff.refresh),
          ),
        ],
      );
    }
    final docs = staff.docs;
    return _buildLog(
      context: context,
      strings: strings,
      isAr: isAr,
      activeCountry: activeCountry,
      currencySymbol: currencySymbol,
      campaignInvoices: _parsed(docs, () => [
            for (final d in docs) MapEntry(d.id, d.data() as Map<String, dynamic>? ?? const {}),
          ]),
      waiting: !staff.isAnswered && !failed,
      staff: staff,
    );
  }

  /// This phone's receipts (or everything the portal's preview may read), with
  /// the branch history of a rep.
  Widget _buildRepLog(
    BuildContext context,
    AppStrings strings,
    bool isAr,
    CountryCurrency activeCountry,
    String currencySymbol,
  ) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _invoicesStream,
      builder: (context, snapshot) {
        final cacheKey = widget.event.id.isNotEmpty ? widget.event.id : widget.event.companySlug;
        // The rep app keeps the branch's list itself, and wipes it (TAG-383).
        final cachedInvoices = _logs == null ? _cachedCampaignInvoices[cacheKey] : null;

        if (snapshot.hasError && _shownHistory == null && (cachedInvoices == null || cachedInvoices.isEmpty)) {
          return _buildFrame(
            context: context,
            strings: strings,
            isAr: isAr,
            summary: null,
            filters: null,
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildErrorState(context, strings, snapshot.error),
              ),
            ],
          );
        }

        // Stale-While-Revalidate: render immediately in 0ms!
        var campaignInvoices = cachedInvoices ?? const <Map<String, dynamic>>[];
        if (_logs != null) {
          final own = snapshot.data;
          final history = _shownHistory?.rows ?? const <Map<String, dynamic>>[];
          campaignInvoices = _parsed((own, history), () => _ownAndBranch(own, history));
        } else if (snapshot.data case final data?) {
          final history = _shownHistory?.rows ?? const <Map<String, dynamic>>[];
          campaignInvoices = _cachedCampaignInvoices[cacheKey] = _parsed((data, history), () => _ownAndBranch(data, history));
        }

        return _buildLog(
          context: context,
          strings: strings,
          isAr: isAr,
          activeCountry: activeCountry,
          currencySymbol: currencySymbol,
          campaignInvoices: campaignInvoices,
          waiting: snapshot.connectionState == ConnectionState.waiting,
        );
      },
    );
  }

  static List<MapEntry<String, Map<String, dynamic>>> _ownAndBranch(
    QuerySnapshot<Map<String, dynamic>>? own,
    List<Map<String, dynamic>> history,
  ) {
    final docs = own?.docs ?? const [];
    final ownIds = docs.map((d) => d.id).toSet();
    return [
      for (final doc in docs) MapEntry(doc.id, doc.data()),
      for (final r in history)
        if (!ownIds.contains((r['id'] ?? '').toString())) MapEntry((r['id'] ?? '').toString(), r),
    ];
  }

  /// The campaign's branches as the event writes them.
  late final List<String> _canonicalBranches =
      widget.event.branchNames.map((b) => b.trim()).where((b) => b.isNotEmpty).toList();

  Object? _parsedFrom;
  List<Map<String, dynamic>> _parsedRows = const [];

  /// The receipts with their status and branch, worked out once per answer and
  /// not again with every letter of a search (TAG-236).
  List<Map<String, dynamic>> _parsed(
    Object from,
    List<MapEntry<String, Map<String, dynamic>>> Function() rows,
  ) {
    if (_parsedFrom == from) return _parsedRows;
    _parsedFrom = from;
    return _parsedRows = _parse(rows());
  }

  /// Accepted (true), rejected (false), or still under review (null).
  static bool? _isAccepted(Map<String, dynamic> data) {
    if (data['status'] == 'pending_review') return null;
    if (data['is_valid'] == true || data['status'] == 'accepted' || data['isValid'] == true) return true;
    final unmet = (data['unfulfilled_conditions'] as List?)?.isNotEmpty ?? false;
    if (data['is_valid'] == false || data['status'] == 'rejected' || data['isValid'] == false || unmet) return false;
    return true;
  }

  List<Map<String, dynamic>> _parse(List<MapEntry<String, Map<String, dynamic>>> rows) {
    final canonicalBranches = _canonicalBranches;
    final List<Map<String, dynamic>> parsedInvoices = [];
    for (final row in rows) {
      final doc = (id: row.key);
      final data = row.value;
      final cId = (data['campaignId'] ?? data['event_id'] ?? data['eventId'] ?? '').toString().trim();
      final cSlug = (data['companySlug'] ?? data['company_slug'] ?? '').toString().trim().toLowerCase();
      final targetComp = (data['targetCompany'] ?? data['target_company'] ?? '').toString().trim().toLowerCase();

      final eventSlug = widget.event.companySlug.trim().toLowerCase();
      final eventTarget = widget.event.targetCompany.trim().toLowerCase();

      final bool matchesCampaign = (widget.event.id.isNotEmpty && cId == widget.event.id) ||
          (widget.event.id.isEmpty && eventSlug.isNotEmpty && cSlug == eventSlug) ||
          (widget.event.id.isEmpty && eventTarget.isNotEmpty && targetComp.contains(eventTarget));

      if (!matchesCampaign) continue;

      final rawBranch = (data['branch_detected'] ?? data['branch_name'] ?? data['branch'] ?? '').toString().trim();
      final identity = CanonicalBranchResolver.resolve(
        branchIds: widget.event.branchIds,
        branchNames: canonicalBranches,
        branchId: (data['branch_id'] ?? '').toString(),
        detectedName: rawBranch,
        receiptNumber: (data['receipt_number'] ?? '').toString(),
      );
      final own = _unnamedBranch;
      final canonicalBranch = own != null &&
              isReceiptOfUnnamedBranch(
                own,
                widget.event,
                branchId: (data['branch_id'] ?? '').toString(),
                branchName: rawBranch,
                receiptNumber: (data['receipt_number'] ?? '').toString(),
              )
          ? own.name
          : identity.certain && identity.name.trim().isNotEmpty
              ? identity.name.trim()
              : rawBranch;

      if (isSupersededRefusal(data)) continue;

      parsedInvoices.add({
        'docId': doc.id,
        'id': doc.id,
        ...data,
        'is_computed_valid': _isAccepted(data),
        'canonical_branch': canonicalBranch,
        'raw_branch': rawBranch,
      });
    }
    return parsedInvoices;
  }

  /// [query] in lower case with English digits.
  static bool _matchesSearch(Map<String, dynamic> inv, String query) {
    if (query.isEmpty) return true;
    String text(Object? v) => (v ?? '').toString().trim().toLowerCase();
    return text(inv['receipt_number']).contains(query) ||
        text(inv['customerPhone'] ?? inv['customer_phone']).toEnglishDigits().contains(query) ||
        text(inv['customerName'] ?? inv['customer_name']).contains(query) ||
        text(inv['receipt_date']).contains(query) ||
        text(inv['canonical_branch']).contains(query) ||
        text(inv['raw_branch']).contains(query) ||
        text(inv['store_chain_detected'] ?? inv['retail_chain_name']).contains(query);
  }

  static String _searchText(String typed) => typed.trim().toLowerCase().toEnglishDigits();

  /// [staff] is null for a rep and in the portal's preview.
  Widget _buildLog({
    required BuildContext context,
    required AppStrings strings,
    required bool isAr,
    required CountryCurrency activeCountry,
    required String currencySymbol,
    required List<Map<String, dynamic>> campaignInvoices,
    required bool waiting,
    StaffReceipts? staff,
  }) {
    final canonicalBranches = _canonicalBranches;

    // Compute Invoice Counts per Canonical Branch (the preview's chips)
    final Map<String, int> branchInvoiceCounts = {};
    for (final b in canonicalBranches) {
      branchInvoiceCounts[b] = 0;
    }
    for (final inv in campaignInvoices) {
      if (_matchesStatusFilter(inv['is_computed_valid'] as bool?)) {
        final b = inv['canonical_branch'] as String;
        if (branchInvoiceCounts.containsKey(b)) {
          branchInvoiceCounts[b] = (branchInvoiceCounts[b] ?? 0) + 1;
        }
      }
    }

    // 4. Apply Search & Filters
    final searchQuery = _searchText(_searchController.text);

    final branchFromServer = staff != null && staff.view.branchIds.isNotEmpty;

    // The picked branch and period, whatever is typed.
    final inPeriod = campaignInvoices.where((inv) {
      // 1. Strict Branch Filter (Exact Canonical Match)
      final canonicalBranch = (inv['canonical_branch'] ?? '').toString();
      if (!branchFromServer && _selectedBranch != null && _selectedBranch!.isNotEmpty) {
        if (canonicalBranch != _selectedBranch) {
          return false;
        }
      }

      // 2. Date Filter
      final dt = _parseDateTime(inv['timestamp'], inv['receipt_date']);
      if (!_matchesDateFilter(dt)) {
        return false;
      }

      return true;
    }).toList();
    final inScope = inPeriod.where((inv) => _matchesSearch(inv, searchQuery)).toList();
    final filteredInvoices =
        inScope.where((inv) => _matchesStatusFilter(inv['is_computed_valid'] as bool?)).toList();

    // TAG-236: the counts are of the listed branch, period and search. The
    // portal's preview still counts everything it read.
    final counted = widget.isPortalPreview ? campaignInvoices : inScope;
    final acceptedCount = counted.where((inv) => inv['is_computed_valid'] == true).length;
    final rejectedCount = counted.where((inv) => inv['is_computed_valid'] == false).length;

    // Sort by timestamp descending (newest first)
    filteredInvoices.sort((a, b) {
      final dtA = _parseDateTime(a['timestamp'], a['receipt_date']) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      final dtB = _parseDateTime(b['timestamp'], b['receipt_date']) ??
          DateTime.fromMillisecondsSinceEpoch(0);
      return dtB.compareTo(dtA);
    });

    // TAG-287: only accepted receipts are sales. A refused receipt, or one
    // still under review, is listed but not added.
    double totalSales = 0.0;
    for (final inv in filteredInvoices) {
      if (inv['is_computed_valid'] != true) continue;
      final val = (inv['target_company_total'] ?? inv['total_value'] as num?)?.toDouble() ?? 0.0;
      totalSales += val;
    }

    // TAG-383: the branch's list in the rep app, and whether its numbers are
    // known. A saved list with nothing on the picked days (a new day) is not a
    // zero until the server says so.
    final log = _logs != null && staff == null && _history?.branchName == _selectedBranch ? _history : null;
    final unknown = log != null &&
        (log.isLoaded ? inPeriod.isEmpty && !log.isCurrent : inPeriod.isEmpty || !_refreshFailed);

    // Nothing to show: the error says it alone, with one button.
    final nothing = unknown && filteredInvoices.isEmpty && _refreshFailed && !log.isLoading && !log.isLoaded;
    // TAG-400: there is a saved list, with nothing on the picked days. That is
    // not an error: its age stays above, and the button is there.
    final savedWithout = unknown && filteredInvoices.isEmpty && _refreshFailed && log.isLoaded;

    final Widget list;
    if (unknown && filteredInvoices.isEmpty) {
      list = nothing
          ? SliverToBoxAdapter(
              child: _buildErrorState(
                context,
                strings,
                strings.repLogLoadFailed,
                title: _refreshOffline ? strings.accountOffline : null,
                onRetry: _refreshHistory,
              ),
            )
          : savedWithout
          ? SliverToBoxAdapter(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: strings.repLogSavedNone(oneDay: _oneDay, range: _customSelectedRange != null),
                message: strings.repLogSavedNoneHint,
              ),
            )
          : _loadingSliver;
    } else if (filteredInvoices.isEmpty && log != null && !log.isCurrent && !_refreshFailed) {
      // «No receipts» of this search or status is the server's word, too.
      list = _loadingSliver;
    } else if (waiting && (campaignInvoices.isEmpty || (staff != null && filteredInvoices.isEmpty))) {
      list = _loadingSliver;
    } else if (filteredInvoices.isEmpty) {
      list = SliverToBoxAdapter(child: _buildEmptyState(context, strings));
    } else {
      list = _buildInvoicesList(
        context: context,
        strings: strings,
        invoices: filteredInvoices,
        currencySymbol: currencySymbol,
        activeCountry: activeCountry,
        isAr: isAr,
      );
    }

    // A number that is not the whole number never looks like it.
    final partial = unknown || (staff != null && !staff.isAnswered);
    // The rest of the picked day is still on the server.
    final ofDay = log != null && log.isLoaded && _oldestDayNeeded != null && _needsOlder(log) ? '+' : '';
    final more = (staff?.hasMore ?? false) || (_shownHistory?.hasMore ?? false) ? '+' : '';
    String shown(Object n, [String more = '']) => partial ? '…' : '$n$more';

    return _buildFrame(
      context: context,
      strings: strings,
      isAr: isAr,
      summary: _buildSummary(
        context: context,
        strings: strings,
        filteredCount: shown(filteredInvoices.length, staff == null ? ofDay : more),
        rejected: rejectedCount == 0 ? null : shown(rejectedCount, staff == null ? ofDay : more),
        sales: _statusFilter == PromoterStatusFilter.rejected
            ? null
            : shown(
                totalSales.toStringAsFixed(totalSales == totalSales.roundToDouble() ? 0 : 2),
                staff == null ? ofDay : more,
              ),
        currencySymbol: currencySymbol,
        isAr: isAr,
      ),
      filters: _buildFilterControls(
        context: context,
        strings: strings,
        searchable: inPeriod,
        availableBranches: canonicalBranches,
        branchCounts: branchInvoiceCounts,
        totalCount: campaignInvoices.length,
        acceptedCount: shown(acceptedCount, more),
        rejectedCount: shown(rejectedCount, more),
        isAr: isAr,
      ),
      slivers: [
        if (staff != null && campaignInvoices.isNotEmpty)
          SliverToBoxAdapter(
            child: SavedDataNotice(
              freshness: staff.freshness,
              isAr: isAr,
              newestOnly: partial && !staff.view.isPaged,
              padding: const EdgeInsets.fromLTRB(TashilSpacing.lg, TashilSpacing.sm, TashilSpacing.lg, 0),
              onRefresh: staff.refresh,
            ),
          ),
        if (log != null && !nothing) SliverToBoxAdapter(child: _buildLogAge(context, strings, log)),
        if (_shownHistory case final h? when h.otherSessionCount > 0 && !_app)
          SliverToBoxAdapter(child: _buildOtherSessionsNote(context, strings.repLogOtherDevice(h.otherSessionCount))),
        list,
        if (_shownHistory case final h? when _needsOlder(h) && !h.isUnconfirmed)
          SliverToBoxAdapter(
            child: _buildOlderFooter(
              context,
              strings,
              text: strings.repLogNewestOnly(h.rows.length),
              loading: h.isLoading,
              failed: _olderFailed,
              onPressed: () => _loadOlder(h),
            ),
          ),
        if (staff != null && staff.hasMore)
          SliverToBoxAdapter(
            child: _buildOlderFooter(
              context,
              strings,
              text: strings.receiptsNewestOnly(staff.docs.length),
              loading: staff.isLoadingOlder,
              failed: staff.olderFailed,
              onPressed: staff.loadOlder,
            ),
          ),
      ],
    );
  }

  /// Full screen on compact, a basic dialog from 600dp. Both carry their own
  /// [ScaffoldMessenger] so messages show above the dialog.
  Widget _buildFrame({
    required BuildContext context,
    required AppStrings strings,
    required bool isAr,
    required Widget? summary,
    required Widget? filters,
    required List<Widget> slivers,
    bool showDeviceNote = true,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final size = MediaQuery.sizeOf(context);
    final compact = size.width < TashilSizes.compactMax;
    final isAnonymous = ref.read(firebaseAuthProvider).currentUser?.isAnonymous ?? false;

    final close = IconButton(
      key: const ValueKey('promoter_invoices_close'),
      icon: const Icon(Icons.close_rounded),
      tooltip: strings.close,
      onPressed: () => Navigator.of(context).pop(),
    );

    final heading = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(RepAppScope.of(context) ? strings.repMenuInvoices : strings.promoterInvoicesDialogTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(
          '${widget.event.eventName} — ${widget.event.targetCompany}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );

    final content = CustomScrollView(
      controller: _scrollController,
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (isAnonymous && showDeviceNote && !_app)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TashilSpacing.lg,
                    TashilSpacing.sm,
                    TashilSpacing.lg,
                    0,
                  ),
                  child: Text(
                    strings.repLogDeviceNote,
                    key: const Key('promoter_invoices_device_note'),
                    style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ?summary,
              ?filters,
            ],
          ),
        ),
        ...slivers,
      ],
    );

    if (compact) {
      return Dialog.fullscreen(
        child: ScaffoldMessenger(
          child: Scaffold(
            key: _scaffoldKey,
            appBar: AppBar(
              automaticallyImplyLeading: false,
              leading: close,
              title: heading,
            ),
            body: content,
          ),
        ),
      );
    }

    return Dialog(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 980,
          maxHeight: (size.height * 0.88).clamp(0, 920),
        ),
        child: SizedBox(
          height: (size.height * 0.88).clamp(0, 920),
          child: ScaffoldMessenger(
            child: Scaffold(
              key: _scaffoldKey,
              backgroundColor: scheme.surfaceContainerHigh,
              body: Column(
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
                            style: textTheme.headlineSmall,
                            child: heading,
                          ),
                        ),
                        close,
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Expanded(child: content),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Count, rejected and sales for the current filters (P-07 facts). [sales]
  /// is null on «المرفوضة», where nothing is a sale.
  Widget _buildSummary({
    required BuildContext context,
    required AppStrings strings,
    required String filteredCount,
    required String? rejected,
    required String? sales,
    required String currencySymbol,
    required bool isAr,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        TashilSpacing.lg,
        TashilSpacing.md,
        TashilSpacing.lg,
        0,
      ),
      child: SummaryCard(
        icon: Icons.receipt_long_rounded,
        title: strings.repLogShown,
        labels: [
          if (!_app && _pinnedBranch != null && _pinnedBranch!.isNotEmpty)
            SummaryLabel(
              _pinnedBranch!,
              container: scheme.secondaryContainer,
              onContainer: scheme.onSecondaryContainer,
            ),
        ],
        trailingValue: strings.repLogCount(filteredCount, app: _app),
        facts: [
          // The app has it on its filter, just below.
          if (rejected != null && !_app)
            SummaryFact(
              label: strings.repLogRejectedFilter,
              value: strings.repLogRejectedCount(rejected),
              icon: Icons.cancel_rounded,
            ),
          if (sales != null)
            SummaryFact(
              label: strings.repLogSales,
              value: '$sales $currencySymbol',
              icon: Icons.payments_rounded,
            ),
        ],
        margin: EdgeInsets.zero,
      ),
    );
  }

  Widget _buildFilterControls({
    required BuildContext context,
    required AppStrings strings,
    required List<Map<String, dynamic>> searchable,
    required List<String> availableBranches,
    required Map<String, int> branchCounts,
    required int totalCount,
    required String acceptedCount,
    required String rejectedCount,
    required bool isAr,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final hasBranch = _selectedBranch != null && _selectedBranch!.isNotEmpty;

    Widget chipRow(List<Widget> chips) => SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
          child: Row(
            children: [
              for (final (i, c) in chips.indexed) ...[
                if (i > 0) const SizedBox(width: TashilSpacing.sm),
                c,
              ],
            ],
          ),
        );

    return Padding(
      padding: const EdgeInsets.only(top: TashilSpacing.md, bottom: TashilSpacing.sm),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_portalBranchMissing)
            Padding(
              padding: const EdgeInsets.fromLTRB(TashilSpacing.lg, 0, TashilSpacing.lg, TashilSpacing.sm),
              child: ReportScopeLine(text: strings.portalBranchNotInCampaign(widget.portalBranch!.name)),
            ),
          // 1. Branch
          if (widget.isPortalPreview) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
              child: Text(strings.branchField, style: textTheme.titleSmall),
            ),
            const SizedBox(height: TashilSpacing.xs),
            chipRow([
              ChoiceChip(
                avatar: const Icon(Icons.all_inclusive_rounded),
                label: Text('${strings.promoterAllBranchesOption} ($totalCount)'),
                selected: !hasBranch,
                onSelected: (_) => _pickChip(null),
              ),
              for (final branchName in availableBranches)
                ChoiceChip(
                  label: Text('$branchName (${branchCounts[branchName] ?? 0})'),
                  selected: _selectedBranch == branchName,
                  onSelected: (selected) => _pickChip(selected ? branchName : null),
                ),
            ]),
            const SizedBox(height: TashilSpacing.md),
          ] else if (_pickable.isNotEmpty && !_onOwnBranch) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
              child: BranchHeader(
                strings: strings,
                branch: hasBranch ? _selectedBranch : null,
                isPinned: hasBranch && _pinnedBranch == _selectedBranch,
                offersPin: _offersPin,
                onTogglePin: () => _togglePinBranch(_selectedBranch!),
                onDismissOffer: () => setState(() => _offersPin = false),
                onChange: _pickable.length > 1 ? () => setState(() => _picking = true) : null,
              ),
            ),
            const SizedBox(height: TashilSpacing.md),
          ],

          // 2. Search (C-09)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
            child: _app ? _buildAppSearch(strings, searchable) : _buildSearchField(strings),
          ),
          const SizedBox(height: TashilSpacing.md),

          // 3. Date and status (C-11)
          if (_app) ...[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
              child: _buildDateGroup(context, strings, isAr),
            ),
            const SizedBox(height: TashilSpacing.sm),
            chipRow([
              _buildStatusToggle(
                '${strings.repLogAcceptedFilter(app: true)} $acceptedCount',
                PromoterStatusFilter.accepted,
              ),
              _buildStatusToggle(
                '${strings.repLogRejectedFilter} $rejectedCount',
                PromoterStatusFilter.rejected,
              ),
            ]),
          ] else ...[
            chipRow(_buildDateFilterChips(context, strings, isAr)),
            const SizedBox(height: TashilSpacing.sm),
            chipRow(_buildStatusFilterChips(strings, acceptedCount, rejectedCount, isAr)),
          ],
        ],
      ),
    );
  }

  /// TAG-314: the kit's own search. It looks in the receipts already on the
  /// page; what is chosen or typed then filters the list.
  Widget _buildAppSearch(AppStrings strings, List<Map<String, dynamic>> searchable) {
    return TashilSearch(
      controller: _searchController,
      hintText: strings.repLogSearch(app: true),
      flat: true,
      clearable: true,
      texts: TashilSearchTexts(
        recent: strings.repLogRecent,
        removeRecent: strings.repLogRemoveRecent,
        clear: strings.repLogClear,
        noResults: strings.repLogNoResults,
        results: strings.repLogResults,
      ),
      search: (typed, _) {
        final query = _searchText(typed);
        String text(Object? v) => (v ?? '').toString().trim();
        return [
          SearchResultGroup('', [
            for (final inv in searchable)
              if (_matchesStatusFilter(inv['is_computed_valid'] as bool?) && _matchesSearch(inv, query))
                () {
                  final name = text(inv['customerName'] ?? inv['customer_name']);
                  final phone = text(inv['customerPhone'] ?? inv['customer_phone']);
                  final number = text(inv['receipt_number']);
                  final lines = [number, name, phone].where((s) => s.isNotEmpty).toList();
                  return SearchResult(
                    leading: const Icon(Icons.receipt_long_rounded),
                    title: lines.firstOrNull ?? '',
                    subtitle: lines.length < 2 ? null : lines.skip(1).map(Bidi.auto).join(' · '),
                  );
                }(),
          ]),
        ];
      },
    );
  }

  String _lastSearch = '';

  /// The app's search is a page of its own, so the list follows its text.
  void _onSearchText() {
    if (!mounted || !_app || _searchController.text == _lastSearch) return;
    setState(() {
      _lastSearch = _searchController.text;
      _displayedCount = _pageSize;
    });
  }

  /// TAG-314: one connected group; the date button carries the chosen day.
  Widget _buildDateGroup(BuildContext context, AppStrings strings, bool isAr) {
    return ButtonGroup<PromoterDateFilter>(
      key: const ValueKey('promoter_invoices_dates'),
      variant: ButtonGroupVariant.connected,
      expand: true,
      selected: {_dateFilter},
      // Also for the button already on: the date can be changed again.
      onPressed: (filter) {
        if (filter == PromoterDateFilter.custom) {
          _showAnimatedDateSelectionSheet(context: context, strings: strings, isAr: isAr);
        } else {
          _setDateFilter(filter);
        }
      },
      items: [
        ButtonGroupItem(value: PromoterDateFilter.today, label: strings.repLogToday(app: true)),
        ButtonGroupItem(
          value: PromoterDateFilter.custom,
          label: _customDateLabel ?? strings.repLogDate(app: true),
          flex: _customDateLabel == null ? 1 : 2,
        ),
        ButtonGroupItem(value: PromoterDateFilter.all, label: strings.repLogAllDays(app: true)),
      ],
    );
  }

  void _setDateFilter(PromoterDateFilter filter) => setState(() {
        _dateFilter = filter;
        _customSelectedDate = null;
        _customSelectedRange = null;
        _displayedCount = _pageSize;
      });

  /// The chosen day or range, or null.
  String? get _customDateLabel {
    if (_customSelectedDate case final day?) return DateFormat('dd/MM/yyyy').format(day);
    if (_customSelectedRange case final range?) {
      final format = DateFormat('dd/MM');
      return '${format.format(range.start)} - ${format.format(range.end)}';
    }
    return null;
  }

  /// Neither chosen means both; a second tap goes back to that.
  Widget _buildStatusToggle(String label, PromoterStatusFilter filter) => FilterChip(
        label: Text(label),
        selected: _statusFilter == filter,
        onSelected: (on) => setState(() {
          _statusFilter = on ? filter : PromoterStatusFilter.all;
          _displayedCount = _pageSize;
        }),
      );

  Widget _buildSearchField(AppStrings strings) {
    return SearchBar(
      controller: _searchController,
      hintText: strings.repLogSearch(),
      leading: const Icon(Icons.search_rounded),
      trailing: [
        if (_searchController.text.isNotEmpty)
          IconButton(
            icon: const Icon(Icons.clear_rounded),
            tooltip: strings.repLogClear,
            onPressed: () {
              _searchController.clear();
              setState(() {
                _displayedCount = _pageSize;
              });
            },
          ),
      ],
      onChanged: (_) {
        setState(() {
          _displayedCount = _pageSize;
        });
      },
    );
  }

  List<Widget> _buildDateFilterChips(
    BuildContext context,
    AppStrings strings,
    bool isAr,
  ) {
    return [
      _buildDateChip(
        label: strings.repLogToday(app: _app),
        filter: PromoterDateFilter.today,
        icon: Icons.today_rounded,
      ),
      _buildCustomDateChip(context: context, strings: strings, isAr: isAr),
      _buildDateChip(
        label: strings.repLogAllDays(),
        filter: PromoterDateFilter.all,
      ),
    ];
  }

  Widget _buildDateChip({
    required String label,
    required PromoterDateFilter filter,
    IconData? icon,
  }) {
    return FilterChip(
      avatar: icon != null ? Icon(icon) : null,
      label: Text(label),
      selected: _dateFilter == filter,
      onSelected: (_) => _setDateFilter(filter),
    );
  }

  /// «يوم / فترة»: one day or a range. When a custom date is set, the chip
  /// shows it and gets a clear button (C-11 input-chip pattern).
  Widget _buildCustomDateChip({
    required BuildContext context,
    required AppStrings strings,
    required bool isAr,
  }) {
    final isCustomActive = _dateFilter == PromoterDateFilter.custom;
    final customLabel = _customDateLabel ?? strings.repLogDate();
    final hasCustomValue =
        isCustomActive && (_customSelectedDate != null || _customSelectedRange != null);

    return FilterChip(
      avatar: const Icon(Icons.calendar_month_rounded),
      label: Text(customLabel),
      selected: isCustomActive,
      showCheckmark: false,
      deleteIcon: const Icon(Icons.close_rounded),
      onDeleted: hasCustomValue
          ? () => _setDateFilter(PromoterDateFilter.today)
          : null,
      onSelected: (_) => _showAnimatedDateSelectionSheet(
        context: context,
        strings: strings,
        isAr: isAr,
      ),
    );
  }

  /// C-28 action sheet: one day or a range, then the C-14 picker.
  Future<void> _showAnimatedDateSelectionSheet({
    required BuildContext context,
    required AppStrings strings,
    required bool isAr,
  }) async {
    final choice = await showActionSheet<String>(
      context: context,
      title: strings.repLogDateTitle(app: _app),
      groups: [
        [
          SheetAction(
            label: strings.repLogOneDay(app: _app),
            supportingText: _app ? null : strings.singleDaySubtitle,
            icon: Icons.calendar_today_rounded,
            value: 'day',
          ),
          SheetAction(
            label: strings.repLogDayRange(app: _app),
            supportingText: _app ? null : strings.dateRangeSubtitle,
            icon: Icons.date_range_rounded,
            value: 'range',
          ),
        ],
      ],
    );
    if (!mounted || choice == null || !context.mounted) return;

    if (choice == 'day') {
      final picked = await showDatePicker(
        context: context,
        initialDate: _customSelectedDate ?? DateTime.now(),
        firstDate: DateTime(2020),
        lastDate: DateTime(2035),
      );
      if (picked != null) {
        setState(() {
          _dateFilter = PromoterDateFilter.custom;
          _customSelectedDate = picked;
          _customSelectedRange = null;
          _displayedCount = _pageSize;
        });
      }
    } else {
      final pickedRange = await showDateRangePicker(
        context: context,
        initialDateRange: _customSelectedRange ??
            DateTimeRange(
              start: DateTime.now().subtract(const Duration(days: 7)),
              end: DateTime.now(),
            ),
        firstDate: DateTime(2020),
        lastDate: DateTime(2035),
      );
      if (pickedRange != null) {
        setState(() {
          _dateFilter = PromoterDateFilter.custom;
          _customSelectedRange = pickedRange;
          _customSelectedDate = null;
          _displayedCount = _pageSize;
        });
      }
    }
  }

  List<Widget> _buildStatusFilterChips(
    AppStrings strings,
    String acceptedCount,
    String rejectedCount,
    bool isAr,
  ) {
    return [
      _buildStatusChip(label: strings.all, filter: PromoterStatusFilter.all, count: null),
      _buildStatusChip(
        label: strings.repLogAcceptedFilter(),
        filter: PromoterStatusFilter.accepted,
        count: acceptedCount,
        icon: Icons.check_circle_rounded,
      ),
      _buildStatusChip(
        label: strings.repLogRejectedFilter,
        filter: PromoterStatusFilter.rejected,
        count: rejectedCount,
        icon: Icons.cancel_rounded,
      ),
    ];
  }

  Widget _buildStatusChip({
    required String label,
    required PromoterStatusFilter filter,
    required String? count,
    IconData? icon,
  }) {
    return FilterChip(
      avatar: icon != null ? Icon(icon) : null,
      label: Text(count != null ? '$label ($count)' : label),
      selected: _statusFilter == filter,
      onSelected: (selected) {
        setState(() {
          _statusFilter = filter;
          _displayedCount = _pageSize;
        });
      },
    );
  }

  Widget _buildInvoicesList({
    required BuildContext context,
    required AppStrings strings,
    required List<Map<String, dynamic>> invoices,
    required String currencySymbol,
    required CountryCurrency activeCountry,
    required bool isAr,
  }) {
    final visibleInvoices = invoices.take(_displayedCount).toList();

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(
        TashilSpacing.lg,
        TashilSpacing.sm,
        TashilSpacing.lg,
        TashilSpacing.lg,
      ),
      sliver: SliverList.builder(
        itemCount: visibleInvoices.length + (visibleInvoices.length < invoices.length ? 1 : 0),
        itemBuilder: (context, index) {
          if (index == visibleInvoices.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(TashilSpacing.lg),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final data = visibleInvoices[index];
          final docId = (data['docId'] ?? data['id'] ?? 'inv-$index').toString();
          final isExpanded = _expandedDocIds.contains(docId);

          return _buildInvoiceCard(
            context: context,
            strings: strings,
            docId: docId,
            data: data,
            isExpanded: isExpanded,
            currencySymbol: currencySymbol,
            activeCountry: activeCountry,
            isAr: isAr,
          );
        },
      ),
    );
  }

  /// One status or detail line on an invoice card: icon and `labelMedium`
  /// text in a role colour (display-only values are not chips).
  Widget _detail(BuildContext context, IconData icon, String text, {Color? color}) {
    final scheme = Theme.of(context).colorScheme;
    final c = color ?? scheme.onSurfaceVariant;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: c),
        const SizedBox(width: TashilSpacing.xs),
        Flexible(
          child: Text(text, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: c)),
        ),
      ],
    );
  }

  Widget _buildInvoiceCard({
    required BuildContext context,
    required AppStrings strings,
    required String docId,
    required Map<String, dynamic> data,
    required bool isExpanded,
    required String currencySymbol,
    required CountryCurrency activeCountry,
    required bool isAr,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final receiptNumber = (data['receipt_number'] ?? 'INV-N/A').toString().trim();
    final totalVal = (data['target_company_total'] ?? data['total_value'] as num?)?.toDouble() ?? 0.0;
    final invoiceVal = data['total_value'] is num ? (data['total_value'] as num).toDouble() : totalVal;
    final showInvoiceNet = data['target_company_total'] is num && (invoiceVal - totalVal).abs() > 0.49;
    final storeChain = (data['store_chain_detected'] ?? data['retail_chain_name'] ?? '').toString().trim();
    final branch = (data['canonical_branch'] ?? data['branch_detected'] ?? data['branch_name'] ?? '').toString().trim();
    final customerPhone = (data['customerPhone'] ?? data['customer_phone'] ?? '').toString().trim();
    final customerName = (data['customerName'] ?? data['customer_name'] ?? '').toString().trim();
    final receiptDate = (data['receipt_date'] ?? '').toString().trim();
    final imageUrl = (data['image_url'] ?? '').toString().trim();
    final List<String> allReceiptUrls = [];
    if (data['image_urls'] is List && (data['image_urls'] as List).isNotEmpty) {
      allReceiptUrls.addAll((data['image_urls'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty));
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
    final prizeWon = (data['prize_won'] ?? '').toString().trim();
    final gamePlayed = data['game_played'] == true;
    final dt = _parseDateTime(data['timestamp'], receiptDate);
    final formattedTime = dt == null
        ? receiptDate
        : _app
            // The same time as «الرصيد»; the date is kept left to right.
            ? '\u2066${DateFormat('dd/MM/yyyy', 'en').format(dt)}\u2069 · '
                '${MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(dt))}'
            : DateFormat('yyyy-MM-dd hh:mm a').format(dt);

    final accepted = _isAccepted(data);
    final isValid = accepted != false;
    final underReview = accepted == null;
    final rejectionReason = (data['rejection_reason'] ?? '').toString().trim();

    final List<String> unfulfilledConditions = [];
    if (data['unfulfilled_conditions'] is List) {
      for (final item in (data['unfulfilled_conditions'] as List)) {
        if (item != null && item.toString().trim().isNotEmpty) {
          unfulfilledConditions.add(item.toString().trim());
        }
      }
    }
    if (unfulfilledConditions.isEmpty && rejectionReason.isNotEmpty) {
      unfulfilledConditions.addAll(rejectionReason.split(' • ').map((s) => s.trim()).where((s) => s.isNotEmpty));
    }
    if (unfulfilledConditions.isEmpty && !isValid) {
      unfulfilledConditions.add(strings.repLogNoReason);
    }
    // TAG-289: the saved reasons are Arabic; the app names them in its language.
    final shownReasons =
        _app && !strings.isAr ? refusalTitles(strings, unfulfilledConditions) : unfulfilledConditions;

    final extractedProducts = (data['extracted_products'] as List<dynamic>?) ?? [];
    final aiMessage = (data['aiMessage'] ?? '').toString().trim();
    final chances = (data['chances_earned'] as num?)?.toInt() ?? 1;
    final voucherSerials = (data['voucher_serials'] as List?) ?? const [];

    final hasPhoto = imageUrl.isNotEmpty || PendingReceiptPhotos.isPending(data);
    void openPhoto() => _showReceiptImageZoomDialog(
      context,
      allReceiptUrls.isNotEmpty ? allReceiptUrls.first : imageUrl,
      receiptNumber,
      imageUrls: allReceiptUrls.length > 1 ? allReceiptUrls : null,
      loadImageUrls: PendingReceiptPhotos.isPending(data)
          ? () async => PendingReceiptPhotos.urlsOf(
              await PendingReceiptPhotos.resolve(ref.read(firestoreProvider), docId, data),
            )
          : null,
    );

    return Card.outlined(
      margin: const EdgeInsets.only(bottom: TashilSpacing.sm),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _toggleExpand(docId),
        child: Padding(
          padding: const EdgeInsets.only(bottom: TashilSpacing.md),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Number, time and amount (C-23)
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: isValid ? scheme.primary : scheme.error,
                  foregroundColor: isValid ? scheme.onPrimary : scheme.onError,
                  child: Icon(isValid ? Icons.receipt_rounded : Icons.receipt_long_rounded),
                ),
                title: Text(receiptNumber, maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: formattedTime.isNotEmpty ? Text(formattedTime) : null,
                trailing: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${totalVal.toStringAsFixed(totalVal == totalVal.roundToDouble() ? 0 : 2)} $currencySymbol',
                      style: textTheme.titleMedium?.copyWith(
                        color: isValid ? scheme.primary : scheme.error,
                      ),
                    ),
                    if (showInvoiceNet)
                      Text(
                        strings.repLogNet(invoiceVal),
                        style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                  ],
                ),
              ),

              // Status and details
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: TashilSpacing.lg),
                child: Row(
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: TashilSpacing.md,
                        runSpacing: TashilSpacing.xs,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (!_app)
                            TextButton.icon(
                              onPressed: () => _copyText(receiptNumber, '${strings.receiptNumberCopied}: $receiptNumber'),
                              icon: const Icon(Icons.copy_rounded),
                              label: Text(strings.repLogCopyNumber),
                            ),
                          _detail(
                            context,
                            underReview
                                ? Icons.hourglass_top_rounded
                                : isValid
                                    ? Icons.verified_rounded
                                    : Icons.cancel_rounded,
                            underReview
                                ? strings.receiptUnderReview
                                : isValid
                                    ? strings.repLogAccepted(app: _app)
                                    : strings.repLogRejected(app: _app),
                            color: underReview ? null : (isValid ? scheme.primary : scheme.error),
                          ),
                          if (_staff != null && _branchesHaveIds && (data['branch_id'] ?? '').toString().trim().isEmpty)
                            _detail(context, Icons.wrong_location_outlined, strings.receiptWithoutBranch, color: scheme.error),
                          // TAG-314: on the rep's own branch the name says nothing new.
                          if (!_onOwnBranch && (branch.isNotEmpty || storeChain.isNotEmpty))
                            _detail(
                              context,
                              Icons.storefront_rounded,
                              storeChain.isNotEmpty
                                  ? (branch.isNotEmpty ? '$storeChain - $branch' : storeChain)
                                  : branch,
                            ),
                          if (customerPhone.isNotEmpty)
                            _detail(
                              context,
                              Icons.phone_rounded,
                              customerName.isNotEmpty ? '$customerPhone ($customerName)' : customerPhone,
                            ),
                          if (prizeWon.isNotEmpty)
                            _detail(context, Icons.card_giftcard_rounded, strings.repLogPrize(prizeWon), color: scheme.secondary)
                          else if (gamePlayed)
                            _detail(context, Icons.casino_rounded, strings.repLogPlayed(chances), color: scheme.secondary),
                          if (voucherSerials.isNotEmpty)
                            _detail(
                              context,
                              Icons.confirmation_number_rounded,
                              strings.repLogVouchers(voucherSerials.join(' | ')),
                              color: scheme.secondary,
                            ),
                        ],
                      ),
                    ),
                    if (_app)
                      Icon(
                        isExpanded ? Icons.expand_less_rounded : Icons.expand_more_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                  ],
                ),
              ),

              // Rejected: reasons and (admins only) the recheck action
              if (!isValid)
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    TashilSpacing.lg,
                    TashilSpacing.md,
                    TashilSpacing.lg,
                    0,
                  ),
                  child: Card.filled(
                    margin: EdgeInsets.zero,
                    color: scheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(TashilSpacing.md),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.report_problem_rounded, color: scheme.onErrorContainer),
                              const SizedBox(width: TashilSpacing.sm),
                              Expanded(
                                child: Text(
                                  strings.repLogReason(app: _app),
                                  style: textTheme.titleSmall?.copyWith(color: scheme.onErrorContainer),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: TashilSpacing.sm),
                          for (final reason in shownReasons)
                            Padding(
                              padding: const EdgeInsets.only(bottom: TashilSpacing.xs),
                              child: Text(
                                '• $reason',
                                style: textTheme.bodyMedium?.copyWith(color: scheme.onErrorContainer),
                              ),
                            ),
                          _buildRecheckButton(
                            context: context,
                            docId: docId,
                            data: data,
                            strings: strings,
                            activeCountry: activeCountry,
                            isAr: isAr,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              // TAG-382: in the app, the campaign's items
              if (isExpanded && _app)
                ReceiptItemsView(
                  source: _itemsOf(docId, data),
                  strings: strings,
                  onCopyNumber: () => _copyText(receiptNumber, '${strings.receiptNumberCopied}: $receiptNumber'),
                  onPhoto: hasPhoto ? openPhoto : null,
                ),

              // Expanded: AI note, products and the image
              if (isExpanded && !_app) ...[
                const Padding(
                  padding: EdgeInsets.only(top: TashilSpacing.md),
                  child: Divider(height: 1, indent: TashilSpacing.lg, endIndent: TashilSpacing.lg),
                ),
                if (aiMessage.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      TashilSpacing.lg,
                      TashilSpacing.md,
                      TashilSpacing.lg,
                      0,
                    ),
                    child: Text(
                      strings.repLogNote(aiMessage),
                      style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                if (extractedProducts.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      TashilSpacing.lg,
                      TashilSpacing.md,
                      TashilSpacing.lg,
                      0,
                    ),
                    child: Text(
                      strings.repLogProducts(extractedProducts.length),
                      style: textTheme.titleSmall,
                    ),
                  ),
                  ...extractedProducts.map((p) {
                    final pMap = p is Map ? Map<String, dynamic>.from(p) : <String, dynamic>{};
                    final name = (pMap['name'] ?? pMap['product_name'] ?? strings.repLogProduct).toString();
                    final qty = (pMap['quantity'] as num?)?.toInt() ?? 1;
                    final price = (pMap['price'] as num?)?.toDouble() ?? 0.0;
                    final lineLabel = ExtractedProductItem.lineTotalLabel(pMap, arabic: isAr);
                    final isTarget = pMap['is_target_company'] != false;

                    return ListTile(
                      dense: true,
                      leading: Icon(
                        isTarget ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                        color: isTarget ? scheme.primary : scheme.onSurfaceVariant,
                      ),
                      title: Text(name),
                      subtitle: Text(
                        strings.repLogProductLine(
                          qty,
                          price.toStringAsFixed(price == price.roundToDouble() ? 0 : 2),
                          '${lineLabel.primary}${lineLabel.grossNote == null ? '' : ' (${lineLabel.grossNote})'}',
                          currencySymbol,
                        ),
                      ),
                    );
                  }),
                ],
                if (hasPhoto)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(
                      TashilSpacing.lg,
                      TashilSpacing.md,
                      TashilSpacing.lg,
                      0,
                    ),
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: OutlinedButton.icon(
                        onPressed: openPhoto,
                        icon: const Icon(Icons.zoom_in_rounded),
                        label: Text(RepLabel.photo.or(context, strings.receiptZoomImage)),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Admins only (unchanged): hidden for everyone else, and disabled with a
  /// «جاري الفحص...» label while this receipt is being rechecked.
  Widget _buildRecheckButton({
    required BuildContext context,
    required String docId,
    required Map<String, dynamic> data,
    required AppStrings strings,
    required CountryCurrency activeCountry,
    required bool isAr,
  }) {
    if (!ref.watch(isAdminProvider)) {
      return const SizedBox.shrink();
    }
    final isRechecking = _recheckingDocIds.contains(docId);

    return Padding(
      padding: const EdgeInsets.only(top: TashilSpacing.sm),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: FilledButton.tonalIcon(
          key: ValueKey('promoter_recheck_$docId'),
          onPressed: isRechecking
              ? null
              : () => _promptRecheckOptions(
                    context: context,
                    inv: data,
                    event: widget.event,
                    strings: strings,
                    colorScheme: Theme.of(context).colorScheme,
                    activeCountry: activeCountry,
                    isAr: isAr,
                  ),
          icon: isRechecking
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.refresh_rounded),
          label: Text(isRechecking ? (isAr ? 'جاري الفحص...' : 'Rechecking...') : strings.recheckInvoiceAction),
        ),
      ),
    );
  }

  /// C-27 dialog with the two recheck modes as list rows. The full AI scan
  /// is disabled when the receipt has no image (unchanged).
  void _promptRecheckOptions({
    required BuildContext context,
    required Map<String, dynamic> inv,
    required EventModel? event,
    required AppStrings strings,
    required ColorScheme colorScheme,
    required CountryCurrency activeCountry,
    required bool isAr,
  }) {
    final receiptNumber = inv['receipt_number']?.toString() ?? 'N/A';
    final hasImage = (inv['image_url']?.toString().isNotEmpty ?? false) ||
        (inv['storage_path']?.toString().isNotEmpty ?? false);

    showTashilDialog<void>(
      context: context,
      builder: (dialogCtx) => M3Scope(
        child: AlertDialog(
          icon: const Icon(Icons.sync_rounded),
          title: Text('${strings.recheckInvoiceAction} (#$receiptNumber)'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(isAr ? 'اختر أسلوب إعادة التحقق بعد تحديث الشروط أو الكتالوج:' : 'Select re-verification mode:'),
              const SizedBox(height: TashilSpacing.sm),
              ListTile(
                key: const ValueKey('promoter_recheck_quick'),
                leading: const Icon(Icons.bolt_rounded),
                title: Text(strings.quickRecheckTitle),
                subtitle: Text(strings.quickRecheckSubtitle),
                onTap: () {
                  Navigator.pop(dialogCtx);
                  _executeRecheck(
                    inv: inv,
                    event: event,
                    isFullAiScan: false,
                    strings: strings,
                    colorScheme: colorScheme,
                    activeCountry: activeCountry,
                    isAr: isAr,
                  );
                },
              ),
              ListTile(
                key: const ValueKey('promoter_recheck_full_ai'),
                enabled: hasImage,
                leading: const Icon(Icons.psychology_rounded),
                title: Text(strings.fullAiRecheckTitle),
                subtitle: Text(
                  hasImage
                      ? strings.fullAiRecheckSubtitle
                      : (isAr ? 'غير متاح: لا توجد صورة مرفقة لهذه الفاتورة' : 'Not available: No image attached'),
                ),
                onTap: hasImage
                    ? () {
                        Navigator.pop(dialogCtx);
                        _executeRecheck(
                          inv: inv,
                          event: event,
                          isFullAiScan: true,
                          strings: strings,
                          colorScheme: colorScheme,
                          activeCountry: activeCountry,
                          isAr: isAr,
                        );
                      }
                    : null,
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogCtx),
              child: Text(isAr ? 'إلغاء' : 'Cancel'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _executeRecheck({
    required Map<String, dynamic> inv,
    required EventModel? event,
    required bool isFullAiScan,
    required AppStrings strings,
    required ColorScheme colorScheme,
    required CountryCurrency activeCountry,
    required bool isAr,
  }) async {
    final docId = (inv['docId'] ?? inv['id']) as String;
    setState(() => _recheckingDocIds.add(docId));

    try {
      if (await _stopRecheck(
        docId: docId, inv: inv, activeCountry: activeCountry, strings: strings, colorScheme: colorScheme, isAr: isAr,
      )) {
        return;
      }
      EventModel? activeEvent = event ?? widget.event;
      final firestore = ref.read(firestoreProvider);

      final campaignId = (inv['campaignId'] ?? inv['event_id'] ?? activeEvent.id).toString();
      if (campaignId.isNotEmpty) {
        try {
          final evtDoc = await firestore.collection('events').doc(campaignId).get();
          if (evtDoc.exists) {
            activeEvent = EventModel.fromFirestore(evtDoc);
          }
        } catch (_) {}
      }

      // 1. Resolve Company Identity
      final String companySlug = (inv['companySlug'] ??
              inv['company_slug'] ??
              activeEvent?.companySlug ??
              widget.event.companySlug)
          .toString()
          .trim();
      final String targetCompany = (inv['targetCompany'] ??
              activeEvent?.targetCompany ??
              widget.event.targetCompany)
          .toString()
          .trim();

      // 2. Discover all active candidate campaigns for this company
      List<EventModel> companyEvents = [];
      if (companySlug.isNotEmpty) {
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

      if (companyEvents.isEmpty && targetCompany.isNotEmpty) {
        try {
          final snap = await firestore
              .collection('events')
              .where('targetCompany', isEqualTo: targetCompany)
              .where('isActive', isEqualTo: true)
              .get();
          companyEvents = snap.docs
              .map((d) => EventModel.fromFirestore(d))
              .where((e) => !e.isExpired)
              .toList();
        } catch (_) {}
      }

      if (activeEvent != null) {
        final currentEvent = activeEvent;
        if (!companyEvents.any((e) => e.id == currentEvent.id)) {
          companyEvents.insert(0, currentEvent);
        }
      }
      if (companyEvents.isEmpty) {
        companyEvents = [activeEvent ?? widget.event];
      }
      activeEvent ??= companyEvents.first;

      if (!isFullAiScan) {
        await _runQuickRuleRecheck(
          docId: docId,
          inv: inv,
          activeEvent: activeEvent,
          companyEvents: companyEvents,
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
          activeCountry: activeCountry,
          strings: strings,
          colorScheme: colorScheme,
          isAr: isAr,
        );
      }
    } catch (e) {
      if (mounted) {
        _snack(isAr ? 'حدث خطأ أثناء إعادة الفحص: $e' : 'Error re-checking invoice: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _recheckingDocIds.remove(docId));
        unawaited(_staff?.reload(docId));
      }
    }
  }

  /// Test hook (TAG-207): the quick recheck of [inv].
  @visibleForTesting
  Future<void> debugRecheck(Map<String, dynamic> inv, EventModel event) => _executeRecheck(
        inv: inv,
        event: event,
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
    showTashilDialog<void>(
      context: context,
      builder: (_) => M3Scope(
        child: Builder(
          builder: (ctx) => AlertDialog(
            key: const ValueKey('recheck_stop_dialog'),
            icon: const Icon(Icons.info_outline_rounded),
            title: Text(stop.title(isAr), textAlign: TextAlign.center),
            content: Text(text, textAlign: TextAlign.center),
            actions: [
              FilledButton(onPressed: () => Navigator.pop(ctx), child: Text(isAr ? 'تمام' : 'OK')),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _runQuickRuleRecheck({
    required String docId,
    required Map<String, dynamic> inv,
    required EventModel activeEvent,
    required List<EventModel> companyEvents,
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
    final dt = _parseDateTime(inv['timestamp'], inv['receipt_date']);
    final receiptDate = dt != null ? dt.toIso8601String() : (inv['receipt_date'] ?? '').toString();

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
              _statusFilter = PromoterStatusFilter.accepted;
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
        'rechecked_by': currentUser?.email ?? 'promoter',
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

      if (mounted) {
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
              _statusFilter = PromoterStatusFilter.accepted;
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
        'rechecked_by': currentUser?.email ?? 'promoter',
        'recheck_type': 'quick_rule_match_failed',
      });

      if (mounted) {
        _showRecheckStillRejectedDialog(
          context,
          unfulfilled,
          isAr,
          strings,
          canRunFullAi: hasImage,
          onRunFullAi: () {
            Navigator.pop(context);
            _executeRecheck(
              inv: inv,
              event: activeEvent,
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
        'rechecked_by': currentUser?.email ?? 'promoter',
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
        if (result.branchDetected.isNotEmpty) 'branch_detected': result.branchDetected,
        'canonical_branch': canonical,
        'analysis_duration_seconds': result.durationSeconds,
        'ai_kpi_rating': result.kpiRating,
        'chances_earned': chances,
      });
      if (!accepted) {
        await _stopRecheck(docId: docId, inv: inv, activeCountry: activeCountry, strings: strings, colorScheme: colorScheme, isAr: isAr);
        return;
      }

      if (mounted) {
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
              _statusFilter = PromoterStatusFilter.accepted;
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
        'rechecked_by': currentUser?.email ?? 'promoter',
        'recheck_type': 'full_ai_scan_rejected',
        'analysis_duration_seconds': result.durationSeconds,
        'ai_kpi_rating': result.kpiRating,
      });

      if (mounted) {
        _showRecheckStillRejectedDialog(context, unfulfilledList, isAr, strings);
      }
    }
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
    final String gameType = (winningCampaign?.gameType ?? 'wheel').trim().toLowerCase();
    final bool isChooseGift = gameType == 'choosegift' || (resolvedLinkedGifts.length > 1 && gameType != 'directgift');
    final bool isWheel = !isChooseGift && (gameType == 'wheel' || gameType.isEmpty);
    final bool isScratch = !isChooseGift && (gameType == 'scratch' || gameType == 'scratchcard');
    final bool isDirect = !isChooseGift && !isWheel && !isScratch;

    final branchIdOrName = (resolvedBranchName != null && resolvedBranchName.trim().isNotEmpty)
        ? resolvedBranchName.trim()
        : resolvedBranchId;
    final bool consumingLadder = winningCampaign?.spendLadderMode == 'consuming';
    final effectiveRounds = consumingLadder ? awardRounds : const <SpendAwardRound>[];

    // Collect candidate prizes for choice or wheel. A consuming ladder never
    // falls back to every gift in the branch.
    List<String> candidatePrizes = [];
    if (consumingLadder) {
      candidatePrizes = [
        for (final round in effectiveRounds)
          for (final name in round.prizeNames) name,
      ];
    } else if (resolvedLinkedGifts.isNotEmpty) {
      candidatePrizes = resolvedLinkedGifts
          .map((g) => g.giftName.trim())
          .where((n) => n.isNotEmpty)
          .toSet()
          .toList();
    }
    // TAG-183: on the wheel the met rules decide the gifts. An empty list means
    // their gifts ran out in this branch, never "any other gift".
    final bool byRule = isWheel &&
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

    // C-27: one primary action chosen by the campaign's game type (the same
    // if / else-if chain and arguments as before), «عرض في المقبولة», and a
    // close button in the title. Never a list of games.
    showTashilDialog<void>(
      context: context,
      builder: (ctx) {
        final scheme = Theme.of(ctx).colorScheme;
        final textTheme = Theme.of(ctx).textTheme;

        Widget info(IconData icon, String text) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
                child: Icon(icon),
              ),
              title: Text(text),
            );

        return M3Scope(
          child: Builder(
            builder: (ctx) => AlertDialog(
              icon: const Icon(Icons.check_circle_rounded),
              title: Row(
                children: [
                  Expanded(
                    child: Text(
                      isReassignedToSisterCampaign
                          ? (isAr ? 'تم استيفاء الشروط وتأهيل الفاتورة!' : 'Receipt Qualified for Campaign!')
                          : acceptedNotice != null
                  ? (isAr ? 'الفاتورة دي مقبولة قبل كده' : 'This receipt is already accepted')
                  : strings.recheckSuccessTitle,
                      textAlign: TextAlign.center,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('recheck_success_close'),
                    icon: const Icon(Icons.close_rounded),
                    tooltip: isAr ? 'إغلاق' : 'Close',
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isReassignedToSisterCampaign
                          ? (isAr
                              ? 'تبيّن بعد التدقيق أن الفاتورة مطابقة ومستوفاة لشروط حملة (${winningCampaign?.eventName ?? ""}) وتم اعتمادها بنجاح!'
                              : 'Receipt matches campaign (${winningCampaign?.eventName ?? ""}) and has been successfully approved!')
                          : acceptedNotice ?? strings.recheckSuccessMessage,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: TashilSpacing.md),
                    if (isChooseGift) ...[
                      info(
                        Icons.touch_app_rounded,
                        isAr ? 'نظام اختيار الهدية: يحق للعميل اختيار هديته' : 'Choice reward: the customer picks a gift',
                      ),
                      if (consumingLadder && effectiveRounds.isNotEmpty)
                        for (final entry in effectiveRounds.asMap().entries)
                          Padding(
                            padding: const EdgeInsets.only(bottom: TashilSpacing.xs),
                            child: Text(
                              entry.value.roundLine(entry.key, effectiveRounds.length, arabic: isAr),
                              style: textTheme.labelLarge,
                            ),
                          )
                      else if (candidatePrizes.isNotEmpty)
                        Wrap(
                          spacing: TashilSpacing.md,
                          runSpacing: TashilSpacing.xs,
                          children: [
                            for (final p in candidatePrizes)
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.card_giftcard_rounded, size: 16, color: scheme.primary),
                                  const SizedBox(width: TashilSpacing.xs),
                                  Text(p, style: textTheme.labelMedium),
                                ],
                              ),
                          ],
                        ),
                    ] else if (isWheel)
                      info(
                        Icons.rotate_right_rounded,
                        isAr ? 'آلية الجائزة: عجلة الحظ (قم بتدوير العجلة لتحديد الهدية)' : 'Wheel of Fortune (spin to pick the gift)',
                      )
                    else if (isScratch)
                      info(
                        Icons.auto_awesome_rounded,
                        isAr ? 'آلية الجائزة: كارت الخربشة (قم بالخربشة لكشف الهدية)' : 'Scratch Card (scratch to reveal the gift)',
                      )
                    else if (effectiveTitle.isNotEmpty)
                      info(Icons.card_giftcard_rounded, effectiveTitle),
                    const SizedBox(height: TashilSpacing.sm),
                    if (acceptedNotice == null)
                      Text(
                      isAr
                          ? 'تم تحديث حالة الفاتورة ونقلها تلقائياً إلى قسم "الفواتير المقبولة" وحذف سبب الرفض.'
                          : 'Status updated: Moved automatically to "Accepted Invoices" and rejection reason cleared.',
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              actions: [
                if (onViewAccepted != null)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onViewAccepted();
                    },
                    icon: const Icon(Icons.visibility_outlined),
                    label: Text(RepLabel.accepted.or(ctx, isAr ? 'عرض في المقبولة' : 'View in Accepted')),
                  ),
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
                      key: const ValueKey('recheck_success_primary'),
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
                      icon: const Icon(Icons.card_giftcard_rounded),
                      label: Text(RepLabel.pick.or(ctx, isAr ? 'اختيار وتسليم الهدية للعميل الآن' : 'Pick & Claim Gift Now')),
                    )
                  else if (!consumingLadder && isWheel)
                    FilledButton.icon(
                      key: const ValueKey('recheck_success_primary'),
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
                      icon: const Icon(Icons.rotate_right_rounded),
                      label: Text(RepLabel.spin.or(ctx, isAr ? 'تدوير العجلة لتحديد الهدية' : 'Spin Wheel for Gift')),
                    )
                  else if (!consumingLadder && isScratch)
                    FilledButton.icon(
                      key: const ValueKey('recheck_success_primary'),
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
                      icon: const Icon(Icons.auto_awesome_rounded),
                      label: Text(RepLabel.scratch.or(ctx, isAr ? 'خربشة الكارت لكشف الهدية' : 'Scratch Card for Gift')),
                    )
                  else if (!consumingLadder && isDirect)
                    FilledButton.icon(
                      key: const ValueKey('recheck_success_primary'),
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
                      icon: const Icon(Icons.check_circle_outline_rounded),
                      label: Text(RepLabel.handOver.or(ctx, isAr ? 'صرف وتسليم الهدية للعميل' : 'Deliver Gift to Customer')),
                    ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  void _showRecheckStillRejectedDialog(
    BuildContext context,
    List<String> reasons,
    bool isAr,
    AppStrings strings, {
    bool canRunFullAi = false,
    VoidCallback? onRunFullAi,
  }) {
    showTashilDialog<void>(
      context: context,
      builder: (ctx) => M3Scope(
        child: AlertDialog(
          icon: const Icon(Icons.warning_amber_rounded),
          title: Text(strings.recheckStillRejectedMessage, textAlign: TextAlign.center),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final r in reasons)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: TashilSpacing.xs / 2),
                    child: Text('• $r'),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(isAr ? 'إغلاق' : 'Close'),
            ),
            if (canRunFullAi && onRunFullAi != null)
              TextButton(
                onPressed: onRunFullAi,
                child: Text(isAr ? 'مسح شامل بالذكاء الاصطناعي' : 'Full AI Re-Scan'),
              ),
          ],
        ),
      ),
    );
  }

  void _showReceiptImageZoomDialog(BuildContext context, String imageUrl, String receiptNumber, {
    List<String>? imageUrls,
    Future<List<String>> Function()? loadImageUrls,
  }) {
    InteractiveReceiptViewerDialog.show(
      context,
      imageUrl: imageUrl,
      imageUrls: imageUrls,
      loadImageUrls: loadImageUrls,
      receiptNumber: receiptNumber,
    );
  }

  /// TAG-219: the list holds the newest receipts of the branch only.
  Widget _buildOlderFooter(
    BuildContext context,
    AppStrings strings, {
    required String text,
    required bool loading,
    required bool failed,
    required VoidCallback onPressed,
  }) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(TashilSpacing.lg, 0, TashilSpacing.lg, TashilSpacing.lg),
      child: Column(
        children: [
          Text(
            failed
                ? strings.repLogOlderFailed
                : text,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: TashilSpacing.sm),
          FilledButton.tonalIcon(
            key: const Key('promoter_invoices_older'),
            onPressed: loading ? null : onPressed,
            icon: loading
                ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.history_rounded),
            label: Text(strings.repLogOlder),
          ),
        ],
      ),
    );
  }

  /// TAG-383: one line that is always there, so the list does not jump: when
  /// these receipts are from, and whether they are being updated.
  Widget _buildLogAge(BuildContext context, AppStrings strings, BranchHistory log) {
    final at = log.checkedAt;
    final failed = _refreshFailed && !log.isLoading;
    String when(DateTime at) {
      final now = DateTime.now();
      final time = MaterialLocalizations.of(context).formatTimeOfDay(TimeOfDay.fromDateTime(at));
      final today = at.year == now.year && at.month == now.month && at.day == now.day;
      return strings.repLogTime(time, today ? null : '${at.day}/${at.month}');
    }

    final (icon, text) = switch (at) {
      null when failed => (Icons.cloud_off_rounded, strings.repLogPhoneOnly),
      null => (Icons.sync_rounded, strings.repLogBranchLoading),
      final at when failed => (Icons.cloud_off_rounded, strings.repLogSavedFailed(when(at))),
      final at when log.isCurrent => (Icons.check_circle_outline_rounded, strings.repLogUpdated(when(at))),
      final at => (Icons.sync_rounded, strings.repLogSavedUpdating(when(at))),
    };
    return Padding(
      key: const Key('promoter_invoices_age'),
      padding: const EdgeInsets.fromLTRB(TashilSpacing.lg, 0, TashilSpacing.lg, TashilSpacing.sm),
      child: ReportScopeLine(
        icon: icon,
        text: text,
        actionLabel: failed ? strings.wheelTryAgain : null,
        onAction: failed ? _refreshHistory : null,
      ),
    );
  }

  Widget _buildOtherSessionsNote(BuildContext context, String text) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(TashilSpacing.lg, TashilSpacing.sm, TashilSpacing.lg, 0),
      child: Card.filled(
        margin: EdgeInsets.zero,
        color: scheme.secondaryContainer,
        child: ListTile(
          leading: Icon(Icons.devices_other_rounded, color: scheme.onSecondaryContainer),
          title: Text(
            text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: scheme.onSecondaryContainer),
          ),
        ),
      ),
    );
  }

  bool get _oneDay => _dateFilter == PromoterDateFilter.today || _customSelectedDate != null;

  Widget _buildEmptyState(BuildContext context, AppStrings strings) {
    if (_app && _searchController.text.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        title: strings.repLogNone(
          accepted: switch (_statusFilter) {
            PromoterStatusFilter.all => null,
            PromoterStatusFilter.accepted => true,
            PromoterStatusFilter.rejected => false,
          },
          oneDay: _oneDay,
          range: _customSelectedRange != null,
        ),
      );
    }
    return EmptyState(
      icon: Icons.receipt_long_outlined,
      title: _searchController.text.isNotEmpty
          ? strings.noInvoicesFoundSearch
          : (_selectedBranch != null && _selectedBranch!.isNotEmpty
              ? strings.noInvoicesForBranch
              : strings.repLogNoneInCampaign),
      message: strings.repLogNoneHint,
    );
  }

  Widget _buildErrorState(BuildContext context, AppStrings strings, Object? error, {String? title, VoidCallback? onRetry}) {
    return EmptyState(
      icon: title == null ? Icons.error_outline_rounded : Icons.wifi_off_rounded,
      title: title ?? AppErrorHandler.getFriendlyMessage(error, defaultMessage: strings.repLogLoadFailed),
      action: FilledButton.tonal(
        onPressed: onRetry ?? () => Navigator.of(context).pop(),
        child: Text(onRetry == null ? strings.close : strings.wheelTryAgain),
      ),
    );
  }
}
