import 'package:al_mraay/core/services/catalog_barcode_fill.dart';
import 'package:al_mraay/core/services/product_set_membership.dart';
import 'package:al_mraay/core/services/rep_device_id.dart';
import 'package:al_mraay/core/constants/app_version_config.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/localization/rep_label.dart';
import '../../../core/utils/firestore_same_data.dart';
import '../../../core/utils/in_app_browser_detect.dart';
import '../../../core/utils/leave_page_guard.dart' show browserUserAgent;
import '../../../core/utils/receipt_scan_checks.dart';
import '../../../core/utils/second_read.dart';
import '../../../core/utils/screen_wake_lock.dart';
import '../../../core/services/rep_campaign_source.dart';
import '../../../core/services/receipt_scan_scope.dart';
import '../../../core/utils/receipt_branch_resolver.dart';
import '../../../core/utils/store_code_branch_resolver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/config/app_env.dart';
import '../../../core/services/e2e_semantics.dart';
import '../../../core/services/synthetic_receipt_fixture.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/accepted_receipt_core.dart';
import '../../../core/services/ai_receipt_service.dart';
import '../../../core/update/app_update_checker.dart';
import '../../../core/services/app_check_guard.dart';
import '../../../core/services/camera_recovery.dart';
import '../../../core/services/receipt_save_failure.dart';
import '../../../core/utils/receipt_date_window.dart';
import '../../../core/services/receipt_save_failure_reporter.dart';
import '../../../core/utils/receipt_run_guard.dart';
import '../../../core/services/rep_session_guard.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import '../../../core/services/ai_product_discovery_service.dart';
import '../../../core/services/chain_products_intelligence_service.dart';
import '../../../core/services/company_products_service.dart';
import '../../../core/services/branch_device_copy.dart';
import '../../../core/services/campaign_rule_catalog.dart';
import '../../../core/services/reading_product_names.dart';
import '../../../core/services/company_catalog_cache.dart';
import '../../../core/services/server_catalog_summary_cache.dart';
import '../../../core/services/server_receipt_catalog.dart';
import '../../../core/services/retail_chains_service.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../../../core/services/firebase_scope.dart';
import '../../../core/utils/receipt_engine_prep.dart';
import '../../../core/utils/web_image_resizer.dart';
import '../../../core/utils/arabic_numbers_utils.dart';
import '../../../core/utils/slug_utils.dart';
import '../../../core/widgets/switch_point_branding.dart';
import '../../../core/constants/country_currency_config.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../admin/data/campaign_content_repository.dart';
import '../../company_portal/domain/portal_branch_filter.dart';
import '../../company_portal/presentation/widgets/portal_branch_scope.dart';
import '../../admin/domain/event_model.dart';
import '../../admin/domain/retail_chain_model.dart';
import '../../games/presentation/spin_the_wheel_screen.dart';
import '../../games/presentation/scratch_card_screen.dart';
import '../../games/presentation/direct_gift_claim_screen.dart';
import '../../games/presentation/choose_gift_screen.dart';
import '../../validation/presentation/widgets/receipt_validation_dialog.dart';
import 'widgets/chances_cancelled_dialog.dart';
import 'widgets/duplicate_receipt_details.dart';
import 'widgets/receipt_issue_dialog.dart';
import 'widgets/scanned_receipt_details.dart';
import 'widgets/campaign_gift_balance_dialog.dart';
import 'widgets/campaign_brief_dialog.dart';
import 'widgets/promoter_invoices_dialog.dart';
import 'widgets/rep_branch_sheet.dart';
import 'widgets/rep_terms_page.dart';
import 'widgets/change_company_dialog.dart';
import 'widgets/leave_scan_question.dart';
import 'widgets/rep_app_menu.dart';
import 'widgets/rep_stock_page.dart';
import 'widgets/rep_receipt_capture_view.dart';
import 'widgets/rep_scan_card.dart';
import 'widgets/receipt_source_sheet.dart';
import '../../../core/design/m3_scope.dart';
import 'widgets/unified_multi_campaign_claim_screen.dart';
import '../../../core/services/multi_campaign_receipt_evaluator.dart';
import '../../../core/services/receipt_deduplication_helper.dart';
import '../../../core/widgets/campaign_suspended_screen.dart';
import '../../../core/widgets/portal_data_error_view.dart';
import '../domain/campaign_load_state.dart';
import '../domain/campaign_picker_mode.dart';
import '../domain/campaign_min_spend.dart';
import '../domain/branch_spend.dart';
import '../domain/rep_app_host.dart';
import '../domain/rep_branch_stock.dart';
import '../domain/rep_branch_store.dart';
import '../domain/rep_consent.dart';
import '../domain/rep_queue.dart';
import '../domain/rep_saved_receipt.dart';
import '../domain/rep_scan_step.dart';
import '../domain/wheel_chances.dart';
import '../../../core/utils/receipt_image_calibrator.dart';
import '../../../core/utils/receipt_image_storage.dart';
import '../../../core/utils/receipt_photo_upload.dart';
import '../../../core/utils/rep_customer_draft.dart';
import '../../../core/widgets/optimistic_receipt_scanner_card.dart';
import '../../../core/services/branch_stock_gate.dart';
import '../../../core/services/pending_stock.dart';
import '../../../core/services/campaign_branch_cache.dart';

/// TAG-92: Arabic texts of the brand portal preview notice.
const String kPortalPreviewTitleAr = 'معاينة فقط';
const String kPortalPreviewBodyAr =
    'هذه معاينة لشاشة المندوب فقط. فحص الفواتير وحفظها غير متاح من بوابة البراند، ورفع الفواتير يتم من رابط المندوب.';

class ClientReceiptUploadScreen extends ConsumerStatefulWidget {
  final String? companySlug;
  final EventModel? event;
  final String? initialEventId;

  /// TAG-92: true when the screen is embedded in the brand portal ("Promoter"
  /// tab). The portal runs on its own signed-in Firebase app, so the preview
  /// must never touch that session (no sign out, no anonymous sign-in), and it
  /// never scans or saves receipts: reps upload from the promoter link.
  final bool isPortalPreview;

  /// TAG-239: set by the rep app only; null on the web.
  final RepAppHost? appHost;

  const ClientReceiptUploadScreen({
    super.key,
    this.companySlug,
    this.event,
    this.initialEventId,
    this.isPortalPreview = false,
    this.appHost,
  });

  /// TAG-119: tests set a user agent here; null reads the browser's.
  @visibleForTesting
  static String Function()? debugUserAgent;

  /// TAG-231: tests set the device check and its reloads here.
  @visibleForTesting
  static AppCheckGuard? debugAppCheckGuard;
  @visibleForTesting
  static DeviceCheckReload? debugDeviceCheckReload;

  @override
  ConsumerState<ClientReceiptUploadScreen> createState() =>
      _ClientReceiptUploadScreenState();
}

