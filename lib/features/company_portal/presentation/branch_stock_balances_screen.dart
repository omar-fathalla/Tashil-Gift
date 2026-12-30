import '../../../core/services/e2e_semantics.dart';
import '../../../core/services/shared_prize_pool.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:excel/excel.dart' as xl;
import '../../../core/services/firebase_service.dart';
import '../../../core/services/live_data_freshness.dart';
import '../../../core/services/live_pace.dart';
import '../../../core/services/live_queries.dart';
import '../../../core/services/pending_stock.dart';
import '../../../core/utils/memo.dart';
import '../../../core/widgets/live_queries_placeholder.dart';
import '../../../core/widgets/saved_data_notice.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/utils/arabic_numbers_utils.dart';
import '../../../core/utils/excel_sheet_name.dart';
import '../../../core/utils/file_download_helper.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/widgets/m3_button_groups.dart';
import '../../../core/services/company_gifts_service.dart';
import '../../admin/domain/event_model.dart';
import '../../admin/domain/campaign_stock_integrity.dart';
import '../../admin/domain/company_gift_model.dart';
import '../domain/campaign_stock_settlement_model.dart';
import '../domain/branch_claim_tally.dart';
import '../domain/branch_columns.dart';
import '../domain/portal_branch_filter.dart';
import '../domain/portal_scope.dart';
import '../domain/receipt_gift.dart';
import '../domain/removed_branches.dart';
import 'widgets/portal_branch_scope.dart';

/// Branch Stock Balances Screen (شاشة تغذية وإدارة أرصدة الفروع)
/// Central hub where Company Manager sets, bulk distributes, increases, and syncs
/// all branch-level gift and voucher quotas directly into campaign allocations.
class BranchStockBalancesScreen extends ConsumerStatefulWidget {
  final String? lockedCompanySlug;
  final String? lockedCompanyName;
  final String? initialEventId;
  final String? lockedEventId;
  final bool isEmbedded;
  final bool isReadOnly;

  const BranchStockBalancesScreen({
    super.key,
    this.lockedCompanySlug,
    this.lockedCompanyName,
    this.initialEventId,
    this.lockedEventId,
    this.isEmbedded = false,
    this.isReadOnly = false,
  });

  @override
  ConsumerState<BranchStockBalancesScreen> createState() => _BranchStockBalancesScreenState();
}

/// One gift in one branch of one campaign; no campaign when receipts were
/// saved without one.
typedef _StockCell = ({
  String eventId,
  String branchName,
  String giftKey,
  int allocated,
  int claimed,
  int? storedRemaining,
});

typedef _BranchStock = ({
  List<EventModel> events,
  bool isCombined,
  bool branchMissing,
  bool sharedStock,
  int unknownBranch,
  int unknownBranchAccepted,
  List<String> allBranches,
  Map<String, String> branchIdByName,
  List<CompanyGiftModel> effectiveGifts,
  List<_StockCell> cells,
});