class _ClientReceiptUploadScreenState
    extends ConsumerState<ClientReceiptUploadScreen> {
  /// TAG-119: the user agent when the link is open inside an app's
  /// browser (Facebook, Instagram...), else null. Read once.
  late final String? _inAppUserAgent = _readInAppUserAgent();

  String? _readInAppUserAgent() {
    final override = ClientReceiptUploadScreen.debugUserAgent;
    final ua = override != null ? override() : (kIsWeb ? browserUserAgent() : '');
    return detectInAppBrowser(ua) ? ua : null;
  }

  RepInAppBrowserNotice? _inAppBrowserNotice(AppStrings strings) {
    final ua = _inAppUserAgent;
    if (ua == null || widget.isPortalPreview) return null;
    final android = isAndroidUserAgent(ua);
    final ios = isIosUserAgent(ua);
    return RepInAppBrowserNotice(
      title: strings.inAppBrowserTitle,
      body: android
          ? strings.inAppBrowserBodyAndroid
          : ios
              ? strings.inAppBrowserBodyIos
              : strings.inAppBrowserBodyOther,
      openLabel: android ? strings.openInChromeBtn : null,
      onOpen: android ? _openInChrome : null,
      copyLabel: strings.copyLinkBtn,
      onCopy: _copyPageLink,
    );
  }

  Future<void> _openInChrome() async {
    try {
      final ok = await launchUrl(
        Uri.parse(chromeIntentUrl(Uri.base)),
        webOnlyWindowName: '_self',
      );
      if (!ok) await _copyPageLink();
    } catch (e) {
      debugPrint('[RepReceipt] open in Chrome failed: $e');
      await _copyPageLink();
    }
  }

  Future<void> _copyPageLink() async {
    final strings = AppStrings.of(ref);
    final link = Uri.base.toString();
    try {
      await Clipboard.setData(ClipboardData(text: link));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.linkCopiedAlert),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      // Some in-app browsers block the clipboard: show the link to copy by hand.
      debugPrint('[RepReceipt] copy link failed: $e');
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(strings.copyLinkManuallyTitle),
          content: SelectableText(
            link,
            key: const ValueKey('in-app-browser-link-text'),
            textDirection: TextDirection.ltr,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(MaterialLocalizations.of(ctx).okButtonLabel),
            ),
          ],
        ),
      );
    }
  }

  ColorScheme get colorScheme => Theme.of(context).colorScheme;

  static const String kAutoAllCampaignsId = '__AUTO_ALL__';
  bool _isAutoMultiCampaignMode = true;

  EventModel? _activeEvent;
  List<EventModel> _availableCompanyEvents = [];
  // 2.0.170: outcome of the last branch-docs load, logged on receipts.
  Map<String, dynamic> _lastBranchLoad = const {};
  // TAG-99 (1A): outcome of the last catalog load, logged on receipts as
  // `catalog_load` (used to be swallowed silently).
  Map<String, dynamic> _lastCatalogLoad = const {};
  // TAG-256: product names the last reading was told about; saved inside
  // `catalog_load` (a new top-level key would count toward the rules' limit).
  int _lastReadingNames = 0;
  Map<String, dynamic> get _catalogLoadLog => {
    ..._lastCatalogLoad,
    'reading_names': _lastReadingNames,
  };
  // TAG-149: the company catalog was needed for this scan and gave nothing
  // (timeout/error/empty, no older copy): a short eligible amount then offers
  // a retry instead of a final rejection.
  bool _lastCatalogFailed = false;
  // TAG-149: the offer rules of the last scan (for the «المبلغ المؤهل» row).
  /// TAG-149/TAG-160: each scanned campaign's rules for «المبلغ المؤهل» and
  /// the unmatched lines, one list per campaign (a scope's excluded rule ids
  /// stay within their campaign). Set-backed rules only after hydration.
  List<List<PromotionalRuleItem>> _lastScanRuleGroups = const [];
  // TAG-149: «حاول مرة أخرى» after a catalog failure is offered at most
  // [kMaxCatalogRetries] times for the same photos; then the normal rejection.
  final CatalogRetryBudget _catalogRetry = CatalogRetryBudget();
  // 2.0.171: price sanity check (A) and spend near-miss (B), logged on receipts.
  Map<String, dynamic> _lastPriceCheck = const {};

  /// TAG-205: what the automatic second read did, saved as `second_read`.
  Map<String, dynamic> _lastSecondRead = const {};
  Map<String, dynamic> _lastNearMiss = const {};
  bool _isLoadingEvent = true;
  // TAG-81: replaces the free-text _errorMessage (see campaign_load_state.dart).
  CampaignLoadState _loadState = CampaignLoadState.ok;
  Object? _loadError;
  StreamSubscription? _eventSubscription;

  /// TAG-266: gifts handed out that the campaign documents do not show yet.
  /// Every branch of every campaign on offer: the receipt's branch is only
  /// known after the scan.
  late final PendingStock _pendingStock = PendingStock(onChanged: _onPendingStock);

  void _onPendingStock() {
    if (!mounted) return;
    setState(() {
      _availableCompanyEvents = _availableCompanyEvents.map(_pendingStock.again).toList();
      final active = _activeEvent;
      if (active != null) _activeEvent = _pendingStock.again(active);
    });
  }

  final List<XFile> _receiptImages = [];
  // Bytes read once at pick time, keyed by XFile.path. Used to render previews
  // with Image.memory on web (avoids fetching blob: URLs, which CanvasKit does
  // via XHR and a strict CSP connect-src can block -> blank white preview).
  final Map<String, Uint8List> _receiptImageBytes = {};
  // 2.0.154+215: web preview bytes = the browser-resized JPEG (same
  // createImageBitmap/canvas path and limits as the scan), so HEIC / motion
  // photos / huge camera files still preview. Raw bytes stay the fallback.
  final Map<String, Uint8List> _receiptPreviewBytes = {};
  // TAG-124: the browser resize started at pick time, keyed by XFile.path.
  // Same limits and quality as the scan (ReceiptImageCalibrator defaults), so
  // the scan sends these exact bytes instead of preparing the image again.
  final Map<String, Future<WebResizedImage?>> _receiptPrepFutures = {};

  /// TAG-301: the app's own images, started when each photo is taken.
  late final ReceiptPrepQueue? _appPrep = widget.appHost == null || kIsWeb
      ? null
      : ReceiptPrepQueue();

  void _clearReceiptPrep() {
    _receiptPreviewBytes.clear();
    _receiptPrepFutures.clear();
    _appPrep?.clear();
  }

  Future<void> _preparePreviewBytes(String path, Uint8List raw) async {
    unawaited(_appPrep?.start(path, raw));
    if (!kIsWeb) return;
    try {
      final web = await (_receiptPrepFutures[path] ??= resizeReceiptInBrowser(
        raw,
        maxWidth: 1400,
        maxHeight: 1600,
        quality: 78,
        contrast: 1.25,
        brightness: 1.05,
      ));
      if (web == null || !mounted) return;
      if (!_receiptImageBytes.containsKey(path)) return;
      setState(() => _receiptPreviewBytes[path] = web.bytes);
    } catch (e) {
      debugPrint('[ReceiptPreview] browser resize failed: $e');
    }
  }

  int _selectedPreviewIndex = 0;
  bool _isAiLoading = false;
  int _aiPhase = 0;
  String _aiPhaseText = '';

  /// TAG-282, the app's scan card: the step, and the items that counted.
  RepScanStep _scanStep = RepScanStep.prepare;
  List<String> _scanItems = const [];

  /// Call inside setState.
  void _setScanStep(RepScanStep step) {
    _scanStep = step;
    _aiPhaseText = step.webText;
  }
  CalibratedImageResult? _latestCalibration;
  Uint8List? _previewImageBytes;

  final _customerPhoneController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _picker = ImagePicker();

  /// TAG-120: name/phone draft kept on the phone for 15 minutes.
  final RepCustomerDraftStore _customerDraftStore = RepCustomerDraftStore();
  String? _customerDraftKey;
  Timer? _customerDraftSaveTimer;
  bool _applyingCustomerDraft = false;

  void _initCustomerDraft() {
    if (widget.isPortalPreview) return;
    final key = RepCustomerDraftStore.keyFor(
      companySlug: widget.companySlug,
      eventId: widget.initialEventId ?? widget.event?.id,
    );
    if (key == null) return;
    _customerDraftKey = key;
    unawaited(_restoreCustomerDraft(key));
    _customerNameController.addListener(_scheduleCustomerDraftSave);
    _customerPhoneController.addListener(_scheduleCustomerDraftSave);
  }

  Future<void> _restoreCustomerDraft(String key) async {
    final draft = await _customerDraftStore.load(key);
    if (draft == null || !mounted) return;
    // Never overwrite what the rep already started typing, and do not let the
    // restore itself refresh savedAt (the 15 minutes count from the typing).
    _applyingCustomerDraft = true;
    try {
      if (_customerNameController.text.isEmpty && draft.name.isNotEmpty) {
        _customerNameController.text = draft.name;
      }
      if (_customerPhoneController.text.isEmpty && draft.phone.isNotEmpty) {
        _customerPhoneController.text = draft.phone;
      }
    } finally {
      _applyingCustomerDraft = false;
    }
  }

  void _scheduleCustomerDraftSave() {
    final key = _customerDraftKey;
    if (key == null || _applyingCustomerDraft) return;
    _customerTyped();
    _customerDraftSaveTimer?.cancel();
    _customerDraftSaveTimer = Timer(const Duration(milliseconds: 400), () {
      unawaited(_customerDraftStore.save(
        key,
        name: _customerNameController.text,
        phone: _customerPhoneController.text,
      ));
    });
  }

  void _clearCustomerDraft() {
    _customerDraftSaveTimer?.cancel();
    final key = _customerDraftKey;
    if (key != null) unawaited(_customerDraftStore.clear(key));
  }

  @override
  void initState() {
    super.initState();
    widget.appHost?.page?.attach(this, () => _isPageIdle);
    _initCustomerDraft();
    if (widget.event != null) {
      _activeEvent = widget.event;
      _availableCompanyEvents = [widget.event!];
      _isLoadingEvent = false;
    }
    _subscribeToLiveEvent();
    _watchRepSession();
    _watchDeviceCheck();
    _watchUpdates();
    unawaited(_restoreLostPhoto());
    widget.appHost?.activity?.attach(
      this,
      started: () => _isAiLoading || _receiptStarted,
      saving: () =>
          _isAiLoading &&
          !const {
            ReceiptSaveStep.session,
            ReceiptSaveStep.lookup,
            ReceiptSaveStep.ai,
          }.contains(_run.step),
    );
    _queue
      ?..addListener(_onQueueChanged)
      ..opened.addListener(_takeOpened)
      ..retake.addListener(_takeRetake);
  }

  // TAG-271: receipts taken with no network (the rep app on Android only).

  late final RepQueue? _queue = widget.appHost?.queue;

  /// The kept receipt this page is working on.
  RepOpenedReceipt? _opened;

  /// Its game was opened: what is left on it is read again afterwards.
  bool _openedPlayed = false;

  /// The scan found no network: the photo is kept once the scan has ended.
  bool _keepAfterScan = false;

  void _onQueueChanged() {
    if (mounted) setState(() {});
  }

  String get _companySlug {
    final slug = (widget.companySlug ?? '').trim().toLowerCase();
    return slug.isNotEmpty
        ? slug
        : (_activeEvent?.companySlug ?? '').trim().toLowerCase();
  }

  /// The page is free to start with a receipt of [slug]. The home page opens
  /// another company first.
  bool _isFreeFor(String slug) =>
      mounted &&
      !_isLoadingEvent &&
      !_isAiLoading &&
      _opened == null &&
      slug.trim().toLowerCase() == _companySlug;

  void _tellQueueRunning() {
    if (!_eventsConfirmed || _availableCompanyEvents.isEmpty) return;
    _queue?.campaignsRunning({
      for (final e in _availableCompanyEvents)
        if (e.canPromoterAccess) e.id: campaignCutoff(e.endDate),
    });
  }

  void _setCustomer(String name, String phone) {
    // Not a draft: the queue keeps this customer.
    _applyingCustomerDraft = true;
    _customerNameController.text = name;
    _customerPhoneController.text = phone;
    _applyingCustomerDraft = false;
  }

  void _takeRetake() {
    final queue = _queue;
    final again = queue?.retake.value;
    if (queue == null || again == null || !_isFreeFor(again.companySlug)) {
      return;
    }
    queue.retake.value = null;
    _resetFormForNextCustomer();
    _setCustomer(again.name, again.phone);
    _scheduleCustomerDraftSave();
    // The customer comes from the queue: never a page update here.
    unawaited(_pickImage(ImageSource.camera, false, false));
  }

  void _takeOpened() {
    final queue = _queue;
    final receipt = queue?.opened.value;
    if (queue == null || receipt == null || !_isFreeFor(receipt.companySlug)) {
      return;
    }
    _opened = receipt;
    queue.opened.value = null;
    unawaited(_runOpened(receipt));
  }

  /// Plays what is left of a receipt that was saved before, or reads it now.
  /// The page goes back to how it was afterwards.
  Future<void> _runOpened(RepOpenedReceipt receipt) async {
    final auto = _isAutoMultiCampaignMode;
    final eventId = _activeEvent?.id;
    _openedPlayed = false;
    _resetFormForNextCustomer();
    try {
      final events = _availableCompanyEvents.where((e) => e.canPromoterAccess);
      final campaign = events
          .where((e) => e.id == receipt.campaignId)
          .firstOrNull;
      if (campaign == null && (!receipt.auto || events.isEmpty)) {
        // Paused, maybe: the receipt stays where it is.
        return _showIssue(ReceiptIssueKind.campaignUnavailable);
      }
      _setCustomer(receipt.name, receipt.phone);
      setState(() {
        _isAiLoading = true;
        _aiPhase = 0;
        _scanStep = RepScanStep.prepare;
        _scanItems = const [];
        _aiPhaseText = _strings.repQueueOpening;
        _activeEvent = campaign ?? events.first;
        _isAutoMultiCampaignMode = receipt.auto;
      });
      await _waitForLoaderFrame();
      final saved = await _savedReceiptsOf(receipt);
      if (!mounted) return;
      if (saved.isNotEmpty) {
        final left = saved
            .where((d) => repChancesLeft(d.data()!) != null)
            .toList();
        if (left.isEmpty) {
          await _reportOpened(const RepOpenedResult(RepOpenedOutcome.played));
          if (mounted) _queue?.openList(context, formStarted: () => false);
          return;
        }
        for (final doc in left) {
          if (!mounted || !await _playSaved(doc)) return;
        }
        return;
      }
      final photos = await receipt.photos();
      if (!mounted) return;
      final files = [
        for (var i = 0; i < photos.length; i++)
          XFile.fromData(
            photos[i],
            mimeType: 'image/jpeg',
            path: 'inbox/${receipt.captureId}_$i.jpg',
          ),
      ];
      setState(() {
        _receiptImages.addAll(files);
        for (var i = 0; i < files.length; i++) {
          _receiptImageBytes[files[i].path] = photos[i];
        }
      });
      await _submitAndValidateReceipt();
    } catch (e, stack) {
      debugPrint('[RepReceipt] kept receipt failed: $e\n$stack');
      if (mounted) {
        _showIssue(classifyReceiptException(e), errorCode: repErrorCode(e));
      }
    } finally {
      if (_openedPlayed) await _settleOpened(receipt);
      _opened = null;
      if (mounted) {
        _resetFormForNextCustomer();
        setState(() {
          _isAiLoading = false;
          _aiPhaseText = '';
          _isAutoMultiCampaignMode = auto;
          _activeEvent =
              _availableCompanyEvents
                  .where((e) => e.id == eventId)
                  .firstOrNull ??
              _activeEvent;
        });
      }
    }
  }

  /// The accepted receipts already made from this photo, from the server.
  Future<List<DocumentSnapshot<Map<String, dynamic>>>> _savedReceiptsOf(
    RepOpenedReceipt receipt,
  ) async {
    final found = await ref
        .read(firestoreProvider)
        .collection('receipts_transactions')
        .where(
          'submittedByUid',
          isEqualTo: ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
        )
        .where('capture_id', isEqualTo: receipt.captureId)
        .get(const GetOptions(source: Source.server))
        .timeout(const Duration(seconds: 15));
    return [
      for (final d in found.docs)
        if (d.data()['status'] == 'accepted') d,
    ];
  }

  /// The game of a saved receipt, with no second reading. False when it did
  /// not open.
  Future<bool> _playSaved(DocumentSnapshot<Map<String, dynamic>> doc) async {
    final data = doc.data()!;
    final result = repResultOf(data);
    final event = _availableCompanyEvents
        .where((e) => e.id == data['campaignId'])
        .firstOrNull;
    if (event == null || !event.canPromoterAccess) {
      _showIssue(ReceiptIssueKind.campaignUnavailable);
      return false;
    }
    var hydrated = await ProductSetMembership.hydrateEvent(
      event,
      result.extractedProducts,
    );
    if (!mounted) return false;
    setState(() {
      _activeEvent = hydrated;
      _isAutoMultiCampaignMode = false;
    });
    final resume = repResumeOf(doc.id, data, repChancesLeft(data)!);
    final matched = PromotionalRuleMatcher.matchAllWithMultipliers(
      result: result,
      promotionalRules: hydrated.promotionalRules,
      allowCampaignMultipliers: hydrated.allowMultipleChances,
      maxUnitsPerReceipt: hydrated.maxChancesPerReceipt,
      spendLadderMode: hydrated.spendLadderMode,
    );
    final branch = ReceiptBranchResolver.saved(
      resume.resumeBranchId,
      resume.resumeBranchName,
    );
    final key = (branch?.name ?? '').isNotEmpty
        ? branch!.name
        : (branch?.id ?? result.branchDetected.trim());
    hydrated = await _withStockOf(hydrated, key);
    if (!mounted) return false;
    setState(() => _activeEvent = hydrated);
    final wheel = wheelChancesByRule(hydrated, matched);
    if (BranchStockGate.blocksBranch(hydrated, key, wheel)) {
      _showNoStock(
        scan: result,
        branch: key,
        offerOnly: BranchStockGate.onlyOfferIsOut(hydrated, key, wheel),
      );
      return false;
    }
    setState(() => _isAiLoading = false);
    return _openGame(
      result: result,
      matchedRulesList: matched,
      resumeFrom: resume,
      savedBranch: branch,
      branchUnitsLeft: BranchStockGate.remainingFor(hydrated, key, wheel),
      receiptNumber: result.receiptNumber.trim(),
      totalValue: result.targetCompanyTotal,
      transactionId: doc.id,
    );
  }

  Future<void> _reportOpened(RepOpenedResult result) async {
    final opened = _opened;
    if (opened != null) await _queue?.report(opened.captureId, result);
  }

  /// No game of a kept receipt opens before the rep says the customer is here.
  Future<bool> _askOpenedPlay({
    required int chances,
    String? receiptId,
    String? branch,
  }) async {
    final opened = _opened;
    final queue = _queue;
    if (opened == null || queue == null) return true;
    await queue.report(
      opened.captureId,
      RepOpenedResult(
        RepOpenedOutcome.accepted,
        receiptId: receiptId,
        chances: chances,
        branch: branch,
      ),
    );
    if (!mounted) return false;
    final play = await queue.askPlay(context, opened, chances: chances);
    if (play) _openedPlayed = true;
    return play && mounted;
  }

  /// After the game: finished, or some chances are still there.
  Future<void> _settleOpened(RepOpenedReceipt receipt) async {
    try {
      final saved = await _savedReceiptsOf(receipt);
      if (saved.isEmpty) return;
      var left = 0;
      for (final d in saved) {
        left += repChancesLeft(d.data()!)?.left ?? 0;
      }
      await _queue?.report(
        receipt.captureId,
        left == 0
            ? const RepOpenedResult(RepOpenedOutcome.played)
            : RepOpenedResult(RepOpenedOutcome.accepted, chances: left),
      );
    } catch (e) {
      // Still "accepted" on the list: opening it reads the server again.
      debugPrint('[RepReceipt] kept receipt not settled: $e');
    }
  }

  /// What a message on a kept receipt means for its place in the list.
  RepOpenedOutcome? _openedOutcomeOf(ReceiptIssueKind kind) => switch (kind) {
    ReceiptIssueKind.branchNoStock => RepOpenedOutcome.waitingStock,
    ReceiptIssueKind.alreadyRedeemed => RepOpenedOutcome.duplicate,
    // A new try, or the campaign being switched on again, may change these.
    ReceiptIssueKind.network ||
    ReceiptIssueKind.timeout ||
    ReceiptIssueKind.aiUnavailable ||
    ReceiptIssueKind.aiBilling ||
    ReceiptIssueKind.rateLimit ||
    ReceiptIssueKind.appCheck ||
    ReceiptIssueKind.appCheckApp ||
    ReceiptIssueKind.permission ||
    ReceiptIssueKind.generic ||
    ReceiptIssueKind.catalogRetry ||
    ReceiptIssueKind.campaignUnavailable ||
    ReceiptIssueKind.campaignEnded ||
    ReceiptIssueKind.campaignNotStarted ||
    ReceiptIssueKind.noImage ||
    ReceiptIssueKind.resumeClaim ||
    ReceiptIssueKind.resumePartial => null,
    ReceiptIssueKind.notReceipt ||
    ReceiptIssueKind.unreadable ||
    ReceiptIssueKind.incomplete ||
    ReceiptIssueKind.handwritten ||
    ReceiptIssueKind.tampered ||
    ReceiptIssueKind.screenCapture ||
    ReceiptIssueKind.wrongChain ||
    ReceiptIssueKind.wrongBranch ||
    ReceiptIssueKind.outOfDate ||
    ReceiptIssueKind.noProducts ||
    ReceiptIssueKind.belowMinimum ||
    ReceiptIssueKind.nearMissRetake ||
    ReceiptIssueKind.promoNotMet ||
    ReceiptIssueKind.multiNoMatch => RepOpenedOutcome.refused,
  };

  /// Keeps the photo and the customer on the phone, to be sent later.
  Future<void> _keepOffline() async {
    final queue = _queue;
    final all = isAutoAllSelected(
      autoMode: _isAutoMultiCampaignMode,
      campaignCount: _availableCompanyEvents.length,
    );
    final events = all
        ? _availableCompanyEvents
        : [if (_activeEvent != null) _activeEvent!];
    if (queue == null || events.isEmpty || _receiptImages.isEmpty) return;
    // "Every offer": the campaign that closes last carries the receipt.
    var event = events.first;
    for (final e in events.skip(1)) {
      final best = campaignCutoff(event.endDate);
      final cut = campaignCutoff(e.endDate);
      if (best != null && (cut == null || cut.isAfter(best))) event = e;
    }
    if (event.isExpired) return _showIssue(ReceiptIssueKind.campaignEnded);
    if (event.isNotStartedYet) {
      return _showIssue(ReceiptIssueKind.campaignNotStarted);
    }
    final files = [..._receiptImages];
    final photos = <Uint8List>[
      for (final f in files)
        _receiptImageBytes[f.path] ?? await f.readAsBytes(),
    ];
    if (!mounted) return;
    final kept = await queue.keep(
      context,
      RepCapture(
        companySlug: event.companySlug,
        campaignId: event.id,
        campaignName: all ? _strings.repAutoAllCampaigns : event.eventName,
        auto: all,
        cutoff: campaignCutoff(event.endDate),
        name: _customerNameController.text.trim(),
        phone: _customerPhoneController.text.toEnglishDigits().trim(),
        photos: photos,
      ),
    );
    if (!kept) return;
    // The camera's own copies are not needed any more.
    for (final f in files) {
      unawaited(File(f.path).delete().then<void>((_) {}, onError: (_) {}));
    }
    if (mounted) _resetFormForNextCustomer();
  }

  bool get _receiptStarted =>
      _receiptImages.isNotEmpty ||
      _customerNameController.text.trim().isNotEmpty ||
      _customerPhoneController.text.trim().isNotEmpty;

  late final CameraRecovery? _cameraRecovery = widget.isPortalPreview
      ? null
      : ref.read(cameraRecoveryProvider);

  /// TAG-242: the photo taken just before Android closed the app.
  Future<void> _restoreLostPhoto() async {
    final lost = await _cameraRecovery?.take(
      slug: widget.companySlug,
      eventId: widget.initialEventId,
    );
    if (lost == null || !mounted) return;
    final file = lost.file;
    if (file != null) {
      if (_receiptImages.isNotEmpty || _pickingImage || _isAiLoading) return;
      try {
        if (await file.length() > 0) {
          if (!mounted) return;
          return await _addPickedImage(file, append: false);
        }
      } catch (e) {
        debugPrint('[RepReceipt] lost photo not readable: $e');
        if (!mounted) return;
      }
    }
    // The page may not have shown its first frame yet.
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    final strings = AppStrings.of(ref);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          lost.kind == RecoveredShotKind.partOnly
              ? strings.retakeReceiptFromStartAlert
              : strings.pickImageFailedAlert,
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // TAG-231: the device check (App Check).
  final AppCheckGuard? _appCheckGuard =
      ClientReceiptUploadScreen.debugAppCheckGuard ?? AppCheckGuard.forPage();
  final DeviceCheckReload _deviceCheckReload =
      ClientReceiptUploadScreen.debugDeviceCheckReload ?? DeviceCheckReload();
  AppCheckProblem? _appCheckProblem;
  StreamSubscription<bool>? _deviceCheckVisibility;
  bool _pickingImage = false;

  /// TAG-240: the retry button of the app asks for a new token first.
  bool _forceDeviceCheck = false;

  Future<AppCheckProblem?> _checkDevice({bool forceRefresh = false}) async =>
      _appCheckProblem = await _appCheckGuard?.ensureToken(
        forceRefresh: forceRefresh,
      );

  /// A page left open can be blocked long before the next customer comes, so
  /// it is checked when it opens and each time it is shown again.
  void _watchDeviceCheck() {
    if (widget.isPortalPreview || _appCheckGuard == null) return;
    // TAG-243: the app has no page to reload.
    if (_appCheckGuard.isApp) return;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _reloadIdlePageIfBlocked(),
    );
    _deviceCheckVisibility = ScreenWakeLock.platformBackend
        .visibilityChanges()
        .listen((visible) {
          if (visible) _reloadIdlePageIfBlocked();
        });
  }

  /// Nothing on the page would be lost by a reload: no photo (or camera
  /// open), no scan, no customer typed, and no dialog or game on top.
  bool get _isPageIdle => _hasNoReceiptWork && !_hasCustomer;

  bool get _hasCustomer =>
      _customerNameController.text.trim().isNotEmpty ||
      _customerPhoneController.text.trim().isNotEmpty;

  bool get _hasNoReceiptWork =>
      mounted &&
      !_pickingImage &&
      !_isAiLoading &&
      !UpdatePromptGuard.isBusy &&
      _receiptImages.isEmpty &&
      (ModalRoute.of(context)?.isCurrent ?? true);

  // TAG-300: a newer version of the page. All of it is off in the phone app
  // and in the portal preview, where no checker is registered.
  StreamSubscription<bool>? _updateVisibility;
  void Function()? _unregisterIdleCheck;
  Timer? _typingTimer;

  /// The camera stays closed while the page is reloading, for a few seconds at
  /// most in case the reload never comes.
  bool _updatingPage = false;
  Timer? _updatingTimer;

  void _watchUpdates() {
    final updates = AppUpdateChecker.current;
    if (widget.isPortalPreview || updates == null) return;
    _unregisterIdleCheck = updates.registerIdleCheck(
      () => _hasNoReceiptWork && !(_typingTimer?.isActive ?? false),
      beforeReload: _saveCustomerForReload,
    );
    _updateVisibility = ScreenWakeLock.platformBackend
        .visibilityChanges()
        .listen((visible) {
          if (visible) unawaited(updates.checkNow());
        });
  }

  /// Asks early, so the answer is known when the camera is tapped, and keeps
  /// the page from updating by itself under the rep's fingers.
  void _customerTyped() {
    if (_unregisterIdleCheck == null || !_hasCustomer) return;
    _typingTimer?.cancel();
    _typingTimer = Timer(const Duration(seconds: 30), () {});
    unawaited(AppUpdateChecker.current?.checkNow());
  }

  /// True when nothing typed would be lost by a reload.
  Future<bool> _saveCustomerForReload() async {
    if (!_hasCustomer) return true;
    final key = _customerDraftKey;
    if (key == null) return false;
    _customerDraftSaveTimer?.cancel();
    final name = _customerNameController.text;
    final phone = _customerPhoneController.text;
    await _customerDraftStore.save(key, name: name, phone: phone);
    final saved = await _customerDraftStore.load(key);
    return saved?.name == name &&
        saved?.phone == phone &&
        mounted &&
        _customerNameController.text == name &&
        _customerPhoneController.text == phone;
  }

  /// The first photo of a receipt, with a newer version already known: update
  /// the page instead of opening the camera. False: open it. Never waits for
  /// the network, and a refused update costs no tap.
  Future<bool> _updateInsteadOfPicking() async {
    final updates = AppUpdateChecker.current;
    if (_unregisterIdleCheck == null ||
        updates == null ||
        !updates.reloadReady ||
        !_hasNoReceiptWork) {
      return false;
    }
    _updatingPage = true;
    var reloading = false;
    try {
      return reloading = await updates.reloadToKnown(
        isIdle: () => _hasNoReceiptWork,
        beforeReload: () async {
          if (!await _saveCustomerForReload() || !mounted) return false;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppStrings.of(ref).updatingPageNotice),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 10),
            ),
          );
          return true;
        },
      );
    } finally {
      if (reloading) {
        _updatingTimer = Timer(
          const Duration(seconds: 10),
          () => _updatingPage = false,
        );
      } else {
        _updatingPage = false;
      }
    }
  }

  Future<void> _reloadIdlePageIfBlocked() async {
    if (!_isPageIdle || _deviceCheckReload.reloadedRecently) return;
    final problem = await _checkDevice();
    if (problem == null || !problem.blockedUntilReload || !_isPageIdle) return;
    _deviceCheckReload.reloadAutomatically();
  }

  /// «حدّث الصفحة»: the name and phone come back from the draft.
  Future<void> _reloadForDeviceCheck() async {
    _customerDraftSaveTimer?.cancel();
    final key = _customerDraftKey;
    if (key != null) {
      await _customerDraftStore.save(
        key,
        name: _customerNameController.text,
        phone: _customerPhoneController.text,
      );
    }
    _deviceCheckReload.reload();
  }

  void _showDeviceCheckIssue(
    ReceiptRunState run, {
    String code = '',
    String error = '',
  }) {
    final logCode = _appCheckProblem?.logCode;
    unawaited(
      reportReceiptSaveFailure(
        step: 'device_check:${run.step}',
        code: [code, ?logCode].where((c) => c.isNotEmpty).join(' '),
        error: error,
        uid: ref.read(firebaseAuthProvider).currentUser?.uid,
        receiptNumber: run.receiptNumber,
        campaignId: _activeEvent?.id,
        companySlug: _activeEvent?.companySlug,
      ),
    );
    final errorCode = errorCodeWithStep(logCode ?? code, run.step);
    if (_appCheckGuard?.isApp ?? false) {
      final offline = _appCheckProblem?.isOffline ?? false;
      final unanswered = _appCheckProblem?.isUnanswered ?? false;
      _showIssue(
        offline ? ReceiptIssueKind.network : ReceiptIssueKind.appCheckApp,
        title: offline ? null : _strings.repDeviceCheckTitle,
        subtitle: offline ? null : _strings.repDeviceCheckRetry,
        errorCode: errorCode,
        onPrimary: _receiptImages.isEmpty
            ? null
            : () {
                _forceDeviceCheck = !(_appCheckProblem?.isUnanswered ?? false);
                _submitAndValidateReceipt();
              },
        onKeep: offline || unanswered ? _offerToKeep(run) : null,
      );
      return;
    }
    _showIssue(ReceiptIssueKind.appCheck, errorCode: errorCode);
  }

  StreamSubscription<User?>? _authSubscription;
  bool _restoringSession = false;

  /// 2.0.148: if another tab (e.g. partner portal) swaps or clears the shared
  /// Firebase identity, silently return this rep screen to anonymous.
  // 2.0.155: current pipeline step, shown with the error code and logged.
  // 2.0.156: state of the current (single, guarded) run.
  ReceiptRunState _run = ReceiptRunState(step: ReceiptSaveStep.session);
  final ReceiptRunGuard _runGuard = ReceiptRunGuard();
  bool _pendingSessionRetry = false;

  /// 2.0.155: catalog/branch harvesting writes admin-only collections
  /// (discovered_products_inbox, company_products, chain_products_catalog,
  /// branches). Anonymous reps are always denied there (live repro: 403
  /// batchGets right after a rejection), and those denied background
  /// transactions are the main suspect for the next scan's permission-denied,
  /// so they only run for signed-in staff.
  bool get _canHarvestCatalog {
    // TAG-92: a brand manager previewing the screen is not staff.
    if (widget.isPortalPreview) return false;
    final u = ref.read(firebaseAuthProvider).currentUser;
    return u != null && !u.isAnonymous;
  }

  bool get _isAnonymousRepSession {
    final u = ref.read(firebaseAuthProvider).currentUser;
    return u != null && u.isAnonymous;
  }

  /// TAG-71: branches of an all-branches campaign with no chain, from the
  /// server (same list as RetailChainsService.getBranchesForEvent).
  Future<List<BranchModel>> _listCampaignBranchesViaServer(String eventId) async {
    final res = await scopedFunctions()
        .httpsCallable('listCampaignBranches',
            options: HttpsCallableOptions(timeout: AiReceiptService.preScanLookupTimeout))
        .call<dynamic>({'eventId': eventId});
    return RetailChainsService.parseCampaignBranches(res.data);
  }

  /// TAG-164: campaign branches through the shared cache (one load per
  /// scope; a scan that finds it running waits on it).
  Future<List<BranchModel>> _loadCampaignBranches(
    CampaignBranchScope scope,
    EventModel primary,
  ) {
    final svc = ref.read(retailChainsServiceProvider);
    return CampaignBranchCache.load(scope.cacheKey, () {
      if (scope.usesEventFallback) {
        if (_isAnonymousRepSession && scope.eventId.isNotEmpty) {
          // TAG-71: anonymous sessions can't list all branches.
          return _listCampaignBranchesViaServer(scope.eventId);
        }
        return svc.getBranchesForEvent(
          retailChainId: primary.retailChainId,
          branchIds: primary.branchIds,
          branchNames: primary.branchNames,
        );
      }
      return _campaignBranches(svc, scope);
    });
  }

  /// TAG-301: in the app a server answer is noted, so the copy Firestore
  /// keeps on the phone can stand in for a slow server later.
  late final BranchDeviceCopy? _branchCopy = widget.appHost == null
      ? null
      : BranchDeviceCopy();

  Future<List<BranchModel>> _campaignBranches(
    RetailChainsService svc,
    CampaignBranchScope scope,
  ) async {
    final copy = _branchCopy;
    if (copy == null) {
      return svc.getCampaignBranches(
        branchIds: scope.branchIds,
        retailChainId: scope.chainIdsJoined,
      );
    }
    var fromPhone = false;
    final list = await svc.campaignBranchesFrom(
      Source.serverAndCache,
      branchIds: scope.branchIds,
      retailChainId: scope.chainIdsJoined,
      onPhoneCopy: () => fromPhone = true,
    );
    if (!fromPhone) unawaited(copy.answered(scope.cacheKey, list));
    return list;
  }

  /// The phone's own branches when the server takes longer than 1.5 seconds;
  /// null when it answered in time or the copy must not be used.
  Future<List<BranchModel>?> _branchesOfSlowServer(
    CampaignBranchScope scope,
    EventModel primary,
  ) async {
    final copy = _branchCopy;
    if (copy == null || scope.usesEventFallback) return null;
    try {
      await _loadCampaignBranches(
        scope,
        primary,
      ).timeout(const Duration(milliseconds: 1500));
      return null;
    } on TimeoutException {
      return copy.read(
        scope.cacheKey,
        () => ref
            .read(retailChainsServiceProvider)
            .campaignBranchesFrom(
              Source.cache,
              branchIds: scope.branchIds,
              retailChainId: scope.chainIdsJoined,
            ),
      );
    } catch (_) {
      return null; // The scan's own attempts report it.
    }
  }

  /// TAG-301: the rest of what a scan asks for once per campaign.
  void _warmScan(List<EventModel> events, EventModel primary, bool multi) {
    if (widget.appHost == null) return;
    for (final event in events) {
      if (!event.contentInfo.needsLoad || !_warmedContent.add(event.id)) {
        continue;
      }
      unawaited(
        CampaignContentRepository(ref.read(firestoreProvider))
            .hydrate(event)
            .then<void>((_) {}, onError: (Object e) {
              debugPrint('Campaign content preload failed: $e');
            })
            .whenComplete(() => _warmedContent.remove(event.id)),
      );
    }
    if (_scanRuleCatalog(events, primary, multi).usesRules) return;
    try {
      unawaited(_catalogSummary(ServerReceiptCatalog.firebase(), primary.id));
    } catch (e) {
      debugPrint('Catalog size preload unavailable: $e');
    }
  }

  /// TAG-301: where the time of a scan goes, in the dev app's log only. No
  /// receipt or customer data.
  final Stopwatch _scanWatch = Stopwatch();

  void _logScanTime(String done) {
    if (!kIsDevEnv || widget.appHost == null) return;
    debugPrint('[RepScanTime] $done at ${_scanWatch.elapsedMilliseconds} ms');
  }

  /// Campaigns whose content is loading ahead right now.
  final Set<String> _warmedContent = {};

  Future<ServerCatalogResult> _catalogSummary(
    ServerReceiptCatalog catalog,
    String eventId,
  ) => widget.appHost == null
      ? catalog.summary(eventId)
      : ServerCatalogSummaryCache.load(eventId, () => catalog.summary(eventId));

  CampaignRuleCatalog _scanRuleCatalog(
    List<EventModel> events,
    EventModel active,
    bool multi,
  ) => multi
      ? CampaignRuleCatalog.fromCampaigns([
          for (final ev in events) ev.promotionalRules,
        ])
      : CampaignRuleCatalog.fromRules(active.promotionalRules);

  /// TAG-301: the session and the device check start with the camera, so they
  /// are ready at the scan, which still checks both.
  Future<void>? _sessionAhead;

  void _checkAhead() {
    if (widget.appHost == null || widget.isPortalPreview) return;
    _sessionAhead = _restoreRepSession();
    unawaited(_checkDevice());
  }

  /// TAG-164: start loading the branches the next scan will use as soon as
  /// the campaign is known, so the scan finds them ready.
  void _preloadCampaignBranches() {
    final active = _activeEvent;
    if (active == null) return;
    unawaited(_refreshRepBranch());
    final multi = isAutoAllSelected(
      autoMode: _isAutoMultiCampaignMode,
      campaignCount: _availableCompanyEvents.length,
    );
    final events = multi && _availableCompanyEvents.isNotEmpty
        ? _availableCompanyEvents
        : <EventModel>[active];
    _warmScan(events, active, multi);
    try {
      unawaited(_loadCampaignBranches(
          CampaignBranchScope.fromEvents(events, primary: active), active)
          .then<void>((_) {}, onError: (Object e) {
        debugPrint('Branch preload failed: $e');
      }));
    } catch (e) {
      debugPrint('Branch preload unavailable: $e');
    }
  }

  // TAG-198: the rep's own branch. A helper only: nothing here is read by the
  // scan, the acceptance, the stock checks or the server calls.
  final RepBranchStore _repBranchStore = RepBranchStore();
  final Map<String, List<BranchModel>> _repBranchLists = {};
  PortalBranchIndex _repBranchIndex = PortalBranchIndex.empty;
  PortalBranchOption? _repBranch;
  int _repBranchLoad = 0;

  // TAG-278, the rep app: the balance page follows this, with no read of its own.
  final ValueNotifier<RepStockNow> _repStock =
      ValueNotifier((events: const [], confirmed: false));
  bool _eventsConfirmed = false;

  void _noteFreshness(SnapshotMetadata Function() metadata) {
    if (widget.appHost != null) _noteConfirmed(!metadata().isFromCache);
  }

  void _noteConfirmed(bool confirmed) {
    if (_eventsConfirmed != confirmed) setState(() => _eventsConfirmed = confirmed);
  }

  /// After the frame: the balance page may be listening on top of this one.
  void _publishStock() {
    if (widget.appHost == null) return;
    final events = _repCampaigns;
    if (events.isEmpty ||
        (_repStock.value.confirmed == _eventsConfirmed &&
            listEquals(_repStock.value.events, events))) {
      return;
    }
    final now = (events: [...events], confirmed: _eventsConfirmed);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _repStock.value = now;
    });
  }

  /// Inside the page's [M3Scope], for the sheets opened from the menu.
  final GlobalKey _kitKey = GlobalKey();

  Future<void> _openGiftBalance(EventModel event) async {
    // TAG-280: the app has one balance page, for the rep's own branch. The old
    // window stays for a campaign whose branch list is not known.
    if (widget.appHost != null && _repBranch == null) {
      await _refreshRepBranch();
      final kit = _kitKey.currentContext;
      if (!mounted || kit == null || !kit.mounted) return;
      if (!_repBranchIndex.hasOpenEvents && _repBranchIndex.branches.isNotEmpty) {
        await _pickRepBranch(kit);
        if (!mounted || _repBranch == null) return;
      }
    }
    if (widget.appHost != null && _repBranch != null && !_repBranchIndex.hasOpenEvents) {
      _repStock.value = (events: [..._repCampaigns], confirmed: _eventsConfirmed);
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => RepStockPage(
            stock: _repStock,
            branch: _repBranch!,
            index: _repBranchIndex,
          ),
        ),
      );
      return;
    }
    await CampaignGiftBalanceDialog.show(
      context,
      event,
      isPortalPreview: widget.isPortalPreview,
      portalBranch: PortalBranchScope.read(context)?.branch,
    );
    // TAG-198: the pin may have changed in there.
    if (mounted) await _refreshRepBranch();
  }

  Future<void> _openInvoices(EventModel event) async {
    await PromoterInvoicesDialog.show(
      context,
      event,
      isPortalPreview: widget.isPortalPreview,
      portalBranch: PortalBranchScope.read(context)?.branch,
      branches: widget.isPortalPreview ? null : () => _readRepBranchIndex([event]),
    );
    // TAG-198: the pin may have changed in there.
    if (mounted) await _refreshRepBranch();
  }

  void _openBrief(EventModel event) => CampaignBriefDialog.show(
    context,
    event,
    isPortalPreview: widget.isPortalPreview,
    portalBranch: PortalBranchScope.read(context)?.branch,
  );

  bool get _isAutoAll => isAutoAllSelected(
        autoMode: _isAutoMultiCampaignMode,
        campaignCount: _availableCompanyEvents.length,
      );

  /// The campaigns the rep is working on: the picked one, or all of them.
  List<EventModel> get _repCampaigns => _isAutoAll
      ? _availableCompanyEvents
      : [if (_activeEvent != null) _activeEvent!];

  /// The branches of [events], after the lists they need were read.
  Future<PortalBranchIndex> _readRepBranchIndex(List<EventModel> events) async {
    for (final e in events.where(RepBranchStore.needsBranchList)) {
      if (_repBranchLists.containsKey(e.id)) continue;
      try {
        final list = await _loadCampaignBranches(CampaignBranchScope.allOf(e), e);
        if (list.isNotEmpty) _repBranchLists[e.id] = list;
      } catch (err) {
        debugPrint('Rep branch list failed: $err');
      }
    }
    return RepBranchStore.indexFor(events, loaded: _repBranchLists);
  }

  Future<void> _refreshRepBranch() async {
    // The portal preview never reads or changes the rep's own choice.
    if (widget.isPortalPreview) return;
    final load = ++_repBranchLoad;
    final events = _repCampaigns;
    final index = await _readRepBranchIndex(events);
    final branch = await _repBranchStore.load(index, events);
    if (!mounted || load != _repBranchLoad) return;
    setState(() {
      _repBranchIndex = index;
      _repBranch = branch;
    });
    _loadRepBranchStock();
    _prefetchBranchSpend();
  }

  final BranchSpendPrefetch _branchSpendPrefetch = BranchSpendPrefetch();

  /// TAG-257: only for one campaign and a saved branch, never in the portal's
  /// preview or for all offers.
  void _prefetchBranchSpend() {
    final event = _activeEvent;
    final branch = _repBranch;
    if (event == null || branch == null || widget.isPortalPreview || _isAutoAll) return;
    _branchSpendPrefetch.ask(
      ref.read(branchSpendCacheProvider),
      ref.read(branchSpendLoaderProvider),
      event,
      branch.nameIn(event),
    );
  }

  Future<void> _setRepBranch(PortalBranchOption? branch) async {
    final events = _repCampaigns;
    if (branch != null) {
      await _repBranchStore.save(branch, _repBranchIndex, events);
    } else if (_repBranch != null) {
      await _repBranchStore.clear(_repBranch!, events);
    }
    await _refreshRepBranch();
  }

  Future<void> _pickRepBranch(BuildContext sheetContext) async {
    final choice = await showRepBranchSheet(
      sheetContext,
      strings: AppStrings.of(ref),
      branches: _repBranchIndex.branches,
      selected: _repBranch,
    );
    if (choice != null && mounted) await _setRepBranch(choice.branch);
  }

  /// Null hides the line: never an empty or half-known list to pick from.
  RepBranchLine? _repBranchLine(AppStrings strings) {
    if (widget.isPortalPreview ||
        _repBranchIndex.hasOpenEvents ||
        _repBranchIndex.branches.isEmpty) {
      return null;
    }
    final branch = _repBranch;
    final event = _activeEvent;
    String? detail;
    // Several campaigns have no single number for the branch.
    if (branch != null && event != null && !_isAutoAll) {
      final units = repBranchUnits(event, branch);
      if (units != null) {
        detail = !event.strictBranchStock
            ? strings.repBranchSharedLeft(units)
            : event.giftsDependOnRule
                ? strings.repBranchLeftAllOffers(units)
                : strings.repBranchLeft(units);
      }
    }
    return RepBranchLine(name: branch?.name, detail: detail, onTap: _pickRepBranch);
  }

  /// Tells the rep, before the game, that the receipt is certainly from
  /// another branch. The game opens however the message closes.
  Future<void> _noticeOtherBranch(
    Iterable<ReceiptBranchResolution> receipt,
  ) async {
    final mine = _repBranch;
    final others = receiptBranchesOtherThan(mine, receipt);
    if (mine == null ||
        others.isEmpty ||
        widget.isPortalPreview ||
        _repBranchIndex.hasOpenEvents) {
      return;
    }
    final change = await showRepBranchMismatchDialog(
      context,
      strings: AppStrings.fromLocale(ref.read(localeProvider).languageCode),
      mine: mine,
      receipt: others,
    );
    if (change && mounted) await _setRepBranch(others.single);
  }

  /// Tests only: the notice every save path runs before its game.
  @visibleForTesting
  Future<void> debugNoticeOtherBranch(
    Iterable<ReceiptBranchResolution> receipt,
  ) => _noticeOtherBranch(receipt);

  void _watchRepSession() {
    // TAG-92: the brand portal session belongs to the portal, not to the rep.
    if (widget.isPortalPreview) return;
    try {
      final auth = ref.read(firebaseAuthProvider);
      _authSubscription = auth.authStateChanges().listen((user) {
        if (user != null && user.isAnonymous) return;
        _restoreRepSession();
      }, onError: (Object e) => debugPrint('Rep session watch error: $e'));
    } catch (e) {
      debugPrint('Rep session watch unavailable: $e');
    }
  }

  Future<bool> _restoreRepSession({bool forceRefresh = false}) async {
    // TAG-92: never sign the brand manager out from the portal preview.
    if (widget.isPortalPreview) return false;
    if (_restoringSession) return false;
    _restoringSession = true;
    try {
      return await ensureRepAnonymousSession(
        ref.read(firebaseAuthProvider),
        forceRefresh: forceRefresh,
      );
    } catch (e) {
      debugPrint('Rep session restore failed: $e');
      return false;
    } finally {
      _restoringSession = false;
    }
  }

  @override
  void dispose() {
    widget.appHost?.activity?.detach(this);
    widget.appHost?.page?.detach(this);
    _queue
      ?..removeListener(_onQueueChanged)
      ..opened.removeListener(_takeOpened)
      ..retake.removeListener(_takeRetake);
    _repStock.dispose();
    _authSubscription?.cancel();
    _deviceCheckVisibility?.cancel();
    _updateVisibility?.cancel();
    _unregisterIdleCheck?.call();
    _typingTimer?.cancel();
    _updatingTimer?.cancel();
    _eventSubscription?.cancel();
    _stopCampaigns();
    _pendingStock.dispose();
    _customerDraftSaveTimer?.cancel();
    _customerPhoneController.dispose();
    _customerNameController.dispose();
    super.dispose();
  }

  /// TAG-120: lets widget tests run the reset every save/reject path uses.
  @visibleForTesting
  void debugResetFormForNextCustomer() => _resetFormForNextCustomer();

  /// TAG-272: nobody is asked any more. Only a receipt an older app kept
  /// offline can still carry the yes its customer gave.
  RepConsent? _consent;

  Map<String, dynamic> get _consentField => {
    if (_consent != null) 'consent': _consent!.toReceipt(),
  };

  void _openTerms() => unawaited(
    RepTermsPage.open(context, _repCampaigns, _shownCurrency),
  );

  void _resetFormForNextCustomer() {
    _customerNameController.clear();
    _customerPhoneController.clear();
    // TAG-120: after the clear() above, so its listener save is cancelled too.
    _clearCustomerDraft();
    _receiptImages.clear();
    _receiptImageBytes.clear();
    _clearReceiptPrep();
    _selectedPreviewIndex = 0;
    _aiPhaseText = '';
    if (mounted) {
      setState(() {});
    }
  }

  void _setLoadFailure(CampaignLoadState state, [Object? error]) {
    if (!mounted) return;
    setState(() {
      _loadState = state;
      _loadError = error;
      _isLoadingEvent = false;
      _activeEvent = null;
      _availableCompanyEvents = [];
    });
  }

  /// TAG-81: every onError / catch goes through here.
  void _handleLoadError(Object error, {required bool singleDoc}) {
    if (!mounted) return;
    bool hasSession;
    try {
      hasSession = ref.read(firebaseAuthProvider).currentUser != null;
    } catch (_) {
      hasSession = false;
    }
    final state = classifyCampaignLoadError(
      error,
      hasSession: hasSession,
      singleDoc: singleDoc,
    );
    debugPrint(
      '[RepCampaignLoad] $state (${campaignLoadErrorCode(error)}): $error',
    );
    _setLoadFailure(state, error);
  }

  /// TAG-81: with no Firebase user (e.g. anonymous sign-in failed in main),
  /// try once to start an anonymous session. Returns the failure, or null.
  Future<Object?> _ensureSessionForLoad() async {
    try {
      final auth = ref.read(firebaseAuthProvider);
      if (auth.currentUser != null) return null;
      // TAG-92: in the portal preview, a missing session is the portal's to
      // fix (it asks the manager to sign in again). Do not start an
      // anonymous session on the portal app.
      if (widget.isPortalPreview) return StateError('no-session');
      // Keep the auth watcher from starting a second sign-in meanwhile.
      _restoringSession = true;
      try {
        await ensureRepAnonymousSession(auth);
      } finally {
        _restoringSession = false;
      }
      if (auth.currentUser == null) {
        return StateError('no-session');
      }
      return null;
    } catch (e) {
      debugPrint('[RepCampaignLoad] anonymous session failed: $e');
      return e;
    }
  }

  void _retryLoad() {
    setState(() {
      _isLoadingEvent = true;
      _loadState = CampaignLoadState.ok;
      _loadError = null;
    });
    _subscribeToLiveEvent();
  }

  // --- The rep app's own campaigns (TAG-277) ---

  /// Set while this page's campaigns come from the small copies of the
  /// signed-in branch and not from its own query.
  RepCampaignSource? _campaigns;

  void _stopCampaigns() {
    _campaigns
      ?..removeListener(_onCampaigns)
      ..release(this);
    _campaigns = null;
  }

  void _followCampaigns(RepCampaignSource source, String slug) {
    _campaigns = source;
    source
      ..follow(slug, this)
      ..addListener(_onCampaigns);
    _onCampaigns();
  }

  void _onCampaigns() {
    final source = _campaigns;
    if (source == null || !mounted) return;
    _noteConfirmed(source.confirmed);
    final events = source.events;
    if (events.isEmpty) {
      if (source.loading) return;
      final error = source.error;
      if (error != null) return _handleLoadError(error, singleDoc: false);
      // Every campaign was stopped while the page was open.
      setState(() {
        _availableCompanyEvents = [];
        _loadState = CampaignLoadState.promoterPaused;
        _loadError = null;
        _isLoadingEvent = false;
      });
      return;
    }
    // The first list is shown whole: one campaign alone would be picked.
    if (source.loading && _availableCompanyEvents.isEmpty) return;
    final slug = (widget.companySlug ?? '').trim().toLowerCase();
    _applyLiveEvents(events, targetEventId: widget.initialEventId, slug: slug);
    _loadRepBranchStock();
  }

  /// The stock of «فرعك» when it is not the signed-in branch. The page hears
  /// from the source when it is here.
  void _loadRepBranchStock() {
    final branch = _repBranch;
    final source = _campaigns;
    if (branch == null || source == null) return;
    unawaited(source.loadBranches({
      for (final e in _availableCompanyEvents) e.id: repBranchKey(e, branch),
    }));
  }

  /// [event] with the stock of a receipt's [branch], when the page did not
  /// load it before. What the scan put into the event's rules stays. Without
  /// an answer the numbers stay unknown and the server decides.
  Future<EventModel> _withStockOf(EventModel event, String branch) async {
    final source = _campaigns;
    if (source == null || event.coversBranch(branch)) return event;
    await source.loadBranches({event.id: branch});
    final now = source.eventOf(event.id);
    return now == null ? event : event.withStockOf(now);
  }

  static String _branchKeyOf(EventModel? event, AiReceiptAnalysisResult result) {
    final b = ReceiptBranchResolver.resolve(
      event,
      result.branchDetected,
      receiptNumber: result.receiptNumber,
    );
    return b.name.isNotEmpty ? b.name : (b.id ?? result.branchDetected.trim());
  }

  Future<void> _subscribeToLiveEvent() async {
    _eventSubscription?.cancel();
    _eventSubscription = null;
    _stopCampaigns();
    final targetEventId = widget.initialEventId;
    final slug = (widget.companySlug ?? '').trim().toLowerCase();

    if (slug.isEmpty && (targetEventId == null || targetEventId.isEmpty)) {
      if (widget.event != null) {
        setState(() {
          _activeEvent = widget.event;
          _availableCompanyEvents = [widget.event!];
          _isLoadingEvent = false;
          _loadState = CampaignLoadState.ok;
          _loadError = null;
        });
        _preloadCampaignBranches();
        return;
      }
      _setLoadFailure(CampaignLoadState.noLink);
      return;
    }

    final sessionFailure = await _ensureSessionForLoad();
    if (!mounted) return;
    if (sessionFailure != null) {
      _setLoadFailure(
        CampaignLoadState.sessionError,
        sessionFailure is StateError ? null : sessionFailure,
      );
      return;
    }

    final source = widget.appHost == null ? null : ref.read(repCampaignSourceProvider);
    if (source != null && source.knows(slug)) return _followCampaigns(source, slug);

    try {
      final firestore = ref.read(firestoreProvider);

      // Active campaigns only. A bare event link reads that one document.
      // A company link lists active events for that slug.
      if (slug.isEmpty && targetEventId != null && targetEventId.isNotEmpty) {
        Map<String, dynamic>? seen;
        _eventSubscription = firestore
            .collection('events')
            .doc(targetEventId)
            .snapshots(includeMetadataChanges: widget.appHost != null)
            .listen((snap) {
              if (!mounted) return;
              _noteFreshness(() => snap.metadata);
              if (widget.appHost != null &&
                  _emptyBecauseOffline(snap.metadata, empty: !snap.exists)) {
                return;
              }
              if (!snap.exists) {
                _setLoadFailure(CampaignLoadState.noCampaign);
                return;
              }
              if (widget.appHost != null) {
                // Only the metadata changed: the campaign is already here.
                final data = snap.data();
                if (_activeEvent != null && sameFirestoreData(data, seen)) {
                  return;
                }
                seen = data;
              }
              _applyLiveEventDocs(
                [snap],
                targetEventId: targetEventId,
                slug: slug,
              );
            }, onError: (Object e) => _handleLoadError(e, singleDoc: true));
        return;
      }

      Query<Map<String, dynamic>> query = firestore
          .collection('events')
          .where('isActive', isEqualTo: true);
      if (slug.isNotEmpty) {
        query = query.where('companySlug', isEqualTo: slug);
      }

      // TAG-278: the app says when its numbers are only the saved copy, so it
      // also asks to hear when the server confirms them.
      _eventSubscription = query
          .snapshots(includeMetadataChanges: widget.appHost != null)
          .listen((snapshot) {
        if (!mounted) return;
        _noteFreshness(() => snapshot.metadata);
        // Only the metadata changed: the campaigns are already on the page.
        if (widget.appHost != null &&
            _activeEvent != null &&
            snapshot.docs.isNotEmpty &&
            snapshot.docChanges.isEmpty) {
          _tellQueueRunning();
          return;
        }
        if (widget.appHost != null &&
            _emptyBecauseOffline(
              snapshot.metadata,
              empty: snapshot.docs.isEmpty,
            )) {
          return;
        }
        _applyLiveEventDocs(
          snapshot.docs,
          targetEventId: targetEventId,
          slug: slug,
        );
      }, onError: (Object e) => _handleLoadError(e, singleDoc: false));
    } catch (e) {
      _handleLoadError(e, singleDoc: false);
    }
  }

  /// TAG-239, the rep app only: with no network the phone answers from its own copy, and an
  /// empty copy does not mean there is no campaign. The app shows a retry;
  /// the server's answer still arrives on the same listener.
  bool _emptyBecauseOffline(SnapshotMetadata metadata, {required bool empty}) {
    if (!empty || !metadata.isFromCache) return false;
    _setLoadFailure(
      CampaignLoadState.loadError,
      FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'),
    );
    return true;
  }

  CampaignLoadState? _reportedLoadState;

  /// TAG-239: tells the app host how the load ended. From build(), so no path
  /// that shows a screen can miss it.
  void _reportLoadState() {
    final host = widget.appHost;
    if (host == null) return;
    final event = _activeEvent;
    final CampaignLoadState? state;
    if (_isLoadingEvent) {
      state = null;
    } else if (_loadState != CampaignLoadState.ok) {
      state = _loadState;
    } else if (event == null) {
      state = CampaignLoadState.noCampaign;
    } else {
      state = event.isActive && event.isPromoterActive
          ? CampaignLoadState.ok
          : CampaignLoadState.promoterPaused;
    }
    if (state == _reportedLoadState) return;
    _reportedLoadState = state;
    if (state == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      host.onLoadState(state!);
      _takeOpened();
      _takeRetake();
    });
  }

  bool get _byCompany => widget.appHost?.byCompany ?? false;

  Future<void> _changeCompany() async {
    if (_receiptStarted && !await confirmChangeCompany(context, AppStrings.of(ref), byCompany: _byCompany)) {
      return;
    }
    if (_queue != null) {
      if (!mounted || !await _queue.confirmLeave(context)) return;
    }
    // A scan may have started from a dialog above this page meanwhile.
    if (!mounted || _isAiLoading) return;
    _clearCustomerDraft();
    widget.appHost?.onChangeCompany();
  }

  /// TAG-314.
  Future<void> _signOut() async {
    final signOut = widget.appHost?.onSignOut;
    if (signOut == null) return;
    final strings = AppStrings.of(ref);
    final yes = await confirmSignOut(
      context,
      strings,
      kept: _queue?.unfinished ?? 0,
      started: _receiptStarted,
    );
    if (!yes || !mounted) return;
    final result = await signOut(() {
      // A scan may have started meanwhile.
      if (!mounted || _isAiLoading) return false;
      _clearCustomerDraft();
      return true;
    });
    if (!mounted || result == RepSignOutResult.done) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            result == RepSignOutResult.offline
                ? strings.repSignOutOffline
                : strings.repSignOutBusy,
          ),
        ),
      );
  }

  Future<void> _applyLiveEventDocs(
    List<DocumentSnapshot<Map<String, dynamic>>> docs, {
    required String? targetEventId,
    required String slug,
  }) async {
    if (!mounted) return;
    try {
      final firestore = ref.read(firestoreProvider);
      // Fallback if scoped query returned empty but targetEventId is provided.
      // TAG-81: a denied get (paused campaign) used to throw outside any
      // try/catch and leave the spinner running forever.
      if (docs.isEmpty && targetEventId != null && targetEventId.isNotEmpty) {
        final DocumentSnapshot<Map<String, dynamic>> singleDoc;
        try {
          singleDoc = await firestore
              .collection('events')
              .doc(targetEventId)
              .get();
        } catch (e) {
          _handleLoadError(e, singleDoc: true);
          return;
        }
        if (!mounted) return;
        if (singleDoc.exists) {
          final read = EventModel.fromFirestore(singleDoc);
          _pendingStock.follow(firestore, [read]);
          final singleEvent = _pendingStock.apply(read);
          setState(() {
            _availableCompanyEvents = [singleEvent];
            _activeEvent = singleEvent;
            _isLoadingEvent = false;
            _loadState = CampaignLoadState.ok;
            _loadError = null;
          });
          _preloadCampaignBranches();
          return;
        }
      }

      if (docs.isEmpty) {
        _setLoadFailure(CampaignLoadState.noCampaign);
        return;
      }

      // Convert all valid event models
      final events = docs
          .map((d) {
            try {
              return EventModel.fromFirestore(d);
            } catch (_) {
              return null;
            }
          })
          .whereType<EventModel>()
          .toList();
      _applyLiveEvents(events, targetEventId: targetEventId, slug: slug);
    } catch (e) {
      _handleLoadError(e, singleDoc: false);
    }
  }

  void _applyLiveEvents(
    List<EventModel> read, {
    required String? targetEventId,
    required String slug,
  }) {
    try {
      final events = read.map(_pendingStock.apply).toList();
      _pendingStock.follow(
        ref.read(firestoreProvider),
        events.where((e) => e.canPromoterAccess),
      );

      // 1. If targetEventId was provided, find that specific event first
      EventModel? initialMatched;
      if (targetEventId != null && targetEventId.isNotEmpty) {
        initialMatched = events.cast<EventModel?>().firstWhere(
          (e) => e!.id == targetEventId,
          orElse: () => null,
        );
      }

      // 2. Identify target company key/slug
      final effectiveSlug =
          (initialMatched != null && initialMatched.companySlug.isNotEmpty)
          ? initialMatched.companySlug.trim().toLowerCase()
          : (slug.isNotEmpty
                ? slug
                : (initialMatched?.targetCompany.toLowerCase().trim() ?? ''));

      // 3. Find all campaigns for this company
      final matchingCompany = events.where((e) {
        final eSlug = e.companySlug.trim().toLowerCase();
        final eTargetSlug = SlugUtils.toSlug(e.targetCompany).toLowerCase();
        final eTargetName = e.targetCompany.trim().toLowerCase();
        return eSlug == effectiveSlug ||
            eTargetSlug == effectiveSlug ||
            eTargetName == effectiveSlug ||
            e.id == effectiveSlug ||
            (effectiveSlug.isNotEmpty &&
                (eTargetName.contains(effectiveSlug) ||
                    effectiveSlug.contains(eTargetName)));
      }).toList();
      // ...that are active, open to reps, and inside their Cairo date window
      // today (TAG-94: a campaign starting tomorrow, or one past its end day
      // that auto-close has not switched off yet, is not offered to reps).
      List<EventModel> companyEvents = matchingCompany
          .where((e) => e.canPromoterAccess)
          .toList();

      // Sort by creation date descending
      companyEvents.sort((a, b) {
        final aDate =
            a.createdAt ??
            a.startDate ??
            DateTime.fromMillisecondsSinceEpoch(0);
        final bDate =
            b.createdAt ??
            b.startDate ??
            DateTime.fromMillisecondsSinceEpoch(0);
        return bDate.compareTo(aDate);
      });

      // Fallback if no promoter-active campaigns found. Keeps the paused
      // screen for a linked paused campaign (TAG-81), but a linked campaign
      // that is on yet outside its date window shows "no campaign" (TAG-94).
      final linkedOutsideWindow =
          initialMatched != null &&
          initialMatched.isActive &&
          initialMatched.isPromoterActive &&
          !initialMatched.canPromoterAccess;
      if (companyEvents.isEmpty &&
          initialMatched != null &&
          !linkedOutsideWindow) {
        companyEvents = [initialMatched];
      }

      if (companyEvents.isNotEmpty) {
        // Determine active event
        EventModel selected;
        if (_activeEvent != null &&
            companyEvents.any((e) => e.id == _activeEvent!.id)) {
          selected = companyEvents.firstWhere((e) => e.id == _activeEvent!.id);
        } else if (initialMatched != null &&
            companyEvents.any((e) => e.id == initialMatched!.id)) {
          selected = companyEvents.firstWhere(
            (e) => e.id == initialMatched!.id,
          );
        } else {
          selected = companyEvents.first;
        }

        // TAG-140: keep the rep's own choice across live updates (every
        // claim rewrites allocatedPrizes on a campaign document).
        final autoMode = autoModeAfterSnapshot(
          currentAuto: _isAutoMultiCampaignMode,
          previousActiveId: _activeEvent?.id,
          campaignIds: [for (final e in companyEvents) e.id],
        );
        setState(() {
          _availableCompanyEvents = companyEvents;
          _activeEvent = selected;
          _isAutoMultiCampaignMode = autoMode;
          _isLoadingEvent = false;
          _loadState = CampaignLoadState.ok;
          _loadError = null;
        });
        _preloadCampaignBranches();
        _tellQueueRunning();
        return;
      }

      // TAG-81: the company has active campaigns, but all are paused for
      // reps -> show the paused screen, not "no campaign".
      final pausedForReps = matchingCompany
          .where((e) => e.isActive && !e.isPromoterActive)
          .toList();
      if (pausedForReps.isNotEmpty) {
        setState(() {
          _availableCompanyEvents = [];
          _activeEvent = pausedForReps.first;
          _loadState = CampaignLoadState.promoterPaused;
          _loadError = null;
          _isLoadingEvent = false;
        });
        return;
      }

      _setLoadFailure(CampaignLoadState.noCampaign);
    } catch (e) {
      _handleLoadError(e, singleDoc: false);
    }
  }

  Widget _receiptImageErrorFallback({required bool compact}) {
    final isAr = ref.read(localeProvider).languageCode == 'ar';
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      color: colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.broken_image_outlined,
            size: compact ? 22 : 48,
            color: colorScheme.onSurfaceVariant,
          ),
          if (!compact) ...[
            const SizedBox(height: 8),
            Text(
              isAr
                  ? 'تعذر عرض المعاينة، الصورة محفوظة وسيتم رفعها'
                  : 'Preview unavailable — the image is saved and will be uploaded',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: colorScheme.onSurfaceVariant,
                fontSize: 13,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildReceiptImage(
    XFile file, {
    BoxFit fit = BoxFit.cover,
    double? width,
    bool compact = false,
  }) {
    Widget onError(BuildContext context, Object error, StackTrace? stackTrace) {
      // Debug only, no PII: error, mime type and byte sizes.
      debugPrint(
        '[ReceiptPreview] render failed: $error | mime=${file.mimeType ?? 'unknown'}'
        ' raw=${_receiptImageBytes[file.path]?.lengthInBytes ?? -1}B'
        ' preview=${_receiptPreviewBytes[file.path]?.lengthInBytes ?? -1}B',
      );
      return _receiptImageErrorFallback(compact: compact);
    }

    if (!kIsWeb && _opened == null) {
      return Image.file(
        File(file.path),
        fit: fit,
        width: width,
        errorBuilder: onError,
      );
    }
    final cached =
        _receiptPreviewBytes[file.path] ?? _receiptImageBytes[file.path];
    if (cached != null) {
      return Image.memory(
        cached,
        fit: fit,
        width: width,
        cacheWidth: 1024,
        gaplessPlayback: true,
        errorBuilder: onError,
      );
    }
    return FutureBuilder<Uint8List>(
      future: file.readAsBytes(),
      builder: (context, snap) {
        if (snap.hasData) {
          _receiptImageBytes[file.path] = snap.data!;
          if (!_receiptPreviewBytes.containsKey(file.path) &&
              !_receiptPrepFutures.containsKey(file.path)) {
            unawaited(_preparePreviewBytes(file.path, snap.data!));
          }
          return Image.memory(
            snap.data!,
            fit: fit,
            width: width,
            cacheWidth: 1024,
            gaplessPlayback: true,
            errorBuilder: onError,
          );
        }
        if (snap.hasError) return _receiptImageErrorFallback(compact: compact);
        return const Center(child: CircularProgressIndicator(strokeWidth: 2));
      },
    );
  }

  Future<void> _pickImage(
    ImageSource source, [
    bool append = false,
    bool mayUpdate = true,
  ]) async {
    if (_updatingPage) return;
    if (append && _receiptImages.length >= 4) {
      final strings = AppStrings.of(ref);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(strings.maxPartsReachedAlert),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    if (mayUpdate && !append && await _updateInsteadOfPicking()) return;
    if (!mounted) return;
    _pickingImage = true;
    _checkAhead();
    try {
      await _cameraRecovery?.opening(
        slug: widget.companySlug,
        eventId: widget.initialEventId,
        append: append,
      );
      final pickedFile = await _picker.pickImage(
        source: source,
        // 2.0.148+209: rear camera; on web this sets capture="environment".
        preferredCameraDevice: CameraDevice.rear,
        // 2.0.148+208: 2048/88 (was 2560/92). The calibrator re-encodes to
        // 1400px/q78 before Gemini anyway; this only cuts pick/decode cost
        // and memory. Shared with web.
        maxWidth: 2048,
        maxHeight: 2048,
        imageQuality: 88,
      );
      if (pickedFile != null) await _addPickedImage(pickedFile, append: append);
    } catch (e) {
      // TAG-120: the rep sees a translated hint, the details stay in the log.
      debugPrint('[RepReceipt] image pick failed: $e');
      if (mounted) {
        final strings = AppStrings.of(ref);
        // TAG-350: the iPhone asks once. After a no, only its settings help.
        final refused =
            !kIsWeb &&
            defaultTargetPlatform == TargetPlatform.iOS &&
            e is PlatformException &&
            e.code == 'camera_access_denied';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              refused ? strings.cameraRefusedAlert : strings.pickImageFailedAlert,
            ),
            behavior: SnackBarBehavior.floating,
            action: refused
                ? SnackBarAction(
                    label: strings.repMenuSettings,
                    onPressed: () => launchUrl(Uri.parse('app-settings:')),
                  )
                : null,
          ),
        );
      }
    } finally {
      _pickingImage = false;
      unawaited(_cameraRecovery?.closed());
    }
  }

  Future<void> _addPickedImage(XFile pickedFile, {required bool append}) async {
    Uint8List? pickedBytes;
    try {
      pickedBytes = await pickedFile.readAsBytes();
    } catch (_) {
      pickedBytes = null;
    }
    if (!mounted) return;
    setState(() {
      if (pickedBytes != null) {
        if (!append) {
          _receiptImageBytes.clear();
          _clearReceiptPrep();
        }
        _receiptImageBytes[pickedFile.path] = pickedBytes;
      }
      if (append) {
        _receiptImages.add(pickedFile);
        _selectedPreviewIndex = _receiptImages.length - 1;
      } else {
        _receiptImages
          ..clear()
          ..add(pickedFile);
        _selectedPreviewIndex = 0;
      }
    });
    if (pickedBytes != null) {
      unawaited(_preparePreviewBytes(pickedFile.path, pickedBytes));
    }
  }

  /// TAG-90: emulator e2e builds only (FIREBASE_EMULATOR=true and
  /// SYNTHETIC_RECEIPT_FIXTURE=true on a demo-* project). Maestro web cannot
  /// answer the browser's file chooser, so the delegate journey puts the
  /// synthetic receipt in place of a picked image. Prod and dev builds never
  /// show the button ([SyntheticReceiptFixture.enabled] is false there).
  void _useSyntheticReceiptForE2e() {
    if (!SyntheticReceiptFixture.enabled) return;
    final bytes = SyntheticReceiptFixture.imageBytes;
    final file = XFile.fromData(
      bytes,
      name: 'synthetic-receipt.jpg',
      mimeType: 'image/jpeg',
      path: 'synthetic-receipt.jpg',
    );
    setState(() {
      _receiptImageBytes
        ..clear()
        ..[file.path] = bytes;
      _clearReceiptPrep();
      _receiptImages
        ..clear()
        ..add(file);
      _selectedPreviewIndex = 0;
    });
  }

  /// TAG-105: C-28 bottom sheet from the M3 kit (`showActionSheet`).
  Future<void> _showAddPartModal(BuildContext sheetContext) async {
    final strings = AppStrings.of(ref);
    final nextPartIndex = _receiptImages.length + 1;
    final source = await showReceiptSourceSheet(
      sheetContext,
      title:
          '${strings.addNextReceiptPartBtn} (${strings.partIndexLabel(nextPartIndex)})',
      cameraLabel: RepLabel.camera.or(sheetContext, strings.captureNextPartCamera),
      galleryLabel: RepLabel.gallery.or(sheetContext, strings.pickNextPartGallery),
    );
    if (source != null && mounted) await _pickImage(source, true);
  }

  void _removePart(int index) {
    if (index >= 0 && index < _receiptImages.length) {
      setState(() {
        final removed = _receiptImages.removeAt(index);
        if (!_receiptImages.any((f) => f.path == removed.path)) {
          _receiptImageBytes.remove(removed.path);
          _receiptPreviewBytes.remove(removed.path);
          _receiptPrepFutures.remove(removed.path);
          _appPrep?.remove(removed.path);
        }
        if (_selectedPreviewIndex >= _receiptImages.length) {
          _selectedPreviewIndex = math.max(0, _receiptImages.length - 1);
        }
      });
    }
  }

  void _clearAllParts() {
    setState(() {
      _receiptImages.clear();
      _receiptImageBytes.clear();
      _clearReceiptPrep();
      _selectedPreviewIndex = 0;
    });
  }

  /// TAG-105: C-28 bottom sheet from the M3 kit (`showActionSheet`).
  Future<void> _showImageSourcePicker(BuildContext sheetContext) async {
    final strings = AppStrings.of(ref);
    final source = await showReceiptSourceSheet(
      sheetContext,
      title: strings.isAr ? 'تغيير صورة الفاتورة' : 'Change Receipt Photo',
      cameraLabel: RepLabel.camera.or(sheetContext, strings.captureReceiptAction),
      galleryLabel: RepLabel.gallery.or(sheetContext, strings.pickFromGalleryAction),
    );
    if (source != null && mounted) await _pickImage(source);
  }

  /// TAG-149: true (and counted) while these photos may still get
  /// «حاول مرة أخرى» after a catalog failure.
  bool _takeCatalogRetry() => _catalogRetry.take(
        _receiptImages.map((f) => f.path).join('|'),
      );

  /// 2.0.150+211: holds back the update banner / reload while scanning+saving.
  /// 2.0.156: single entry for taps, dialog retry and the silent session
  /// retry. A call while a run is in progress is ignored; the silent retry is
  /// awaited inside the same guarded run.
  Future<void> _submitAndValidateReceipt() async {
    // TAG-92: the portal preview never scans or saves receipts.
    if (widget.isPortalPreview) return;
    _consent = _opened?.consent;
    _keepAfterScan = false;
    await _runGuard.run(() async {
      UpdatePromptGuard.begin();
      _queue?.pause();
      try {
        // TAG-118: keep the phone screen on until the scan and save finish
        // (released on success, failure or cancel; no-op where unsupported).
        await ScreenWakeLock.hold(() async {
          _pendingSessionRetry = false;
          // TAG-77: each scan runs in its own matcher memo, so the AI step, the
          // gift step and the unfulfilled-reasons step reuse one rule match
          // (same inputs -> same answer). A retry is a new scan.
          // TAG-118: each run also gets a new scanId (ReceiptScanScope), so
          // the silent session retry never reuses an earlier answer.
          await PromotionalMatchScope.run(
            () => ReceiptScanScope.run(() => _submitAndValidateReceiptImpl()),
          );
          if (_pendingSessionRetry && mounted) {
            _pendingSessionRetry = false;
            await PromotionalMatchScope.run(
              () => ReceiptScanScope.run(
                () => _submitAndValidateReceiptImpl(isSessionRetry: true),
              ),
            );
          }
        });
      } finally {
        _pendingSessionRetry = false;
        UpdatePromptGuard.end();
        _queue?.resume();
      }
    });
    if (_keepAfterScan && mounted) {
      _keepAfterScan = false;
      await _keepOffline();
    }
  }

  /// Before these end, nothing of the receipt is on the server.
  static const _stepsBeforeSaving = {
    ReceiptSaveStep.session,
    ReceiptSaveStep.lookup,
    ReceiptSaveStep.ai,
  };

  /// TAG-374: the network was lost while the phone says it has one. Keeping the
  /// receipt is offered, never done alone: the next try may work.
  VoidCallback? _offerToKeep(ReceiptRunState run) =>
      _opened == null &&
          _receiptImages.isNotEmpty &&
          _stepsBeforeSaving.contains(run.step) &&
          (_queue?.offersToKeep ?? false)
      ? () => unawaited(_keepOffline())
      : null;

  /// TAG-271: true when there is no network and the photo is kept instead.
  Future<bool> _keepInstead() async {
    if (_opened != null || !(await _queue?.checkOffline() ?? false)) {
      return false;
    }
    return _keepAfterScan = true;
  }

  /// TAG-124: wait (briefly) for the frame that shows the loader.
  Future<void> _waitForLoaderFrame() async {
    try {
      await WidgetsBinding.instance.endOfFrame.timeout(
        const Duration(milliseconds: 250),
      );
    } catch (_) {}
  }

  /// TAG-124: the scan image for [path]. On web, the browser resize started
  /// at pick time (same limits, quality, contrast and brightness as
  /// [ReceiptImageCalibrator.calibrateReceiptBytes]) is awaited and reused;
  /// otherwise, or if it failed, the calibrator runs as before.
  Future<CalibratedImageResult> _calibrateForScan(
    String path,
    Uint8List raw,
  ) => ReceiptImageCalibrator.reusePreparedOrCalibrate(
    raw,
    prepared: kIsWeb ? _receiptPrepFutures[path] : null,
    ready: _appPrep?.start(path, raw),
  );

  Future<void> _submitAndValidateReceiptImpl({
    bool isSessionRetry = false,
  }) async {
    if (widget.isPortalPreview) return; // TAG-92: no receipt writes in preview.
    final run = ReceiptRunState(step: ReceiptSaveStep.session);
    _run = run;
    _scanWatch
      ..reset()
      ..start();
    if (_receiptImages.isEmpty) {
      _showIssue(ReceiptIssueKind.noImage);
      return;
    }

    // TAG-143: same check as the card and picker, so they never disagree.
    final bool isMultiScan = isAutoAllSelected(
      autoMode: _isAutoMultiCampaignMode,
      campaignCount: _availableCompanyEvents.length,
    );
    final EventModel? primaryTargetEvent =
        _activeEvent ??
        (isMultiScan && _availableCompanyEvents.isNotEmpty
            ? _availableCompanyEvents.first
            : widget.event);

    if (primaryTargetEvent == null) {
      _showIssue(ReceiptIssueKind.campaignUnavailable);
      return;
    }
    if (_queue != null) {
      if (await _keepInstead() || !mounted) return;
    }

    setState(() {
      _isAiLoading = true;
      _aiPhase = 0;
      _scanItems = const [];
      _setScanStep(RepScanStep.prepare);
    });

    try {
      // TAG-124: let the loader paint before any heavy work, so the rep sees
      // the tap was taken.
      await _waitForLoaderFrame();
      // 2.0.148: make sure this tab still holds an anonymous rep session.
      await _sessionAhead;
      _sessionAhead = null;
      await _restoreRepSession();
      // 1. Check event active dates if single focused campaign mode
      if (!isMultiScan && _activeEvent != null) {
        if (_activeEvent!.isExpired) {
          final endStr = campaignLastDayLabel(_activeEvent!.endDate);
          _showIssue(
            ReceiptIssueKind.campaignEnded,
            subtitle: _isAr
                ? 'انتهت الحملة بتاريخ $endStr. لا يمكن قبول فواتير جديدة.'
                : 'The campaign ended on $endStr. New receipts can no longer be accepted.',
          );
          return;
        }
        if (_activeEvent!.isNotStartedYet) {
          final startStr = campaignFirstDayLabel(_activeEvent!.startDate);
          _showIssue(
            ReceiptIssueKind.campaignNotStarted,
            subtitle: _isAr
                ? 'تبدأ الحملة بتاريخ $startStr.'
                : 'The campaign starts on $startStr.',
          );
          return;
        }
      }

      // TAG-152: no gift stock left in the campaign -> stop before the AI
      // reading (no AI call, no wheel). Reads the live campaign in memory.
      final stockEvents = isMultiScan && _availableCompanyEvents.isNotEmpty
          ? _availableCompanyEvents
          : <EventModel>[_activeEvent ?? primaryTargetEvent];
      if (BranchStockGate.blocksBeforeScan(stockEvents)) {
        _showNoStock();
        return;
      }

      // TAG-231: blocked until a reload means the server would refuse every
      // step, so say it now. Any other problem still lets the server decide.
      // TAG-240: the app has no page to reload, so any missing token stops it.
      final forceDeviceCheck = _forceDeviceCheck;
      _forceDeviceCheck = false;
      final deviceProblem = await _checkDevice(forceRefresh: forceDeviceCheck);
      if (!mounted) return;
      if (_appCheckGuard?.stopsScan(deviceProblem) ?? false) {
        if (await _keepInstead()) return;
        _showDeviceCheckIssue(run);
        return;
      }
      _logScanTime('session and device');

      final firestore = ref.read(firestoreProvider);
      final aiService = ref.read(aiReceiptServiceProvider);

      final primaryImage = _receiptImages.first;
      // 2.0.148+209: reuse the bytes already read at pick time instead of a
      // second full read (one in-memory copy; matters on iOS Safari).
      final rawPrimaryBytes =
          _receiptImageBytes[primaryImage.path] ??
          await primaryImage.readAsBytes();

      if (mounted) {
        setState(() {
          _previewImageBytes =
              _receiptPreviewBytes[primaryImage.path] ?? rawPrimaryBytes;
        });
      }

      // TAG-124: image prep starts now and runs while the catalog, branches
      // and campaign content load (all after the session restore and the
      // date checks above). On web it reuses the browser resize started at
      // pick time, so the bytes sent are the same 1400x1600 / q78 JPEG.
      final allImagesList = List<XFile>.from(_receiptImages);
      final primaryCalibFuture = _calibrateForScan(
        primaryImage.path,
        rawPrimaryBytes,
      );
      // 2.0.148+208: calibrate extra parts in parallel (order preserved).
      final addCalibsFuture = Future.wait([
        for (int i = 1; i < allImagesList.length; i++)
          (_receiptImageBytes[allImagesList[i].path] != null
                  ? Future.value(_receiptImageBytes[allImagesList[i].path]!)
                  : allImagesList[i].readAsBytes())
              .then(
                (addRaw) => _calibrateForScan(allImagesList[i].path, addRaw),
              ),
      ]);
      // An early return below must not leave an unhandled error behind.
      primaryCalibFuture.ignore();
      addCalibsFuture.ignore();

      // Fetch company product barcodes catalog and branch signatures concurrently in parallel
      List<String> registeredBarcodes = [];
      Map<String, String> catalogBarcodeMap = {};
      List<CatalogProductRef> catalogProducts = [];
      // TAG-157: server catalog (size before the read, products after).
      int registeredProductCount = 0;
      CatalogForLines? catalogForLines;
      List<BranchModel> chainBranches = [];

      run.step = ReceiptSaveStep.lookup;
      // 2.0.170: branches load on their own (campaign branch docs only, own
      // timeout, one retry) so a slow products catalog can't leave the
      // scanner without branch signatures. The outcome is logged on the
      // receipt record (`branch_load`).
      final scanEvents = isMultiScan && _availableCompanyEvents.isNotEmpty
          ? _availableCompanyEvents
          : <EventModel>[primaryTargetEvent];
      // TAG-164: same inputs and cache key as the page-open preload.
      final branchScope = CampaignBranchScope.fromEvents(
        scanEvents,
        primary: primaryTargetEvent,
      );
      final List<String> campaignBranchIds = branchScope.branchIds;
      final List<String> campaignBranchNames = branchScope.branchNames;
      String branchLoadStatus = 'ok';
      String branchLoadError = '';
      int branchLoadAttempts = 0;
      String branchLoadSource = CampaignBranchCache.sourceFor(branchScope.cacheKey);
      final branchLoadWatch = Stopwatch()..start();
      Future<List<BranchModel>> loadBranches() async {
        final phone = await _branchesOfSlowServer(branchScope, primaryTargetEvent);
        if (phone != null) {
          branchLoadSource = 'device';
          return phone;
        }
        for (int attempt = 1; attempt <= 2; attempt++) {
          branchLoadAttempts = attempt;
          try {
            // TAG-164: a timed-out attempt keeps running; the next attempt
            // waits on that same load instead of starting a new one.
            final list = await _loadCampaignBranches(branchScope, primaryTargetEvent)
                .timeout(AiReceiptService.preScanLookupTimeout);
            if (list.isNotEmpty) {
              branchLoadStatus = 'ok';
              return list;
            }
            branchLoadStatus = 'empty';
          } on TimeoutException {
            branchLoadStatus = 'timeout';
          } catch (e) {
            branchLoadStatus = 'error';
            final msg = e.toString();
            branchLoadError = msg.length > 200 ? msg.substring(0, 200) : msg;
          }
        }
        return <BranchModel>[];
      }

      // TAG-149: when every offer rule is a plain list rule, the scan matches
      // against the products picked in the rules (names + barcodes on the
      // campaign doc) and the company catalog is not read at all. Otherwise
      // (set-backed, «all company except», brand words, lists that don't line
      // up) the company catalog is loaded as before, within one time budget.
      // In «all offers» mode every campaign needs its own rules: a campaign
      // with none is judged on the company total, so the catalog is loaded.
      final List<PromotionalRuleItem> scanRules = isMultiScan
          ? [for (final ev in scanEvents) ...ev.promotionalRules]
          : _activeEvent!.promotionalRules;
      final ruleCatalog = _scanRuleCatalog(
        scanEvents,
        _activeEvent ?? primaryTargetEvent,
        isMultiScan,
      );
      // «المبلغ المؤهل»: plain lists are usable now. Set-backed and «all
      // company except» rules are filled in after the members of this
      // receipt's lines are loaded (TAG-160), so a failed load or an older
      // receipt's rules never show.
      _lastScanRuleGroups = ruleCatalog.usesRules
          ? (isMultiScan
                ? [for (final ev in scanEvents) ev.promotionalRules]
                : [scanRules])
          : const [];
      _lastCatalogFailed = false;
      // The load outcome is kept (catalog_load) and shown instead of a
      // silent empty list (TAG-99). TAG-157: the phone no longer reads the company catalog. The server
      // sends its size now and, after the AI read, the products the lines can
      // name (functions/receipt_catalog.js).
      final ServerReceiptCatalog? serverCatalog =
          ruleCatalog.usesRules ? null : ServerReceiptCatalog.firebase();
      final Future<ServerCatalogResult>? productsFuture = serverCatalog == null
          ? null
          : _catalogSummary(serverCatalog, primaryTargetEvent.id);
      final branchesFuture = loadBranches();
      List<CompanyProductItem> catalogForPriceCheck = const [];
      if (productsFuture == null) {
        final items = ruleCatalog.items!;
        catalogProducts = items;
        catalogBarcodeMap = {for (final item in items) item.name: item.barcode};
        registeredBarcodes = [
          for (final item in items) '${item.name} (${item.barcode})',
        ];
        // Price check: only a copy already in memory, never a read.
        catalogForPriceCheck = CompanyCatalogCache.peek(
          primaryTargetEvent.companySlug,
        );
        _lastCatalogLoad = {
          ...ruleCatalog.toDiagnostics(),
          'price_ref_count': catalogForPriceCheck.length,
        };
      } else {
        final catalogEventId = primaryTargetEvent.id;
        final rulesDiagnostics = <String, dynamic>{
          'rules_reason': ruleCatalog.reason,
          if (ruleCatalog.ruleId.isNotEmpty) 'rules_rule': ruleCatalog.ruleId,
        };
        final summary = await productsFuture;
        _logScanTime('catalog size');
        registeredProductCount = summary.count;
        registeredBarcodes = [
          for (final item in summary.items) '${item.productName} (${item.barcode})',
        ];
        // Price check: only a copy already in memory, never a read (TAG-149).
        catalogForPriceCheck = CompanyCatalogCache.peek(primaryTargetEvent.companySlug);
        _lastCatalogLoad = {...summary.toDiagnostics(), 'phase': 'summary', ...rulesDiagnostics};
        // `empty` = the company has no products: a retry changes nothing.
        if (!summary.isOk) {
          _lastCatalogFailed = true;
          _showCatalogLoadWarning(summary.status);
        }
        catalogForLines = (lines) async {
          final res = await serverCatalog!.forLines(
            catalogEventId,
            ServerReceiptCatalog.linesOf(lines),
          );
          _lastCatalogLoad = {...res.toDiagnostics(), 'phase': 'lines', ...rulesDiagnostics};
          if (!res.isOk) {
            _lastCatalogFailed = true;
            _showCatalogLoadWarning(res.status);
            return null;
          }
          _lastCatalogFailed = false;
          return CatalogForLinesResult(
            products: res.refs,
            barcodeMap: res.barcodeMap,
            vocabulary: res.vocabulary,
          );
        };
      }
      chainBranches = await branchesFuture;
      branchLoadWatch.stop();
      _logScanTime('branches ($branchLoadSource)');
      _lastBranchLoad = {
        'status': branchLoadStatus,
        'source': branchLoadSource,
        'attempts': branchLoadAttempts,
        'count': chainBranches.length,
        'campaign_branch_ids': campaignBranchIds.length,
        'ms': branchLoadWatch.elapsedMilliseconds,
        if (branchLoadError.isNotEmpty) 'error': branchLoadError,
      };

      // TAG-62: products/prompt may be in events/{id}/content (read once per
      // content version; no read when they are on the campaign doc).
      final contentRepo = CampaignContentRepository(
        ref.read(firestoreProvider),
      );
      final List<EventModel> contentEvents = isMultiScan
          ? await contentRepo.hydrateAll(_availableCompanyEvents)
          : const <EventModel>[];
      final EventModel? contentActive = _activeEvent == null
          ? null
          : await contentRepo.hydrate(_activeEvent!);
      _logScanTime('campaign content');

      List<String> combinedRequiredProducts = [];
      List<PromotionalRuleItem> combinedPromotionalRules = [];
      List<String> combinedAllowedBranches = [];
      bool combinedIsAllBranches = false;

      if (isMultiScan) {
        final Set<String> reqProdSet = {};
        final Set<String> ruleIdSet = {};
        final Set<String> branchSet = {};

        for (final ev in contentEvents) {
          if (ev.isAllBranches) combinedIsAllBranches = true;
          for (final b in ev.branchNames) {
            if (b.trim().isNotEmpty) branchSet.add(b.trim());
          }
          for (final p in ev.requiredProducts) {
            if (p.trim().isNotEmpty) reqProdSet.add(p.trim());
          }
          for (final r in ev.promotionalRules) {
            final key = '${ev.id}_${r.id.isNotEmpty ? r.id : r.ruleTitle}';
            if (ruleIdSet.add(key)) {
              combinedPromotionalRules.add(r);
            }
            // TAG-101: a set-backed rule gives the prompt its brand words only.
            for (final sp
                in r.isSetBacked
                    ? r.productSet!.brandHints
                    : r.selectedProductNames) {
              if (sp.trim().isNotEmpty) reqProdSet.add(sp.trim());
            }
            for (final rb in r.requiredBrands) {
              if (rb.trim().isNotEmpty) reqProdSet.add(rb.trim());
            }
          }
        }
        combinedRequiredProducts = reqProdSet.toList();
        combinedAllowedBranches = branchSet.toList();
      } else {
        final Set<String> singleReqProds = Set<String>.from(
          contentActive!.requiredProducts,
        );
        for (final r in _activeEvent!.promotionalRules) {
          for (final sp
              in r.isSetBacked
                  ? r.productSet!.brandHints
                  : r.selectedProductNames) {
            if (sp.trim().isNotEmpty) singleReqProds.add(sp.trim());
          }
          for (final rb in r.requiredBrands) {
            if (rb.trim().isNotEmpty) singleReqProds.add(rb.trim());
          }
        }
        combinedRequiredProducts = singleReqProds.toList();
        combinedPromotionalRules = _activeEvent!.promotionalRules;
        combinedAllowedBranches = _activeEvent!.branchNames;
        combinedIsAllBranches = _activeEvent!.isAllBranches;
      }

      _lastReadingNames = ReadingProductNames.of(
        combinedRequiredProducts,
        combinedPromotionalRules,
      ).sentCount;

      final double effectiveCampaignMinSpend = isMultiScan
          ? 0.0
          : (combinedPromotionalRules
                .where((r) => r.isSpendBased)
                .map((r) => r.effectiveMinSpend)
                .fold<double>(
                  _activeEvent!.minimumSpend,
                  (min, s) => s > 0 && (min <= 0 || s < min) ? s : min,
                ));

      // Step 1: Calibrate primary image & thermal contrast
      final primaryCalib = await primaryCalibFuture;
      final bytes = primaryCalib.bytes;
      final mimeType = primaryCalib.mimeType;

      // Step 2: Calibrate additional parts if present
      final addCalibs = await addCalibsFuture;
      _logScanTime('photo (${primaryCalib.duration.inMilliseconds} ms of work)');
      final List<Uint8List> additionalBytesList = [
        for (final c in addCalibs) c.bytes,
      ];
      final List<String> additionalMimesList = [
        for (final c in addCalibs) c.mimeType,
      ];

      final allBytesList = [bytes, ...additionalBytesList];

      if (mounted) {
        setState(() {
          _latestCalibration = primaryCalib;
          _previewImageBytes = primaryCalib.bytes;
          _aiPhase = 1;
          _setScanStep(RepScanStep.read);
        });
      }

      // Run Gemini AI analysis
      run.step = ReceiptSaveStep.ai;
      Future<AiReceiptAnalysisResult> analyzeRaw({
        String extraPrompt = '',
      }) => aiService
          .analyzeReceiptImage(
            bytes,
            mimeType,
            additionalImagesBytes: additionalBytesList,
            additionalMimeTypes: additionalMimesList,
            targetCompany: primaryTargetEvent.targetCompany,
            minimumSpend: effectiveCampaignMinSpend,
            requiredProducts: combinedRequiredProducts,
            registeredBarcodes: registeredBarcodes,
            catalogBarcodeMap: catalogBarcodeMap,
            catalogProducts: catalogProducts,
            registeredProductCount: registeredProductCount,
            catalogForLines: catalogForLines,
            retailChainName: primaryTargetEvent.retailChainName,
            allowedBranches: combinedAllowedBranches,
            isAllBranches: combinedIsAllBranches,
            registeredBranches: chainBranches,
            campaignBranchIds: campaignBranchIds,
            campaignBranchNames: campaignBranchNames,
            startDate: isMultiScan ? null : _activeEvent!.startDate,
            endDate: isMultiScan ? null : _activeEvent!.endDate,
            customPrompt: [
              if (!isMultiScan) contentActive!.customPrompt,
              extraPrompt,
            ].where((t) => t.trim().isNotEmpty).join('\n\n'),
            // Multi-scan keeps true here; the per-campaign evaluator applies
            // each campaign's own switch and cap afterwards.
            allowMultipleChances: isMultiScan
                ? true
                : _activeEvent!.allowMultipleChances,
            multiplierBasis: isMultiScan
                ? 'both'
                : _activeEvent!.multiplierBasis,
            maxChancesPerReceipt: isMultiScan
                ? 0
                : _activeEvent!.maxChancesPerReceipt,
            promotionalRules: combinedPromotionalRules,
            spendLadderMode: isMultiScan
                ? 'exclusive'
                : _activeEvent!.spendLadderMode,
            allowComplementaryReceipts:
                _activeEvent?.allowComplementaryReceipts ?? false,
          );
      // TAG-118: only visible time counts toward the ceiling, so a scan
      // resumed after the phone screen locked is not cut off on unlock.
      Future<AiReceiptAnalysisResult> analyze({String extraPrompt = ''}) =>
          PageVisibility.visibleTimeout(
            analyzeRaw(extraPrompt: extraPrompt),
            AiReceiptService.stage2Ceiling,
            onTimeout: () => throw TimeoutException(
              AiReceiptService.stage2TimeoutMessage,
              AiReceiptService.stage2Ceiling,
            ),
          );

      _lastNearMiss = const {};
      _lastPriceCheck = const {};
      _lastSecondRead = const {};
      final firstScanWatch = Stopwatch()..start();
      var result = await analyze();
      firstScanWatch.stop();
      _logScanTime('read');

      // 2.0.171 (A): target lines priced far from the catalog reference get
      // ONE focused fresh re-read; the re-read is used only if it fixed them.
      // TAG-157: with no catalog on the phone, the server checks the prices
      // against the whole catalog (same rules); a copy in memory still wins.
      var priceServerFailed = false;
      final priceEventId = primaryTargetEvent.id;
      Future<List<PriceSanityFlag>> priceFlagsOf(List<ExtractedProductItem> products) async {
        if (catalogForPriceCheck.isNotEmpty || serverCatalog == null) {
          return ReceiptPriceSanity.suspiciousLines(products, catalogForPriceCheck);
        }
        final flags = await serverCatalog.priceFlags(priceEventId, products);
        if (flags == null) priceServerFailed = true;
        return flags ?? const [];
      }

      final priceFlags = await priceFlagsOf(result.extractedProducts);
      if (priceFlags.isEmpty && priceServerFailed) {
        _lastPriceCheck = const {'server_failed': true};
      }
      // TAG-107: when the first read was already slow, a second full read
      // would double the rep's wait; keep the first result.
      if (priceFlags.isNotEmpty &&
          !AiReceiptService.shouldPriceReRead(firstScanWatch.elapsed)) {
        _lastPriceCheck = {
          'flags': [for (final f in priceFlags.take(5)) f.toJson()],
          'reread': false,
          'used': 'skipped_slow',
          'first_scan_ms': firstScanWatch.elapsedMilliseconds,
        };
      } else if (priceFlags.isNotEmpty) {
        final checkWatch = Stopwatch()..start();
        String used = 'original';
        List<PriceSanityFlag> afterFlags = const [];
        String reReadError = '';
        if (mounted) {
          setState(
            () => _setScanStep(RepScanStep.prices),
          );
        }
        try {
          final second = await analyze(
            extraPrompt: ReceiptPriceSanity.reReadPrompt(priceFlags),
          );
          afterFlags = await priceFlagsOf(second.extractedProducts);
          if (ReceiptPriceSanity.reReadIsBetter(
            before: priceFlags,
            after: afterFlags,
            reRead: second,
          )) {
            used = 'reread';
            result = second.copyWith(
              durationMs: result.durationMs + second.durationMs,
            );
          }
        } catch (e) {
          final m = e.toString();
          reReadError = m.length > 150 ? m.substring(0, 150) : m;
        }
        checkWatch.stop();
        _lastPriceCheck = {
          'flags': [for (final f in priceFlags.take(5)) f.toJson()],
          'reread': true,
          'used': used,
          'flags_after': afterFlags.length,
          'ms': checkWatch.elapsedMilliseconds,
          if (reReadError.isNotEmpty) 'error': reReadError,
        };
      }

      // TAG-101: campaigns whose rules keep their products in
      // events/{id}/products get the members of this receipt's lines (one
      // server call per campaign, shared with the scan), so every matcher
      // below reads the same members as the claim.
      var receiptCompanyEvents = _availableCompanyEvents;
      Future<void> hydrateRulesFor(List<ExtractedProductItem> products) async {
        if (products.isEmpty) return;
        if (_activeEvent != null) {
          _activeEvent = await ProductSetMembership.hydrateEvent(
            _activeEvent!,
            products,
          );
        }
        if (isMultiScan &&
            _availableCompanyEvents.any(
              (e) => ProductSetMembership.needsMembers(e.promotionalRules),
            )) {
          receiptCompanyEvents = [
            for (final e in _availableCompanyEvents)
              await ProductSetMembership.hydrateEvent(e, products),
          ];
        }
        // TAG-160: the hydrated rules (set-backed members of these lines,
        // «all company except» scopes) for «المبلغ المؤهل».
        if (!ruleCatalog.usesRules) {
          _lastScanRuleGroups = isMultiScan
              ? [for (final e in receiptCompanyEvents) e.promotionalRules]
              : [
                  if (_activeEvent != null) _activeEvent!.promotionalRules,
                ];
        }
      }

      await hydrateRulesFor(result.extractedProducts);

      // TAG-205 (AIR-107): only the amount fails, so read the photo once more
      // before refusing. The second read is used whole or not at all.
      List<EventModel> offersOfScan() => isMultiScan
          ? receiptCompanyEvents
          : [if (_activeEvent != null) _activeEvent!];
      final secondReadReason = SecondRead.reasonFor(
        result: result,
        campaigns: offersOfScan(),
        otherConditionsMet:
            _chainMet(result) != false &&
            _dateMet(result) != false &&
            (result.isValid || onlySpendReasons(result.unfulfilledConditions)),
        catalogFailed: _lastCatalogFailed,
        alreadyReadTwice: priceFlags.isNotEmpty,
        firstRead: firstScanWatch.elapsed,
      );
      if (secondReadReason != null) {
        if (mounted) {
          setState(() => _setScanStep(RepScanStep.readAgain));
        }
        final (kept, log) = await SecondRead.run(
          reason: secondReadReason,
          first: result,
          read: () => PageVisibility.visibleTimeout(
            analyzeRaw(extraPrompt: SecondRead.prompt),
            SecondRead.ceiling,
            onTimeout: () =>
                throw TimeoutException('second read', SecondRead.ceiling),
          ),
          hydrate: hydrateRulesFor,
          hasPriceFlags: (products) async =>
              (await priceFlagsOf(products)).isNotEmpty,
          campaigns: offersOfScan,
        );
        result = kept;
        _lastSecondRead = log;
      }

      // TAG-301: a branch that is not in the campaign may come from an old
      // copy, so the next scan waits for the server.
      if (branchLoadSource == 'device' && !result.isBranchMatched) {
        unawaited(_branchCopy?.distrust(branchScope.cacheKey));
      }

      if (widget.appHost != null && result.isValid && !_lastCatalogFailed && mounted) {
        final items = countedItemNames(result.extractedProducts, _lastScanRuleGroups);
        setState(() => _scanItems = items);
      }

      final previewImgUrl = 'data:$mimeType;base64,${base64Encode(bytes)}';

      // Asynchronously stage any newly harvested branch metadata for admin review & merge
      if (_canHarvestCatalog) {
        unawaited(
          ref
              .read(retailChainsServiceProvider)
              .stageBranchEnrichment(
                branchId: StoreCodeBranchResolver.campaignBranchId(
                  result.receiptNumber,
                  result.storeId,
                  primaryTargetEvent.branchIds,
                ),
                chainName: result.storeChainDetected.isNotEmpty
                    ? result.storeChainDetected
                    : primaryTargetEvent.retailChainName,
                branchName: result.branchDetected,
                storeId: result.storeId,
                posNumber: result.posNumber,
                taxNumber: result.taxNumber,
                commercialReg: result.commercialReg,
                hotline: result.hotline,
                branchAddress: result.branchAddress,
                receiptNumber: result.receiptNumber,
                receiptDate: result.receiptDate,
                sourceReceiptUrl: previewImgUrl,
              )
              .catchError((_) => false),
        );
      }

      if (!result.isValid) {
        if (!mounted) return;
        final rawUnfulfilled = result.unfulfilledConditions.isNotEmpty
            ? result.unfulfilledConditions
            : (_activeEvent!.promotionalRules.isNotEmpty
                  ? PromotionalRuleMatcher.getUnfulfilledPromotionReasons(
                      result: result,
                      promotionalRules: _activeEvent!.promotionalRules,
                    )
                  : [
                      result.message.trim().isNotEmpty
                          ? result.message.trim()
                          : 'الفاتورة غير مطابقة لشروط الحملة',
                    ]);

        // 2.0.155: never store/show an empty rejection reason.
        final unfulfilledList = rawUnfulfilled
            .where((r) => r.trim().isNotEmpty)
            .toList();
        if (unfulfilledList.isEmpty) {
          unfulfilledList.add(fallbackRejectionReason(result.message));
        }

        if (_tryNearMissRetake(
          result: result,
          reasons: unfulfilledList,
          campaigns: scanEvents,
          allBytesList: allBytesList,
          recordEvent: _activeEvent!,
        )) {
          return;
        }

        final conditions = buildValidationConditionItems(
          isValid: false,
          message: result.message,
          targetCompanyTotal: result.targetCompanyTotal,
          minimumSpend: effectiveCampaignMinSpend,
          targetCompany: _activeEvent!.targetCompany,
          currencySymbol: _shownCurrency,
          unfulfilledConditions: unfulfilledList,
          isBranchMatched: result.isBranchMatched,
          storeChainDetected: result.storeChainDetected,
          branchDetected: result.branchDetected,
          retailChainName: _activeEvent!.retailChainName,
          allowedBranches: _activeEvent!.branchNames,
          isAllBranches: _activeEvent!.isAllBranches,
          receiptDate: result.receiptDate,
          hasTargetProducts:
              result.extractedProducts.any((p) => p.isTargetCompany) ||
              result.targetCompanyTotal > 0,
          isHandwritten: result.isHandwritten,
          isThermalPosReceipt: result.isThermalPosReceipt,
          isTampered: result.isTampered,
          isScreenCapture: result.isScreenCapture,
          fraudReasons: result.fraudReasons,
        );

        final rejectionReasonText = unfulfilledList.join(' • ');

        // Asynchronously persist rejected transaction to Firestore & Storage for audit
        _recordRejectedReceipt(
          result: result,
          allBytesList: allBytesList,
          activeEvent: _activeEvent!,
          rejectionReason: rejectionReasonText,
          unfulfilledConditions: unfulfilledList,
          totalValue: result.targetCompanyTotal,
        );

        final issueKind = _kindForInvalidResult(
          result,
          unfulfilledList,
          effectiveCampaignMinSpend,
        );
        _showIssue(
          issueKind,
          scan: result,
          minimumSpend: effectiveCampaignMinSpend,
          chips: _receiptChips(
            result,
            minimumSpend: effectiveCampaignMinSpend,
            currency: _shownCurrency,
          ),
          extraReasons: _withUnmatchedLines(
            issueKind,
            result,
            <String>{
              ...unfulfilledList,
              ...conditions.map((c) => c.description),
            }.toList(),
          ),
          onPrimary: _clearPhotosForRetake,
        );
        return;
      }

      final candidateReceiptNumber = result.receiptNumber.trim();
      run.receiptNumber = candidateReceiptNumber;
      // 2.0.148: never save a receipt without a readable number (it would
      // collide on rcpt_{campaignId}_UNKNOWN). Ask for a clearer photo.
      if (isUnusableReceiptNumber(candidateReceiptNumber)) {
        _showIssue(
          ReceiptIssueKind.unreadable,
          scan: result,
          subtitle: _isAr
              ? kUnreadableReceiptNumberAr
              : 'The receipt number could not be read. Retake a clear photo showing the full receipt number.',
          onPrimary: _clearPhotosForRetake,
        );
        return;
      }
      run.step = ReceiptSaveStep.dupCheck;
      // TAG-163: set when the rep continues an own saved, unplayed receipt:
      // no upload and no save, straight to the game on the saved chances.
      ReceiptDuplicateCheckResult? resumeFrom;
      // TAG-234: set when another paper of the day already holds this number.
      String? ownPrintDocId;
      final paperHints = ReceiptDeduplicationHelper.paperHints(
        result,
        branchId: ReceiptBranchResolver.resolve(
          isMultiScan ? primaryTargetEvent : _activeEvent,
          result.branchDetected,
          receiptNumber: result.receiptNumber,
        ).id,
        companyTotal:
            !isMultiScan && _activeEvent?.spendLadderMode == 'consuming'
            ? PromotionalRuleMatcher.spendTotals(
                products: result.extractedProducts,
                rules: _activeEvent!.promotionalRules,
                spendLadderMode: 'consuming',
              ).eligibleNet
            : null,
      );
      {
        var duplicateCheck =
            await ReceiptDeduplicationHelper.checkReceiptDuplicate(
              firestore: firestore,
              receiptNumber: candidateReceiptNumber,
              companySlug: primaryTargetEvent.companySlug,
              campaignId: isMultiScan ? null : _activeEvent?.id,
              isMultiScan: isMultiScan,
              paperHints: paperHints,
            );

        ownPrintDocId = duplicateCheck.receiptDocId;

        // 2.0.149: the same-campaign receipt is re-uploaded through
        // replaceReceipt below (rejected -> re-upload, approved -> replace).
        // 2.0.152: approved receipts are locked for non-admins (server decides).
        if (duplicateCheck.isDuplicate &&
            (duplicateCheck.locked ||
                !(duplicateCheck.exactDocExists && !isMultiScan))) {
          if (!mounted) return;
          if (!isMultiScan) {
            final counted = await _recountMisread(
              duplicateCheck,
              result: result,
              photos: allBytesList,
              paperHints: paperHints,
            );
            if (counted == null || !mounted) return;
            duplicateCheck = counted;
          }

          // TAG-163: this rep's own accepted receipt that was never played
          // (the save reached the server, the reply did not): offer to go
          // on to the game instead of blocking it.
          if (duplicateCheck.resumable && !isMultiScan) {
            if (await _askResumeClaim(duplicateCheck)) {
              resumeFrom = duplicateCheck;
            } else {
              _resetFormForNextCustomer();
              return;
            }
          } else {
            _showAlreadyRedeemed(duplicateCheck);
            _resetFormForNextCustomer();
            return;
          }
        }
      }

      if (isMultiScan) {
        final source = _campaigns;
        if (source != null) {
          // All at once: one wait, however many campaigns.
          await source.loadBranches({
            for (final e in receiptCompanyEvents) e.id: _branchKeyOf(e, result),
          });
          if (!mounted) return;
          receiptCompanyEvents = [
            for (final e in receiptCompanyEvents) e.withStockOf(source.eventOf(e.id) ?? e),
          ];
        }
        final summary = MultiCampaignReceiptEvaluator.evaluateAll(
          result: result,
          campaigns: receiptCompanyEvents,
        );

        if (summary.isMultiMatch) {
          // TAG-152: every qualified campaign is out of gifts at the
          // receipt's branch -> stop before saving or playing.
          final allOutOfStock = summary.qualifiedCampaigns.every((q) {
            final b = ReceiptBranchResolver.resolve(
              q.campaign,
              result.branchDetected,
              receiptNumber: result.receiptNumber,
            );
            final key = b.name.isNotEmpty
                ? b.name
                : (b.id ?? result.branchDetected.trim());
            return BranchStockGate.blocksBranch(q.campaign, key);
          });
          if (allOutOfStock) {
            _showNoStock(scan: result);
            return;
          }
          // Upload to Firebase Storage
          setState(() {
            _setScanStep(RepScanStep.savePhoto);
          });

          final receiptNumber = result.receiptNumber.trim();
          final cleanReceiptNumber =
              (receiptNumber.isNotEmpty
                      ? receiptNumber
                      : "INV_${DateTime.now().millisecondsSinceEpoch}")
                  .replaceAll(RegExp(r'[/\\?%*:|"<>]'), '_');

          run.step = ReceiptSaveStep.storage;
          final photos = await _uploadReceiptPhotos(
            photos: allBytesList,
            event: primaryTargetEvent,
            folder: 'multi_bundles',
            receiptNumber: receiptNumber,
            cleanReceiptNumber: cleanReceiptNumber,
            totalValue: result.targetCompanyTotal,
            extraMetadata: const {},
          );

          // Harvest discovered products asynchronously
          if (_canHarvestCatalog) {
            unawaited(
              ref
                  .read(aiProductDiscoveryServiceProvider)
                  .autoHarvestFromReceiptAnalysis(
                    companySlug: primaryTargetEvent.companySlug,
                    companyName: primaryTargetEvent.targetCompany,
                    retailChain: result.storeChainDetected,
                    branch: result.branchDetected,
                    receiptNumber: receiptNumber,
                    extractedProducts: result.extractedProducts,
                  ),
            );
          }

          // Reset image preview and analysis state immediately
          setState(() {
            _receiptImages.clear();
            _receiptImageBytes.clear();
            _clearReceiptPrep();
            _selectedPreviewIndex = 0;
            _isAiLoading = false;
            _aiPhaseText = '';
          });

          // TAG-198: every campaign's own certain branch for this receipt.
          if (!mounted) return;
          if (_opened != null &&
              !await _askOpenedPlay(chances: summary.grandTotalAwardedPrizes)) {
            return;
          }
          if (!mounted) return;
          await _noticeOtherBranch([
            for (final q in summary.qualifiedCampaigns)
              ReceiptBranchResolver.resolve(
                q.campaign,
                result.branchDetected,
                receiptNumber: result.receiptNumber,
              ),
          ]);

          final bundleGroupId =
              'BUNDLE_${DateTime.now().millisecondsSinceEpoch}_${math.Random().nextInt(9999)}';
          if (!mounted) return;
          await Navigator.of(context).push(
            MaterialPageRoute(
              builder: (context) => UnifiedMultiCampaignClaimScreen(
                bundleGroupId: bundleGroupId,
                receiptNumber: receiptNumber,
                customerPhone: _customerPhoneController.text
                    .toEnglishDigits()
                    .trim(),
                customerName: _customerNameController.text.trim(),
                qualifiedCampaigns: summary.qualifiedCampaigns,
                photos: photos,
                initialAiMetadata: {
                  if (_opened != null) 'capture_id': _opened!.captureId,
                  ..._consentField,
                  'store_chain_detected': result.storeChainDetected,
                  ...ReceiptBranchResolver.firestoreFields(
                    _activeEvent ?? widget.event,
                    detectedName: result.branchDetected,
                    receiptNumber: result.receiptNumber,
                  ),
                  if (_lastBranchLoad.isNotEmpty)
                    'branch_load': _lastBranchLoad,
                  if (_lastCatalogLoad.isNotEmpty)
                    'catalog_load': _catalogLoadLog,
                  if (_lastPriceCheck.isNotEmpty)
                    'price_check': _lastPriceCheck,
                  if (_lastSecondRead.isNotEmpty) 'second_read': _lastSecondRead,
                  if (_lastNearMiss.isNotEmpty) 'near_miss': _lastNearMiss,
                  'receipt_date': result.receiptDate,
                  'analysis_duration_seconds': result.durationSeconds,
                  'analysis_duration_ms': result.durationMs,
                  'ai_kpi_rating': result.kpiRating,
                  'extracted_products': result.extractedProducts
                      .map((p) => p.toJson())
                      .toList(),
                },
                onDisbursalCompleted: () {
                  _resetFormForNextCustomer();
                },
              ),
            ),
          );
          _resetFormForNextCustomer();
          return;
        } else if (summary.isSingleMatch) {
          // Exactly 1 campaign matched! Switch _activeEvent to that campaign
          _activeEvent = summary.qualifiedCampaigns.first.campaign;
        } else {
          // 0 campaigns matched in multi-scan! Show aggregated report
          if (!mounted) return;

          final List<ValidationConditionItem> conditions = [];
          final List<String> allUnfulfilled = [];

          for (final unfulfilled in summary.unfulfilledCampaigns) {
            final campaignName = unfulfilled.campaign.eventName;
            final reasons = unfulfilled.unfulfilledConditions.isNotEmpty
                ? unfulfilled.unfulfilledConditions.join('\n• ')
                : (unfulfilled.rejectionReason ?? 'الشروط غير مستوفاة');
            allUnfulfilled.add('$campaignName: $reasons');

            conditions.add(
              ValidationConditionItem(
                title: campaignName,
                description: reasons,
                icon: Icons.layers_clear_rounded,
                isMet: false,
              ),
            );
          }

          if (_tryNearMissRetake(
            result: result,
            reasons: allUnfulfilled,
            campaigns: receiptCompanyEvents,
            allBytesList: allBytesList,
            recordEvent: primaryTargetEvent,
          )) {
            return;
          }

          _recordRejectedReceipt(
            result: result,
            allBytesList: allBytesList,
            activeEvent: primaryTargetEvent,
            rejectionReason: allUnfulfilled.join(' | '),
            unfulfilledConditions: allUnfulfilled,
            totalValue: result.targetCompanyTotal,
          );

          _showIssue(
            ReceiptIssueKind.multiNoMatch,
            scan: result,
            chips: _receiptChips(
              result,
              minimumSpend: 0,
              currency: _shownCurrency,
            ),
            extraReasons: _withUnmatchedLines(
              ReceiptIssueKind.multiNoMatch,
              result,
              conditions.map((c) => '${c.title}: ${c.description}').toList(),
            ),
          );
          _resetFormForNextCustomer();
          return;
        }
      }

      final double totalValue = result.targetCompanyTotal;
      // TAG-88: the gate honours the rules' discount tolerance (200 - 5 = 195).
      final double minSpendGate = campaignMinSpendGate(
        _activeEvent!.minimumSpend,
        _activeEvent!.promotionalRules,
      );
      // TAG-163: a resumed receipt is already accepted and saved on the
      // server, so this second read's gates never reject it.
      if (resumeFrom == null &&
          minSpendGate > 0 &&
          totalValue < minSpendGate) {
        if (!mounted) return;
        final activeCountry = ref.read(activeCountryProvider);
        // TAG-299: saved with the country's own symbol whatever the language;
        // only what the rep sees follows the language.
        String belowMinimumText(String currency) =>
            'إجمالي مشتريات منتجات ${_activeEvent!.targetCompany} في الفاتورة ($totalValue $currency) أقل من الحد الأدنى المطلوب لدخول السحب ($minSpendGate $currency).';
        final unfulfilledList = [
          belowMinimumText(activeCountry.currencySymbol),
        ];
        final conditions = [
          ValidationConditionItem(
            title: 'الحد الأدنى لقيمة المشتريات',
            description: belowMinimumText(_shownCurrency),
            icon: Icons.price_check_rounded,
            isMet: false,
            value: '$totalValue / $minSpendGate $_shownCurrency',
          ),
        ];

        if (_tryNearMissRetake(
          result: result,
          reasons: unfulfilledList,
          campaigns: [_activeEvent!],
          allBytesList: allBytesList,
          recordEvent: _activeEvent!,
        )) {
          return;
        }

        // Asynchronously persist rejected transaction to Firestore & Storage for audit
        _recordRejectedReceipt(
          result: result,
          allBytesList: allBytesList,
          activeEvent: _activeEvent!,
          rejectionReason:
              'الحد الأدنى لقيمة المشتريات غير مستوفى ($totalValue / $minSpendGate ${activeCountry.currencySymbol})',
          unfulfilledConditions: unfulfilledList,
          totalValue: totalValue,
        );

        _showIssue(
          ReceiptIssueKind.belowMinimum,
          scan: result,
          minimumSpend: minSpendGate,
          chips: _receiptChips(
            result,
            minimumSpend: minSpendGate,
            currency: _shownCurrency,
          ),
          extraReasons: conditions.map((c) => c.description).toList(),
        );
        return;
      }

      final receiptNumber = result.receiptNumber.trim();

      // Strict Zero-Fallback Rule: If campaign has promotional rules and none are met, reject receipt
      final matchedRulesList = PromotionalRuleMatcher.matchAllWithMultipliers(
        result: result,
        promotionalRules: _activeEvent!.promotionalRules,
        allowCampaignMultipliers: _activeEvent!.allowMultipleChances,
        maxUnitsPerReceipt: _activeEvent!.maxChancesPerReceipt,
        spendLadderMode: _activeEvent!.spendLadderMode,
      );

      if (resumeFrom == null &&
          _activeEvent!.promotionalRules.isNotEmpty &&
          matchedRulesList.isEmpty) {
        if (!mounted) return;
        final unfulfilledPromoList =
            PromotionalRuleMatcher.getUnfulfilledPromotionReasons(
              result: result,
              promotionalRules: _activeEvent!.promotionalRules,
            );

        final conditions = [
          ValidationConditionItem(
            title: 'شروط العروض والمنتجات الترويجية',
            description: unfulfilledPromoList.isNotEmpty
                ? unfulfilledPromoList.join('\n')
                : 'الفاتورة لا تستوفي شروط الكميات المطلوبة لعروض الحملة الحالية.',
            icon: Icons.inventory_2_outlined,
            isMet: false,
          ),
        ];

        if (_tryNearMissRetake(
          result: result,
          reasons: unfulfilledPromoList,
          campaigns: [_activeEvent!],
          allBytesList: allBytesList,
          recordEvent: _activeEvent!,
        )) {
          return;
        }

        // Asynchronously persist rejected transaction to Firestore & Storage for audit
        _recordRejectedReceipt(
          result: result,
          allBytesList: allBytesList,
          activeEvent: _activeEvent!,
          rejectionReason: unfulfilledPromoList.isNotEmpty
              ? unfulfilledPromoList.join(' • ')
              : 'شروط العروض الترويجية غير مستوفاة في الفاتورة',
          unfulfilledConditions: unfulfilledPromoList,
          totalValue: totalValue,
        );

        // Harvest unlisted company products so they immediately appear in "تحديث الأصناف" for review & one-click catalog addition
        if (result.extractedProducts.any((p) => p.isTargetCompany)) {
          if (_canHarvestCatalog) {
            unawaited(
              ref
                  .read(aiProductDiscoveryServiceProvider)
                  .autoHarvestFromReceiptAnalysis(
                    companySlug: _activeEvent!.companySlug,
                    companyName: _activeEvent!.targetCompany,
                    retailChain: result.storeChainDetected,
                    branch: result.branchDetected,
                    receiptNumber: receiptNumber,
                    extractedProducts: result.extractedProducts,
                    receiptAccepted: false,
                  ),
            );
          }
        }

        _showIssue(
          ReceiptIssueKind.promoNotMet,
          scan: result,
          minimumSpend: minSpendGate,
          chips: _receiptChips(
            result,
            minimumSpend: minSpendGate,
            currency: _shownCurrency,
          ),
          extraReasons: _withUnmatchedLines(
            ReceiptIssueKind.promoNotMet,
            result,
            <String>{
              ...unfulfilledPromoList,
              ...conditions.map((c) => c.description),
            }.toList(),
          ),
        );
        _resetFormForNextCustomer();
        return;
      }

      final fixedDocId = ReceiptDeduplicationHelper.getDeterministicDocId(
        campaignId: _activeEvent!.id,
        receiptNumber: receiptNumber,
      );

      // Duplicate detection runs server-side (checkReceiptDuplicate) before this
      // point. Anonymous reps cannot read receipts (firestore.rules), so the
      // receipt is always created at its deterministic ID; if it already exists
      // the create is denied by the rules and handled as a duplicate below.

      // 2.0.147: exact doc-id pre-save check (rcpt_{campaignId}_{receiptNo}).
      // Any existing doc at this id would make the create fail under the rules,
      // so stop here with the existing receipt's time/branch/status.
      ReceiptDuplicateCheckResult? existingExact;
      if (receiptNumber.isNotEmpty && resumeFrom == null) {
        var exact = await ReceiptDeduplicationHelper.checkReceiptDuplicate(
          firestore: firestore,
          receiptNumber: receiptNumber,
          companySlug: _activeEvent!.companySlug,
          campaignId: _activeEvent!.id,
          exactDocId: true,
          paperHints: paperHints,
        );
        // 2.0.149: an existing doc no longer blocks; it is re-uploaded or
        // replaced server-side (replaceReceipt) and its old version archived.
        existingExact = exact.isDuplicate ? exact : null;
        // «Not a duplicate» with no document may also mean no answer came:
        // the first answer stands then.
        ownPrintDocId =
            exact.receiptDocId ?? (exact.isDuplicate ? null : ownPrintDocId);
        if (exact.isDuplicate && exact.locked) {
          if (!mounted) return;
          final counted = await _recountMisread(
            exact,
            result: result,
            photos: allBytesList,
            paperHints: paperHints,
          );
          if (counted == null || !mounted) return;
          exact = counted;
          if (exact.resumable && await _askResumeClaim(exact)) {
            resumeFrom = exact;
            existingExact = null;
          } else {
            if (!exact.resumable) _showAlreadyRedeemed(exact);
            _resetFormForNextCustomer();
            return;
          }
        }
      }

      // TAG-152: the receipt's branch is known now. Check its gift stock
      // before anything is saved or played, so the customer never wins a
      // gift the branch does not hold.
      // TAG-163: a resumed receipt keeps the branch saved on it.
      final ReceiptBranchResolution? savedBranch = resumeFrom == null
          ? null
          : ReceiptBranchResolver.saved(
              resumeFrom.resumeBranchId,
              resumeFrom.resumeBranchName,
            );
      final stockBranch =
          savedBranch ??
          ReceiptBranchResolver.resolve(
            _activeEvent,
            result.branchDetected,
            receiptNumber: result.receiptNumber,
          );
      final String stockBranchKey = stockBranch.name.isNotEmpty
          ? stockBranch.name
          : (stockBranch.id ?? result.branchDetected.trim());
      if (_activeEvent != null) {
        final stocked = await _withStockOf(_activeEvent!, stockBranchKey);
        if (!mounted) return;
        _activeEvent = stocked;
      }
      // TAG-183: on a wheel the receipt draws from its own rules' gifts only.
      final wheelChances = wheelChancesByRule(_activeEvent, matchedRulesList);
      final int? branchUnitsLeft = BranchStockGate.remainingFor(
        _activeEvent,
        stockBranchKey,
        wheelChances,
      );
      if (BranchStockGate.blocksBranch(
        _activeEvent,
        stockBranchKey,
        wheelChances,
      )) {
        _showNoStock(
          scan: result,
          branch: stockBranchKey,
          offerOnly: BranchStockGate.onlyOfferIsOut(
            _activeEvent,
            stockBranchKey,
            wheelChances,
          ),
        );
        return;
      }

      // 2. Upload image to Firebase Storage named by Receipt Number and Campaign ID
      setState(() {
        _setScanStep(RepScanStep.savePhoto);
      });

      final cleanReceiptNumber =
          (receiptNumber.isNotEmpty
                  ? receiptNumber
                  : "INV_${DateTime.now().millisecondsSinceEpoch}")
              .replaceAll(RegExp(r'[/\\?%*:|"<>]'), '_');

      run.step = ReceiptSaveStep.storage;
      final photos = resumeFrom == null
          ? await _uploadReceiptPhotos(
              photos: allBytesList,
              event: _activeEvent!,
              folder: _activeEvent!.id,
              receiptNumber: receiptNumber,
              cleanReceiptNumber: cleanReceiptNumber,
              totalValue: totalValue,
              extraMetadata: {'campaignId': _activeEvent!.id},
            )
          // TAG-163: a resumed receipt already has its image; nothing to upload.
          : ReceiptPhotoUpload.none();

      // 3. Store transaction in Firestore with Duration & KPI metrics (Upsert)
      setState(() {
        _setScanStep(RepScanStep.gift);
      });

      // For rule campaigns chances == capped gift units (highest value first).
      final int ruleUnits = matchedRulesList.fold<int>(
        0,
        (acc, r) => acc + PromotionalRuleMatcher.matchedRuleUnits(r),
      );
      final int earnedChances = _settleChances(
        _activeEvent!,
        ruleUnits > 0
            ? ruleUnits
            : (result.chancesEarned > 0 ? result.chancesEarned : 1),
      );
      // TAG-152: chances never exceed the gift units the branch still holds.
      final ChanceCap stockCap = BranchStockGate.capChances(
        earnedChances,
        branchUnitsLeft,
      );
      final int calculatedChances = stockCap.granted;
      final DocumentReference<Map<String, dynamic>> transactionRef = firestore
          .collection('receipts_transactions')
          .doc(resumeFrom?.resumeReceiptId ?? ownPrintDocId ?? fixedDocId);

      final Map<String, dynamic> transactionData = {
        'app_version': AppVersionConfig.appVersion,
        if (RepDeviceId.value.isNotEmpty) 'rep_device_id': RepDeviceId.value,
        if (_opened != null) 'capture_id': _opened!.captureId,
        ..._consentField,
        ...acceptedReceiptCore(
          result: result,
          campaignId: _activeEvent!.id,
          companySlug: _activeEvent!.companySlug,
          targetCompany: _activeEvent!.targetCompany,
          retailChainName: _activeEvent!.retailChainName,
          chancesEarned: calculatedChances,
          allowMultipleChances: _activeEvent!.allowMultipleChances,
          submittedByUid: ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
          spendLadderMode: _activeEvent!.spendLadderMode,
          promotionalRules: _activeEvent!.promotionalRules,
          branchFields: ReceiptBranchResolver.firestoreFields(
            _activeEvent ?? widget.event,
            detectedName: result.branchDetected,
            receiptNumber: result.receiptNumber,
          ),
        ),
        if (_lastBranchLoad.isNotEmpty) 'branch_load': _lastBranchLoad,
        if (_lastCatalogLoad.isNotEmpty) 'catalog_load': _catalogLoadLog,
        if (_lastPriceCheck.isNotEmpty) 'price_check': _lastPriceCheck,
        if (_lastSecondRead.isNotEmpty) 'second_read': _lastSecondRead,
        if (_lastNearMiss.isNotEmpty) 'near_miss': _lastNearMiss,
        ...photos.receiptFields,
        'parts_count': allBytesList.length,
        if (stockCap.cancelled > 0)
          'chances_cancelled_no_stock': stockCap.cancelled,
        'customerPhone': _customerPhoneController.text.toEnglishDigits().trim(),
        'customerName': _customerNameController.text.trim(),
      };

      transactionData['timestamp'] = FieldValue.serverTimestamp();
      transactionData['game_played'] = false;
      transactionData['prize_won'] = null;
      String? replaceMode;
      if (existingExact != null) {
        run.step = ReceiptSaveStep.replace;
        replaceMode = await ReceiptDeduplicationHelper.replaceReceipt(
          campaignId: _activeEvent!.id,
          receiptNumber: receiptNumber,
          receipt: transactionData,
        );
        if (!mounted) return;
        if (replaceMode == 'locked') {
          _showAlreadyRedeemed(existingExact);
          _resetFormForNextCustomer();
          return;
        }
        if (replaceMode == null) {
          _showAlreadyUploaded(existingExact);
          _resetFormForNextCustomer();
          return;
        }
        if (replaceMode == 'replace') {
          // Approved receipt: scan replaced, prize/claim/WhatsApp untouched.
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                _isAr
                    ? 'تم استبدال الفاتورة رقم ($receiptNumber) المعتمدة بالنسخة الجديدة. الهدية المصروفة لم تتغير.'
                    : 'Approved receipt $receiptNumber was replaced with the new copy. The prize is unchanged.',
              ),
              duration: const Duration(seconds: 6),
            ),
          );
          _resetFormForNextCustomer();
          return;
        }
      }
      try {
        run.step = ReceiptSaveStep.save;
        if (replaceMode != 'reupload' && resumeFrom == null) {
          // TAG-163: a write with no reply never hangs the rep forever.
          await photos
              .saveReceipt(transactionRef, transactionData)
              .timeout(const Duration(seconds: 30));
        } else if (replaceMode == 'reupload') {
          await _savePendingPhotos(photos, transactionRef, receiptNumber);
        }
        run.step = ReceiptSaveStep.after;
        _logScanTime('saved');
      } catch (e) {
        final ackLost = ReceiptDeduplicationHelper.isSaveAckLost(e);
        final denied = e is FirebaseException &&
            (ReceiptDeduplicationHelper.isDuplicateWriteDenied(e) ||
                receiptErrorCode(e) == 'unauthenticated');
        if (!ackLost && !denied) rethrow;
        debugPrint('Receipt save error, checking the server: $e');
        // TAG-163: the write may have reached the server with its reply
        // lost (or a resend was denied because the first one landed).
        // If this rep's own receipt is there, go on to the game.
        final own = await _confirmOwnSavedReceipt(
          receiptNumber,
          paperHints,
        );
        unawaited(
          reportReceiptSaveFailure(
            step: 'save_confirm:${own != null ? 'found' : 'missing'}',
            code: repErrorCode(e),
            error: '$e',
            uid: ref.read(firebaseAuthProvider).currentUser?.uid,
            receiptNumber: receiptNumber,
            campaignId: _activeEvent?.id,
            companySlug: _activeEvent?.companySlug,
          ),
        );
        if (!mounted) return;
        if (own != null) {
          resumeFrom = own;
          run.step = ReceiptSaveStep.after;
        } else if (denied) {
          await _handleSaveDenied(
            e,
            transactionData,
            receiptNumber,
            paperHints,
          );
          return;
        } else {
          rethrow;
        }
      }

      // Harvest discovered products asynchronously for the AI Product Discovery Hub
      // (not for a resumed receipt: it was harvested when it was saved).
      if (_canHarvestCatalog && resumeFrom == null) {
        unawaited(
          ref
              .read(aiProductDiscoveryServiceProvider)
              .autoHarvestFromReceiptAnalysis(
                companySlug: _activeEvent!.companySlug,
                companyName: _activeEvent!.targetCompany,
                retailChain: result.storeChainDetected,
                branch: result.branchDetected,
                receiptNumber: receiptNumber,
                extractedProducts: result.extractedProducts,
              ),
        );
      }

      // Live Ingest into Cross-Chain Price Intelligence & Competitor Threat Catalog (0ms dynamic radar update)
      if (_canHarvestCatalog && resumeFrom == null) {
        unawaited(
          ref
              .read(chainProductsIntelligenceServiceProvider)
              .ingestReceiptLive(receiptData: transactionData),
        );
      }

      if (!mounted) return;

      await _openGame(
        result: result,
        matchedRulesList: matchedRulesList,
        resumeFrom: resumeFrom,
        savedBranch: savedBranch,
        branchUnitsLeft: branchUnitsLeft,
        receiptNumber: receiptNumber,
        totalValue: totalValue,
        transactionId: transactionRef.id,
      );
    } catch (e, stack) {
      debugPrint('Receipt processing error: $e\n$stack');
      if (mounted) {
        // 2.0.148: one silent retry after restoring the anonymous session.
        if (!isSessionRetry &&
            isRepSessionError(e) &&
            _receiptImages.isNotEmpty) {
          // TAG-231: a callable refused as unauthenticated may lack the
          // device-check token, which a new login session does not bring.
          final code = repErrorCode(e);
          final deviceProblem = code == 'unauthenticated'
              ? await _checkDevice(forceRefresh: true)
              : null;
          if (!mounted) return;
          // 2.0.155: log the first failure too (the retry may hide it).
          unawaited(
            reportReceiptSaveFailure(
              step: 'first_try:${run.step}',
              code: [code, ?deviceProblem?.logCode].join(' '),
              error:
                  '$e | ${stack.toString().split('\n').take(8).join(' <- ')}',
              uid: ref.read(firebaseAuthProvider).currentUser?.uid,
              receiptNumber: run.receiptNumber,
              campaignId: _activeEvent?.id,
              companySlug: _activeEvent?.companySlug,
            ),
          );
          await _restoreRepSession(forceRefresh: true);
          _pendingSessionRetry = true;
          return;
        }
        final kind = classifyReceiptException(e);
        final lostNet =
            kind == ReceiptIssueKind.network ||
            kind == ReceiptIssueKind.timeout;
        if (_queue != null &&
            lostNet &&
            _stepsBeforeSaving.contains(run.step)) {
          if (await _keepInstead() || !mounted) return;
        }
        if (kind == ReceiptIssueKind.permission &&
            isDeviceCheckRejection(
              code: repErrorCode(e),
              currentUid: ref.read(firebaseAuthProvider).currentUser?.uid,
              afterSessionRefresh: isSessionRetry,
            )) {
          _showDeviceCheckIssue(run, code: repErrorCode(e), error: '$e');
          return;
        }
        if (kind == ReceiptIssueKind.permission) {
          final f = diagnoseReceiptSaveFailure(
            error: e,
            currentUid: ref.read(firebaseAuthProvider).currentUser?.uid,
          );
          _showSaveFailure(
            f,
            rawError: e,
            stack: stack,
            onPrimary: _receiptImages.isNotEmpty
                ? _submitAndValidateReceipt
                : null,
          );
          return;
        }
        _showIssue(
          kind,
          errorCode: repErrorCode(e),
          onPrimary: _receiptImages.isNotEmpty
              ? _submitAndValidateReceipt
              : null,
          onKeep: lostNet ? _offerToKeep(run) : null,
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAiLoading = false;
          _askLeaveScan = false;
          _aiPhase = 0;
          _aiPhaseText = '';
        });
      }
    }
  }

  /// The receipt is saved: its game, on the chances it won. False when no
  /// game opened.
  Future<bool> _openGame({
    required AiReceiptAnalysisResult result,
    required List<MatchedPromotionalRuleResult> matchedRulesList,
    required ReceiptDuplicateCheckResult? resumeFrom,
    required ReceiptBranchResolution? savedBranch,
    required int? branchUnitsLeft,
    required String receiptNumber,
    required double totalValue,
    required String transactionId,
  }) async {
    // Reset image preview immediately
    setState(() {
      _receiptImages.clear();
      _receiptImageBytes.clear();
      _clearReceiptPrep();
      _selectedPreviewIndex = 0;
    });

    // Route customer to prize game based on event settings or total purchase value
    final currentEvent = _activeEvent ?? widget.event;
    final currentEventId = currentEvent?.id ?? '';
    // Smart branch ID resolution (AIR-80 & Rule 8). No first-branch guess.
    final branchResolution =
        savedBranch ??
        ReceiptBranchResolver.resolve(
          currentEvent,
          result.branchDetected,
          receiptNumber: result.receiptNumber,
        );
    final String? resolvedBranchId = branchResolution.id;
    final String resolvedCanonicalBranchName = branchResolution.name;

    // TAG-198: the receipt is saved; one place before every game.
    await _noticeOtherBranch([branchResolution]);
    if (!mounted) return false;

    final branchIdentifier =
        (resolvedCanonicalBranchName.isNotEmpty
            ? resolvedCanonicalBranchName
            : resolvedBranchId) ??
        result.branchDetected.trim();
    final prizeNames =
        currentEvent?.availablePrizeNamesForBranch(branchIdentifier) ??
        <String>[];

    // Composite promotional bundle from matched rules evaluated earlier
    final compositeBundle = CompositePromotionalBundle.fromMatchedRules(
      matchedRulesList,
      fallbackTitle: result.matchedRewardValue.trim().isNotEmpty
          ? result.matchedRewardValue.trim()
          : (prizeNames.isNotEmpty ? prizeNames.first : 'هدية ترويجية مميزة'),
    );
    // Composite bundle chances govern (AIR-83)
    final int bundleChances = _settleChances(
      _activeEvent!,
      compositeBundle.matchedRules.isNotEmpty
          ? compositeBundle.totalChances
          : (result.chancesEarned > 0 ? result.chancesEarned : 1),
    );
    // TAG-152: same stock cap as the saved chances; tell the rep what was
    // cancelled because the branch has no more gifts.
    // TAG-163: a resumed receipt plays the chances saved on it (the
    // server checks them again on every claim).
    final ChanceCap playCap = BranchStockGate.capChances(
      resumeFrom?.resumeChances ?? bundleChances,
      branchUnitsLeft,
    );
    // TAG-211: gifts already given count as played rounds, so the game opens
    // on the next one and the server never repeats an earlier gift.
    if (_opened != null &&
        !await _askOpenedPlay(
          receiptId: transactionId,
          chances: playCap.granted,
          branch: branchResolution.name,
        )) {
      return false;
    }
    if (!mounted) return false;
    final giftsWon = resumeFrom?.resumeGiftsWon ?? const <String>[];
    final int totalChances = giftsWon.length + playCap.granted;
    if (playCap.cancelled > 0) {
      // TAG-186: a dialog before the game, not a SnackBar over its button.
      // The receipt is saved, so the game opens however this closes.
      await showChancesCancelledDialog(
        context,
        strings: AppStrings.fromLocale(
          ref.read(localeProvider).languageCode,
        ),
        cap: playCap,
      );
      if (!mounted) return false;
    }

    final ruleLevelGame =
        (compositeBundle.resolvedGameType != null &&
            compositeBundle.resolvedGameType!.trim().isNotEmpty)
        ? compositeBundle.resolvedGameType!.trim()
        : null;
    final gameType =
        ruleLevelGame ??
        currentEvent?.gameType ??
        (totalValue >= 500 ? 'scratchCard' : 'spinTheWheel');
    // Wheel, scratch, and direct gift do not name a consuming round.
    // A consuming campaign is sent to the round gift screen instead.
    final bool consumingLadder =
        (currentEvent?.spendLadderMode ?? 'exclusive') == 'consuming';

    if (!consumingLadder &&
        (gameType == 'directGift' || gameType == 'direct_gift')) {
      final designatedPrizeObj =
          (currentEvent?.availablePrizes.isNotEmpty ?? false)
          ? currentEvent!.availablePrizes.first
          : ((currentEvent?.stockGifts.isNotEmpty ?? false)
                ? currentEvent!.stockGifts.first
                : null);

      String designatedPrize;
      List<LinkedGiftAllocation> resolvedLinkedGifts = [];
      double? resolvedUnitValue;
      bool resolvedIsVoucher = false;

      if (matchedRulesList.isNotEmpty) {
        resolvedLinkedGifts = compositeBundle.combinedLinkedGifts;
        designatedPrize = compositeBundle.compositePrizeTitle;

        resolvedIsVoucher =
            compositeBundle.totalVoucherValue > 0 ||
            resolvedLinkedGifts.any((g) => g.isVoucher) ||
            designatedPrize.contains('فواتشر') ||
            designatedPrize.toLowerCase().contains('voucher') ||
            designatedPrize.contains('قسيمة');

        resolvedUnitValue = resolvedIsVoucher
            ? (compositeBundle.totalVoucherValue > 0
                  ? compositeBundle.totalVoucherValue
                  : designatedPrizeObj?.unitValue)
            : 0.0;
      } else if (result.matchedRewardValue.trim().isNotEmpty) {
        designatedPrize = result.matchedRewardValue.trim();
        resolvedIsVoucher =
            result.matchedRewardType == 'voucher' ||
            result.matchedRewardAmount > 0 ||
            designatedPrize.contains('فواتشر') ||
            designatedPrize.contains('قسيمة');
        resolvedUnitValue = resolvedIsVoucher
            ? (result.matchedRewardAmount > 0
                  ? result.matchedRewardAmount
                  : designatedPrizeObj?.unitValue)
            : 0.0;
      } else {
        designatedPrize =
            designatedPrizeObj?.name ??
            (prizeNames.isNotEmpty ? prizeNames.first : '');
        resolvedUnitValue = designatedPrizeObj?.unitValue;
        resolvedIsVoucher = designatedPrizeObj?.isVoucher ?? false;
      }

      // Self-heal ONLY if empty or raw doc id or generic placeholder
      if (designatedPrize.isEmpty ||
          designatedPrize == 'هدية فورية مميزة' ||
          designatedPrize == 'هدية ترويجية مميزة' ||
          RegExp(r'^[a-zA-Z0-9_-]{15,35}$').hasMatch(designatedPrize)) {
        if (resolvedLinkedGifts.isNotEmpty) {
          designatedPrize = resolvedLinkedGifts
              .map(
                (g) => g.quantity > 1
                    ? '${g.quantity} × ${g.giftName}'
                    : g.giftName,
              )
              .join(' + ');
          resolvedIsVoucher = resolvedLinkedGifts.any((g) => g.isVoucher);
          resolvedUnitValue = resolvedIsVoucher
              ? resolvedLinkedGifts.fold<double>(
                  0.0,
                  (acc, g) => acc + g.totalMonetaryValue,
                )
              : 0.0;
        } else if (resolvedIsVoucher ||
            (resolvedUnitValue != null && resolvedUnitValue > 0)) {
          final val = (resolvedUnitValue != null && resolvedUnitValue > 0)
              ? (resolvedUnitValue == resolvedUnitValue.roundToDouble()
                    ? resolvedUnitValue.toInt()
                    : resolvedUnitValue)
              : 50;
          designatedPrize = 'فواتشر بقيمة $val جنيه';
          resolvedIsVoucher = true;
          resolvedUnitValue ??= 50.0;
        } else {
          designatedPrize = 'هدية فورية معتمدة';
          resolvedIsVoucher = false;
          resolvedUnitValue = 0.0;
        }
      }

      final promoQuantity = resolvedLinkedGifts.isNotEmpty
          ? 1
          : ((currentEvent?.allowMultipleChances ?? false)
                ? totalChances
                : 1);
      final enteredPhone = _customerPhoneController.text
          .toEnglishDigits()
          .trim();
      final enteredName = _customerNameController.text.trim();
      final isWaEnabled =
          currentEvent?.enableWhatsAppWinnerNotification ?? true;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => DirectGiftClaimScreen(
            transactionId: transactionId,
            eventId: currentEventId,
            prizeName: designatedPrize,
            quantity: promoQuantity,
            branchId: resolvedBranchId,
            unitValue: resolvedUnitValue,
            isVoucher: resolvedIsVoucher,
            linkedGifts: resolvedLinkedGifts,
            rewardChoiceGroups: compositeBundle.rewardChoiceGroups,
            baseLinkedGifts: compositeBundle.baseLinkedGifts,
            requireVoucherSerials:
                currentEvent?.requireVoucherSerials ?? false,
            voucherSerialMode: currentEvent?.voucherSerialMode,
            customerPhone: enteredPhone,
            customerName: enteredName,
            retailChainName:
                currentEvent?.retailChainName ?? result.storeChainDetected,
            branchName: resolvedCanonicalBranchName.isNotEmpty
                ? resolvedCanonicalBranchName
                : result.branchDetected,
            companyName: currentEvent?.targetCompany ?? '',
            receiptNumber: receiptNumber,
            companySlug: currentEvent?.companySlug,
            enableWhatsAppWinnerNotification: isWaEnabled,
          ),
        ),
      );
      _resetFormForNextCustomer();
    } else if (consumingLadder || gameType == 'chooseGift') {
      final enteredPhone = _customerPhoneController.text
          .toEnglishDigits()
          .trim();
      final enteredName = _customerNameController.text.trim();
      final isWaEnabled =
          currentEvent?.enableWhatsAppWinnerNotification ?? true;
      final candidateGifts = compositeBundle.candidateGiftNames.isNotEmpty
          ? compositeBundle.candidateGiftNames
          : prizeNames;
      final awardRounds = compositeBundle.awardRounds;
      if (consumingLadder && awardRounds.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(PromotionalRuleMatcher.missingSpendRulesMessage),
            ),
          );
        }
        _resetFormForNextCustomer();
      } else
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => ChooseGiftScreen(
              transactionId: transactionId,
              eventId: currentEventId,
              companySlug: currentEvent?.companySlug ?? '',
              prizes: awardRounds.isNotEmpty
                  ? awardRounds.first.prizeNames
                  : (candidateGifts.isNotEmpty ? candidateGifts : prizeNames),
              roundPrizeNames: [
                for (final round in awardRounds) round.prizeNames,
              ],
              roundGiftIds: [for (final round in awardRounds) round.giftIds],
              roundUnitValues: [
                for (final round in awardRounds) round.unitValues,
              ],
              roundRuleIds: [for (final round in awardRounds) round.ruleId],
              roundTierMinSpends: [
                for (final round in awardRounds) round.tierMinSpend,
              ],
              totalChances: awardRounds.isNotEmpty
                  ? awardRounds.length
                  : totalChances,
              branchId: resolvedBranchId,
              customerPhone: enteredPhone,
              customerName: enteredName,
              enableWhatsAppWinnerNotification: isWaEnabled,
              stockRows: currentEvent?.stockGifts ?? const [],
            ),
          ),
        );
      _resetFormForNextCustomer();
    } else if (!consumingLadder &&
        (gameType == 'scratch' ||
            gameType == 'scratchCard' ||
            (gameType.isEmpty && totalValue >= 500))) {
      final enteredPhone = _customerPhoneController.text
          .toEnglishDigits()
          .trim();
      final enteredName = _customerNameController.text.trim();
      final isWaEnabled =
          currentEvent?.enableWhatsAppWinnerNotification ?? true;
      final candidateGifts = compositeBundle.candidateGiftNames.isNotEmpty
          ? compositeBundle.candidateGiftNames
          : prizeNames;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => ScratchCardScreen(
            transactionId: transactionId,
            eventId: currentEventId,
            prizes: candidateGifts.isNotEmpty ? candidateGifts : prizeNames,
            totalChances: totalChances,
            wonPrizes: giftsWon,
            branchId: resolvedBranchId,
            customerPhone: enteredPhone,
            customerName: enteredName,
            enableWhatsAppWinnerNotification: isWaEnabled,
            stockRows: currentEvent?.stockGifts ?? const [],
          ),
        ),
      );
      _resetFormForNextCustomer();
    } else if (!consumingLadder) {
      final enteredPhone = _customerPhoneController.text
          .toEnglishDigits()
          .trim();
      final enteredName = _customerNameController.text.trim();
      final isWaEnabled =
          currentEvent?.enableWhatsAppWinnerNotification ?? true;
      final candidateGifts = compositeBundle.candidateGiftNames.isNotEmpty
          ? compositeBundle.candidateGiftNames
          : prizeNames;
      final branchFilteredPrizes =
          (currentEvent != null && currentEvent.tracksStock)
          ? currentEvent.filterGiftsByBranchStock(
              candidateGifts: candidateGifts,
              branch: branchIdentifier,
              appliedRules: [
                for (final m in compositeBundle.matchedRules) m.rule,
              ],
            )
          : candidateGifts;
      final finalWheelPrizes = branchFilteredPrizes;

      if (finalWheelPrizes.isEmpty &&
          (currentEvent?.tracksStock ?? false)) {
        final branchDisplay = resolvedCanonicalBranchName.isNotEmpty
            ? resolvedCanonicalBranchName
            : result.branchDetected;
        // TAG-191: say which gifts ran out, the offer's or the branch's.
        final offerOnly =
            branchIdentifier.trim().isNotEmpty &&
            (currentEvent?.remainingUnitsForBranch(branchIdentifier) ?? 0) > 0;
        final strings = _strings;
        if (mounted) {
          await showDialog(
            context: context,
            barrierDismissible: false,
            builder: (ctx) => AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Row(
                children: [
                  Icon(
                    Icons.inventory_2_outlined,
                    color: Theme.of(ctx).colorScheme.error,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      offerOnly
                          ? strings.repOfferNoStockTitle
                          : strings.repBranchNoStockTitle,
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                ],
              ),
              content: Text(
                '${strings.repReceiptAcceptedNoGift}\n'
                '${offerOnly ? strings.repOfferNoStock(branchDisplay) : strings.repBranchNoStock(branchDisplay)}',
                style: GoogleFonts.cairo(fontSize: 14),
              ),
              actions: [
                FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    strings.repChancesCancelledOk,
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          );
        }
        _resetFormForNextCustomer();
        return false;
      }

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => SpinTheWheelScreen(
            transactionId: transactionId,
            eventId: currentEventId,
            prizes: finalWheelPrizes,
            totalChances: totalChances,
            wonPrizes: giftsWon,
            branchId: resolvedBranchId ?? branchIdentifier,
            branchName: resolvedCanonicalBranchName.isNotEmpty
                ? resolvedCanonicalBranchName
                : result.branchDetected,
            customerPhone: enteredPhone,
            customerName: enteredName,
            enableWhatsAppWinnerNotification: isWaEnabled,
            stockRows: currentEvent?.stockGifts ?? const [],
            brandColor: currentEvent?.brandColor ?? '',
            wheelLogoUrls: currentEvent?.wheelLogoUrls ?? const [],
            appliedRules: [
              for (final m in compositeBundle.matchedRules) m.rule,
            ],
          ),
        ),
      );
      _resetFormForNextCustomer();
    }
    return true;
  }

  bool get _isAr => ref.read(localeProvider).languageCode == 'ar';

  /// The currency as the rep reads it: «ج.م» in Arabic, EGP otherwise.
  String get _shownCurrency => ref
      .read(activeCountryProvider)
      .currencySymbolFor(ref.read(localeProvider).languageCode);

  void _clearPhotosForRetake() {
    if (!mounted) return;
    setState(() {
      _receiptImages.clear();
      _receiptImageBytes.clear();
      _clearReceiptPrep();
      _selectedPreviewIndex = 0;
    });
  }

  AppStrings get _strings =>
      AppStrings.fromLocale(ref.read(localeProvider).languageCode);

  /// TAG-152 / TAG-191: [offerOnly] when only this receipt's gifts ran out.
  void _showNoStock({
    String branch = '',
    bool offerOnly = false,
    AiReceiptAnalysisResult? scan,
  }) => _showIssue(
    ReceiptIssueKind.branchNoStock,
    scan: scan,
    title: offerOnly
        ? _strings.repOfferNoStockTitle
        : _strings.repBranchNoStockTitle,
    subtitle: offerOnly
        ? _strings.repOfferNoStock(branch)
        : _strings.repBranchNoStock(branch),
  );

  void _showIssue(
    ReceiptIssueKind kind, {
    List<ReceiptCheckChip> chips = const [],
    List<ReceiptIssueDetail> details = const [],
    List<String> extraReasons = const [],
    String? title,
    String? subtitle,
    String? errorCode,
    VoidCallback? onPrimary,
    VoidCallback? onKeep,
    // TAG-168: a refused scan and its spend threshold, for the items that
    // were not counted. TAG-255: also its number and branch.
    AiReceiptAnalysisResult? scan,
    double minimumSpend = 0,
  }) {
    if (!mounted) return;
    final spec = receiptIssueSpecs[kind]!;
    if (onKeep != null) {
      subtitle =
          '${subtitle ?? (_isAr ? spec.hintAr : spec.hintEn)}\n${_strings.repKeepHint}';
    }
    // TAG-231: scanning again on the same page cannot help here.
    if (spec.action == ReceiptIssueAction.reloadPage) {
      onPrimary = _reloadForDeviceCheck;
      if (_deviceCheckReload.reloadedRecently) {
        subtitle = deviceCheckRepeatedHint(isArabic: _isAr);
      }
    }
    final opened = _opened;
    final queue = _queue;
    if (opened != null && queue != null) {
      onPrimary = switch (spec.action) {
        ReceiptIssueAction.retake => () => unawaited(
          queue.photographAgain(context, opened.captureId),
        ),
        ReceiptIssueAction.tryAgain => () => unawaited(
          queue.reopen(context, opened.captureId),
        ),
        _ => null,
      };
      final outcome = _openedOutcomeOf(kind);
      if (outcome != null) {
        unawaited(
          _reportOpened(
            RepOpenedResult(
              outcome,
              reason: title ?? (_isAr ? spec.titleAr : spec.titleEn),
              counted: scan == null
                  ? null
                  : eligibleSpendAmountForCampaigns(
                          products: scan.extractedProducts,
                          ruleGroups: _lastScanRuleGroups,
                        ) ??
                        scan.targetCompanyTotal,
              required: minimumSpend > 0 ? minimumSpend : null,
              branch: scan?.branchDetected,
            ),
          ),
        );
      }
    }
    final currency = _shownCurrency;
    final uncounted = scan != null && _showsUncountedItems(kind)
        ? UncountedItems.of(
            products: scan.extractedProducts,
            ruleGroups: _lastScanRuleGroups,
            catalogFailed: _lastCatalogFailed,
          )
        : null;
    showReceiptIssueDialog(
      context: context,
      kind: kind,
      isArabic: _isAr,
      chips: chips,
      // TAG-255: which receipt this is, unless the caller has its own rows.
      details: details.isEmpty && scan != null
          ? scannedReceiptDetails(
              scan,
              event: _activeEvent ?? widget.event,
              isAr: _isAr,
            )
          : details,
      extraReasons: extraReasons.where((r) => r.trim().isNotEmpty).toList(),
      uncounted: uncounted,
      currency: currency,
      titleOverride: title,
      subtitleOverride:
          subtitle ??
          eligibleShortfallHint(
            kind: kind,
            uncounted: uncounted,
            eligible: scan == null
                ? null
                : eligibleSpendAmountForCampaigns(
                    products: scan.extractedProducts,
                    ruleGroups: _lastScanRuleGroups,
                  ),
            minimumSpend: minimumSpend,
            isArabic: _isAr,
            currency: currency,
          ),
      errorCode: errorCode,
      onPrimary:
          onPrimary ??
          (spec.action == ReceiptIssueAction.retake
              ? _clearPhotosForRetake
              : null),
      onKeep: onKeep,
    );
  }

  String _fmtIso(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (d == null) return iso ?? '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}  ${two(d.hour)}:${two(d.minute)}';
  }

  int _settleChances(EventModel event, int chances) => settleCampaignChances(
    chances,
    allowMultipleChances: event.allowMultipleChances,
    maxChancesPerReceipt: event.maxChancesPerReceipt,
    exclusiveLadder:
        PromotionalRuleMatcher.hasExclusiveSpendLadder(
          event.promotionalRules,
        ) &&
        event.spendLadderMode != 'consuming',
  );

  /// TAG-227: this device's own receipt was saved with fewer chances than the
  /// new photo earns (the first one was misread). Uploads the new photo as the
  /// evidence and asks the server to count again. Returns [dup], resumable when
  /// the server opened more chances, or null when there was no answer and the
  /// rep was told to try again.
  Future<ReceiptDuplicateCheckResult?> _recountMisread(
    ReceiptDuplicateCheckResult dup, {
    required AiReceiptAnalysisResult result,
    required List<Uint8List> photos,
    required Map<String, Object?> paperHints,
  }) async {
    final event = _activeEvent;
    if (event == null || dup.recountFrom <= 0) return dup;
    final chances = _settleChances(
      event,
      PromotionalRuleMatcher.matchAllWithMultipliers(
        result: result,
        promotionalRules: event.promotionalRules,
        allowCampaignMultipliers: event.allowMultipleChances,
        maxUnitsPerReceipt: event.maxChancesPerReceipt,
        spendLadderMode: event.spendLadderMode,
      ).fold(0, (acc, r) => acc + PromotionalRuleMatcher.matchedRuleUnits(r)),
    );
    if (chances <= dup.recountFrom) return dup;
    try {
      final receiptNumber = result.receiptNumber.trim();
      final uploaded = await _uploadReceiptPhotos(
        photos: photos,
        event: event,
        folder: event.id,
        receiptNumber: receiptNumber,
        cleanReceiptNumber: receiptNumber.replaceAll(
          RegExp(r'[/\\?%*:|"<>]'),
          '_',
        ),
        totalValue: result.targetCompanyTotal,
        extraMetadata: {'campaignId': event.id},
      );
      if (uploaded.failed.any((p) => p.stage == 'put')) {
        throw TimeoutException('recount photo not uploaded');
      }
      final resume = await ReceiptDeduplicationHelper.recountReceipt(
        campaignId: event.id,
        receiptNumber: receiptNumber,
        result: result,
        chances: chances,
        photoPaths: uploaded.paths,
        paperHints: paperHints,
      );
      return resume == null ? dup : dup.resumedBy(resume);
    } catch (e) {
      debugPrint('Receipt recount got no answer: $e');
      _showIssue(ReceiptIssueKind.network, errorCode: repErrorCode(e));
      return null;
    }
  }

  /// TAG-163: ask the rep to go on to the game for their own saved,
  /// never-played receipt. True when they tap «كمّل اللعب»; the form is kept
  /// until they choose. TAG-211: or for the chances left on a receipt that
  /// was played in part.
  Future<bool> _askResumeClaim(ReceiptDuplicateCheckResult dup) async {
    if (!mounted) return false;
    // TAG-271: a kept receipt is asked about once, on its own page.
    if (_opened != null) return true;
    final partial = dup.resumeGiftsWon.isNotEmpty;
    // TAG-278: the rep app shows the chances as a card instead of two lines.
    final chancesCard = partial && widget.appHost != null;
    var go = false;
    await showReceiptIssueDialog(
      context: context,
      kind: partial
          ? ReceiptIssueKind.resumePartial
          : ReceiptIssueKind.resumeClaim,
      isArabic: _isAr,
      details: [
        if (dup.receiptNumber.isNotEmpty)
          ReceiptIssueDetail(
            Icons.tag_rounded,
            'رقم الفاتورة',
            'Receipt no.',
            dup.receiptNumber,
          ),
        if (!chancesCard)
        ReceiptIssueDetail(
          Icons.casino_rounded,
          partial ? 'الفرص الباقية' : 'الفرص',
          partial ? 'Chances left' : 'Chances',
          '${dup.resumeChances}',
        ),
        if (partial && !chancesCard)
          ReceiptIssueDetail(
            Icons.card_giftcard_rounded,
            'كسبت قبل كده',
            'Already won',
            dup.resumeGiftsWon.join(' + '),
          ),
        if ((dup.resumePhoneTail ?? '').isNotEmpty)
          ReceiptIssueDetail(
            Icons.phone_rounded,
            'آخر أرقام تليفون العميل',
            'Customer phone ends with',
            dup.resumePhoneTail!,
          ),
        if ((dup.resumeBranchName ?? '').isNotEmpty)
          ReceiptIssueDetail(
            Icons.storefront_rounded,
            'الفرع',
            'Branch',
            dup.resumeBranchName!,
          ),
      ],
      chances: chancesCard
          ? (won: dup.resumeGiftsWon, left: dup.resumeChances, strings: _strings)
          : null,
      onPrimary: () => go = true,
    );
    return go && mounted;
  }

  /// TAG-163: after a save error that may hide a write that reached the
  /// server, look for this rep's own saved receipt (server check; anonymous
  /// reps can't read a missing doc). Up to 3 tries over about 20s; any
  /// error counts as "not visible yet".
  Future<ReceiptDuplicateCheckResult?> _confirmOwnSavedReceipt(
    String receiptNumber,
    Map<String, Object?> paperHints,
  ) async {
    final ev = _activeEvent;
    if (ev == null || receiptNumber.trim().isEmpty) return null;
    for (var i = 0; i < 3; i++) {
      if (i > 0) await Future<void>.delayed(Duration(seconds: 4 * i));
      if (!mounted) return null;
      try {
        final dup = await ReceiptDeduplicationHelper.checkReceiptDuplicate(
          firestore: ref.read(firestoreProvider),
          receiptNumber: receiptNumber,
          companySlug: ev.companySlug,
          campaignId: ev.id,
          exactDocId: true,
          rethrowErrors: true,
          paperHints: paperHints,
        );
        // TAG-211: a save that just landed was never played.
        if (dup.resumable && dup.resumeGiftsWon.isEmpty) return dup;
        // There, but not this rep's unplayed receipt: nothing to resume.
        if (dup.isDuplicate) return null;
      } catch (e) {
        debugPrint('Save confirm try ${i + 1} failed: $e');
      }
    }
    return null;
  }

  /// 2.0.147: classify a denied receipt create into an exact reason.
  Future<void> _handleSaveDenied(
    Object error,
    Map<String, dynamic> data,
    String receiptNumber,
    Map<String, Object?> paperHints,
  ) async {
    final firestore = ref.read(firestoreProvider);
    final ev = _activeEvent!;
    final dup = await ReceiptDeduplicationHelper.checkReceiptDuplicate(
      firestore: firestore,
      receiptNumber: receiptNumber,
      companySlug: ev.companySlug,
      campaignId: ev.id,
      exactDocId: true,
      paperHints: paperHints,
    );
    if (!mounted) return;
    if (dup.isDuplicate) {
      _showAlreadyUploaded(dup);
      return;
    }
    bool? campaignActive;
    try {
      final d = await readCampaignData(ref, ev.id);
      campaignActive =
          d != null &&
          d['isActive'] == true &&
          d['isPromoterActive'] != false;
    } catch (_) {}
    final branch = (data['branch_detected'] ?? '').toString().trim();
    bool? branchInCampaign;
    if (branch.isNotEmpty && !ev.isAllBranches && ev.branchNames.isNotEmpty) {
      branchInCampaign =
          (data['branch_id'] ?? '').toString().isNotEmpty ||
          ev.branchNames.any((b) => b.trim() == branch);
    }
    if (!mounted) return;
    _showSaveFailure(
      diagnoseReceiptSaveFailure(
        error: error,
        data: data,
        currentUid: ref.read(firebaseAuthProvider).currentUser?.uid,
        campaignActive: campaignActive,
        branchInCampaign: branchInCampaign,
      ),
      branch: branch,
      rawError: error,
    );
  }

  /// TAG-99 (1A): the catalog did not load; the scan still goes on, but this
  /// must not pass unseen. TAG-149: no promise of a server review (a rejected
  /// receipt is decided here); a short eligible amount offers a retry instead.
  void _showCatalogLoadWarning(String status) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isAr
              ? 'تعذر تحميل كتالوج منتجات الشركة ($status). لو الفاتورة ما اتقبلتش، دوس «${RepLabel.retry.or(context, 'حاول مرة أخرى')}».'
              : 'The company product catalog could not be loaded ($status). If the receipt is not accepted, tap «Try again».',
        ),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  void _showSaveFailure(
    ReceiptSaveFailure f, {
    String? branch,
    VoidCallback? onPrimary,
    Object? rawError,
    StackTrace? stack,
  }) {
    final kind = switch (f.kind) {
      ReceiptSaveFailureKind.alreadyUploaded =>
        ReceiptIssueKind.alreadyRedeemed,
      ReceiptSaveFailureKind.campaignStopped =>
        ReceiptIssueKind.campaignUnavailable,
      ReceiptSaveFailureKind.branchNotInCampaign =>
        ReceiptIssueKind.wrongBranch,
      _ => ReceiptIssueKind.permission,
    };
    final step = _run.step;
    final ev = _activeEvent;
    unawaited(
      reportReceiptSaveFailure(
        step: step,
        code: f.code ?? '',
        error:
            '${f.kind.name}${f.field == null ? '' : ' field=${f.field}'} | ${rawError ?? ''} | ${stack == null ? '' : stack.toString().split('\n').take(8).join(' <- ')}',
        uid: ref.read(firebaseAuthProvider).currentUser?.uid,
        receiptNumber: _run.receiptNumber,
        campaignId: ev?.id,
        companySlug: ev?.companySlug,
      ),
    );
    _showIssue(
      kind,
      subtitle: receiptSaveFailureMessage(f, branch: branch),
      errorCode: errorCodeWithStep(f.code, step),
      onPrimary: onPrimary,
    );
  }

  /// Already uploaded (any status): approved message 1 + details.
  void _showAlreadyUploaded(ReceiptDuplicateCheckResult dup) {
    final status = (dup.existingStatus ?? '').isEmpty
        ? null
        : receiptStatusLabel(dup.existingStatus!, isAr: true);
    final msg = receiptSaveFailureMessage(
      const ReceiptSaveFailure(ReceiptSaveFailureKind.alreadyUploaded),
      uploadedAt: _fmtIso(dup.existingUploadedAt ?? dup.existingClaimedAt),
      branch: dup.existingBranch,
      status: status,
    );
    _showAlreadyRedeemed(dup, subtitle: _isAr ? msg : null);
  }

  /// Already-redeemed receipt: show when/where/what it was redeemed for (no personal data).
  void _showAlreadyRedeemed(
    ReceiptDuplicateCheckResult dup, {
    String? subtitle,
  }) {
    _showIssue(
      ReceiptIssueKind.alreadyRedeemed,
      subtitle:
          otherDeviceHint(dup, isAr: _isAr) ??
          subtitle ??
          (dup.locked && _isAr
              ? ReceiptDeduplicationHelper.lockedMessage(dup.receiptNumber)
              : null),
      details: duplicateReceiptDetails(
        dup,
        isAr: _isAr,
        currency: _shownCurrency,
      ),
    );
  }

  /// 2.0.171 (B): spend is the only failing condition and the target total
  /// is within 10% below the closest spend threshold -> ask for a retake
  /// (photo misreads are the usual cause) instead of a final rejection. The
  /// attempt is still logged as rejected, with a `near_miss` map.
  bool _tryNearMissRetake({
    required AiReceiptAnalysisResult result,
    required List<String> reasons,
    required List<EventModel> campaigns,
    required List<Uint8List> allBytesList,
    required EventModel recordEvent,
  }) {
    if (!mounted) return false;
    if (result.isHandwritten ||
        result.isTampered ||
        result.isScreenCapture ||
        !result.isThermalPosReceipt ||
        !result.isBranchMatched ||
        _chainMet(result) == false ||
        _dateMet(result) == false) {
      return false;
    }
    final hasProducts =
        result.extractedProducts.any((p) => p.isTargetCompany) ||
        result.targetCompanyTotal > 0;
    if (!hasProducts) return false;
    if (!onlySpendReasons(reasons)) return false;
    // TAG-149: the company catalog failed and the company total is enough:
    // the eligible amount is short only because products were not matched.
    // No final rejection and no acceptance here: retry the same photo.
    if (_lastCatalogFailed &&
        ReceiptNearMiss.meetsAnyThreshold(
          total: result.targetCompanyTotal,
          campaigns: campaigns,
        ) &&
        _takeCatalogRetry()) {
      _recordRejectedReceipt(
        result: result,
        allBytesList: allBytesList,
        activeEvent: recordEvent,
        rejectionReason:
            'تعذر تحميل كتالوج الشركة والمبلغ المؤهل أقل من الحد - طُلب إعادة المحاولة',
        unfulfilledConditions: reasons,
        totalValue: result.targetCompanyTotal,
      );
      _showIssue(
        ReceiptIssueKind.catalogRetry,
        scan: result,
        chips: _receiptChips(
          result,
          minimumSpend: _closestSpendThreshold(campaigns),
          currency: _shownCurrency,
        ),
        extraReasons: _withUnmatchedLines(
          ReceiptIssueKind.catalogRetry,
          result,
          reasons,
        ),
        onPrimary: _receiptImages.isNotEmpty ? _submitAndValidateReceipt : null,
      );
      return true;
    }
    final miss = ReceiptNearMiss.find(
      total: result.targetCompanyTotal,
      campaigns: campaigns,
    );
    if (miss == null) return false;
    _lastNearMiss = miss.toJson();
    final cur = ref.read(activeCountryProvider).currencySymbol;
    final shown = _shownCurrency;
    _recordRejectedReceipt(
      result: result,
      allBytesList: allBytesList,
      activeEvent: recordEvent,
      rejectionReason:
          'قريبة من الحد الأدنى (${miss.total.toStringAsFixed(2)} / ${miss.threshold.toStringAsFixed(2)} $cur) - طُلب إعادة التصوير',
      unfulfilledConditions: reasons,
      totalValue: result.targetCompanyTotal,
    );
    _showIssue(
      ReceiptIssueKind.nearMissRetake,
      scan: result,
      chips: _receiptChips(result, minimumSpend: miss.threshold, currency: shown),
      extraReasons: [
        _isAr
            ? 'قرينا إجمالي منتجات العرض ${miss.total.toStringAsFixed(2)} $shown، والمطلوب ${miss.threshold.toStringAsFixed(2)} $shown. الفرق صغير، وغالباً سعر اتقرا غلط من الصورة.'
            : 'We read ${miss.total.toStringAsFixed(2)} $shown of offer products; ${miss.threshold.toStringAsFixed(2)} $shown is needed. The gap is small and is often a misread price.',
      ],
      onPrimary: _clearPhotosForRetake,
    );
    return true;
  }

  ReceiptIssueKind _kindForInvalidResult(
    AiReceiptAnalysisResult r,
    List<String> reasons,
    double minimumSpend,
  ) => kindForInvalidReceipt(
    isHandwritten: r.isHandwritten,
    isTampered: r.isTampered,
    isScreenCapture: r.isScreenCapture,
    isThermalPosReceipt: r.isThermalPosReceipt,
    message: r.message,
    reasons: reasons,
    hasProducts:
        r.extractedProducts.any((p) => p.isTargetCompany) ||
        r.targetCompanyTotal > 0,
    chainMet: _chainMet(r),
    isBranchMatched: r.isBranchMatched,
    dateMet: _dateMet(r),
    minimumSpend: minimumSpend,
    targetCompanyTotal: r.targetCompanyTotal,
    eligible: eligibleSpendAmountForCampaigns(
      products: r.extractedProducts,
      ruleGroups: _lastScanRuleGroups,
    ),
  );

  bool? _chainMet(AiReceiptAnalysisResult r) {
    final allowed = (_activeEvent?.retailChainName ?? '').trim();
    final got = r.storeChainDetected.trim();
    if (allowed.isEmpty || got.isEmpty) return null;
    String n(String x) => x
        .replaceAll(RegExp(r'[\sـ]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي');
    final g = n(got);
    return allowed
        .split('•')
        .map((c) => n(c))
        .where((c) => c.isNotEmpty)
        .any((c) => g.contains(c) || c.contains(g));
  }

  bool? _dateMet(AiReceiptAnalysisResult r) => receiptDateWithinCampaign(
    r.receiptDate,
    _activeEvent?.startDate,
    _activeEvent?.endDate,
  );

  /// Lowest spend threshold (after tolerance) of [campaigns], 0 when none.
  double _closestSpendThreshold(List<EventModel> campaigns) {
    double best = 0;
    for (final ev in campaigns) {
      for (final t in [
        ev.minimumSpend,
        for (final r in ev.promotionalRules)
          if (r.isSpendBased && !r.isCombo) r.effectiveMinSpend,
      ]) {
        if (t > 0 && (best <= 0 || t < best)) best = t;
      }
    }
    return best;
  }

  bool _showsUncountedItems(ReceiptIssueKind kind) =>
      showsUncountedItems(kind, catalogFailed: _lastCatalogFailed);

  /// TAG-160: [reasons] plus the company lines no offer rule counted, right
  /// after the first reason («ديفا سائل الاستحم 310: ما اتحسبش ...»).
  /// TAG-168: only for a [kind] that does not list them in the dialog itself.
  /// Never when the catalog failed: the offer items did not load, so nothing
  /// can be said about a line.
  List<String> _withUnmatchedLines(
    ReceiptIssueKind kind,
    AiReceiptAnalysisResult r,
    List<String> reasons,
  ) {
    if (_lastCatalogFailed || _showsUncountedItems(kind)) return reasons;
    final lines = unmatchedCompanyLines(
      products: r.extractedProducts,
      ruleGroups: _lastScanRuleGroups,
    );
    return withUnmatchedReasons(
      reasons,
      unmatchedLineReasons(
        lines,
        isArabic: _isAr,
        currency: _shownCurrency,
      ),
    );
  }

  List<ReceiptCheckChip> _receiptChips(
    AiReceiptAnalysisResult r, {
    required double minimumSpend,
    required String currency,
  }) {
    final chain = _chainMet(r);
    final date = _dateMet(r);
    final hasProducts =
        r.extractedProducts.any((p) => p.isTargetCompany) ||
        r.targetCompanyTotal > 0;
    final eligible = eligibleSpendAmountForCampaigns(
      products: r.extractedProducts,
      ruleGroups: _lastScanRuleGroups,
    );
    return [
      if (chain != null) ReceiptCheckChip('السلسلة', 'Chain', chain),
      ReceiptCheckChip('الفرع', 'Branch', r.isBranchMatched),
      if (date != null)
        ReceiptCheckChip(
          'التاريخ',
          'Date',
          date,
          value: r.receiptDate.isNotEmpty ? r.receiptDate : null,
        ),
      ReceiptCheckChip('المنتجات', 'Products', hasProducts),
      // TAG-149/TAG-160: «الحد الأدنى» (company total) and «المبلغ المؤهل»
      // (what the offer counts, set-backed rules included).
      ...spendCheckChips(
        companyTotal: r.targetCompanyTotal,
        eligible: eligible,
        minimumSpend: minimumSpend,
        currency: currency,
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final activeCountry = ref.watch(activeCountryProvider);
    final strings = AppStrings.of(ref);
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    _reportLoadState();
    _publishStock();
    final inApp = widget.appHost != null;
    final onChangeCompany = inApp ? _changeCompany : null;

    // TAG-105: C-31 loading indicator from the M3 kit.
    if (_isLoadingEvent) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: RepCampaignLoadingView(message: strings.loadingCampaignData),
      );
    }

    // TAG-81: only a really paused campaign shows "الحملة موقوفة".
    if (showsSuspendedScreen(_loadState) ||
        (_activeEvent != null &&
            (!_activeEvent!.isActive || !_activeEvent!.isPromoterActive))) {
      return CampaignSuspendedScreen(
        portalType: SuspendedPortalType.promoter,
        event: _activeEvent,
        companySlug: widget.companySlug,
        companyName: _activeEvent?.targetCompany,
        onRefresh: _retryLoad,
        onChangeCompany: onChangeCompany,
        byCompany: _byCompany,
      );
    }

    if (showsLoadErrorView(_loadState) || _activeEvent == null) {
      final state = _activeEvent == null && _loadState == CampaignLoadState.ok
          ? CampaignLoadState.noCampaign
          : _loadState;
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: PortalDataErrorView(
          key: const ValueKey('rep-campaign-load-error'),
          error: _loadError,
          message: campaignLoadMessage(state),
          detail: showsErrorCode(state)
              ? campaignLoadErrorCode(_loadError)
              : null,
          onRetry: state == CampaignLoadState.noLink ? null : _retryLoad,
          secondaryLabel: _byCompany ? strings.repSwitchCompany : strings.repChangeCompany,
          onSecondary: onChangeCompany,
        ),
      );
    }

    final event = _activeEvent!;
    final currency = activeCountry.currencySymbolFor(strings.languageCode);
    String amount(double v) =>
        v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);
    final isAr = strings.isAr;
    // TAG-143: in auto mode the card names all offers, not the last pick.
    final autoAll = isAutoAllSelected(
      autoMode: _isAutoMultiCampaignMode,
      campaignCount: _availableCompanyEvents.length,
    );
    final welcomeLine = repWelcomeCampaignLine(
      autoAll: autoAll,
      campaignName: event.eventName,
      minimumSpend: event.minimumSpend,
      autoAllLabel: strings.repAutoAllCampaigns,
    );

    // TAG-105: the page body is built only from the M3 kit; see
    // RepReceiptCaptureView for the component-by-component mapping.
    final page = Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: SwitchPointHeader(
        // Header shows the platform name only (no subtitle line); the rep app
        // adds the branch.
        subtitle: inApp ? _repBranch?.name ?? '' : '',
        companyLogoUrl: event.companyLogoUrl,
        menuEnabled: !_isAiLoading,
      ),
      // TAG-296: the edge belongs to Android's back swipe. Its first moves
      // started to open the menu, and "back" then only closed the menu.
      drawerEnableOpenDragGesture: false,
      drawer: !inApp
          ? null
          : RepAppMenu(
              branchName: _repBranch?.name,
              onChangeBranch: _changeCompany,
              onSignOut: widget.appHost?.onSignOut == null ? null : _signOut,
              onTerms: _openTerms,
              byCompany: _byCompany,
              items: [
                RepMenuItem(
                  identifier: E2eIds.promoterBrief,
                  icon: Icons.campaign_rounded,
                  label: strings.repMenuGuide,
                  onTap: () => _openBrief(event),
                ),
                RepMenuItem(
                  identifier: E2eIds.promoterGiftBalance,
                  icon: Icons.card_giftcard_rounded,
                  label: strings.repMenuStock,
                  onTap: () => _openGiftBalance(event),
                ),
                RepMenuItem(
                  identifier: E2eIds.promoterInvoices,
                  icon: Icons.receipt_long_rounded,
                  label: strings.repMenuInvoices,
                  onTap: () => _openInvoices(event),
                ),
                if (_queue?.menuLabel(context) case final label?)
                  RepMenuItem(
                    identifier: E2eIds.repQueue,
                    icon: Icons.cloud_upload_outlined,
                    label: label,
                    onTap: () => _queue!.openList(
                      context,
                      formStarted: () => _receiptStarted,
                    ),
                  ),
              ],
            ),
      body: M3Scope(
        child: RepReceiptCaptureView(
          key: _kitKey,
          strings: strings,
          branchLine: inApp ? null : _repBranchLine(strings),
          fillScreen: inApp,
          offlineBanner: _queue?.banner(context),
          queueCard: _queue?.homeCard(
            context,
            formStarted: () => _receiptStarted,
          ),
          phoneHint: (_queue?.offline ?? false)
              ? _strings.repQueuePhoneHint
              : null,
          actions: inApp ? const [] : [
            RepPageAction(
              identifier: E2eIds.promoterBrief,
              icon: Icons.campaign_rounded,
              label: strings.repBriefAction,
              tooltip: strings.repBriefTooltip,
              onPressed: () => _openBrief(event),
            ),
            RepPageAction(
              identifier: E2eIds.promoterGiftBalance,
              icon: Icons.card_giftcard_rounded,
              label: strings.repStockAction,
              tooltip: strings.promoterGiftsBalanceTooltip,
              onPressed: () => _openGiftBalance(event),
            ),
            RepPageAction(
              identifier: E2eIds.promoterInvoices,
              icon: Icons.receipt_long_rounded,
              label: strings.repInvoicesAction,
              tooltip: strings.promoterInvoicesLogTooltip,
              onPressed: () => _openInvoices(event),
            ),
          ],
          // Mohamed (1 Dec): a short fixed card so the page fits one phone
          // screen; the campaign's own welcome texts are not shown here.
          title: strings.repWelcomeTitle,
          campaignName: welcomeLine.name,
          message: strings.repUploadPrompt,
          logoUrl: event.companyLogoUrl,
          minSpendText: welcomeLine.minSpend == null
              ? null
              : '${amount(welcomeLine.minSpend!)} $currency',
          campaigns: [
            if (_availableCompanyEvents.length > 1)
              RepCampaignOption(
                id: kAutoAllCampaignsId,
                isAuto: true,
                label: strings.repAutoAllCampaignsOption,
              ),
            for (final ev in _availableCompanyEvents)
              RepCampaignOption(
                id: ev.id,
                isWheel: ev.gameType == 'wheel',
                label: ev.minimumSpend > 0
                    ? '${ev.eventName} (${strings.repMinShort}: ${amount(ev.minimumSpend)} $currency)'
                    : ev.eventName,
              ),
          ],
          selectedCampaignId: autoAll ? kAutoAllCampaignsId : _activeEvent?.id,
          onCampaignSelected: _onCampaignSelected,
          nameController: _customerNameController,
          phoneController: _customerPhoneController,
          showWhatsappHint: showsWhatsappHint(
            autoAll: autoAll,
            selectedEnabled: event.enableWhatsAppWinnerNotification,
            offeredEnabled: _availableCompanyEvents.map(
              (ev) => ev.enableWhatsAppWinnerNotification,
            ),
          ),
          phoneFormatters: const [ArabicToEnglishDigitsFormatter.digitsOnly()],
          onFieldsChanged: () => setState(() {}),
          partCount: _receiptImages.length,
          selectedPart: _selectedPreviewIndex,
          partImageBuilder: (index, {required thumbnail}) => _buildReceiptImage(
            _receiptImages[index],
            fit: thumbnail ? BoxFit.cover : BoxFit.contain,
            width: thumbnail ? null : double.infinity,
            compact: thumbnail,
          ),
          onCamera: () => _pickImage(ImageSource.camera),
          onGallery: () => _pickImage(ImageSource.gallery),
          onSyntheticReceipt: SyntheticReceiptFixture.enabled
              ? _useSyntheticReceiptForE2e
              : null,
          onRemovePart: _removePart,
          onRetake: _showImageSourcePicker,
          onSelectPart: (i) => setState(() => _selectedPreviewIndex = i),
          onAddPart: _receiptImages.length < 4 ? _showAddPartModal : null,
          onClearAll: _clearAllParts,
          isScanning: _isAiLoading,
          scanProgress: _isAiLoading
              ? inApp
                    ? RepScanCard(strings: strings, step: _scanStep, items: _scanItems)
                    : OptimisticReceiptScannerCard(
                        imageBytes: _previewImageBytes,
                        activePhase: _aiPhase,
                        statusText: _aiPhaseText,
                        calibrationResult: _latestCalibration,
                      )
              : null,
          scanLabel: _isAiLoading
              ? strings.auditingProgressText
              : RepLabel.check.or(
                  context,
                  _receiptImages.length > 1
                      ? strings.analyzeMultiPartsBtn(_receiptImages.length)
                      : strings.auditReceiptActionBtn,
                ),
          onScan: _submitAndValidateReceipt,
          terms: event.termsAndConditions,
          footer: isMobile ? null : const SwitchPointFooter(),
          // TAG-92: brand portal preview, no picking and no scan button.
          inAppBrowserNotice: _inAppBrowserNotice(AppStrings.of(ref)),
          previewNotice: widget.isPortalPreview
              ? RepPreviewNotice(
                  title: isAr ? kPortalPreviewTitleAr : 'Preview only',
                  body: isAr
                      ? kPortalPreviewBodyAr
                      : 'This is how the promoter screen looks. Receipts cannot be scanned or saved from the brand portal; promoters upload them from the promoter link.',
                )
              : null,
        ),
      ),
    );
    if (widget.appHost == null || kIsWeb) return page;
    // TAG-243: the back button must not drop a receipt that is being read.
    return PopScope(
      canPop: !_isAiLoading,
      onPopInvokedWithResult: (didPop, _) {
        // Back also reaches here when another PopScope blocked it (the menu).
        if (!didPop && _isAiLoading) {
          setState(() => _askLeaveScan = !_askLeaveScan);
        }
      },
      child: Stack(
        children: [
          page,
          if (_isAiLoading && _askLeaveScan)
            Positioned.fill(
              child: LeaveScanQuestion(
                strings: strings,
                onStay: () => setState(() => _askLeaveScan = false),
                onLeave: _leaveDuringScan,
              ),
            ),
        ],
      ),
    );
  }

  bool _askLeaveScan = false;

  void _leaveDuringScan() {
    setState(() => _askLeaveScan = false);
    final navigator = Navigator.of(context);
    // The rep page is the app's first page: leaving it leaves the app.
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      SystemNavigator.pop();
    }
  }

  void _onCampaignSelected(String selectedId) {
    if (selectedId == kAutoAllCampaignsId) {
      setState(() {
        _isAutoMultiCampaignMode = true;
        _resetFormForNextCustomer();
      });
      _preloadCampaignBranches();
    } else if (selectedId != _activeEvent?.id || _isAutoMultiCampaignMode) {
      final newActive = _availableCompanyEvents.firstWhere(
        (e) => e.id == selectedId,
      );
      setState(() {
        _isAutoMultiCampaignMode = false;
        _activeEvent = newActive;
        _resetFormForNextCustomer();
      });
      _preloadCampaignBranches();
    }
  }

  /// Uploads the photo parts of one receipt. A part that fails is not lost:
  /// it is saved with the receipt and the server uploads it (TAG-221).
  Future<ReceiptPhotoUpload> _uploadReceiptPhotos({
    required List<Uint8List> photos,
    required EventModel event,
    required String folder,
    required String receiptNumber,
    required String cleanReceiptNumber,
    required double totalValue,
    required Map<String, String> extraMetadata,
    Duration putTimeout = const Duration(seconds: 15),
    Duration urlTimeout = const Duration(seconds: 10),
  }) async {
    // TAG-271: the server already has the photos of a kept receipt.
    if (_opened?.photoPaths case final paths?) {
      try {
        final storage = ref.read(firebaseStorageProvider);
        final urls = await Future.wait([
          for (final path in paths) storage.ref(path).getDownloadURL(),
        ]).timeout(urlTimeout);
        return ReceiptPhotoUpload(uploadId: '', urls: urls, paths: paths);
      } catch (e) {
        debugPrint('[RepReceipt] kept photo link failed, uploading: $e');
      }
    }
    // TAG-206: a file per attempt, never shared with another receipt.
    final uploadId = ReceiptImageStorage.newUploadId();
    return ReceiptPhotoUpload.run(
      storage: ref.read(firebaseStorageProvider),
      uploadId: uploadId,
      photos: photos,
      pathOf: (part) => ReceiptImageStorage.path(
        companySlug: event.companySlug,
        folder: folder,
        cleanReceiptNumber: cleanReceiptNumber,
        uploadId: uploadId,
        part: part,
        totalParts: photos.length,
      ),
      metadataOf: (part) => SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'receiptNumber': receiptNumber,
          'companySlug': event.companySlug,
          'targetCompany': event.targetCompany,
          'totalValue': totalValue.toString(),
          'partIndex': '$part',
          'totalParts': '${photos.length}',
          'uploadedAt': DateTime.now().toIso8601String(),
          'uploaderUid': ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
          ...extraMetadata,
        },
      ),
      putTimeout: putTimeout,
      urlTimeout: urlTimeout,
    );
  }

  /// A re-uploaded receipt is written by the server, so its pending photos
  /// follow in their own write. The receipt counts either way.
  Future<void> _savePendingPhotos(
    ReceiptPhotoUpload photos,
    DocumentReference<Map<String, dynamic>> receipt,
    String receiptNumber,
  ) async {
    try {
      await photos.savePending(receipt).timeout(const Duration(seconds: 30));
    } catch (e) {
      debugPrint('Pending receipt photos not saved: $e');
      unawaited(
        reportReceiptSaveFailure(
          step: 'pending_photos',
          code: repErrorCode(e),
          error: '$e',
          uid: ref.read(firebaseAuthProvider).currentUser?.uid,
          receiptNumber: receiptNumber,
          campaignId: _activeEvent?.id,
          companySlug: _activeEvent?.companySlug,
        ),
      );
    }
  }

  Future<void> _recordRejectedReceipt({
    required AiReceiptAnalysisResult result,
    required List<Uint8List> allBytesList,
    required EventModel activeEvent,
    required String rejectionReason,
    required List<String> unfulfilledConditions,
    required double totalValue,
  }) async {
    if (widget.isPortalPreview) return; // TAG-92: no receipt writes in preview.
    // The page may already be on the next customer when this is written.
    final opened = _opened;
    final consent = _consentField;
    try {
      final firestore = ref.read(firestoreProvider);
      final receiptNumber = result.receiptNumber.trim();
      final cleanReceiptNumber =
          (receiptNumber.isNotEmpty
                  ? receiptNumber
                  : "REJ_${DateTime.now().millisecondsSinceEpoch}")
              .replaceAll(RegExp(r'[/\\?%*:|"<>]'), '_');

      final photos = await _uploadReceiptPhotos(
        photos: allBytesList,
        event: activeEvent,
        folder: activeEvent.id,
        receiptNumber: receiptNumber,
        cleanReceiptNumber: cleanReceiptNumber,
        totalValue: totalValue,
        extraMetadata: {'campaignId': activeEvent.id, 'status': 'rejected'},
        putTimeout: const Duration(seconds: 10),
        urlTimeout: const Duration(seconds: 8),
      );
      final rejectedSpend = PromotionalRuleMatcher.spendTotals(
        products: result.extractedProducts,
        rules: activeEvent.promotionalRules,
        spendLadderMode: activeEvent.spendLadderMode,
      );
      final double eligibleSpend = activeEvent.spendLadderMode == 'consuming'
          ? rejectedSpend.eligibleNet
          : totalValue;
      final double invoiceSpend = activeEvent.spendLadderMode == 'consuming'
          ? rejectedSpend.invoiceNet
          : totalValue;

      // Rejected receipts are logged as new docs; anonymous reps cannot query
      // existing receipts (firestore.rules), so there is no client-side lookup.
      final docRef = firestore.collection('receipts_transactions').doc();
      final Map<String, dynamic> transactionData = {
        'app_version': AppVersionConfig.appVersion,
        if (RepDeviceId.value.isNotEmpty) 'rep_device_id': RepDeviceId.value,
        'receipt_number': receiptNumber.isNotEmpty
            ? receiptNumber
            : cleanReceiptNumber,
        'is_valid': false,
        'status': 'rejected',
        'rejection_reason': rejectionReason,
        'unfulfilled_conditions': unfulfilledConditions,
        'total_value': invoiceSpend,
        'target_company_total': eligibleSpend,
        'receipt_date': result.receiptDate,
        if (result.receiptTime.isNotEmpty) 'receipt_time': result.receiptTime,
        'extracted_products': result.extractedProducts
            .map((p) => p.toJson())
            .toList(),
        'store_chain_detected': result.storeChainDetected,
        ...scannedBranchFields(result, _activeEvent ?? widget.event),
        'is_branch_matched': result.isBranchMatched,
        if (_lastBranchLoad.isNotEmpty) 'branch_load': _lastBranchLoad,
        if (_lastCatalogLoad.isNotEmpty) 'catalog_load': _catalogLoadLog,
        if (_lastPriceCheck.isNotEmpty) 'price_check': _lastPriceCheck,
        if (_lastSecondRead.isNotEmpty) 'second_read': _lastSecondRead,
        if (_lastNearMiss.isNotEmpty) 'near_miss': _lastNearMiss,
        'is_handwritten': result.isHandwritten,
        'is_thermal_pos_receipt': result.isThermalPosReceipt,
        'is_tampered': result.isTampered,
        'is_screen_capture': result.isScreenCapture,
        'fraud_risk_score': result.fraudRiskScore,
        'fraud_reasons': result.fraudReasons,
        'retail_chain_name': activeEvent.retailChainName,
        ...photos.receiptFields,
        'parts_count': allBytesList.length,
        'customerPhone':
            opened?.phone ??
            _customerPhoneController.text.toEnglishDigits().trim(),
        if (opened != null) 'capture_id': opened.captureId,
        ...consent,
        'customerName': opened?.name ?? _customerNameController.text.trim(),
        'campaignId': activeEvent.id,
        'submittedByUid': ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
        'companySlug': activeEvent.companySlug,
        'targetCompany': activeEvent.targetCompany,
        'analysis_duration_seconds': result.durationSeconds,
        'analysis_duration_ms': result.durationMs,
        'ai_kpi_rating': result.kpiRating,
        'chances_earned': 0,
        'game_played': false,
        'prize_won': null,
      };

      transactionData['timestamp'] = FieldValue.serverTimestamp();
      await photos.saveReceipt(docRef, transactionData);

      // Harvest discovered products asynchronously even if receipt didn't meet spend threshold
      if (_canHarvestCatalog) {
        unawaited(
          ref
              .read(aiProductDiscoveryServiceProvider)
              .autoHarvestFromReceiptAnalysis(
                companySlug: activeEvent.companySlug,
                companyName: activeEvent.targetCompany,
                retailChain: result.storeChainDetected,
                branch: result.branchDetected,
                receiptNumber: receiptNumber,
                extractedProducts: result.extractedProducts,
                receiptAccepted: false,
              ),
        );
      }

      // Live Ingest into Cross-Chain Price Intelligence & Competitor Threat Catalog (0ms dynamic radar update)
      if (_canHarvestCatalog) {
        unawaited(
          ref
              .read(chainProductsIntelligenceServiceProvider)
              .ingestReceiptLive(receiptData: transactionData),
        );
      }
    } catch (e) {
      debugPrint(
        'Error recording rejected receipt transaction to Firestore: $e',
      );
    }
  }
}