class _BranchStockBalancesScreenState extends ConsumerState<BranchStockBalancesScreen>
    with AutomaticKeepAliveClientMixin, LivePace {
  @override
  bool get wantKeepAlive => true;

  /// TAG-193: the brand portal's picked branch; null elsewhere.
  PortalBranchFilter? _portalBranch;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _portalBranch = PortalBranchScope.maybeOf(context)?.filter;
  }

  int _viewMode = 0; // 0: Matrix Grid, 1: Branch Cards
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _bulkQtyController = TextEditingController();
  final ScrollController _matrixScrollController = ScrollController();
  String? _selectedBulkGiftKey;
  /// TAG-303: the campaign on the screen. The portal's default one is taken
  /// once; after that only the user changes it, so typed numbers stay.
  String? _selectedEventId;

  /// The user chose from the campaigns list, «all campaigns» included.
  bool _campaignPicked = false;

  /// The selected campaign once it was really on the screen: not in the list
  /// any more = it was deleted.
  String? _shownEventId;
  bool _isSaving = false;
  bool _isExporting = false;
  bool _isSettling = false;
  String? _selectedSettlementId;

  /// The settlement open on the screen, found by id in the live list on every
  /// build: one removed on the server closes by itself (TAG-188).
  CampaignStockSettlementModel? _selectedSettlement;

  /// TAG-188: several campaigns on screen at once. One cell then stands for
  /// all of them, so the view is a summary: no edit, save or settlement.
  /// The brand portal's picked branch (TAG-193) is a view of the same kind.
  bool _isCombined = false;
  bool get _readOnly => widget.isReadOnly || _isCombined;

  /// Summed numbers of the combined view, keyed "${branchName}_${giftKey}".
  final Map<String, ({int allocated, int claimed})> _combinedCells = {};
  String _searchQuery = '';

  /// TAG-194: every live query behind the numbers. Exports, saves and edits stay closed until
  /// the server confirmed all of them.
  late final LiveQueries _queries = LiveQueries(onChanged: liveDataChanged);

  @override
  Object get liveStatus => (_queries.status, _pendingStock.counted);

  /// TAG-261: balances are typed over here, also by an admin in /portal/, so
  /// the cells follow every update.
  @override
  bool get pacesUpdates => widget.isReadOnly;

  /// TAG-266: gifts handed out that the campaign document does not show yet.
  late final PendingStock _pendingStock = PendingStock(onChanged: liveDataChanged);

  /// TAG-194: a balance typed or settled over old numbers would overwrite newer
  /// ones, so editing waits for the server. What was typed stays in its cell.
  bool get _editLocked => _queries.blocksExport;

  void _openQueries(FirebaseFirestore db, String slug) {
    // TAG-135: in /ep/ every query is scoped to the locked campaign on the server.
    final locked = slug.isNotEmpty ? PortalScope.lockedId(widget.lockedEventId) : null;
    final source = ref.read(liveQuerySourceProvider);
    final scope = '$slug:${locked ?? ''}';

    Query byCompany(String collection) {
      final query = db.collection(collection);
      if (slug.isEmpty) return query;
      return PortalScope.byCampaign(
        query.where('companySlug', isEqualTo: slug),
        lockedEventId: locked,
      );
    }

    _queries
      ..open(
        'events',
        source,
        slug.isNotEmpty ? PortalScope.events(db, slug, lockedEventId: locked) : db.collection('events'),
        cacheKey: 'balances/events/$scope',
      )
      ..open(
        'gifts',
        source,
        slug.isNotEmpty
            ? db.collection('company_gifts').where('companySlug', isEqualTo: slug)
            : db.collection('company_gifts'),
        cacheKey: 'balances/gifts/$slug',
      )
      ..open(
        'settlements',
        source,
        byCompany('campaign_stock_settlements'),
        cacheKey: 'balances/settlements/$scope',
        mayBeEmpty: true,
      )
      ..open(
        'receipts',
        source,
        slug.isEmpty ? db.collection('receipts_transactions') : PortalScope.receipts(db, slug, campaignId: locked),
        cacheKey: 'balances/receipts/$scope',
      );
  }

  // Controllers map: key = "${eventId}_${branchName}_${giftKey}"
  final Map<String, TextEditingController> _controllers = {};

  /// TAG-184: the saved balance each cell last followed. A cell whose text is
  /// still this number was not touched, so it follows the server; any other
  /// text (0 too) is the user's edit and stays.
  final Map<String, int> _savedCellValues = {};

  /// TAG-216: what this screen saved, until the server's copy shows it.
  final Map<String, int> _sentCellValues = {};
  final Map<String, int> _claimedCache = {};

  /// TAG-156: branch id of every branch shown on the screen, by its name.
  /// Rows and receipts are matched to a branch by this id, never by a part
  /// of the name.
  Map<String, String> _branchIdByName = const {};

  /// TAG-156: every branch of the chain(s) of an all-branches campaign,
  /// keyed by the campaign's retailChainId. Loaded once per chain.
  final Map<String, List<MapEntry<String, String>>> _chainBranches = {};
  final Set<String> _chainBranchesLoading = {};

  void _loadChainBranches(String retailChainId) {
    final key = retailChainId.trim();
    if (key.isEmpty || _chainBranches.containsKey(key) || !_chainBranchesLoading.add(key)) return;
    FirebaseFirestore db;
    try {
      db = ref.read(firestoreProvider);
    } catch (_) {
      return;
    }
    final ids = key.split(RegExp(r'[,،]')).map((s) => s.trim()).where((s) => s.isNotEmpty).take(30).toList();
    if (ids.isEmpty) return;
    db.collection('branches').where('retailChainId', whereIn: ids).get().then((snap) {
      final out = <MapEntry<String, String>>[];
      for (final d in snap.docs) {
        final m = d.data();
        final name = (m['branchName'] ?? '').toString().trim();
        final city = (m['city'] ?? '').toString().trim();
        if (name.isEmpty) continue;
        // Same display name the campaign editor saves in branchNames.
        final display = city.isNotEmpty && !name.contains(city) && !name.contains('(') ? '$name ($city)' : name;
        out.add(MapEntry(d.id, display));
      }
      out.sort((a, b) => a.value.compareTo(b.value));
      if (mounted) setState(() => _chainBranches[key] = out);
    }).catchError((Object _) {
      _chainBranchesLoading.remove(key);
    });
  }
  /// Stored remainingQuantity per cell (what claims are checked against), null = no row.
  final Map<String, int?> _storedRemainingCache = {};

  @override
  void initState() {
    super.initState();
    final effectiveEventId = (widget.lockedEventId != null && widget.lockedEventId!.isNotEmpty)
        ? widget.lockedEventId
        : widget.initialEventId;
    if (effectiveEventId != null && effectiveEventId.isNotEmpty) {
      _selectedEventId = effectiveEventId;
    }
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
  }

  @override
  void didUpdateWidget(covariant BranchStockBalancesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_filled(widget.lockedEventId) != _filled(oldWidget.lockedEventId)) {
      for (final c in _controllers.values) {
        c.dispose();
      }
      _controllers.clear();
      _savedCellValues.clear();
      _sentCellValues.clear();
      _selectedSettlementId = null;
      _campaignPicked = false;
      _shownEventId = null;
      _selectedEventId = _filled(widget.lockedEventId) ?? _filled(widget.initialEventId);
    } else if (_selectedEventId == null && !_campaignPicked) {
      // The tab opened before the campaigns arrived.
      _selectedEventId = _filled(widget.initialEventId);
    }
  }

  static String? _filled(String? id) => id == null || id.isEmpty ? null : id;

  @override
  void dispose() {
    _queries.dispose();
    _pendingStock.dispose();
    _searchController.dispose();
    _bulkQtyController.dispose();
    _matrixScrollController.dispose();
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  /// The cell's controller, following [savedValue] until the user edits it.
  ///
  /// TAG-216: an edited cell keeps the balance it was edited from, so the save
  /// can tell the server what the user saw.
  TextEditingController _cellController(String key, int savedValue) {
    final existing = _controllers[key];
    if (existing == null) {
      _savedCellValues[key] = savedValue;
      return _controllers[key] = TextEditingController(text: '$savedValue');
    }
    final followed = _savedCellValues[key];
    if (_isSaving || followed == savedValue) return existing;
    final untouched = existing.text == '$followed';
    if (untouched) existing.text = '$savedValue';
    if (untouched || followed == null || existing.text == '$savedValue' || _sentCellValues[key] == savedValue) {
      _savedCellValues[key] = savedValue;
      _sentCellValues.remove(key);
    }
    return existing;
  }

  /// Writes a user's quantity in a cell, also one that was not drawn yet.
  void _editCell(String key, int quantity) {
    (_controllers[key] ??= TextEditingController()).text = '$quantity';
  }

  Future<void> _saveAllBalances({
    required List<EventModel> events,
    required List<CompanyGiftModel> masterGifts,
    required List<String> branches,
  }) async {
    if (_readOnly || SavedDataNotice.blocks(context, _queries, isAr: ref.isArabic, editing: true)) return;
    final isAr = ref.isArabic;
    final colorScheme = Theme.of(context).colorScheme;

    if (events.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'لا توجد فعاليات نشطة لحفظ الأرصدة لها' : 'No active campaigns found to save balances',
            style: GoogleFonts.cairo(),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final giftsService = ref.read(companyGiftsServiceProvider);
      final effectiveSlug = widget.lockedCompanySlug ?? events.first.companySlug;

      final cellAllocations = <String, int>{};
      for (final event in events) {
        for (final branchName in branches) {
          for (final gift in masterGifts) {
            final giftKey = gift.id.isNotEmpty ? gift.id : gift.giftName;
            final cellKey = '${event.id}_${branchName}_$giftKey';
            // TAG-216: a cell that was never shown is not an edit to 0.
            final controller = _controllers[cellKey];
            if (controller != null) cellAllocations[cellKey] = controller.text.trim().toIntOrNull() ?? 0;
          }
        }
      }
      for (final entry in _controllers.entries) {
        final val = entry.value.text.trim().toIntOrNull();
        if (val != null && !cellAllocations.containsKey(entry.key)) {
          cellAllocations[entry.key] = val;
        }
      }

      // The user's own last save counts as seen, also before it comes back.
      final shown = {..._savedCellValues, ..._sentCellValues};
      final updatedCount = await giftsService.bulkUpdateBranchPrizeAllocations(
        companySlug: effectiveSlug,
        events: events,
        masterGifts: masterGifts,
        cellAllocations: cellAllocations,
        shownAllocations: shown,
        claimedCache: _claimedCache,
        branches: branches,
        branchIdsByName: _branchIdByName,
        notes: isAr ? 'تغذية وتثبيت الرصيد من شاشة الأرصدة' : 'Stock quota sync from Branch Balances',
        performedBy: 'مشرف شركة الدعاية / العمليات',
      );

      cellAllocations.forEach((key, value) {
        if (shown.containsKey(key) && shown[key] != value) _sentCellValues[key] = value;
      });

      HapticFeedback.mediumImpact();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isAr
                        ? 'تم حفظ وتثبيت كافة الأرصدة بنجاح وتحديث قاعدة البيانات ($updatedCount بند)'
                        : 'All $updatedCount branch balances saved and synced successfully',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: colorScheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (e is StockBalanceChangedException) {
        // The user was told the new balance: the next save starts from it.
        _savedCellValues.removeWhere((key, value) => _controllers[key]?.text != '$value');
        _sentCellValues.clear();
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              '${isAr ? 'خطأ أثناء الحفظ:' : 'Error saving:'} ${AppErrorHandler.stockSaveMessage(e, isAr: isAr)}',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  /// The settlement's numbers of [branchName]. Settlements are kept by the
  /// branch's name at the time, so the portal's branch is also looked up as
  /// the campaign writes it, then by the one entry with the same full name.
  Map<String, dynamic>? _settlementOf(String branchName) {
    final snapshots = _selectedSettlement?.branchSnapshots;
    if (snapshots == null) return null;
    final portalBranch = _portalBranch;
    if (portalBranch == null) return snapshots[branchName] as Map<String, dynamic>?;
    final event = portalBranch.index.events.where((e) => e.id == _selectedSettlement!.campaignId).firstOrNull;
    final names = {
      branchName,
      if (event != null) portalBranch.index.inEvent(portalBranch.branch, event)?.name ?? branchName,
    };
    for (final name in names) {
      final exact = snapshots[name];
      if (exact is Map) return Map<String, dynamic>.from(exact);
    }
    final same = snapshots.entries
        .where((e) => names.any((n) => CompanyGiftsService.matchesBranchName(e.key, n)))
        .toList();
    return same.length == 1 ? Map<String, dynamic>.from(same.single.value as Map) : null;
  }

  Future<void> _exportExcelReport({
    required List<EventModel> events,
    required List<CompanyGiftModel> masterGifts,
    required List<String> branches,
    required AppStrings strings,
    required bool isAr,
  }) async {
    if (SavedDataNotice.blocks(context, _queries, isAr: isAr)) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _isExporting = true;
    });

    try {
      final excel = xl.Excel.createExcel();
      final sheetName = excelSheetName(_selectedSettlement != null
          ? (isAr ? 'تقرير تسوية ${_selectedSettlement!.cycleTitle}' : 'Settlement ${_selectedSettlement!.cycleTitle}')
          : (isAr ? 'مصفوفة أرصدة الفروع' : 'Branch Balances Matrix'));
      final defaultSheet = excel.getDefaultSheet();
      if (defaultSheet != null) {
        excel.rename(defaultSheet, sheetName);
      }
      final sheet = excel[sheetName];

      if (_portalBranch != null) {
        sheet.appendRow([xl.TextCellValue(strings.branchField), xl.TextCellValue(_portalBranch!.branch.name)]);
      }

      // Header row
      final headers = <xl.CellValue>[
        xl.TextCellValue(isAr ? 'الفرع / المنفذ' : 'Branch / Outlet'),
      ];

      for (final g in masterGifts) {
        headers.add(xl.TextCellValue('${g.giftName} (${isAr ? 'المخصص' : 'Alloc'})'));
        headers.add(xl.TextCellValue('${g.giftName} (${isAr ? 'المنصرف' : 'Claimed'})'));
        headers.add(xl.TextCellValue('${g.giftName} (${_selectedSettlement != null ? (isAr ? 'المرتجع' : 'Returned') : (isAr ? 'المتبقي' : 'Left')})'));
      }

      headers.addAll([
        xl.TextCellValue(isAr ? 'إجمالي المخصص' : 'Total Quota'),
        xl.TextCellValue(isAr ? 'إجمالي المنصرف' : 'Total Claimed'),
        xl.TextCellValue(_selectedSettlement != null ? (isAr ? 'إجمالي المرتجع' : 'Total Returned') : (isAr ? 'إجمالي المتبقي' : 'Total Remaining')),
        xl.TextCellValue(isAr ? 'نسبة السحب' : 'Depletion %'),
      ]);
      sheet.appendRow(headers);

      for (final branch in branches) {
        int branchAllocSum = 0;
        int branchClaimSum = 0;

        final rowCells = <xl.CellValue>[
          xl.TextCellValue(branch),
        ];

        final branchSnapshot = _settlementOf(branch);

        for (final gift in masterGifts) {
          final giftKey = gift.id.isNotEmpty ? gift.id : gift.giftName;
          int alloc = 0;
          int claimed = 0;
          int remaining = 0;

          if (_selectedSettlement != null) {
            final giftData = (branchSnapshot?['gifts'] as Map<String, dynamic>?)?[giftKey];
            alloc = (giftData?['allocated'] as num?)?.toInt() ?? 0;
            claimed = (giftData?['claimed'] as num?)?.toInt() ?? 0;
            remaining = (giftData?['returned'] as num?)?.toInt() ?? 0;
          } else {
            final cell = _cellNumbers(events, branch, giftKey);
            alloc = cell.allocated;
            claimed = cell.claimed;
            remaining = (alloc - claimed).clamp(0, alloc);
          }

          branchAllocSum += alloc;
          branchClaimSum += claimed;

          rowCells.add(xl.IntCellValue(alloc));
          rowCells.add(xl.IntCellValue(claimed));
          rowCells.add(xl.IntCellValue(remaining));
        }

        final branchRemSum = (branchAllocSum - branchClaimSum).clamp(0, branchAllocSum);
        final rate = branchAllocSum > 0 ? (branchClaimSum / branchAllocSum * 100).toStringAsFixed(1) : '0.0';

        rowCells.addAll([
          xl.IntCellValue(branchAllocSum),
          xl.IntCellValue(branchClaimSum),
          xl.IntCellValue(branchRemSum),
          xl.TextCellValue('%$rate'),
        ]);

        sheet.appendRow(rowCells);
      }

      final fileBytes = excel.encode();
      if (fileBytes != null) {
        final now = DateTime.now();
        final timestamp = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
        final slug = widget.lockedCompanySlug ?? 'company';
        final prefix = _selectedSettlement != null ? 'Settlement' : 'Balances';
        final fileName = 'Tashil_${prefix}_${slug}_${_portalBranch == null ? '' : '${_portalBranch!.filePart}_'}$timestamp.xlsx';

        downloadFileBytes(
          bytes: fileBytes,
          fileName: fileName,
          mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
        );

        if (mounted) {
          messenger.showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    isAr ? '✅ تم تصدير تقرير الأرصدة بنجاح ($fileName)' : '✅ Balances Report exported successfully ($fileName)',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ],
              ),
              backgroundColor: Theme.of(context).colorScheme.primary,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '${isAr ? '⚠️ تعذر تصدير تقرير Excel:' : '⚠️ Failed to export Excel report:'} $e',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  String _formatDateShort(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }

  Widget _buildSettlementStat({
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          value,
          style: GoogleFonts.cairo(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.cairo(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Future<void> _showWeekendSettlementDialog({
    required BuildContext context,
    required EventModel event,
    required List<CompanyGiftModel> masterGifts,
    required List<String> branches,
    required int totalAllocated,
    required int totalClaimed,
    required int totalRemaining,
    required bool isAr,
  }) async {
    if (_readOnly || SavedDataNotice.blocks(context, _queries, isAr: ref.isArabic, editing: true)) return;
    final colorScheme = Theme.of(context).colorScheme;
    final now = DateTime.now();
    final cycleTitleController = TextEditingController(
      text: isAr
          ? 'تسوية دورة الويك إند - ${_formatDateShort(now)}'
          : 'Weekend Settlement Cycle - ${_formatDateShort(now)}',
    );
    final newQuotaController = TextEditingController(text: '0');

    await showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (ctx, setDialogState) {
            return AlertDialog(
              backgroundColor: colorScheme.surfaceContainerHigh,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
              ),
              title: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.tertiary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(Icons.published_with_changes_rounded, color: colorScheme.tertiary, size: 24),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          isAr ? 'تسوية وإغلاق دورة الويك إند' : 'Settle & Close Weekend Cycle',
                          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          '${event.eventName} (${event.targetCompany})',
                          style: GoogleFonts.cairo(fontSize: 11.5, color: colorScheme.primary, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Summary of current cycle
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colorScheme.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _buildSettlementStat(
                            label: isAr ? 'المخصص السابق' : 'Prev Quota',
                            value: '$totalAllocated',
                            color: colorScheme.primary,
                          ),
                          _buildSettlementStat(
                            label: isAr ? 'المنصرف المعتمد' : 'Claimed',
                            value: '$totalClaimed',
                            color: colorScheme.tertiary,
                          ),
                          _buildSettlementStat(
                            label: isAr ? 'المرتجع للمستودع' : 'Returned',
                            value: '$totalRemaining',
                            color: colorScheme.primary,
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // Title of settlement
                    TextField(
                      controller: cycleTitleController,
                      style: GoogleFonts.cairo(fontSize: 13, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        labelText: isAr ? 'عنوان ومسمى التسوية للأرشيف' : 'Settlement Archive Title',
                        labelStyle: GoogleFonts.cairo(fontSize: 11),
                        filled: true,
                        fillColor: colorScheme.surface,
                        prefixIcon: const Icon(Icons.bookmark_outline_rounded, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // New quota input
                    TextField(
                      controller: newQuotaController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [const ArabicToEnglishDigitsFormatter.digitsOnly()],
                      style: GoogleFonts.cairo(fontSize: 14, fontWeight: FontWeight.bold),
                      decoration: InputDecoration(
                        labelText: isAr ? 'الرصيد الجديد لكل صنف في الفروع (للدورة القادمة)' : 'New Quota per Item for Upcoming Wave',
                        labelStyle: GoogleFonts.cairo(fontSize: 11),
                        hintText: '0',
                        helperText: isAr ? 'ضع (0) للتصفير الكامل والبدء من الصفر لإدخال بيانات جديدة' : 'Set (0) for fresh zeroed start to enter new data',
                        helperStyle: GoogleFonts.cairo(fontSize: 10, color: colorScheme.primary, fontWeight: FontWeight.w600),
                        filled: true,
                        fillColor: colorScheme.surface,
                        prefixIcon: const Icon(Icons.add_shopping_cart_rounded, size: 20),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                    ),

                    const SizedBox(height: 8),

                    // Quick quota preset chips
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          avatar: Icon(Icons.refresh_rounded, size: 14, color: colorScheme.primary),
                          label: Text(
                            isAr ? '0 (تصفير كامل للبدء من جديد)' : '0 (Zero & fresh start)',
                            style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: colorScheme.primary),
                          ),
                          backgroundColor: colorScheme.primary.withValues(alpha: 0.08),
                          side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.2)),
                          onPressed: () => setDialogState(() => newQuotaController.text = '0'),
                        ),
                        ActionChip(
                          label: Text('100', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () => setDialogState(() => newQuotaController.text = '100'),
                        ),
                        ActionChip(
                          label: Text('200', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () => setDialogState(() => newQuotaController.text = '200'),
                        ),
                        ActionChip(
                          label: Text('400', style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold)),
                          onPressed: () => setDialogState(() => newQuotaController.text = '400'),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: colorScheme.tertiaryContainer.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: colorScheme.tertiary.withValues(alpha: 0.3)),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline_rounded, size: 18, color: colorScheme.tertiary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isAr
                                  ? 'سيتم ترحيل وحفظ أرقام هذا الأسبوع كأرشيف تاريخي دائم، وتصفير البواقي، وتغذية الفروع بالرصيد الجديد لتبدأ فوراً بنسبة سحب 0% مع حفظ كافة الفواتير السابقة.'
                                  : 'This wave will be permanently archived. Remaining stock will be settled as returned, and new quota applied at 0% depletion rate while preserving all invoices.',
                              style: GoogleFonts.cairo(fontSize: 11, color: colorScheme.onSurfaceVariant, height: 1.3),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: Text(isAr ? 'إلغاء' : 'Cancel', style: GoogleFonts.cairo(fontWeight: FontWeight.bold)),
                ),
                FilledButton.icon(
                  onPressed: _isSettling
                      ? null
                      : () async {
                          final title = cycleTitleController.text.trim();
                          final newQuota = newQuotaController.text.trim().toIntOrNull() ?? 400;

                          Navigator.of(dialogContext).pop();
                          await _executeSettlement(
                            event: event,
                            cycleTitle: title,
                            newQuota: newQuota,
                            branches: branches,
                            masterGifts: masterGifts,
                            isAr: isAr,
                          );
                        },
                  icon: const Icon(Icons.check_circle_rounded, size: 18),
                  label: Text(
                    isAr ? 'تأكيد التسوية والأرشفة' : 'Confirm Settlement',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _executeSettlement({
    required EventModel event,
    required String cycleTitle,
    required int newQuota,
    required List<String> branches,
    required List<CompanyGiftModel> masterGifts,
    required bool isAr,
  }) async {
    if (_readOnly || SavedDataNotice.blocks(context, _queries, isAr: ref.isArabic, editing: true)) return;
    setState(() => _isSettling = true);
    final messenger = ScaffoldMessenger.of(context);
    final effectiveSlug = widget.lockedCompanySlug ?? event.companySlug;

    try {
      final cellAllocations = <String, int>{};
      for (final entry in _controllers.entries) {
        final val = entry.value.text.trim().toIntOrNull();
        if (val != null) {
          cellAllocations[entry.key] = val;
        }
      }

      final giftsService = ref.read(companyGiftsServiceProvider);
      await giftsService.recordWeekendSettlement(
        companySlug: effectiveSlug,
        event: event,
        cycleTitle: cycleTitle,
        branches: branches,
        masterGifts: masterGifts,
        cellAllocations: cellAllocations,
        claimedCache: _claimedCache,
        newAllocatedQuota: newQuota,
        performedBy: 'مشرف شركة الدعاية / العمليات',
      );

      // Update local controllers with the new quota
      for (final branch in branches) {
        for (final gift in masterGifts) {
          final giftKey = gift.id.isNotEmpty ? gift.id : gift.giftName;
          final cellKey = '${event.id}_${branch}_$giftKey';
          if (_controllers.containsKey(cellKey)) {
            _controllers[cellKey]!.text = '$newQuota';
          }
          _claimedCache[cellKey] = 0;
        }
      }

      HapticFeedback.mediumImpact();

      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.verified_rounded, color: Colors.white, size: 22),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isAr
                        ? 'تمت تسوية وأرشفة دورة الويك إند بنجاح وتغذية الفروع بالرصيد الجديد ($newQuota لكل صنف)'
                        : 'Weekend settlement archived successfully and new quotas assigned ($newQuota each)',
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ],
            ),
            backgroundColor: Theme.of(context).colorScheme.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              '${isAr ? '⚠️ خطأ أثناء إجراء التسوية:' : '⚠️ Error executing settlement:'} ${AppErrorHandler.stockSaveMessage(e, isAr: isAr)}',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSettling = false);
      }
    }
  }

  void _applyBulkDistribution(List<String> branches, List<EventModel> events, List<CompanyGiftModel> masterGifts) {
    if (_readOnly || SavedDataNotice.blocks(context, _queries, isAr: ref.isArabic, editing: true)) return;
    final qty = _bulkQtyController.text.trim().toIntOrNull();
    final isAr = ref.isArabic;
    final effectiveGiftKey = _selectedBulkGiftKey ??
        (masterGifts.isNotEmpty
            ? (masterGifts.first.id.isNotEmpty ? masterGifts.first.id : masterGifts.first.giftName)
            : null);

    if (effectiveGiftKey == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'يرجى اختيار الصنف / الهدية أولاً للتوزيع الموحد' : 'Please select a gift item first',
            style: GoogleFonts.cairo(),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (qty == null || qty < 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'يرجى إدخال كمية صحيحة أكبر من أو تساوي 0' : 'Please enter a valid quantity >= 0',
            style: GoogleFonts.cairo(),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _selectedBulkGiftKey = effectiveGiftKey;
      for (final event in events) {
        for (final branchName in branches) {
          final cellKey = '${event.id}_${branchName}_$effectiveGiftKey';
          _editCell(cellKey, qty);
        }
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr ? 'تم تطبيق كمية ($qty) على كافة الفروع المحددة للصنف' : 'Applied ($qty) to all branches for selected gift',
          style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Theme.of(context).colorScheme.primary,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return paced(context, () => _compute(context));
  }

  Widget _compute(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final strings = AppStrings.of(ref);
    final isAr = ref.isArabic;
    final isHi = ref.isHindi;
    FirebaseFirestore? firestore;
    try {
      firestore = ref.watch(firestoreProvider);
    } catch (_) {
      firestore = null;
    }

    if (firestore == null) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: SafeArea(
          child: _buildBalancesContent(
            context: context,
            colorScheme: colorScheme,
            strings: strings,
            isAr: isAr,
            isHi: isHi,
            events: const [],
            allEvents: const [],
            masterGifts: const [],
            txDocs: const [],
          ),
        ),
      );
    }

    final db = firestore;
    final targetSlug = widget.lockedCompanySlug?.toLowerCase().trim() ?? '';
    _openQueries(db, targetSlug);
    if (!_queries.hasAll) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: SafeArea(child: LiveQueriesPlaceholder(queries: _queries)),
      );
    }

    List<T> parse<T>(Memo<List<T>> memo, String name, T Function(QueryDocumentSnapshot d) read) {
      final docs = _queries.docs(name);
      return memo.of([docs], () {
        final out = <T>[];
        for (final d in docs ?? const <QueryDocumentSnapshot>[]) {
          try {
            out.add(read(d));
          } catch (_) {}
        }
        return out;
      });
    }

    final rawAllEvents = parse(_events, 'events', EventModel.fromFirestore);
    final isCampaignLocked = widget.lockedEventId != null && widget.lockedEventId!.isNotEmpty;
    final allEvents = isCampaignLocked
        ? rawAllEvents.where((e) => e.id == widget.lockedEventId).toList()
        : rawAllEvents;
    final effectiveSelectedId = isCampaignLocked ? widget.lockedEventId : _selectedEventId;
    final selected = effectiveSelectedId != null && effectiveSelectedId.isNotEmpty
        ? allEvents.where((e) => e.id == effectiveSelectedId).toList()
        : const <EventModel>[];
    if (selected.isNotEmpty) _shownEventId = effectiveSelectedId;
    // TAG-303: never fall back to another campaign the user would type in.
    if (selected.isEmpty &&
        effectiveSelectedId != null &&
        effectiveSelectedId == _shownEventId &&
        !_queries.blocksExport) {
      return _buildDeletedCampaign(context, strings);
    }
    final shown = selected.isNotEmpty ? selected : allEvents;
    _pendingStock.follow(db, shown);
    // For display: the save sends the edited cells only, and the settlement
    // reads the campaign again.
    final events = shown.map(_pendingStock.apply).toList();

    final rawSettlements = [...parse(_settlements, 'settlements', CampaignStockSettlementModel.fromFirestore)]
      ..sort((a, b) => b.settledAt.compareTo(a.settledAt));
    // One campaign on screen: only its own settlements.
    final settlements = events.length == 1
        ? rawSettlements.where((s) => s.campaignId == events.first.id).toList()
        : rawSettlements;

    final rawTxDocs = _queries.docs('receipts') ?? const <QueryDocumentSnapshot>[];
    final txDocs = isCampaignLocked
        ? rawTxDocs.where((d) {
            final data = d.data() as Map<String, dynamic>?;
            return data != null && CampaignStockSettlementModel.campaignIdOf(data) == widget.lockedEventId;
          }).toList()
        : rawTxDocs;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      body: SafeArea(
        child: _buildBalancesContent(
          context: context,
          colorScheme: colorScheme,
          strings: strings,
          isAr: isAr,
          isHi: isHi,
          events: events,
          allEvents: allEvents,
          masterGifts: parse(_gifts, 'gifts', CompanyGiftModel.fromFirestore),
          txDocs: txDocs,
          settlements: settlements,
        ),
      ),
    );
  }

  Widget _buildDeletedCampaign(BuildContext context, AppStrings strings) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: scheme.surface,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Card.outlined(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(Icons.campaign_outlined, size: 40, color: scheme.onSurfaceVariant),
                    const SizedBox(height: 16),
                    Text(strings.balancesCampaignDeleted, textAlign: TextAlign.center, style: textTheme.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      strings.balancesCampaignDeletedHint,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => setState(() {
                        _campaignPicked = true;
                        _selectedEventId = null;
                        _selectedSettlementId = null;
                      }),
                      child: Text(strings.balancesShowOtherCampaigns),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// TAG-156: stock row [p] belongs to the screen branch [branchName] /
  /// [branchId]: same id when both have one, else the same name.
  static bool _rowIsBranch(AllocatedPrize p, String branchName, String branchId) {
    if (p.branchName.trim().isEmpty && p.branchId.trim().isEmpty) return false;
    return CompanyGiftsService.isSameBranch(
      rowBranchId: p.branchId,
      rowBranchName: p.branchName,
      branchId: branchId,
      branchName: branchName,
    );
  }

  /// Numbers of one cell, the same for the grid, the cards and the Excel file.
  ({int allocated, int claimed}) _cellNumbers(List<EventModel> events, String branchName, String giftKey) {
    if (_isCombined) return _combinedCells['${branchName}_$giftKey'] ?? (allocated: 0, claimed: 0);
    final cellKey = '${events.firstOrNull?.id ?? ''}_${branchName}_$giftKey';
    return (
      allocated: _controllers[cellKey]?.text.trim().toIntOrNull() ?? 0,
      claimed: _claimedCache[cellKey] ?? 0,
    );
  }

  Widget _buildBalancesContent({
    required BuildContext context,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required bool isHi,
    required List<EventModel> events,
    required List<EventModel> allEvents,
    required List<CompanyGiftModel> masterGifts,
    required List<DocumentSnapshot> txDocs,
    List<CampaignStockSettlementModel> settlements = const [],
  }) {
    final portalBranch = _portalBranch;
    _selectedSettlement = settlements.where((s) => s.id == _selectedSettlementId).firstOrNull;
    final stock = _stock.of([
      for (final name in const ['events', 'gifts', 'settlements', 'receipts']) _queries.docs(name),
      _pendingStock.revision,
      events.map((e) => e.id).join(','),
      _selectedSettlement?.id,
      portalBranch?.cacheKey,
      _chainBranches.length,
      widget.lockedEventId,
      isAr,
    ], () => _computeStock(
          events: events,
          masterGifts: masterGifts,
          txDocs: txDocs,
          settlements: settlements,
          isAr: isAr,
        ));
    events = stock.events;
    _isCombined = stock.isCombined;
    final allBranches = stock.allBranches;
    final effectiveGifts = stock.effectiveGifts;
    _branchIdByName = stock.branchIdByName;
    // Filter branches by search query
    final filteredBranches = allBranches.where((b) {
      if (_searchQuery.isEmpty || portalBranch != null) return true;
      return b.toLowerCase().contains(_searchQuery);
    }).toList();

    // Pre-populate controllers & compute overall live metrics
    int totalAllocatedStock = 0;
    int totalClaimedStock = 0;

    _combinedCells.clear();
    for (final cell in stock.cells) {
      totalClaimedStock += cell.claimed;
      if (cell.eventId.isNotEmpty) {
        final cellKey = '${cell.eventId}_${cell.branchName}_${cell.giftKey}';
        _claimedCache[cellKey] = cell.claimed;
        _storedRemainingCache[cellKey] = cell.storedRemaining;
      }
      // The combined view sums the saved balances and touches no cell.
      if (_isCombined) {
        final key = '${cell.branchName}_${cell.giftKey}';
        final sum = _combinedCells[key];
        _combinedCells[key] = (
          allocated: (sum?.allocated ?? 0) + cell.allocated,
          claimed: (sum?.claimed ?? 0) + cell.claimed,
        );
        totalAllocatedStock += cell.allocated;
      } else {
        final controller = _cellController('${cell.eventId}_${cell.branchName}_${cell.giftKey}', cell.allocated);
        totalAllocatedStock += controller.text.trim().toIntOrNull() ?? cell.allocated;
      }
    }

    if (_selectedSettlement != null) {
      totalAllocatedStock = _selectedSettlement!.totalAllocatedBefore;
      totalClaimedStock = _selectedSettlement!.totalClaimed;
    }
    var settledReturned = _selectedSettlement?.totalReturned ?? 0;
    if (_selectedSettlement != null && portalBranch != null) {
      final snapshot = _settlementOf(portalBranch.branch.name);
      totalAllocatedStock = (snapshot?['totalAllocated'] as num?)?.toInt() ?? 0;
      totalClaimedStock = (snapshot?['totalClaimed'] as num?)?.toInt() ?? 0;
      settledReturned = (snapshot?['totalReturned'] as num?)?.toInt() ?? 0;
    }

    final totalRemainingStock = _selectedSettlement != null
        ? settledReturned
        : (totalAllocatedStock - totalClaimedStock).clamp(0, totalAllocatedStock);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Header Title
          _buildHeaderTitle(colorScheme, strings, isAr),
          const SizedBox(height: 16),

          SavedDataNotice(
            freshness: _queries,
            isAr: isAr,
            onRefresh: _queries.refresh,
          ),
          if (stock.branchMissing) ...[
            _buildWaveAndCampaignSelectorCard(
              colorScheme: colorScheme,
              isAr: isAr,
              settlements: settlements,
              allEvents: allEvents,
            ),
            const SizedBox(height: 16),
            PortalBranchMissing(strings: strings),
          ] else ...[
          PortalBranchLine(
            strings: strings,
            unknown: stock.unknownBranch,
            unknownAccepted: stock.unknownBranchAccepted,
            sharedStock: stock.sharedStock,
          ),

          // 2. 4 Executive KPI Cards (First section at the top! 2x2 on mobile & tablet, 4 on desktop)
          _buildKpiGrid(
            colorScheme: colorScheme,
            strings: strings,
            isAr: isAr,
            coveredBranchesCount: allBranches.length,
            totalAllocated: totalAllocatedStock,
            totalClaimed: totalClaimedStock,
            totalRemaining: totalRemainingStock,
            isSettlementSelected: _selectedSettlement != null,
          ),
          const SizedBox(height: 14),

          // 3. Action Buttons Group ("حفظ", "إكسل", "تسوية الويك إند" on one row)
          _buildActionButtonsGroup(
            context: context,
            colorScheme: colorScheme,
            strings: strings,
            isAr: isAr,
            events: events,
            masterGifts: effectiveGifts,
            branches: allBranches,
            totalAllocated: totalAllocatedStock,
            totalClaimed: totalClaimedStock,
            totalRemaining: totalRemainingStock,
          ),
          const SizedBox(height: 12),

          // 4. Wave & Campaign Selector Dropdown Card
          _buildWaveAndCampaignSelectorCard(
            colorScheme: colorScheme,
            isAr: isAr,
            settlements: settlements,
            allEvents: allEvents,
          ),
          const SizedBox(height: 16),

          // Archive Information Banner (when reviewing past settlement)
          if (_selectedSettlement != null)
            LayoutBuilder(
              builder: (context, bannerConstraints) {
                final isNarrowBanner = bannerConstraints.maxWidth < 600;
                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: colorScheme.tertiaryContainer.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: colorScheme.tertiary.withValues(alpha: 0.3), width: 1.2),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: colorScheme.tertiaryContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.history_edu_rounded, color: colorScheme.tertiary, size: 22),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr
                                      ? '📜 أرشيف تسوية معتمد: ${_selectedSettlement!.cycleTitle}'
                                      : '📜 Archived Settlement: ${_selectedSettlement!.cycleTitle}',
                                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13.5, color: colorScheme.onTertiaryContainer),
                                ),
                                Text(
                                  isAr
                                      ? 'تاريخ الاعتماد: ${_formatDateShort(_selectedSettlement!.settledAt)} • المعتمد بواسطة: ${_selectedSettlement!.settledBy}'
                                      : 'Settled At: ${_formatDateShort(_selectedSettlement!.settledAt)} • By: ${_selectedSettlement!.settledBy}',
                                  style: GoogleFonts.cairo(fontSize: 11, color: colorScheme.onTertiaryContainer.withValues(alpha: 0.85)),
                                ),
                              ],
                            ),
                          ),
                          if (!isNarrowBanner) ...[
                            const SizedBox(width: 8),
                            FilledButton.tonalIcon(
                              onPressed: () => setState(() => _selectedSettlementId = null),
                              icon: const Icon(Icons.arrow_back_rounded, size: 16),
                              label: Text(isAr ? 'العودة للدورة النشطة' : 'Back to Active', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 11.5)),
                            ),
                          ],
                        ],
                      ),
                      if (isNarrowBanner) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonalIcon(
                            onPressed: () => setState(() => _selectedSettlementId = null),
                            icon: const Icon(Icons.arrow_back_rounded, size: 16),
                            label: Text(isAr ? 'العودة للدورة النشطة' : 'Back to Active', style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 11.5)),
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),

          // Read-Only Banner (brand mode, or all campaigns together)
          if (widget.isReadOnly || (_isCombined && _selectedSettlement == null)) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: colorScheme.secondaryContainer.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  Icon(Icons.visibility_outlined, size: 20, color: colorScheme.onSecondaryContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      !widget.isReadOnly && portalBranch != null
                          ? strings.portalBranchReadOnlyStock
                          : !widget.isReadOnly
                          ? (isAr
                              ? 'ده إجمالي كل الحملات للعرض بس. اختار حملة من القايمة فوق عشان تعدّل الأرصدة أو تعمل تسوية.'
                              : 'This is the total of all campaigns, for viewing only. Pick a campaign above to edit balances or settle.')
                          : isAr
                          ? 'وضع الاطلاع والمتابعة التنفيذية (للقراءة فقط) — يمكنك استعراض الأرصدة الحية والتسويات وتصدير تقارير الإكسل. تعديل وتوزيع الأرصدة يتم عبر بوابة العمليات (/ops).'
                          : 'Executive Read-Only View — You can inspect live branch stock, settlements, and export Excel reports. Stock modifications are managed via Agency Operations (/ops).',
                      style: GoogleFonts.cairo(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // 2. Quick Bulk Distribution Toolbar (active editable mode only)
          if (!_readOnly && _selectedSettlement == null && effectiveGifts.isNotEmpty)
            _buildBulkDistributionBar(
              colorScheme: colorScheme,
              strings: strings,
              isAr: isAr,
              masterGifts: effectiveGifts,
              branches: allBranches,
              events: events,
            ),

          if (!_readOnly && _selectedSettlement == null && effectiveGifts.isNotEmpty)
            const SizedBox(height: 16),

          // 3. Search & View Mode Switcher
          LayoutBuilder(
            builder: (context, constraints) {
              final isNarrow = constraints.maxWidth < 650;
              final searchField = SizedBox(
                height: 44,
                child: TextField(
                  controller: _searchController,
                  style: GoogleFonts.cairo(fontSize: 13.5),
                  decoration: InputDecoration(
                    hintText: isAr ? 'البحث عن فرع محدد...' : 'Search branch...',
                    hintStyle: GoogleFonts.cairo(color: colorScheme.onSurfaceVariant, fontSize: 13),
                    prefixIcon: Icon(Icons.search_rounded, color: colorScheme.primary, size: 20),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear_rounded, size: 16),
                            onPressed: () => _searchController.clear(),
                          )
                        : null,
                    filled: true,
                    fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: colorScheme.primary, width: 2),
                    ),
                  ),
                ),
              );

              final segmentBtn = M3ConnectedButtonGroup<int>(
                height: 44,
                borderRadius: 12,
                isExpanded: true,
                selectedValue: _viewMode,
                onSelected: (val) {
                  setState(() {
                    _viewMode = val;
                  });
                },
                segments: [
                  M3ButtonSegment<int>(
                    value: 0,
                    icon: Icons.grid_on_rounded,
                    label: strings.matrixGridView,
                  ),
                  M3ButtonSegment<int>(
                    value: 1,
                    icon: Icons.view_agenda_rounded,
                    label: strings.branchCardsView,
                  ),
                ],
              );

              if (isNarrow) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (portalBranch == null) ...[
                      searchField,
                      const SizedBox(height: 10),
                    ],
                    SizedBox(width: double.infinity, child: segmentBtn),
                  ],
                );
              }

              return Row(
                children: [
                  if (portalBranch == null) ...[
                    Expanded(flex: 3, child: searchField),
                    const SizedBox(width: 14),
                  ],
                  Expanded(flex: 2, child: segmentBtn),
                ],
              );
            },
          ),

          const SizedBox(height: 16),

          // 4. Main Balances View (Matrix Grid vs Cards)
          if (effectiveGifts.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(36),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
              ),
              child: Column(
                children: [
                  Icon(Icons.inventory_2_rounded, size: 48, color: colorScheme.outlineVariant),
                  const SizedBox(height: 12),
                  Text(
                    isAr
                        ? 'لم يتم تعريف أي هدايا في كتالوج الأدمن بعد. يرجى تعريف الهدايا من شاشة الأدمن أولاً.'
                        : 'No gifts defined in Admin Master Catalog yet. Please define gifts in Admin screen first.',
                    style: GoogleFonts.cairo(fontSize: 14, color: colorScheme.onSurfaceVariant),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else if (_viewMode == 0)
            _buildMatrixGridView(
              colorScheme: colorScheme,
              strings: strings,
              isAr: isAr,
              events: events,
              masterGifts: effectiveGifts,
              branches: filteredBranches,
            )
          else
            _buildBranchCardsView(
              colorScheme: colorScheme,
              strings: strings,
              isAr: isAr,
              events: events,
              masterGifts: effectiveGifts,
              branches: filteredBranches,
            ),

          if (!_readOnly && _selectedSettlement == null) ...[
            const SizedBox(height: 36),

            // Bottom Floating Save Bar
            Center(
              child: Semantics(
                identifier: E2eIds.balancesSave,
                container: true,
                child: FilledButton.icon(
                  onPressed: _isSaving || _editLocked
                      ? null
                      : () => _saveAllBalances(
                            events: events,
                            masterGifts: effectiveGifts,
                            branches: allBranches,
                          ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : const Icon(Icons.save_rounded, size: 20),
                  label: Text(
                    _isSaving ? (isAr ? 'جاري حفظ الأرصدة...' : 'Saving Balances...') : strings.saveAllBalancesBtn,
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: colorScheme.primary,
                    foregroundColor: colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    elevation: 4,
                  ),
                ),
              ),
            ),
          ],
          ],
        ],
      ),
    );
  }

  final _events = Memo<List<EventModel>>();
  final _gifts = Memo<List<CompanyGiftModel>>();
  final _settlements = Memo<List<CampaignStockSettlementModel>>();
  final _stock = Memo<_BranchStock>();

  /// The numbers of the screen without what the user typed or searched for.
  /// Everything read here must be an input of [_stock].
  _BranchStock _computeStock({
    required List<EventModel> events,
    required List<CompanyGiftModel> masterGifts,
    required List<DocumentSnapshot> txDocs,
    required List<CampaignStockSettlementModel> settlements,
    required bool isAr,
  }) {
    final portalBranch = _portalBranch;
    // TAG-210: a branch taken out of the campaign leaves with its empty rows.
    events = withoutEmptyRemovedBranches(
      events,
      txDocs.map((d) => d.data() as Map<String, dynamic>),
      keepNames: {
        for (final s in (_selectedSettlement?.branchSnapshots ?? const {}).entries)
          if (s.value case {'totalAllocated': final num allocated} when allocated > 0) s.key,
      },
    );
    final bool branchMissing = PortalBranchMissing.applies(portalBranch, events);
    final bool sharedStock = portalBranch != null && events.any(PortalBranchFilter.sharesStock);
    // The gift columns stay the campaign's, also where this branch has none.
    final EventModel? singleCampaign = events.length == 1 ? events.first : null;
    var unknownBranch = 0, unknownBranchAccepted = 0;
    if (portalBranch != null) events = [for (final e in events) if (portalBranch.hasBranch(e)) portalBranch.narrow(e)];
    final isCombined = portalBranch != null || events.length > 1;

    // 1. Gather all unique canonical branches, each with its branch id
    // (TAG-156: rows and receipts are matched to a branch by id).
    final columns = BranchColumns();
    for (final event in events) {
      for (var i = 0; i < event.branchNames.length; i++) {
        columns.add(event.branchNames[i], i < event.branchIds.length ? event.branchIds[i] : '');
      }
      // All-branches campaigns list every branch of their chain, so a branch
      // that has no row yet can still be given stock.
      if (event.isAllBranches || event.branchNames.isEmpty) {
        _loadChainBranches(event.retailChainId);
        for (final b in _chainBranches[event.retailChainId.trim()] ?? const <MapEntry<String, String>>[]) {
          columns.add(b.value, b.key);
        }
      }
    }
    for (final event in events) {
      for (final prize in event.allocatedPrizes) {
        columns.add(prize.branchName, prize.branchId);
      }
    }
    final allBranches = columns.names;
    final branchIdByName = columns.idByName;

    if (allBranches.isEmpty) {
      allBranches.add(isAr ? 'كافة الفروع / عام' : 'All Branches');
    }

    // TAG-187: each campaign's active wave starts at its own latest settlement.
    final cutoffs = CampaignStockSettlementModel.cutoffsByCampaign(settlements);
    // A receipt saved without a campaign follows the latest settlement shown.
    final DateTime? latestCutoff =
        cutoffs.isEmpty ? null : cutoffs.values.reduce((a, b) => a.isAfter(b) ? a : b);

    // Determine effective gifts for the selected campaign vs all campaigns
    final List<CompanyGiftModel> effectiveGifts;
    if (singleCampaign != null) {
      final singleEvent = singleCampaign;
      final campaignGiftKeys = <String>{};
      for (final p in singleEvent.allocatedPrizes) {
        if (p.giftId.isNotEmpty) campaignGiftKeys.add(p.giftId.toLowerCase().trim());
        if (p.name.isNotEmpty) campaignGiftKeys.add(p.name.toLowerCase().trim());
      }
      for (final r in singleEvent.promotionalRules) {
        if (r.linkedGiftId != null && r.linkedGiftId!.isNotEmpty) {
          campaignGiftKeys.add(r.linkedGiftId!.toLowerCase().trim());
        }
        for (final lg in r.linkedGifts) {
          if (lg.giftId.isNotEmpty) campaignGiftKeys.add(lg.giftId.toLowerCase().trim());
          if (lg.giftName.isNotEmpty) campaignGiftKeys.add(lg.giftName.toLowerCase().trim());
        }
        // Tier reward options are what the claim actually draws from.
        for (final o in r.rewardOptions) {
          if (o.giftId.isNotEmpty) campaignGiftKeys.add(o.giftId.toLowerCase().trim());
          if (o.giftName.isNotEmpty) campaignGiftKeys.add(o.giftName.toLowerCase().trim());
        }
      }

      if (campaignGiftKeys.isNotEmpty) {
        final matched = masterGifts.where((g) {
          final gId = g.id.toLowerCase().trim();
          final gName = g.giftName.toLowerCase().trim();
          return campaignGiftKeys.contains(gId) || campaignGiftKeys.contains(gName);
        }).toList();

        effectiveGifts = matched.isNotEmpty ? matched : masterGifts;
      } else {
        effectiveGifts = masterGifts;
      }
    } else {
      effectiveGifts = masterGifts;
    }

    // Claims per campaign and branch: campaign id -> branchName -> tally. A
    // receipt saved without a campaign belongs to the campaign shown; in the
    // combined view it goes under '' and is counted once.
    final Map<String, Map<String, BranchClaimTally>> claimTallies = {};
    for (final doc in txDocs) {
      final data = doc.data() as Map<String, dynamic>;
      final docCampId = CampaignStockSettlementModel.campaignIdOf(data);

      // Strictly isolate transactions to the active campaign when scoped
      if (singleCampaign != null) {
        final targetCampId = singleCampaign.id;
        if (docCampId.isNotEmpty && docCampId != targetCampId) {
          continue; // Belongs to another campaign of the same brand
        }
      }

      // Filter out transactions created on or before their campaign's settlement
      final DateTime? activeWaveCutoff = docCampId.isEmpty ? latestCutoff : cutoffs[docCampId];
      if (activeWaveCutoff != null) {
        DateTime? docDate;
        if (data['timestamp'] is Timestamp) {
          docDate = (data['timestamp'] as Timestamp).toDate();
        } else if (data['created_at'] is Timestamp) {
          docDate = (data['created_at'] as Timestamp).toDate();
        } else if (data['createdAt'] is Timestamp) {
          docDate = (data['createdAt'] as Timestamp).toDate();
        } else if (data['timestamp'] is String) {
          docDate = DateTime.tryParse(data['timestamp']);
        }
        if (docDate != null && !docDate.isAfter(activeWaveCutoff)) {
          // This receipt belongs to an archived previous settlement wave, skip it for the active wave
          continue;
        }
      }

      final String? matchedBranch;
      if (portalBranch != null) {
        final receiptBranch = portalBranch.index.branchOf(data);
        if (receiptBranch == null) {
          unknownBranch++;
          if (data['status'] == 'accepted' || data['is_valid'] == true) unknownBranchAccepted++;
        }
        if (receiptBranch == null || !receiptBranch.isSame(portalBranch.branch)) continue;
        matchedBranch = portalBranch.branch.name;
      } else {
        final rawBranch = (data['canonical_branch'] ?? data['branch_detected'] ?? data['branch_name'] ?? data['branchName'] ?? data['branch'] ?? '').toString().trim();
        final rawBranchId = (data['branch_id'] ?? data['branchId'] ?? '').toString().trim();
        if (rawBranch.isEmpty && rawBranchId.isEmpty) continue;

        // TAG-156: the receipt's branch id first, then the one branch whose
        // name the receipt names. No partial name match.
        matchedBranch = columns.shownNameOf(id: rawBranchId, name: rawBranch);
      }
      if (matchedBranch == null) continue;

      final branchTally = claimTallies
          .putIfAbsent(isCombined ? docCampId : events.firstOrNull?.id ?? '', () => {})
          .putIfAbsent(matchedBranch, () => BranchClaimTally());

      void addGift(Map<dynamic, dynamic> map) {
        final gift = ReceiptGift.fromMap(map);
        branchTally.addEntry(
          giftId: gift.id,
          giftName: gift.name,
          qty: gift.quantity,
          isVoucher: gift.isVoucher,
          unitValue: gift.unitValue,
        );
      }

      // 1. claimed_gifts
      final claimedGifts = (data['claimed_gifts'] as List?) ?? [];
      if (claimedGifts.isNotEmpty) {
        for (final cg in claimedGifts) {
          if (cg is Map) {
            addGift(cg);
          }
        }
      } else {
        // 2. linkedGifts
        final linked = (data['linkedGifts'] ?? data['linked_gifts'] as List?) ?? [];
        if (linked.isNotEmpty) {
          for (final lg in linked) {
            if (lg is Map) {
              addGift(lg);
            }
          }
        }

        // 3. prizes_won (List)
        final prizesWon = (data['prizes_won'] as List?) ?? [];
        for (final p in prizesWon) {
          final pName = p.toString().trim().toLowerCase();
          if (pName.isNotEmpty) {
            branchTally.addLegacyKey(pName, 1);
          }
        }

        // 4. prize_won (String)
        final prizeWon = (data['prize_won'] ?? data['prizeName'] ?? '').toString().trim().toLowerCase();
        if (prizeWon.isNotEmpty && prizeWon != 'null' && prizeWon != 'لم يفز') {
          branchTally.addLegacyKey(prizeWon, 1);
        }

        // 5. voucher_value
        final vVal = (data['voucher_value'] ?? data['voucherValue'] as num?)?.toDouble() ?? 0.0;
        if (vVal > 0) {
          final vKey = 'voucher_${vVal.toInt()}';
          branchTally.addLegacyKey(vKey, 1);
        }
      }
    }

    final knownGiftIds = {for (final g in effectiveGifts) if (g.id.trim().isNotEmpty) g.id};
    final knownGiftNames = {for (final g in effectiveGifts) if (g.giftName.trim().isNotEmpty) g.giftName};

    final voucherGiftByValue = <double, String>{};
    for (final g in effectiveGifts) {
      if (g.isVoucher && g.unitValue > 0) {
        voucherGiftByValue.putIfAbsent(g.unitValue, () => g.id.trim().isNotEmpty ? g.id : g.giftName);
      }
    }

    // Each claimed gift counts once: by giftId, or by name for entries
    // saved without one (older app versions).
    int claimedOf(String campaignId, String branchName, CompanyGiftModel gift) =>
        claimTallies[campaignId]?[branchName]?.claimedFor(
          giftId: gift.id,
          giftName: gift.giftName,
          isVoucher: gift.isVoucher,
          unitValue: gift.unitValue,
          knownGiftIds: knownGiftIds,
          knownGiftNames: knownGiftNames,
          voucherGiftByValue: voucherGiftByValue,
        ) ??
        0;

    final cells = <_StockCell>[];
    for (final event in events) {
      for (final branchName in allBranches) {
        final branchId = branchIdByName[branchName] ?? '';
        final isGeneral = branchName == (isAr ? 'كافة الفروع / عام' : 'All Branches');
        // The branch's rows are the same for every gift.
        final rows = [
          for (final p in event.allocatedPrizes)
            if (_rowIsBranch(p, branchName, branchId) || (isGeneral && p.branchName.trim().isEmpty)) p,
        ];
        for (final gift in effectiveGifts) {
          final normGiftName = gift.giftName.trim().toLowerCase();
          final normGiftId = gift.id.trim().toLowerCase();
          final matchedPrize = rows
              .where((p) =>
                  p.name.trim().toLowerCase() == normGiftName ||
                  (normGiftId.isNotEmpty && p.giftId.trim().toLowerCase() == normGiftId))
              .firstOrNull;
          cells.add((
            eventId: event.id,
            branchName: branchName,
            giftKey: gift.id.isNotEmpty ? gift.id : gift.giftName,
            allocated: matchedPrize?.allocatedQuantity ?? 0,
            claimed: claimedOf(event.id, branchName, gift),
            storedRemaining: CampaignStockIntegrity.storedRemaining(
              prizes: rows,
              giftId: gift.id,
              giftName: gift.giftName,
              branchMatches: (_) => true,
            ),
          ));
        }
      }
    }
    if (isCombined) {
      for (final branchName in allBranches) {
        for (final gift in effectiveGifts) {
          final unassigned = claimedOf('', branchName, gift);
          if (unassigned == 0) continue;
          cells.add((
            eventId: '',
            branchName: branchName,
            giftKey: gift.id.isNotEmpty ? gift.id : gift.giftName,
            allocated: 0,
            claimed: unassigned,
            storedRemaining: null,
          ));
        }
      }
    }

    return (
      events: events,
      isCombined: isCombined,
      branchMissing: branchMissing,
      sharedStock: sharedStock,
      unknownBranch: unknownBranch,
      unknownBranchAccepted: unknownBranchAccepted,
      allBranches: allBranches,
      branchIdByName: branchIdByName,
      effectiveGifts: effectiveGifts,
      cells: cells,
    );
  }

  Widget _buildHeaderTitle(ColorScheme colorScheme, AppStrings strings, bool isAr) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: colorScheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: colorScheme.primary.withValues(alpha: 0.2)),
            boxShadow: [
              BoxShadow(
                color: colorScheme.primary.withValues(alpha: 0.1),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Center(
            child: Icon(Icons.account_balance_wallet_rounded, color: colorScheme.primary, size: 22),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.branchBalancesNavTitle,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 18, color: colorScheme.onSurface),
              ),
              Text(
                strings.branchBalancesNavSubtitle,
                style: GoogleFonts.cairo(fontSize: 11, color: colorScheme.onSurfaceVariant),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildKpiGrid({
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required int coveredBranchesCount,
    required int totalAllocated,
    required int totalClaimed,
    required int totalRemaining,
    required bool isSettlementSelected,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double width = constraints.maxWidth;
        final bool isDesktop = width >= 840;
        final bool isMobile = width < 600;

        // 2x2 grid on mobile & tablet, 4 in a row on desktop
        final int crossAxisCount = isDesktop ? 4 : 2;
        final double childAspectRatio = isDesktop ? 1.85 : (isMobile ? 1.30 : 1.75);

        final cards = [
          _buildExecutiveKpiCard(
            title: strings.coveredOutletsCount,
            value: '$coveredBranchesCount',
            unit: isAr ? 'فرع' : 'Branches',
            subtitle: isAr ? 'الفروع المعتمدة في الحملة' : 'Verified campaign branches',
            badgeText: isAr ? 'فروع نشطة' : 'Branches',
            icon: Icons.storefront_rounded,
            color: colorScheme.primary,
            colorScheme: colorScheme,
            tooltip: isAr ? 'إجمالي الفروع والمنافذ المعتمدة لتوزيع الهدايا' : 'Covered promotional branches',
            isMobile: !isDesktop,
          ),
          _buildExecutiveKpiCard(
            title: strings.totalAllocatedGifts,
            value: '$totalAllocated',
            unit: isAr ? 'قطعة' : 'Pcs',
            subtitle: isSettlementSelected
                ? (isAr ? 'الحصة المخصصة بهذه الدورة' : 'Allocated quota this cycle')
                : (isAr ? 'إجمالي الحصة الموزعة للفروع' : 'Total branch allocated quota'),
            badgeText: isSettlementSelected ? (isAr ? 'حصة مؤرشفة' : 'Archived') : (isAr ? 'حصة مخصصة' : 'Allocated'),
            icon: Icons.inventory_2_rounded,
            color: colorScheme.secondary,
            colorScheme: colorScheme,
            tooltip: isAr ? 'إجمالي عدد القطع والهدايا المخصصة لكافة الفروع' : 'Total allocated gift units',
            isMobile: !isDesktop,
          ),
          _buildExecutiveKpiCard(
            title: strings.awardedGiftsCount,
            value: '$totalClaimed',
            unit: isAr ? 'قطعة' : 'Pcs',
            subtitle: isSettlementSelected
                ? (isAr ? 'المنصرف المسجل بالتسوية' : 'Settled claims')
                : (isAr ? 'الهدايا المسلمة للمستهلكين' : 'Delivered promotional gifts'),
            badgeText: isAr ? 'هدايا مصروفة' : 'Claimed',
            icon: Icons.card_giftcard_rounded,
            color: colorScheme.tertiary,
            colorScheme: colorScheme,
            tooltip: isAr ? 'إجمالي عدد الهدايا والجوائز المصروفة فعلياً للعملاء' : 'Total gifts disbursed to winners',
            isMobile: !isDesktop,
          ),
          _buildExecutiveKpiCard(
            title: isSettlementSelected ? (isAr ? 'المرتجع للمستودع' : 'Returned Stock') : strings.remainingStockBalance,
            value: '$totalRemaining',
            unit: isAr ? 'قطعة' : 'Pcs',
            subtitle: isSettlementSelected
                ? (isAr ? 'الرصيد المرتجع عند إغلاق الدورة' : 'Returned at cycle close')
                : (isAr ? 'الرصيد المتبقي بمخزون الفروع' : 'Remaining stock at branches'),
            badgeText: isSettlementSelected ? (isAr ? 'مرتجع للمستودع' : 'Returned') : (isAr ? 'مخزون متبقي' : 'In Stock'),
            icon: isSettlementSelected ? Icons.assignment_return_rounded : Icons.savings_rounded,
            color: colorScheme.primary.withValues(alpha: 0.85),
            colorScheme: colorScheme,
            tooltip: isSettlementSelected
                ? (isAr ? 'إجمالي الرصيد الذي تم إغلاقه وإرجاعه لمستودع الشركة' : 'Stock returned to warehouse')
                : (isAr ? 'رصيد الهدايا المتبقي بالمنافذ والمتاح للصرف' : 'Remaining stock balance'),
            isMobile: !isDesktop,
          ),
        ];

        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: childAspectRatio,
          children: cards,
        );
      },
    );
  }

  Widget _buildActionButtonsGroup({
    required BuildContext context,
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required List<EventModel> events,
    required List<CompanyGiftModel> masterGifts,
    required List<String> branches,
    required int totalAllocated,
    required int totalClaimed,
    required int totalRemaining,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: IntrinsicHeight(
          child: Row(
            children: [
              // 1. "حفظ" (Save) - Hidden in Read-Only mode and on an archived settlement
              if (!_readOnly && _selectedSettlement == null) ...[
                Expanded(
                  child: Opacity(
                    opacity: _editLocked ? 0.38 : 1,
                    child: Material(
                      color: colorScheme.primary,
                      child: InkWell(
                        onTap: _isSaving || _editLocked
                            ? null
                            : () => _saveAllBalances(
                                  events: events,
                                  masterGifts: masterGifts,
                                  branches: branches,
                                ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isSaving)
                                const SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                )
                              else
                                const Icon(Icons.save_rounded, size: 18, color: Colors.white),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _isSaving ? (isAr ? 'جاري...' : 'Saving...') : (isAr ? 'حفظ' : 'Save'),
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 13,
                                    color: Colors.white,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                VerticalDivider(width: 1, thickness: 1, color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
              ],

              // 2. "إكسل" (Excel)
              Expanded(
                child: Opacity(
                  opacity: _queries.blocksExport ? 0.38 : 1,
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: _isExporting || _queries.blocksExport
                          ? null
                          : withLatest('excel', () => _exportExcelReport(
                                events: events,
                                masterGifts: masterGifts,
                                branches: branches,
                                strings: strings,
                                isAr: isAr,
                              )),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isExporting)
                              SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.primary),
                              )
                            else
                              Icon(Icons.table_chart_rounded, size: 18, color: colorScheme.primary),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                isAr ? 'إكسل' : 'Excel',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  color: colorScheme.onSurface,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),

              // 3. "تسوية الويك إند" (or "العودة للنشطة" if settlement selected)
              if (!_readOnly || _selectedSettlement != null) ...[
                VerticalDivider(width: 1, thickness: 1, color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                Expanded(
                  child: Opacity(
                    opacity: _selectedSettlement == null && _editLocked ? 0.38 : 1,
                    child: Material(
                      color: _selectedSettlement != null
                          ? colorScheme.secondaryContainer.withValues(alpha: 0.4)
                          : colorScheme.tertiaryContainer.withValues(alpha: 0.4),
                      child: InkWell(
                        onTap: _selectedSettlement != null
                            ? () => setState(() => _selectedSettlementId = null)
                            : (_isSettling || _editLocked || events.isEmpty
                                ? null
                                : () => _showWeekendSettlementDialog(
                                      context: context,
                                      event: events.first,
                                      masterGifts: masterGifts,
                                      branches: branches,
                                      totalAllocated: totalAllocated,
                                      totalClaimed: totalClaimed,
                                      totalRemaining: totalRemaining,
                                      isAr: isAr,
                                    )),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              if (_isSettling)
                                SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(strokeWidth: 2, color: colorScheme.tertiary),
                                )
                              else
                                Icon(
                                  _selectedSettlement != null ? Icons.arrow_back_rounded : Icons.published_with_changes_rounded,
                                  size: 18,
                                  color: _selectedSettlement != null ? colorScheme.secondary : colorScheme.tertiary,
                                ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _selectedSettlement != null
                                      ? (isAr ? 'العودة للنشطة' : 'Active Wave')
                                      : (isAr ? 'تسوية الويك إند' : 'Settle Wave'),
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12.5,
                                    color: _selectedSettlement != null ? colorScheme.secondary : colorScheme.onTertiaryContainer,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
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

  Widget _buildWaveAndCampaignSelectorCard({
    required ColorScheme colorScheme,
    required bool isAr,
    required List<CampaignStockSettlementModel> settlements,
    required List<EventModel> allEvents,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
        boxShadow: [
          BoxShadow(
            color: colorScheme.shadow.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Wave / Settlement Dropdown
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _selectedSettlement != null ? Icons.history_edu_rounded : Icons.radar_rounded,
                  size: 18,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                isAr ? 'الدورة / التسوية:' : 'Wave / Settlement:',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String?>(
                    value: _selectedSettlement?.id,
                    isExpanded: true,
                    icon: Icon(Icons.arrow_drop_down_rounded, color: colorScheme.primary),
                    hint: Row(
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isAr ? '📌 الدورة الحالية النشطة' : '📌 Current Active Wave',
                            style: GoogleFonts.cairo(
                              fontSize: 12.5,
                              fontWeight: FontWeight.bold,
                              color: colorScheme.primary,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    items: [
                      DropdownMenuItem<String?>(
                        value: null,
                        child: Row(
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isAr ? '📌 الدورة الحالية النشطة' : '📌 Current Active Wave',
                                style: GoogleFonts.cairo(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.bold,
                                  color: colorScheme.primary,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...settlements.map((s) {
                        return DropdownMenuItem<String?>(
                          value: s.id,
                          child: Row(
                            children: [
                              Icon(Icons.archive_rounded, size: 16, color: colorScheme.tertiary),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  '${s.cycleTitle} (${_formatDateShort(s.settledAt)} • منصرف: ${s.totalClaimed} • مرتجع: ${s.totalReturned})',
                                  style: GoogleFonts.cairo(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.onSurface,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    onChanged: (val) {
                      setState(() => _selectedSettlementId = val);
                    },
                  ),
                ),
              ),
            ],
          ),

          // Campaign Selector Dropdown (when multiple campaigns exist)
          if (allEvents.length > 1) ...[
            Divider(height: 16, thickness: 1, color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(Icons.campaign_rounded, size: 18, color: colorScheme.secondary),
                ),
                const SizedBox(width: 10),
                Text(
                  isAr ? 'الحملة / الفعالية:' : 'Campaign:',
                  style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold, color: colorScheme.onSurface),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String?>(
                      value: _selectedEventId != null && allEvents.any((e) => e.id == _selectedEventId)
                          ? _selectedEventId
                          : null,
                      isExpanded: true,
                      icon: Icon(Icons.arrow_drop_down_rounded, color: colorScheme.secondary),
                      hint: Text(
                        isAr ? 'كافة الفعاليات (إجمالي عام)' : 'All Campaigns (Combined)',
                        style: GoogleFonts.cairo(fontSize: 12, color: colorScheme.onSurfaceVariant),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            isAr ? 'كافة الفعاليات (إجمالي عام)' : 'All Campaigns (Combined)',
                            style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                        ...allEvents.map(
                          (e) => DropdownMenuItem<String?>(
                            value: e.id,
                            child: Text(
                              e.eventName,
                              style: GoogleFonts.cairo(fontSize: 12),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                      onChanged: (val) {
                        setState(() {
                          _campaignPicked = true;
                          _selectedEventId = val;
                          // The settlement list belongs to the campaign shown.
                          _selectedSettlementId = null;
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
            // 2.0.148+206: a campaign without its own rows draws from the
            // company's shared stock (sibling active campaigns), server-side.
            Builder(builder: (context) {
              final sel = _selectedEventId;
              if (sel == null) return const SizedBox.shrink();
              final sources = sharedPoolSourceEventIds(
                eventId: sel,
                companyEvents: allEvents
                    .map((e) => (id: e.id, isActive: e.isActive, rowCount: e.allocatedPrizes.length))
                    .toList(),
              );
              if (sources.isEmpty) return const SizedBox.shrink();
              final names = allEvents.where((e) => sources.contains(e.id)).map((e) => e.eventName).join('، ');
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(Icons.share_rounded, size: 16, color: colorScheme.primary),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        isAr
                            ? 'هذه الحملة ليس لها أرصدة خاصة، وتصرف من الرصيد المشترك للشركة في نفس الفرع: $names. للتغذية اختر إحدى هذه الحملات.'
                            : 'This campaign has no own stock and draws from the company shared pool for the same branch: $names. Feed stock on one of these campaigns.',
                        style: GoogleFonts.cairo(fontSize: 11, color: colorScheme.primary),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ],
      ),
    );
  }

  Widget _buildExecutiveKpiCard({
    required String title,
    required String value,
    required String unit,
    required String subtitle,
    required String badgeText,
    required IconData icon,
    required Color color,
    required ColorScheme colorScheme,
    required String tooltip,
    bool isMobile = false,
  }) {
    return Tooltip(
      message: tooltip,
      waitDuration: const Duration(milliseconds: 300),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
          boxShadow: [
            BoxShadow(
              color: color.withValues(alpha: 0.03),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 18, color: color),
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.cairo(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    value,
                    style: GoogleFonts.cairo(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: colorScheme.onSurface,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    unit,
                    style: GoogleFonts.cairo(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 1),
            Text(
              title,
              style: GoogleFonts.cairo(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: colorScheme.onSurfaceVariant,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              subtitle,
              style: GoogleFonts.cairo(
                fontSize: 9.5,
                color: colorScheme.onSurfaceVariant.withValues(alpha: 0.75),
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBulkDistributionBar({
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required List<CompanyGiftModel> masterGifts,
    required List<String> branches,
    required List<EventModel> events,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isMobile = constraints.maxWidth < 650;

        final giftSelector = DropdownButtonFormField<String>(
          initialValue: _selectedBulkGiftKey != null &&
                  masterGifts.any((g) => (g.id.isNotEmpty ? g.id : g.giftName) == _selectedBulkGiftKey)
              ? _selectedBulkGiftKey
              : (masterGifts.isNotEmpty
                  ? (masterGifts.first.id.isNotEmpty ? masterGifts.first.id : masterGifts.first.giftName)
                  : null),
          isExpanded: true,
          decoration: InputDecoration(
            labelText: isAr ? 'اختر الصنف / الهدية' : 'Select Gift / Voucher',
            labelStyle: GoogleFonts.cairo(fontSize: 11.5, color: colorScheme.onSurfaceVariant),
            prefixIcon: Icon(Icons.category_rounded, size: 18, color: colorScheme.primary),
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            filled: true,
            fillColor: colorScheme.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colorScheme.outlineVariant),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.7)),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: colorScheme.primary, width: 2),
            ),
          ),
          items: masterGifts.map((g) {
            final key = g.id.isNotEmpty ? g.id : g.giftName;
            return DropdownMenuItem(
              value: key,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    g.isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded,
                    size: 16,
                    color: g.isVoucher ? colorScheme.tertiary : colorScheme.secondary,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      g.giftName,
                      style: GoogleFonts.cairo(fontSize: 12.5, fontWeight: FontWeight.bold),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (val) {
            setState(() {
              _selectedBulkGiftKey = val;
            });
          },
        );

        // 1. Quantity Input Field (Standalone M3 Outline Input)
        final qtyField = SizedBox(
          height: 44,
          child: TextField(
            controller: _bulkQtyController,
            keyboardType: TextInputType.number,
            inputFormatters: [const ArabicToEnglishDigitsFormatter.digitsOnly()],
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13.5, color: colorScheme.onSurface),
            decoration: InputDecoration(
              hintText: isAr ? 'الكمية (50)' : 'Qty (50)',
              hintStyle: GoogleFonts.cairo(fontSize: 12, color: colorScheme.onSurfaceVariant),
              prefixIcon: Icon(Icons.numbers_rounded, size: 18, color: colorScheme.primary),
              filled: true,
              fillColor: colorScheme.surface,
              contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.8)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.8)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: colorScheme.primary, width: 2),
              ),
            ),
          ),
        );

        // 2. Apply Unified to All Branches Button (Standalone M3 Filled Button)
        final applyButton = SizedBox(
          height: 44,
          child: FilledButton.icon(
            onPressed: _editLocked ? null : () => _applyBulkDistribution(branches, events, masterGifts),
            icon: const Icon(Icons.bolt_rounded, size: 18),
            label: Text(
              isAr ? 'تطبيق موحد على كافة الفروع' : 'Apply to All Branches',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12.5),
              overflow: TextOverflow.ellipsis,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: colorScheme.primary,
              foregroundColor: colorScheme.onPrimary,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              elevation: 1,
            ),
          ),
        );

        // 3. Zeroing Button Group: Solid M3 Error Container Tones (Not Washed Out!)
        final zeroingButtonGroup = Opacity(
          opacity: _editLocked ? 0.38 : 1,
          child: Container(
            height: 44,
            decoration: BoxDecoration(
              color: colorScheme.errorContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colorScheme.error.withValues(alpha: 0.6), width: 1.2),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(11),
              child: Row(
                children: [
                  Expanded(
                    child: Material(
                      color: colorScheme.errorContainer.withValues(alpha: 0.3),
                      child: InkWell(
                        onTap: _editLocked ? null : () {
                          final effectiveGiftKey = _selectedBulkGiftKey ??
                              (masterGifts.isNotEmpty
                                  ? (masterGifts.first.id.isNotEmpty ? masterGifts.first.id : masterGifts.first.giftName)
                                  : null);
                          if (effectiveGiftKey != null) {
                            setState(() {
                              for (final event in events) {
                                for (final branchName in branches) {
                                  final cellKey = '${event.id}_${branchName}_$effectiveGiftKey';
                                  _editCell(cellKey, 0);
                                }
                              }
                            });
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.refresh_rounded, size: 16, color: colorScheme.error),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  isAr ? 'تصفير الصنف' : 'Zero Item',
                                  style: GoogleFonts.cairo(
                                    color: colorScheme.error,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  VerticalDivider(
                    width: 1,
                    thickness: 1.2,
                    color: colorScheme.error.withValues(alpha: 0.6),
                  ),
                  Expanded(
                    child: Material(
                      color: colorScheme.errorContainer.withValues(alpha: 0.7),
                      child: InkWell(
                        onTap: _editLocked ? null : () {
                          setState(() {
                            for (final entry in _controllers.entries) {
                              entry.value.text = '0';
                            }
                          });
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                isAr ? 'تم تصفير كافة أرصدة الفروع (0) بنجاح - يمكنك إدخال الكميات الجديدة وحفظها' : 'All branch quotas reset to 0',
                                style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                              ),
                              backgroundColor: colorScheme.error,
                              behavior: SnackBarBehavior.floating,
                              duration: const Duration(seconds: 3),
                            ),
                          );
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.delete_sweep_rounded, size: 16, color: colorScheme.error),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  isAr ? 'تصفير كل الأرصدة (0)' : 'Zero All Quotas (0)',
                                  style: GoogleFonts.cairo(
                                    color: colorScheme.error,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );

        if (isMobile) {
          return Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colorScheme.primary.withValues(alpha: 0.25)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.bolt_rounded, color: colorScheme.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      strings.bulkDistributeTitle,
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13.5, color: colorScheme.onSurface),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                giftSelector,
                const SizedBox(height: 10),
                Row(
                  children: [
                    SizedBox(width: 110, child: qtyField),
                    const SizedBox(width: 10),
                    Expanded(child: applyButton),
                  ],
                ),
                const SizedBox(height: 10),
                zeroingButtonGroup,
              ],
            ),
          );
        }

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colorScheme.primary.withValues(alpha: 0.25)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.bolt_rounded, color: colorScheme.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    strings.bulkDistributeTitle,
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13.5, color: colorScheme.onSurface),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(flex: 3, child: giftSelector),
                  const SizedBox(width: 10),
                  SizedBox(width: 115, child: qtyField),
                  const SizedBox(width: 10),
                  Expanded(flex: 3, child: applyButton),
                  const SizedBox(width: 12),
                  Expanded(flex: 3, child: zeroingButtonGroup),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeaderCell({
    required IconData icon,
    required Color iconColor,
    required String title,
    required ColorScheme colorScheme,
    AlignmentGeometry alignment = Alignment.center,
  }) {
    final isStart = alignment == AlignmentDirectional.centerStart;
    return Container(
      height: 48,
      alignment: isStart ? AlignmentDirectional.centerStart : Alignment.center,
      padding: isStart
          ? const EdgeInsetsDirectional.only(start: 14, end: 8)
          : const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: isStart ? MainAxisAlignment.start : MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Icon(icon, size: 16, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              title,
              style: GoogleFonts.cairo(
                fontWeight: FontWeight.bold,
                fontSize: 12.5,
                color: colorScheme.onSurface,
              ),
              textAlign: isStart ? TextAlign.start : TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMatrixGridView({
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required List<EventModel> events,
    required List<CompanyGiftModel> masterGifts,
    required List<String> branches,
  }) {
    if (branches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(isAr ? 'لا توجد فروع مطابقة' : 'No matching branches', style: GoogleFonts.cairo()),
        ),
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;

        // Minimum comfortable column widths
        const branchColMinWidth = 200.0;
        final giftColMinWidth = masterGifts.isEmpty ? 145.0 : 150.0;
        const totalColMinWidth = 90.0;
        const claimedColMinWidth = 90.0;
        const remainingColMinWidth = 90.0;
        const depletionColMinWidth = 95.0;

        final baseTotalWidth = branchColMinWidth +
            (masterGifts.length * giftColMinWidth) +
            totalColMinWidth +
            claimedColMinWidth +
            remainingColMinWidth +
            depletionColMinWidth;

        final double tableWidth = availableWidth > baseTotalWidth ? availableWidth : baseTotalWidth;
        final double scale = availableWidth > baseTotalWidth ? (availableWidth / baseTotalWidth) : 1.0;

        final branchColWidth = branchColMinWidth * scale;
        final giftColWidth = giftColMinWidth * scale;
        final totalColWidth = totalColMinWidth * scale;
        final claimedColWidth = claimedColMinWidth * scale;
        final remainingColWidth = remainingColMinWidth * scale;
        final depletionColWidth = depletionColMinWidth * scale;

        return ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              color: colorScheme.surface,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
            ),
            child: Scrollbar(
              controller: _matrixScrollController,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: _matrixScrollController,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: tableWidth,
                  child: Table(
                    columnWidths: {
                      0: FixedColumnWidth(branchColWidth),
                      for (int gIdx = 0; gIdx < masterGifts.length; gIdx++)
                        gIdx + 1: FixedColumnWidth(giftColWidth),
                      masterGifts.length + 1: FixedColumnWidth(totalColWidth),
                      masterGifts.length + 2: FixedColumnWidth(claimedColWidth),
                      masterGifts.length + 3: FixedColumnWidth(remainingColWidth),
                      masterGifts.length + 4: FixedColumnWidth(depletionColWidth),
                    },
                    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                    children: [
                      // Header Row
                      TableRow(
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.85),
                          border: Border(
                            bottom: BorderSide(
                              color: colorScheme.outlineVariant.withValues(alpha: 0.6),
                              width: 1,
                            ),
                          ),
                        ),
                        children: [
                          _buildHeaderCell(
                            icon: Icons.storefront_rounded,
                            iconColor: colorScheme.primary,
                            title: isAr ? 'الفرع / المنفذ' : 'Branch / Outlet',
                            colorScheme: colorScheme,
                            alignment: AlignmentDirectional.centerStart,
                          ),
                          for (final gift in masterGifts)
                            _buildHeaderCell(
                              icon: gift.isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded,
                              iconColor: gift.isVoucher ? colorScheme.tertiary : colorScheme.secondary,
                              title: gift.giftName,
                              colorScheme: colorScheme,
                            ),
                          _buildHeaderCell(
                            icon: Icons.inventory_2_rounded,
                            iconColor: colorScheme.secondary,
                            title: isAr ? 'الإجمالي' : 'Total',
                            colorScheme: colorScheme,
                          ),
                          _buildHeaderCell(
                            icon: Icons.card_giftcard_rounded,
                            iconColor: colorScheme.tertiary,
                            title: isAr ? 'المنصرف' : 'Claimed',
                            colorScheme: colorScheme,
                          ),
                          _buildHeaderCell(
                            icon: Icons.savings_rounded,
                            iconColor: colorScheme.primary,
                            title: isAr ? 'المتبقي' : 'Remaining',
                            colorScheme: colorScheme,
                          ),
                          _buildHeaderCell(
                            icon: Icons.pie_chart_rounded,
                            iconColor: colorScheme.primary,
                            title: isAr ? 'النسبة' : 'Share',
                            colorScheme: colorScheme,
                          ),
                        ],
                      ),

                      // Data Rows
                      for (int rIdx = 0; rIdx < branches.length; rIdx++)
                        _buildMatrixDataRow(
                          rowIndex: rIdx,
                          branchName: branches[rIdx],
                          masterGifts: masterGifts,
                          events: events,
                          isAr: isAr,
                          colorScheme: colorScheme,
                          isLast: rIdx == branches.length - 1,
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  TableRow _buildMatrixDataRow({
    required int rowIndex,
    required String branchName,
    required List<CompanyGiftModel> masterGifts,
    required List<EventModel> events,
    required bool isAr,
    required ColorScheme colorScheme,
    required bool isLast,
  }) {
    final isEven = rowIndex % 2 == 0;
    final rowBg = isEven ? colorScheme.surface : colorScheme.surfaceContainerLow.withValues(alpha: 0.5);

    int branchAllocatedSum = 0;
    int branchClaimedSum = 0;

    final cells = <Widget>[
      // 1. Branch Name Cell (aligned to start with store icon)
      Padding(
        padding: EdgeInsetsDirectional.only(start: 14, end: 14, top: 14, bottom: isLast ? 22 : 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: colorScheme.primaryContainer.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.store_rounded, size: 16, color: colorScheme.primary),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                branchName,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 12.5, color: colorScheme.onSurface),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    ];

    // 2. Gift Cells
    for (final gift in masterGifts) {
      final giftKey = gift.id.isNotEmpty ? gift.id : gift.giftName;

      if (_selectedSettlement != null) {
        final branchSnapshot = _settlementOf(branchName);
        final giftData = (branchSnapshot?['gifts'] as Map<String, dynamic>?)?[giftKey];
        final alloc = (giftData?['allocated'] as num?)?.toInt() ?? 0;
        final claimed = (giftData?['claimed'] as num?)?.toInt() ?? 0;
        final returned = (giftData?['returned'] as num?)?.toInt() ?? 0;

        branchAllocatedSum += alloc;
        branchClaimedSum += claimed;

        cells.add(
          Padding(
            padding: EdgeInsets.only(left: 10, right: 10, top: 10, bottom: isLast ? 22 : 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  width: 92,
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                  child: Center(
                    child: Text(
                      '$alloc',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${isAr ? 'صرف:' : 'out:'} $claimed',
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          color: colorScheme.tertiary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colorScheme.outlineVariant,
                        ),
                      ),
                      Text(
                        '${isAr ? 'مرتجع:' : 'ret:'} $returned',
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        final cellKey = '${events.firstOrNull?.id ?? ''}_${branchName}_$giftKey';
        final cell = _cellNumbers(events, branchName, giftKey);
        final currentAlloc = cell.allocated;
        final claimed = cell.claimed;
        final remaining = (currentAlloc - claimed).clamp(0, currentAlloc);
        // Claims check the stored remainingQuantity, not this computed number.
        final storedRem = _isCombined ? null : _storedRemainingCache[cellKey];
        final stockMismatch = _selectedSettlement == null &&
            CampaignStockIntegrity.remainingMismatch(computed: remaining, stored: storedRem);

        branchAllocatedSum += currentAlloc;
        branchClaimedSum += claimed;

        cells.add(
          Padding(
            padding: EdgeInsets.only(left: 10, right: 10, top: 10, bottom: isLast ? 22 : 10),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (_readOnly)
                  Container(
                    width: 92,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
                    ),
                    child: Text(
                      '$currentAlloc',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                        color: colorScheme.onSurface,
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: 92,
                    height: 38,
                    child: Semantics(
                      identifier: E2eIds.balanceCell,
                      child: TextField(
                        controller: _controllers[cellKey],
                        readOnly: _editLocked,
                        keyboardType: TextInputType.number,
                        inputFormatters: [const ArabicToEnglishDigitsFormatter.digitsOnly()],
                        onChanged: (_) => setState(() {}),
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          fontSize: 13.5,
                          color: colorScheme.onSurface,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                          filled: true,
                          fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: colorScheme.outlineVariant),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.7)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide(color: colorScheme.primary, width: 2),
                          ),
                          hoverColor: colorScheme.primary.withValues(alpha: 0.04),
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: colorScheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${isAr ? 'صرف:' : 'out:'} $claimed',
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          color: colorScheme.tertiary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 5),
                        width: 3,
                        height: 3,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colorScheme.outlineVariant,
                        ),
                      ),
                      Text(
                        '${isAr ? 'باقي:' : 'rem:'} $remaining',
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          color: remaining > 0 ? colorScheme.primary : colorScheme.error,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                if (storedRem != null) ...[
                  const SizedBox(height: 4),
                  Tooltip(
                    message: stockMismatch
                        ? (isAr
                            ? 'الرصيد المحفوظ الذي يُفحص عند الصرف ($storedRem) لا يساوي الباقي المحسوب من الفواتير ($remaining).'
                            : 'Stored remaining used by claims ($storedRem) differs from the computed remaining ($remaining).')
                        : (isAr ? 'الرصيد المحفوظ الذي يُفحص عند الصرف' : 'Stored remaining used by claims'),
                    child: Container(
                      key: ValueKey('stored_remaining_$cellKey'),
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: stockMismatch ? colorScheme.errorContainer : colorScheme.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: stockMismatch ? colorScheme.error : colorScheme.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (stockMismatch) ...[
                            Icon(Icons.warning_amber_rounded, size: 12, color: colorScheme.onErrorContainer),
                            const SizedBox(width: 3),
                          ],
                          Text(
                            '${isAr ? 'محفوظ:' : 'stored:'} $storedRem',
                            style: GoogleFonts.cairo(
                              fontSize: 10,
                              color: stockMismatch ? colorScheme.onErrorContainer : colorScheme.onSurfaceVariant,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      }
    }

    final branchRemainingSum = (branchAllocatedSum - branchClaimedSum).clamp(0, branchAllocatedSum);
    final depletionRate = branchAllocatedSum > 0 ? (branchClaimedSum / branchAllocatedSum).clamp(0.0, 1.0) : 0.0;
    final depletionPercent = (depletionRate * 100).toStringAsFixed(0);

    // 3. Totals columns
    cells.addAll([
      // Total Quota
      Padding(
        padding: EdgeInsets.only(left: 8, right: 8, top: 14, bottom: isLast ? 22 : 14),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.secondaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$branchAllocatedSum',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13, color: colorScheme.onSecondaryContainer),
            ),
          ),
        ),
      ),
      // Claimed
      Padding(
        padding: EdgeInsets.only(left: 8, right: 8, top: 14, bottom: isLast ? 22 : 14),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.tertiaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$branchClaimedSum',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: colorScheme.onTertiaryContainer, fontSize: 13),
            ),
          ),
        ),
      ),
      // Remaining
      Padding(
        padding: EdgeInsets.only(left: 8, right: 8, top: 14, bottom: isLast ? 22 : 14),
        child: Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer.withValues(alpha: 0.5),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              '$branchRemainingSum',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, color: colorScheme.primary, fontSize: 13),
            ),
          ),
        ),
      ),
      // Depletion Rate
      Padding(
        padding: EdgeInsets.only(left: 10, right: 10, top: 14, bottom: isLast ? 22 : 14),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: depletionRate,
                  minHeight: 6,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  color: depletionRate >= 0.9 ? colorScheme.error : colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: (depletionRate >= 0.9 ? colorScheme.error : colorScheme.primary).withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '%$depletionPercent',
                style: GoogleFonts.cairo(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                  color: depletionRate >= 0.9 ? colorScheme.error : colorScheme.primary,
                ),
              ),
            ),
          ],
        ),
      ),
    ]);

    return TableRow(
      decoration: BoxDecoration(
        color: rowBg,
        border: isLast
            ? null
            : Border(
                bottom: BorderSide(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.3),
                  width: 1,
                ),
              ),
      ),
      children: cells,
    );
  }

  Widget _buildBranchCardsView({
    required ColorScheme colorScheme,
    required AppStrings strings,
    required bool isAr,
    required List<EventModel> events,
    required List<CompanyGiftModel> masterGifts,
    required List<String> branches,
  }) {
    if (branches.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Text(isAr ? 'لا توجد فروع مطابقة' : 'No matching branches', style: GoogleFonts.cairo()),
        ),
      );
    }

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: branches.length,
      itemBuilder: (context, index) {
        final branchName = branches[index];
        int branchAllocatedSum = 0;
        int branchClaimedSum = 0;

        final branchSnapshot = _settlementOf(branchName);

        if (_selectedSettlement != null) {
          branchAllocatedSum = (branchSnapshot?['totalAllocated'] as num?)?.toInt() ?? 0;
          branchClaimedSum = (branchSnapshot?['totalClaimed'] as num?)?.toInt() ?? 0;
        } else {
          for (final gift in masterGifts) {
            final giftKey = gift.id.isNotEmpty ? gift.id : gift.giftName;
            final cell = _cellNumbers(events, branchName, giftKey);
            branchAllocatedSum += cell.allocated;
            branchClaimedSum += cell.claimed;
          }
        }

        final branchRemainingSum = _selectedSettlement != null
            ? ((branchSnapshot?['totalReturned'] as num?)?.toInt() ?? (branchAllocatedSum - branchClaimedSum).clamp(0, branchAllocatedSum))
            : (branchAllocatedSum - branchClaimedSum).clamp(0, branchAllocatedSum);
        final depletionRate = branchAllocatedSum > 0 ? (branchClaimedSum / branchAllocatedSum).clamp(0.0, 1.0) : 0.0;

        return Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.4)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Branch Card Header
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.store_rounded, color: colorScheme.primary, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      branchName,
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 15, color: colorScheme.onSurface),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      _selectedSettlement != null
                          ? '${isAr ? 'المرتجع:' : 'Ret:'} $branchRemainingSum / $branchAllocatedSum (${(depletionRate * 100).toStringAsFixed(0)}%)'
                          : '${isAr ? 'المتبقي:' : 'Rem:'} $branchRemainingSum / $branchAllocatedSum (${(depletionRate * 100).toStringAsFixed(0)}%)',
                      style: GoogleFonts.cairo(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 8),

              // Depletion Rate Progress Bar
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: depletionRate,
                  minHeight: 4,
                  backgroundColor: colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    depletionRate >= 0.9
                        ? colorScheme.error
                        : depletionRate >= 0.7
                            ? colorScheme.tertiary
                            : colorScheme.primary,
                  ),
                ),
              ),

              const SizedBox(height: 12),

              // Gifts allocation list inside this branch
              ...masterGifts.map((gift) {
                final giftKey = gift.id.isNotEmpty ? gift.id : gift.giftName;
                final isVoucher = gift.isVoucher;

                if (_selectedSettlement != null) {
                  final giftData = (branchSnapshot?['gifts'] as Map<String, dynamic>?)?[giftKey];
                  final alloc = (giftData?['allocated'] as num?)?.toInt() ?? 0;
                  final claimed = (giftData?['claimed'] as num?)?.toInt() ?? 0;
                  final returned = (giftData?['returned'] as num?)?.toInt() ?? 0;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: colorScheme.surface,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded,
                          size: 18,
                          color: isVoucher ? colorScheme.primary : colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            gift.giftName,
                            style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: colorScheme.tertiaryContainer.withValues(alpha: 0.35),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: colorScheme.tertiary.withValues(alpha: 0.3)),
                          ),
                          child: Text(
                            '${isAr ? 'مخصص:' : 'Alloc:'} $alloc  •  ${isAr ? 'صرف:' : 'Out:'} $claimed  •  ${isAr ? 'مرتجع:' : 'Ret:'} $returned',
                            style: GoogleFonts.cairo(fontSize: 11, fontWeight: FontWeight.bold, color: colorScheme.onTertiaryContainer),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final cell = _cellNumbers(events, branchName, giftKey);
                final claimed = cell.claimed;
                final controller = _controllers['${events.firstOrNull?.id ?? ''}_${branchName}_$giftKey'] ??
                    TextEditingController(text: '0');

                return Container(
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: colorScheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.3)),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        isVoucher ? Icons.confirmation_number_rounded : Icons.card_giftcard_rounded,
                        size: 18,
                        color: isVoucher ? colorScheme.primary : colorScheme.onSurfaceVariant,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          gift.giftName,
                          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (claimed > 0) ...[
                        Text(
                          '${isAr ? 'منصرف:' : 'claimed:'} $claimed',
                          style: GoogleFonts.cairo(fontSize: 11, color: colorScheme.tertiary, fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(width: 8),
                      ],
                      if (_readOnly)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                          decoration: BoxDecoration(
                            color: colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: colorScheme.outlineVariant.withValues(alpha: 0.6)),
                          ),
                          child: Text(
                            '${cell.allocated}',
                            style: GoogleFonts.cairo(
                              fontWeight: FontWeight.w800,
                              fontSize: 13,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        )
                      else ...[
                        // Quick Decrement Chips (-50, -10)
                        ActionChip(
                          label: Text('-50', style: GoogleFonts.cairo(fontSize: 10.5, fontWeight: FontWeight.bold, color: colorScheme.error)),
                          backgroundColor: colorScheme.error.withValues(alpha: 0.08),
                          side: BorderSide(color: colorScheme.error.withValues(alpha: 0.2)),
                          padding: EdgeInsets.zero,
                          onPressed: _editLocked ? null : () {
                            final cur = controller.text.trim().toIntOrNull() ?? 0;
                            final minAllowed = claimed;
                            final nextVal = (cur - 50).clamp(minAllowed, 999999);
                            if (nextVal < cur) {
                              setState(() {
                                controller.text = '$nextVal';
                              });
                            } else if (cur <= claimed && claimed > 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isAr
                                        ? 'لا يمكن تقليل الرصيد عن الكمية المنصرفة بالفعل ($claimed قطعة)'
                                        : 'Cannot decrease below already claimed items ($claimed pcs)',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(width: 4),
                        ActionChip(
                          label: Text('-10', style: GoogleFonts.cairo(fontSize: 10.5, fontWeight: FontWeight.bold, color: colorScheme.error)),
                          backgroundColor: colorScheme.error.withValues(alpha: 0.08),
                          side: BorderSide(color: colorScheme.error.withValues(alpha: 0.2)),
                          padding: EdgeInsets.zero,
                          onPressed: _editLocked ? null : () {
                            final cur = controller.text.trim().toIntOrNull() ?? 0;
                            final minAllowed = claimed;
                            final nextVal = (cur - 10).clamp(minAllowed, 999999);
                            if (nextVal < cur) {
                              setState(() {
                                controller.text = '$nextVal';
                              });
                            } else if (cur <= claimed && claimed > 0) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    isAr
                                        ? 'لا يمكن تقليل الرصيد عن الكمية المنصرفة بالفعل ($claimed قطعة)'
                                        : 'Cannot decrease below already claimed items ($claimed pcs)',
                                    style: GoogleFonts.cairo(),
                                  ),
                                  behavior: SnackBarBehavior.floating,
                                  duration: const Duration(seconds: 2),
                                ),
                              );
                            }
                          },
                        ),
                        const SizedBox(width: 6),
                        SizedBox(
                          width: 78,
                          height: 38,
                          child: Semantics(
                            identifier: E2eIds.balanceCell,
                            child: TextField(
                              controller: controller,
                              readOnly: _editLocked,
                              keyboardType: TextInputType.number,
                              inputFormatters: [const ArabicToEnglishDigitsFormatter.digitsOnly()],
                              onChanged: (_) => setState(() {}),
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13, color: colorScheme.onSurface),
                              decoration: InputDecoration(
                                isDense: true,
                                contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                filled: true,
                                fillColor: colorScheme.surfaceContainerHighest.withValues(alpha: 0.35),
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: colorScheme.outlineVariant),
                                ),
                                enabledBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.7)),
                                ),
                                focusedBorder: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(10),
                                  borderSide: BorderSide(color: colorScheme.primary, width: 2),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        // Quick Increment Chips (+10, +50)
                        ActionChip(
                          label: Text('+10', style: GoogleFonts.cairo(fontSize: 10.5, fontWeight: FontWeight.bold, color: colorScheme.primary)),
                          backgroundColor: colorScheme.primary.withValues(alpha: 0.08),
                          side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.2)),
                          padding: EdgeInsets.zero,
                          onPressed: _editLocked ? null : () {
                            final cur = controller.text.trim().toIntOrNull() ?? 0;
                            setState(() {
                              controller.text = '${cur + 10}';
                            });
                          },
                        ),
                        const SizedBox(width: 4),
                        ActionChip(
                          label: Text('+50', style: GoogleFonts.cairo(fontSize: 10.5, fontWeight: FontWeight.bold, color: colorScheme.primary)),
                          backgroundColor: colorScheme.primary.withValues(alpha: 0.08),
                          side: BorderSide(color: colorScheme.primary.withValues(alpha: 0.2)),
                          padding: EdgeInsets.zero,
                          onPressed: _editLocked ? null : () {
                            final cur = controller.text.trim().toIntOrNull() ?? 0;
                            setState(() {
                              controller.text = '${cur + 50}';
                            });
                          },
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }
}
