import 'package:al_mraay/core/services/product_set_membership.dart';
import 'package:al_mraay/core/services/rep_device_id.dart';
import 'package:al_mraay/core/constants/app_version_config.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/utils/receipt_scan_checks.dart';
import '../../../core/utils/receipt_branch_resolver.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/services/e2e_semantics.dart';
import '../../../core/services/synthetic_receipt_fixture.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/accepted_receipt_core.dart';
import '../../../core/services/ai_receipt_service.dart';
import '../../../core/update/app_update_checker.dart';
import '../../../core/services/receipt_save_failure.dart';
import '../../../core/utils/receipt_date_window.dart';
import '../../../core/services/receipt_save_failure_reporter.dart';
import '../../../core/utils/receipt_run_guard.dart';
import '../../../core/services/rep_session_guard.dart';
import 'package:firebase_auth/firebase_auth.dart' show User;
import '../../../core/services/ai_product_discovery_service.dart';
import '../../../core/services/chain_products_intelligence_service.dart';
import '../../../core/services/company_products_service.dart';
import '../../../core/services/company_catalog_cache.dart';
import '../../../core/services/retail_chains_service.dart';
import '../../../core/utils/web_image_resizer.dart';
import '../../../core/utils/arabic_numbers_utils.dart';
import '../../../core/utils/slug_utils.dart';
import '../../../core/widgets/switch_point_branding.dart';
import '../../../core/constants/country_currency_config.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/animations/m3_motion.dart';
import '../../admin/data/campaign_content_repository.dart';
import '../../admin/domain/event_model.dart';
import '../../admin/domain/retail_chain_model.dart';
import '../../games/presentation/spin_the_wheel_screen.dart';
import '../../games/presentation/scratch_card_screen.dart';
import '../../games/presentation/direct_gift_claim_screen.dart';
import '../../games/presentation/choose_gift_screen.dart';
import '../../validation/presentation/widgets/receipt_validation_dialog.dart';
import 'widgets/receipt_issue_dialog.dart';
import 'widgets/campaign_gift_balance_dialog.dart';
import 'widgets/campaign_brief_dialog.dart';
import 'widgets/promoter_invoices_dialog.dart';
import 'widgets/unified_multi_campaign_claim_screen.dart';
import '../../../core/services/multi_campaign_receipt_evaluator.dart';
import '../../../core/services/receipt_deduplication_helper.dart';
import '../../../core/widgets/campaign_suspended_screen.dart';
import '../../../core/widgets/portal_data_error_view.dart';
import '../domain/campaign_load_state.dart';
import '../domain/campaign_min_spend.dart';
import '../../../core/utils/receipt_image_calibrator.dart';
import '../../../core/widgets/optimistic_receipt_scanner_card.dart';

class ClientReceiptUploadScreen extends ConsumerStatefulWidget {
  final String? companySlug;
  final EventModel? event;
  final String? initialEventId;

  const ClientReceiptUploadScreen({
    super.key,
    this.companySlug,
    this.event,
    this.initialEventId,
  });

  @override
  ConsumerState<ClientReceiptUploadScreen> createState() =>
      _ClientReceiptUploadScreenState();
}

class _ClientReceiptUploadScreenState
    extends ConsumerState<ClientReceiptUploadScreen> {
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
  // 2.0.171: price sanity check (A) and spend near-miss (B), logged on receipts.
  Map<String, dynamic> _lastPriceCheck = const {};
  Map<String, dynamic> _lastNearMiss = const {};
  bool _isLoadingEvent = true;
  // TAG-81: replaces the free-text _errorMessage (see campaign_load_state.dart).
  CampaignLoadState _loadState = CampaignLoadState.ok;
  Object? _loadError;
  StreamSubscription? _eventSubscription;

  final List<XFile> _receiptImages = [];
  // Bytes read once at pick time, keyed by XFile.path. Used to render previews
  // with Image.memory on web (avoids fetching blob: URLs, which CanvasKit does
  // via XHR and a strict CSP connect-src can block -> blank white preview).
  final Map<String, Uint8List> _receiptImageBytes = {};
  // 2.0.154+215: web preview bytes = the browser-resized JPEG (same
  // createImageBitmap/canvas path and limits as the scan), so HEIC / motion
  // photos / huge camera files still preview. Raw bytes stay the fallback.
  final Map<String, Uint8List> _receiptPreviewBytes = {};

  Future<void> _preparePreviewBytes(String path, Uint8List raw) async {
    if (!kIsWeb) return;
    try {
      final web = await resizeReceiptInBrowser(
        raw,
        maxWidth: 1400,
        maxHeight: 1600,
        quality: 78,
        contrast: 1.25,
        brightness: 1.05,
      );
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
  CalibratedImageResult? _latestCalibration;
  Uint8List? _previewImageBytes;

  final _customerPhoneController = TextEditingController();
  final _customerNameController = TextEditingController();
  final _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    if (widget.event != null) {
      _activeEvent = widget.event;
      _availableCompanyEvents = [widget.event!];
      _isLoadingEvent = false;
    }
    _subscribeToLiveEvent();
    _watchRepSession();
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
    final u = ref.read(firebaseAuthProvider).currentUser;
    return u != null && !u.isAnonymous;
  }

  void _watchRepSession() {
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
    _authSubscription?.cancel();
    _eventSubscription?.cancel();
    _customerPhoneController.dispose();
    _customerNameController.dispose();
    super.dispose();
  }

  void _resetFormForNextCustomer() {
    _customerNameController.clear();
    _customerPhoneController.clear();
    _receiptImages.clear();
    _receiptImageBytes.clear();
    _receiptPreviewBytes.clear();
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

  Future<void> _subscribeToLiveEvent() async {
    _eventSubscription?.cancel();
    _eventSubscription = null;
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

    try {
      final firestore = ref.read(firestoreProvider);

      // Active campaigns only. A bare event link reads that one document.
      // A company link lists active events for that slug.
      if (slug.isEmpty && targetEventId != null && targetEventId.isNotEmpty) {
        _eventSubscription = firestore
            .collection('events')
            .doc(targetEventId)
            .snapshots()
            .listen((snap) {
              if (!mounted) return;
              if (!snap.exists) {
                _setLoadFailure(CampaignLoadState.noCampaign);
                return;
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

      _eventSubscription = query.snapshots().listen((snapshot) {
        if (!mounted) return;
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
          final singleEvent = EventModel.fromFirestore(singleDoc);
          setState(() {
            _availableCompanyEvents = [singleEvent];
            _activeEvent = singleEvent;
            _isLoadingEvent = false;
            _loadState = CampaignLoadState.ok;
            _loadError = null;
          });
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

        setState(() {
          _availableCompanyEvents = companyEvents;
          _activeEvent = selected;
          if (companyEvents.length > 1) {
            _isAutoMultiCampaignMode = true;
          }
          _isLoadingEvent = false;
          _loadState = CampaignLoadState.ok;
          _loadError = null;
        });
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

    if (!kIsWeb) {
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
          if (!_receiptPreviewBytes.containsKey(file.path)) {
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

  Future<void> _pickImage(ImageSource source, [bool append = false]) async {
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
    try {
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
      if (pickedFile != null) {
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
              _receiptPreviewBytes.clear();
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
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطأ أثناء اختيار الصورة: $e'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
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
      _receiptPreviewBytes.clear();
      _receiptImages
        ..clear()
        ..add(file);
      _selectedPreviewIndex = 0;
    });
  }

  void _showAddPartModal() {
    final colorScheme = Theme.of(context).colorScheme;
    final strings = AppStrings.of(ref);

    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final nextPartIndex = _receiptImages.length + 1;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  '${strings.addNextReceiptPartBtn} (${strings.partIndexLabel(nextPartIndex)})',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.6,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    strings.captureNextPartCamera,
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera, true);
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer.withValues(
                        alpha: 0.6,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.photo_library_rounded,
                      color: colorScheme.secondary,
                    ),
                  ),
                  title: Text(
                    strings.pickNextPartGallery,
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery, true);
                  },
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    );
  }

  void _removePart(int index) {
    if (index >= 0 && index < _receiptImages.length) {
      setState(() {
        final removed = _receiptImages.removeAt(index);
        if (!_receiptImages.any((f) => f.path == removed.path)) {
          _receiptImageBytes.remove(removed.path);
          _receiptPreviewBytes.remove(removed.path);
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
      _receiptPreviewBytes.clear();
      _selectedPreviewIndex = 0;
    });
  }

  void _showImageSourcePicker() {
    final colorScheme = Theme.of(context).colorScheme;
    final strings = AppStrings.of(ref);
    final isMobile = MediaQuery.sizeOf(context).width < 600;

    showModalBottomSheet(
      context: context,
      backgroundColor: colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  strings.isAr ? 'تغيير صورة الفاتورة' : 'Change Receipt Photo',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    fontSize: isMobile ? 15 : 16.5,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 16),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withValues(
                        alpha: 0.6,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.camera_alt_rounded,
                      color: colorScheme.primary,
                    ),
                  ),
                  title: Text(
                    strings.captureReceiptAction,
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorScheme.secondaryContainer.withValues(
                        alpha: 0.6,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.photo_library_rounded,
                      color: colorScheme.secondary,
                    ),
                  ),
                  title: Text(
                    strings.pickFromGalleryAction,
                    style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  },
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
        );
      },
    );
  }

  /// 2.0.150+211: holds back the update banner / reload while scanning+saving.
  /// 2.0.156: single entry for taps, dialog retry and the silent session
  /// retry. A call while a run is in progress is ignored; the silent retry is
  /// awaited inside the same guarded run.
  Future<void> _submitAndValidateReceipt() async {
    await _runGuard.run(() async {
      UpdatePromptGuard.begin();
      try {
        _pendingSessionRetry = false;
        // TAG-77: each scan runs in its own matcher memo, so the AI step, the
        // gift step and the unfulfilled-reasons step reuse one rule match
        // (same inputs -> same answer). A retry is a new scan.
        await PromotionalMatchScope.run(() => _submitAndValidateReceiptImpl());
        if (_pendingSessionRetry && mounted) {
          _pendingSessionRetry = false;
          await PromotionalMatchScope.run(
            () => _submitAndValidateReceiptImpl(isSessionRetry: true),
          );
        }
      } finally {
        _pendingSessionRetry = false;
        UpdatePromptGuard.end();
      }
    });
  }

  Future<void> _submitAndValidateReceiptImpl({
    bool isSessionRetry = false,
  }) async {
    final run = ReceiptRunState(step: ReceiptSaveStep.session);
    _run = run;
    if (_receiptImages.isEmpty) {
      _showIssue(ReceiptIssueKind.noImage);
      return;
    }

    final bool isMultiScan =
        _isAutoMultiCampaignMode && _availableCompanyEvents.length > 1;
    final EventModel? primaryTargetEvent =
        _activeEvent ??
        (isMultiScan && _availableCompanyEvents.isNotEmpty
            ? _availableCompanyEvents.first
            : widget.event);

    if (primaryTargetEvent == null) {
      _showIssue(ReceiptIssueKind.campaignUnavailable);
      return;
    }

    setState(() {
      _isAiLoading = true;
      _aiPhase = 0;
      _aiPhaseText = '1/3 جاري معايرة الصورة وضبط التباين محلياً...';
    });

    try {
      // 2.0.148: make sure this tab still holds an anonymous rep session.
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

      final firestore = ref.read(firestoreProvider);
      final aiService = ref.read(aiReceiptServiceProvider);
      final productsService = ref.read(companyProductsServiceProvider);

      final primaryImage = _receiptImages.first;
      // 2.0.148+209: reuse the bytes already read at pick time instead of a
      // second full read (one in-memory copy; matters on iOS Safari).
      final rawPrimaryBytes =
          _receiptImageBytes[primaryImage.path] ??
          await primaryImage.readAsBytes();

      if (mounted) {
        setState(() {
          _previewImageBytes = rawPrimaryBytes;
        });
      }

      // Step 1: Calibrate primary image & thermal contrast
      final primaryCalib = await ReceiptImageCalibrator.calibrateReceiptBytes(
        rawPrimaryBytes,
      );
      final bytes = primaryCalib.bytes;
      final mimeType = primaryCalib.mimeType;

      // Step 2: Calibrate additional parts if present
      // 2.0.148+208: calibrate extra parts in parallel (order preserved).
      final addCalibs = await Future.wait([
        for (int i = 1; i < _receiptImages.length; i++)
          (_receiptImageBytes[_receiptImages[i].path] != null
                  ? Future.value(_receiptImageBytes[_receiptImages[i].path]!)
                  : _receiptImages[i].readAsBytes())
              .then(
                (addRaw) =>
                    ReceiptImageCalibrator.calibrateReceiptBytes(addRaw),
              ),
      ]);
      final List<Uint8List> additionalBytesList = [
        for (final c in addCalibs) c.bytes,
      ];
      final List<String> additionalMimesList = [
        for (final c in addCalibs) c.mimeType,
      ];

      final allBytesList = [bytes, ...additionalBytesList];
      final allImagesList = List<XFile>.from(_receiptImages);

      if (mounted) {
        setState(() {
          _latestCalibration = primaryCalib;
          _previewImageBytes = primaryCalib.bytes;
          _aiPhase = 1;
          _aiPhaseText = '2/3 جاري قراءة وتدقيق الفاتورة بالذكاء الاصطناعي...';
        });
      }

      // Fetch company product barcodes catalog and branch signatures concurrently in parallel
      List<String> registeredBarcodes = [];
      Map<String, String> catalogBarcodeMap = {};
      List<BranchModel> chainBranches = [];

      run.step = ReceiptSaveStep.lookup;
      // 2.0.170: branches load on their own (campaign branch docs only, own
      // timeout, one retry) so a slow products catalog can't leave the
      // scanner without branch signatures. The outcome is logged on the
      // receipt record (`branch_load`).
      final scanEvents = isMultiScan && _availableCompanyEvents.isNotEmpty
          ? _availableCompanyEvents
          : <EventModel>[primaryTargetEvent];
      final List<String> campaignBranchIds = [];
      final List<String> campaignBranchNames = [];
      for (final ev in scanEvents) {
        for (int i = 0; i < ev.branchIds.length; i++) {
          final id = ev.branchIds[i].trim();
          if (id.isEmpty || campaignBranchIds.contains(id)) continue;
          campaignBranchIds.add(id);
          campaignBranchNames.add(
            i < ev.branchNames.length ? ev.branchNames[i] : '',
          );
        }
      }
      final chainIdsJoined = scanEvents
          .map((e) => e.retailChainId)
          .where((c) => c.trim().isNotEmpty)
          .join(',');
      final branchesSvc = ref.read(retailChainsServiceProvider);
      String branchLoadStatus = 'ok';
      String branchLoadError = '';
      int branchLoadAttempts = 0;
      final branchLoadWatch = Stopwatch()..start();
      Future<List<BranchModel>> loadBranches() async {
        for (int attempt = 1; attempt <= 2; attempt++) {
          branchLoadAttempts = attempt;
          try {
            final list = (campaignBranchIds.isEmpty && chainIdsJoined.isEmpty)
                ? await branchesSvc
                      .getBranchesForEvent(
                        retailChainId: primaryTargetEvent.retailChainId,
                        branchIds: primaryTargetEvent.branchIds,
                        branchNames: primaryTargetEvent.branchNames,
                      )
                      .timeout(AiReceiptService.preScanLookupTimeout)
                : await branchesSvc
                      .getCampaignBranches(
                        branchIds: campaignBranchIds,
                        retailChainId: chainIdsJoined,
                      )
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

      // TAG-99 (1A): cached per catalog version; the load outcome is kept
      // (catalog_load) and shown instead of a silent empty list.
      final productsFuture = CompanyCatalogCache.firestore(
        firestore,
        productsService,
        timeout: AiReceiptService.preScanLookupTimeout,
      ).load(primaryTargetEvent.companySlug);
      final branchesFuture = loadBranches();
      List<CompanyProductItem> catalogForPriceCheck = const [];
      try {
        final catalogLoad = await productsFuture;
        _lastCatalogLoad = catalogLoad.toDiagnostics();
        if (!catalogLoad.isOk) _showCatalogLoadWarning(catalogLoad.status);
        final catalogItems = catalogLoad.items;
        catalogForPriceCheck = catalogItems;
        registeredBarcodes = catalogItems
            .map((e) => "${e.productName} (${e.barcode})")
            .toList();
        catalogBarcodeMap = {
          for (final item in catalogItems)
            if (item.productName.isNotEmpty && item.barcode.isNotEmpty)
              item.productName: item.barcode,
        };
      } catch (_) {}
      chainBranches = await branchesFuture;
      branchLoadWatch.stop();
      _lastBranchLoad = {
        'status': branchLoadStatus,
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
            for (final sp in r.isSetBacked ? r.productSet!.brandHints : r.selectedProductNames) {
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
          for (final sp in r.isSetBacked ? r.productSet!.brandHints : r.selectedProductNames) {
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

      final double effectiveCampaignMinSpend = isMultiScan
          ? 0.0
          : (combinedPromotionalRules
                .where((r) => r.isSpendBased)
                .map((r) => r.effectiveMinSpend)
                .fold<double>(
                  _activeEvent!.minimumSpend,
                  (min, s) => s > 0 && (min <= 0 || s < min) ? s : min,
                ));

      // Run Gemini AI analysis
      run.step = ReceiptSaveStep.ai;
      Future<AiReceiptAnalysisResult> analyze({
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
          )
          .timeout(
            AiReceiptService.stage2Ceiling,
            onTimeout: () => throw TimeoutException(
              AiReceiptService.stage2TimeoutMessage,
              AiReceiptService.stage2Ceiling,
            ),
          );

      _lastNearMiss = const {};
      _lastPriceCheck = const {};
      var result = await analyze();

      // 2.0.171 (A): target lines priced far from the catalog reference get
      // ONE focused fresh re-read; the re-read is used only if it fixed them.
      final priceFlags = ReceiptPriceSanity.suspiciousLines(
        result.extractedProducts,
        catalogForPriceCheck,
      );
      if (priceFlags.isNotEmpty) {
        final checkWatch = Stopwatch()..start();
        String used = 'original';
        List<PriceSanityFlag> afterFlags = const [];
        String reReadError = '';
        if (mounted) {
          setState(
            () => _aiPhaseText = '2/3 جاري مراجعة أسعار منتجات العرض...',
          );
        }
        try {
          final second = await analyze(
            extraPrompt: ReceiptPriceSanity.reReadPrompt(priceFlags),
          ).timeout(AiReceiptService.stage2Ceiling);
          afterFlags = ReceiptPriceSanity.suspiciousLines(
            second.extractedProducts,
            catalogForPriceCheck,
          );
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
      if (result.extractedProducts.isNotEmpty) {
        if (_activeEvent != null) {
          _activeEvent = await ProductSetMembership.hydrateEvent(_activeEvent!, result.extractedProducts);
        }
        if (isMultiScan && _availableCompanyEvents.any((e) => ProductSetMembership.needsMembers(e.promotionalRules))) {
          receiptCompanyEvents = [
            for (final e in _availableCompanyEvents)
              await ProductSetMembership.hydrateEvent(e, result.extractedProducts),
          ];
        }
      }

      final previewImgUrl = 'data:$mimeType;base64,${base64Encode(bytes)}';
      // 2.0.148+208: built lazily, only when the multi-bundle upload failed.
      List<String> previewUrls() => allBytesList
          .map((b) => 'data:image/jpeg;base64,${base64Encode(b)}')
          .toList();

      // Asynchronously stage any newly harvested branch metadata for admin review & merge
      if (_canHarvestCatalog) {
        unawaited(
          ref
              .read(retailChainsServiceProvider)
              .stageBranchEnrichment(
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
        final activeCountry = ref.read(activeCountryProvider);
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
          allImagesList: allImagesList,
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
          currencySymbol: activeCountry.currencySymbol,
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
          allImagesList: allImagesList,
          activeEvent: _activeEvent!,
          rejectionReason: rejectionReasonText,
          unfulfilledConditions: unfulfilledList,
          totalValue: result.targetCompanyTotal,
        );

        _showIssue(
          _kindForInvalidResult(
            result,
            unfulfilledList,
            effectiveCampaignMinSpend,
          ),
          chips: _receiptChips(
            result,
            minimumSpend: effectiveCampaignMinSpend,
            currency: activeCountry.currencySymbol,
          ),
          extraReasons: <String>{
            ...unfulfilledList,
            ...conditions.map((c) => c.description),
          }.toList(),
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
          subtitle: _isAr
              ? kUnreadableReceiptNumberAr
              : 'The receipt number could not be read. Retake a clear photo showing the full receipt number.',
          onPrimary: _clearPhotosForRetake,
        );
        return;
      }
      run.step = ReceiptSaveStep.dupCheck;
      {
        final duplicateCheck =
            await ReceiptDeduplicationHelper.checkReceiptDuplicate(
              firestore: firestore,
              receiptNumber: candidateReceiptNumber,
              companySlug: primaryTargetEvent.companySlug,
              campaignId: isMultiScan ? null : _activeEvent?.id,
              isMultiScan: isMultiScan,
            );

        // 2.0.149: the same-campaign receipt is re-uploaded through
        // replaceReceipt below (rejected -> re-upload, approved -> replace).
        // 2.0.152: approved receipts are locked for non-admins (server decides).
        if (duplicateCheck.isDuplicate &&
            (duplicateCheck.locked ||
                !(duplicateCheck.exactDocExists && !isMultiScan))) {
          if (!mounted) return;

          _showAlreadyRedeemed(duplicateCheck);
          _resetFormForNextCustomer();
          return;
        }
      }

      if (isMultiScan) {
        final summary = MultiCampaignReceiptEvaluator.evaluateAll(
          result: result,
          campaigns: receiptCompanyEvents,
        );

        if (summary.isMultiMatch) {
          // Upload to Firebase Storage
          setState(() {
            _aiPhaseText = '2/3 جاري حفظ صورة الفاتورة في التخزين السحابي...';
          });

          final receiptNumber = result.receiptNumber.trim();
          final cleanReceiptNumber =
              (receiptNumber.isNotEmpty
                      ? receiptNumber
                      : "INV_${DateTime.now().millisecondsSinceEpoch}")
                  .replaceAll(RegExp(r'[/\\?%*:|"<>]'), '_');

          final List<String> uploadedImageUrls = [];
          final List<String> uploadedStoragePaths = [];

          run.step = ReceiptSaveStep.storage;
          await Future.wait(
            List.generate(allBytesList.length, (index) async {
              final partNum = index + 1;
              final sPath = allBytesList.length == 1
                  ? 'receipts/${primaryTargetEvent.companySlug}/multi_bundles/$cleanReceiptNumber.jpg'
                  : 'receipts/${primaryTargetEvent.companySlug}/multi_bundles/${cleanReceiptNumber}_part$partNum.jpg';
              try {
                final storage = ref.read(firebaseStorageProvider);
                final storageRef = storage.ref().child(sPath);
                final metadata = SettableMetadata(
                  contentType: 'image/jpeg',
                  customMetadata: {
                    'receiptNumber': receiptNumber,
                    'companySlug': primaryTargetEvent.companySlug,
                    'targetCompany': primaryTargetEvent.targetCompany,
                    'totalValue': result.targetCompanyTotal.toString(),
                    'partIndex': '$partNum',
                    'totalParts': '${allBytesList.length}',
                    'uploadedAt': DateTime.now().toIso8601String(),
                    'uploaderUid':
                        ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
                  },
                );

                await storageRef
                    .putData(allBytesList[index], metadata)
                    .timeout(const Duration(seconds: 15));
                final url = await storageRef.getDownloadURL().timeout(
                  const Duration(seconds: 10),
                );
                uploadedImageUrls.add(url);
                uploadedStoragePaths.add(sPath);
              } catch (e) {
                debugPrint(
                  'Firebase Storage upload notice for part $partNum: $e',
                );
                if (allBytesList[index].lengthInBytes <= 400 * 1024) {
                  uploadedImageUrls.add(
                    'data:image/jpeg;base64,${base64Encode(allBytesList[index])}',
                  );
                } else {
                  uploadedImageUrls.add('');
                }
                uploadedStoragePaths.add(sPath);
              }
            }),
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
            _receiptPreviewBytes.clear();
            _selectedPreviewIndex = 0;
            _isAiLoading = false;
            _aiPhaseText = '';
          });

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
                imageUrls: uploadedImageUrls.isNotEmpty
                    ? uploadedImageUrls
                    : previewUrls(),
                initialAiMetadata: {
                  'store_chain_detected': result.storeChainDetected,
                  ...ReceiptBranchResolver.firestoreFields(
                    _activeEvent ?? widget.event,
                    detectedName: result.branchDetected,
                    receiptNumber: result.receiptNumber,
                  ),
                  if (_lastBranchLoad.isNotEmpty)
                    'branch_load': _lastBranchLoad,
                  if (_lastCatalogLoad.isNotEmpty)
                    'catalog_load': _lastCatalogLoad,
                  if (_lastPriceCheck.isNotEmpty)
                    'price_check': _lastPriceCheck,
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
          final activeCountry = ref.read(activeCountryProvider);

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
            allImagesList: allImagesList,
            recordEvent: primaryTargetEvent,
          )) {
            return;
          }

          _recordRejectedReceipt(
            result: result,
            allBytesList: allBytesList,
            allImagesList: allImagesList,
            activeEvent: primaryTargetEvent,
            rejectionReason: allUnfulfilled.join(' | '),
            unfulfilledConditions: allUnfulfilled,
            totalValue: result.targetCompanyTotal,
          );

          _showIssue(
            ReceiptIssueKind.multiNoMatch,
            chips: _receiptChips(
              result,
              minimumSpend: 0,
              currency: activeCountry.currencySymbol,
            ),
            extraReasons: conditions
                .map((c) => '${c.title}: ${c.description}')
                .toList(),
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
      if (minSpendGate > 0 && totalValue < minSpendGate) {
        if (!mounted) return;
        final activeCountry = ref.read(activeCountryProvider);
        final unfulfilledList = [
          'إجمالي مشتريات منتجات ${_activeEvent!.targetCompany} في الفاتورة ($totalValue ${activeCountry.currencySymbol}) أقل من الحد الأدنى المطلوب لدخول السحب ($minSpendGate ${activeCountry.currencySymbol}).',
        ];
        final conditions = [
          ValidationConditionItem(
            title: 'الحد الأدنى لقيمة المشتريات',
            description: unfulfilledList.first,
            icon: Icons.price_check_rounded,
            isMet: false,
            value:
                '$totalValue / $minSpendGate ${activeCountry.currencySymbol}',
          ),
        ];

        if (_tryNearMissRetake(
          result: result,
          reasons: unfulfilledList,
          campaigns: [_activeEvent!],
          allBytesList: allBytesList,
          allImagesList: allImagesList,
          recordEvent: _activeEvent!,
        )) {
          return;
        }

        // Asynchronously persist rejected transaction to Firestore & Storage for audit
        _recordRejectedReceipt(
          result: result,
          allBytesList: allBytesList,
          allImagesList: allImagesList,
          activeEvent: _activeEvent!,
          rejectionReason:
              'الحد الأدنى لقيمة المشتريات غير مستوفى ($totalValue / $minSpendGate ${activeCountry.currencySymbol})',
          unfulfilledConditions: unfulfilledList,
          totalValue: totalValue,
        );

        _showIssue(
          ReceiptIssueKind.belowMinimum,
          chips: _receiptChips(
            result,
            minimumSpend: minSpendGate,
            currency: activeCountry.currencySymbol,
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

      if (_activeEvent!.promotionalRules.isNotEmpty &&
          matchedRulesList.isEmpty) {
        if (!mounted) return;
        final activeCountry = ref.read(activeCountryProvider);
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
          allImagesList: allImagesList,
          recordEvent: _activeEvent!,
        )) {
          return;
        }

        // Asynchronously persist rejected transaction to Firestore & Storage for audit
        _recordRejectedReceipt(
          result: result,
          allBytesList: allBytesList,
          allImagesList: allImagesList,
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
          chips: _receiptChips(
            result,
            minimumSpend: minSpendGate,
            currency: activeCountry.currencySymbol,
          ),
          extraReasons: <String>{
            ...unfulfilledPromoList,
            ...conditions.map((c) => c.description),
          }.toList(),
        );
        _resetFormForNextCustomer();
        return;
      }

      final deterministicDocId =
          ReceiptDeduplicationHelper.getDeterministicDocId(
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
      if (receiptNumber.isNotEmpty) {
        final exact = await ReceiptDeduplicationHelper.checkReceiptDuplicate(
          firestore: firestore,
          receiptNumber: receiptNumber,
          companySlug: _activeEvent!.companySlug,
          campaignId: _activeEvent!.id,
          exactDocId: true,
        );
        // 2.0.149: an existing doc no longer blocks; it is re-uploaded or
        // replaced server-side (replaceReceipt) and its old version archived.
        existingExact = exact.isDuplicate ? exact : null;
        if (exact.isDuplicate && exact.locked) {
          if (!mounted) return;
          _showAlreadyRedeemed(exact);
          _resetFormForNextCustomer();
          return;
        }
      }

      // 2. Upload image to Firebase Storage named by Receipt Number and Campaign ID
      setState(() {
        _aiPhaseText = '2/3 جاري حفظ صورة الفاتورة في التخزين السحابي...';
      });

      final cleanReceiptNumber =
          (receiptNumber.isNotEmpty
                  ? receiptNumber
                  : "INV_${DateTime.now().millisecondsSinceEpoch}")
              .replaceAll(RegExp(r'[/\\?%*:|"<>]'), '_') +
          // Storage is create-only: a re-upload gets its own image file so the
          // previous version's image stays intact for the audit history.
          (existingExact != null
              ? '_r${DateTime.now().millisecondsSinceEpoch}'
              : '');

      final List<String> uploadedImageUrls = [];
      final List<String> uploadedStoragePaths = [];
      run.step = ReceiptSaveStep.storage;

      await Future.wait(
        List.generate(allBytesList.length, (index) async {
          final partNum = index + 1;
          final sPath = allBytesList.length == 1
              ? 'receipts/${_activeEvent!.companySlug}/${_activeEvent!.id}/$cleanReceiptNumber.jpg'
              : 'receipts/${_activeEvent!.companySlug}/${_activeEvent!.id}/${cleanReceiptNumber}_part$partNum.jpg';
          try {
            final storage = ref.read(firebaseStorageProvider);
            final storageRef = storage.ref().child(sPath);
            final metadata = SettableMetadata(
              contentType: 'image/jpeg',
              customMetadata: {
                'receiptNumber': receiptNumber,
                'campaignId': _activeEvent!.id,
                'companySlug': _activeEvent!.companySlug,
                'targetCompany': _activeEvent!.targetCompany,
                'totalValue': totalValue.toString(),
                'partIndex': '$partNum',
                'totalParts': '${allBytesList.length}',
                'uploadedAt': DateTime.now().toIso8601String(),
                'uploaderUid':
                    ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
              },
            );

            await storageRef
                .putData(allBytesList[index], metadata)
                .timeout(const Duration(seconds: 15));
            final url = await storageRef.getDownloadURL().timeout(
              const Duration(seconds: 10),
            );
            uploadedImageUrls.add(url);
            uploadedStoragePaths.add(sPath);
          } catch (e) {
            debugPrint('Firebase Storage upload notice for part $partNum: $e');
            if (allBytesList[index].lengthInBytes <= 400 * 1024) {
              uploadedImageUrls.add(
                'data:image/jpeg;base64,${base64Encode(allBytesList[index])}',
              );
            } else {
              uploadedImageUrls.add('');
            }
            uploadedStoragePaths.add(sPath);
          }
        }),
      );

      final String primaryImageUrl = uploadedImageUrls.isNotEmpty
          ? uploadedImageUrls.first
          : '';
      final String primaryStoragePath = uploadedStoragePaths.isNotEmpty
          ? uploadedStoragePaths.first
          : '';

      // 3. Store transaction in Firestore with Duration & KPI metrics (Upsert)
      setState(() {
        _aiPhaseText = '3/3 جاري حفظ المعاملة وتجهيز الجائزة...';
      });

      // For rule campaigns chances == capped gift units (highest value first).
      final int ruleUnits = matchedRulesList.fold<int>(
        0,
        (acc, r) => acc + PromotionalRuleMatcher.matchedRuleUnits(r),
      );
      final int calculatedChances = settleCampaignChances(
        ruleUnits > 0
            ? ruleUnits
            : (result.chancesEarned > 0 ? result.chancesEarned : 1),
        allowMultipleChances: _activeEvent!.allowMultipleChances,
        maxChancesPerReceipt: _activeEvent!.maxChancesPerReceipt,
        exclusiveLadder:
            PromotionalRuleMatcher.hasExclusiveSpendLadder(
              _activeEvent!.promotionalRules,
            ) &&
            _activeEvent!.spendLadderMode != 'consuming',
      );
      final DocumentReference<Map<String, dynamic>> transactionRef = firestore
          .collection('receipts_transactions')
          .doc(deterministicDocId);

      final Map<String, dynamic> transactionData = {
        'app_version': AppVersionConfig.appVersion,
        if (RepDeviceId.value.isNotEmpty) 'rep_device_id': RepDeviceId.value,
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
        if (_lastCatalogLoad.isNotEmpty) 'catalog_load': _lastCatalogLoad,
        if (_lastPriceCheck.isNotEmpty) 'price_check': _lastPriceCheck,
        if (_lastNearMiss.isNotEmpty) 'near_miss': _lastNearMiss,
        if (primaryImageUrl.isNotEmpty) 'image_url': primaryImageUrl,
        if (primaryStoragePath.isNotEmpty) 'storage_path': primaryStoragePath,
        if (uploadedImageUrls.length > 1) 'image_urls': uploadedImageUrls,
        if (uploadedStoragePaths.length > 1)
          'storage_paths': uploadedStoragePaths,
        'parts_count': allBytesList.length,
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
        if (replaceMode != 'reupload') {
          await transactionRef.set(transactionData);
        }
        run.step = ReceiptSaveStep.after;
      } on FirebaseException catch (e) {
        if (!ReceiptDeduplicationHelper.isDuplicateWriteDenied(e) &&
            receiptErrorCode(e) != 'unauthenticated') {
          rethrow;
        }
        debugPrint('Receipt create denied: ${e.code}');
        if (!mounted) return;
        await _handleSaveDenied(e, transactionData, receiptNumber);
        return;
      }

      // Harvest discovered products asynchronously for the AI Product Discovery Hub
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

      if (!mounted) return;

      // Reset image preview immediately
      setState(() {
        _receiptImages.clear();
        _receiptImageBytes.clear();
        _receiptPreviewBytes.clear();
        _selectedPreviewIndex = 0;
      });

      // Route customer to prize game based on event settings or total purchase value
      final currentEvent = _activeEvent ?? widget.event;
      final currentEventId = currentEvent?.id ?? '';
      // Smart branch ID resolution (AIR-80 & Rule 8). No first-branch guess.
      final branchResolution = ReceiptBranchResolver.resolve(
        currentEvent,
        result.branchDetected,
        receiptNumber: result.receiptNumber,
      );
      final String? resolvedBranchId = branchResolution.id;
      final String resolvedCanonicalBranchName = branchResolution.name;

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
      final totalChances = settleCampaignChances(
        compositeBundle.matchedRules.isNotEmpty
            ? compositeBundle.totalChances
            : (result.chancesEarned > 0 ? result.chancesEarned : 1),
        allowMultipleChances: _activeEvent!.allowMultipleChances,
        maxChancesPerReceipt: _activeEvent!.maxChancesPerReceipt,
        exclusiveLadder:
            PromotionalRuleMatcher.hasExclusiveSpendLadder(
              _activeEvent!.promotionalRules,
            ) &&
            _activeEvent!.spendLadderMode != 'consuming',
      );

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
            : ((currentEvent?.allocatedPrizes.isNotEmpty ?? false)
                  ? currentEvent!.allocatedPrizes.first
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
              transactionId: transactionRef.id,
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
                transactionId: transactionRef.id,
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
              transactionId: transactionRef.id,
              eventId: currentEventId,
              prizes: candidateGifts.isNotEmpty ? candidateGifts : prizeNames,
              totalChances: totalChances,
              branchId: resolvedBranchId,
              customerPhone: enteredPhone,
              customerName: enteredName,
              enableWhatsAppWinnerNotification: isWaEnabled,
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
            (currentEvent != null && currentEvent.allocatedPrizes.isNotEmpty)
            ? currentEvent.filterGiftsByBranchStock(
                candidateGifts: candidateGifts,
                branch: branchIdentifier,
              )
            : candidateGifts;
        final finalWheelPrizes = branchFilteredPrizes;

        if (finalWheelPrizes.isEmpty &&
            (currentEvent?.allocatedPrizes.isNotEmpty ?? false)) {
          final branchDisplay = resolvedCanonicalBranchName.isNotEmpty
              ? resolvedCanonicalBranchName
              : result.branchDetected;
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
                    Text(
                      'عذراً، نفدت الهدايا بالفرع',
                      style: GoogleFonts.cairo(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ],
                ),
                content: Text(
                  'الفاتورة صحيحة ومطابقة لشروط العرض، ولكن جميع أصناف الهدايا المخصصة لـ ($branchDisplay) رصيدها صفر حالياً.\nيرجى التواصل مع إدارة الحملة لإعادة تعبئة رصيد الهدايا.',
                  style: GoogleFonts.cairo(fontSize: 14),
                ),
                actions: [
                  FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: Text(
                      'حسناً',
                      style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            );
          }
          _resetFormForNextCustomer();
          return;
        }

        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => SpinTheWheelScreen(
              transactionId: transactionRef.id,
              eventId: currentEventId,
              prizes: finalWheelPrizes,
              totalChances: totalChances,
              branchId: resolvedBranchId ?? branchIdentifier,
              branchName: resolvedCanonicalBranchName.isNotEmpty
                  ? resolvedCanonicalBranchName
                  : result.branchDetected,
              customerPhone: enteredPhone,
              customerName: enteredName,
              enableWhatsAppWinnerNotification: isWaEnabled,
            ),
          ),
        );
        _resetFormForNextCustomer();
      }
    } catch (e, stack) {
      debugPrint('Receipt processing error: $e\n$stack');
      if (mounted) {
        // 2.0.148: one silent retry after restoring the anonymous session.
        if (!isSessionRetry &&
            isRepSessionError(e) &&
            _receiptImages.isNotEmpty) {
          // 2.0.155: log the first failure too (the retry may hide it).
          unawaited(
            reportReceiptSaveFailure(
              step: 'first_try:${run.step}',
              code: repErrorCode(e),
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
        if (kind == ReceiptIssueKind.permission &&
            isDeviceCheckRejection(
              code: repErrorCode(e),
              currentUid: ref.read(firebaseAuthProvider).currentUser?.uid,
              afterSessionRefresh: isSessionRetry,
            )) {
          unawaited(
            reportReceiptSaveFailure(
              step: 'device_check:${run.step}',
              code: repErrorCode(e),
              error: '$e',
              uid: ref.read(firebaseAuthProvider).currentUser?.uid,
              receiptNumber: run.receiptNumber,
              campaignId: _activeEvent?.id,
              companySlug: _activeEvent?.companySlug,
            ),
          );
          _showIssue(
            ReceiptIssueKind.appCheck,
            errorCode: errorCodeWithStep(repErrorCode(e), run.step),
            onPrimary: _receiptImages.isNotEmpty
                ? _submitAndValidateReceipt
                : null,
          );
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
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isAiLoading = false;
          _aiPhase = 0;
          _aiPhaseText = '';
        });
      }
    }
  }

  bool get _isAr => ref.read(localeProvider).languageCode == 'ar';

  void _clearPhotosForRetake() {
    if (!mounted) return;
    setState(() {
      _receiptImages.clear();
      _receiptImageBytes.clear();
      _receiptPreviewBytes.clear();
      _selectedPreviewIndex = 0;
    });
  }

  void _showIssue(
    ReceiptIssueKind kind, {
    List<ReceiptCheckChip> chips = const [],
    List<ReceiptIssueDetail> details = const [],
    List<String> extraReasons = const [],
    String? subtitle,
    String? errorCode,
    VoidCallback? onPrimary,
  }) {
    if (!mounted) return;
    final spec = receiptIssueSpecs[kind]!;
    showReceiptIssueDialog(
      context: context,
      kind: kind,
      isArabic: _isAr,
      chips: chips,
      details: details,
      extraReasons: extraReasons.where((r) => r.trim().isNotEmpty).toList(),
      subtitleOverride: subtitle,
      errorCode: errorCode,
      onPrimary:
          onPrimary ??
          (spec.action == ReceiptIssueAction.retake
              ? _clearPhotosForRetake
              : null),
    );
  }

  String _fmtIso(String? iso) {
    final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
    if (d == null) return iso ?? '';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(d.day)}/${two(d.month)}/${d.year}  ${two(d.hour)}:${two(d.minute)}';
  }

  /// 2.0.147: classify a denied receipt create into an exact reason.
  Future<void> _handleSaveDenied(
    Object error,
    Map<String, dynamic> data,
    String receiptNumber,
  ) async {
    final firestore = ref.read(firestoreProvider);
    final ev = _activeEvent!;
    final dup = await ReceiptDeduplicationHelper.checkReceiptDuplicate(
      firestore: firestore,
      receiptNumber: receiptNumber,
      companySlug: ev.companySlug,
      campaignId: ev.id,
      exactDocId: true,
    );
    if (!mounted) return;
    if (dup.isDuplicate) {
      _showAlreadyUploaded(dup);
      return;
    }
    bool? campaignActive;
    try {
      final snap = await firestore.collection('events').doc(ev.id).get();
      final d = snap.data();
      campaignActive =
          snap.exists &&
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

  /// TAG-99 (1A): the catalog did not load; the receipt still goes on and
  /// the server re-checks it, but this must not pass unseen.
  void _showCatalogLoadWarning(String status) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isAr
              ? 'تعذر تحميل كتالوج منتجات الشركة ($status)، والفاتورة هتتراجع على السيرفر.'
              : 'The company product catalog could not be loaded ($status); the receipt will be checked on the server.',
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
    String fmtDate(String? iso) {
      final d = iso == null ? null : DateTime.tryParse(iso)?.toLocal();
      if (d == null) return iso ?? '';
      String two(int n) => n.toString().padLeft(2, '0');
      return '${two(d.day)}/${two(d.month)}/${d.year}  ${two(d.hour)}:${two(d.minute)}';
    }

    final currency = ref.read(activeCountryProvider).currencySymbol;
    String gift(String v) =>
        RegExp(r'^\d+(\.\d+)?$').hasMatch(v) ? '$v $currency' : v;
    _showIssue(
      ReceiptIssueKind.alreadyRedeemed,
      subtitle:
          subtitle ??
          (dup.locked && _isAr
              ? ReceiptDeduplicationHelper.lockedMessage(dup.receiptNumber)
              : null),
      details: [
        if (dup.receiptNumber.isNotEmpty)
          ReceiptIssueDetail(
            Icons.tag_rounded,
            'رقم الفاتورة',
            'Receipt no.',
            dup.receiptNumber,
          ),
        if ((dup.existingApprovedAt ?? '').isNotEmpty)
          ReceiptIssueDetail(
            Icons.verified_user_rounded,
            'تاريخ الاعتماد',
            'Approved on',
            fmtDate(dup.existingApprovedAt),
          ),
        if (dup.existingTotal != null)
          ReceiptIssueDetail(
            Icons.payments_rounded,
            'الإجمالي',
            'Total',
            '${dup.existingTotal} $currency',
          ),
        if ((dup.existingClaimedAt ?? '').isNotEmpty)
          ReceiptIssueDetail(
            Icons.event_available_rounded,
            'تاريخ الصرف',
            'Redeemed on',
            fmtDate(dup.existingClaimedAt),
          ),
        if ((dup.existingCampaignName ?? '').isNotEmpty)
          ReceiptIssueDetail(
            Icons.campaign_rounded,
            'الحملة',
            'Campaign',
            dup.existingCampaignName!,
          ),
        if ((dup.existingPrizeWon ?? '').isNotEmpty)
          ReceiptIssueDetail(
            Icons.card_giftcard_rounded,
            'الهدية / القسيمة',
            'Gift / voucher',
            gift(dup.existingPrizeWon!),
          ),
        if ((dup.existingBranch ?? '').isNotEmpty)
          ReceiptIssueDetail(
            Icons.storefront_rounded,
            'الفرع',
            'Branch',
            dup.existingBranch!,
          ),
        if ((dup.existingUploadedAt ?? '').isNotEmpty)
          ReceiptIssueDetail(
            Icons.schedule_rounded,
            'وقت الرفع السابق',
            'Uploaded at',
            fmtDate(dup.existingUploadedAt),
          ),
        if ((dup.existingStatus ?? '').isNotEmpty)
          ReceiptIssueDetail(
            Icons.verified_rounded,
            'حالة الفاتورة',
            'Status',
            receiptStatusLabel(
              dup.existingStatus!,
              isAr: AppStrings.of(ref).isAr,
            ),
          ),
      ],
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
    required List<XFile> allImagesList,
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
    final miss = ReceiptNearMiss.find(
      total: result.targetCompanyTotal,
      campaigns: campaigns,
    );
    if (miss == null) return false;
    _lastNearMiss = miss.toJson();
    final cur = ref.read(activeCountryProvider).currencySymbol;
    _recordRejectedReceipt(
      result: result,
      allBytesList: allBytesList,
      allImagesList: allImagesList,
      activeEvent: recordEvent,
      rejectionReason:
          'قريبة من الحد الأدنى (${miss.total.toStringAsFixed(2)} / ${miss.threshold.toStringAsFixed(2)} $cur) - طُلب إعادة التصوير',
      unfulfilledConditions: reasons,
      totalValue: result.targetCompanyTotal,
    );
    _showIssue(
      ReceiptIssueKind.nearMissRetake,
      chips: _receiptChips(result, minimumSpend: miss.threshold, currency: cur),
      extraReasons: [
        _isAr
            ? 'قرينا إجمالي منتجات العرض ${miss.total.toStringAsFixed(2)} $cur، والمطلوب ${miss.threshold.toStringAsFixed(2)} $cur. الفرق صغير، وغالباً سعر اتقرا غلط من الصورة.'
            : 'We read ${miss.total.toStringAsFixed(2)} $cur of offer products; ${miss.threshold.toStringAsFixed(2)} $cur is needed. The gap is small and is often a misread price.',
      ],
      onPrimary: _clearPhotosForRetake,
    );
    return true;
  }

  ReceiptIssueKind _kindForInvalidResult(
    AiReceiptAnalysisResult r,
    List<String> reasons,
    double minimumSpend,
  ) {
    final msg = '${r.message} ${reasons.join(' ')}';
    if (r.isHandwritten) return ReceiptIssueKind.handwritten;
    if (r.isTampered) return ReceiptIssueKind.tampered;
    if (r.isScreenCapture) return ReceiptIssueKind.screenCapture;
    if (!r.isThermalPosReceipt) return ReceiptIssueKind.notReceipt;
    final fromText = classifyConditionText(msg);
    if (fromText == ReceiptIssueKind.unreadable ||
        fromText == ReceiptIssueKind.incomplete ||
        fromText == ReceiptIssueKind.notReceipt) {
      return fromText;
    }
    final hasProducts =
        r.extractedProducts.any((p) => p.isTargetCompany) ||
        r.targetCompanyTotal > 0;
    if (!hasProducts) return ReceiptIssueKind.noProducts;
    if (_chainMet(r) == false) return ReceiptIssueKind.wrongChain;
    if (!r.isBranchMatched) return ReceiptIssueKind.wrongBranch;
    if (_dateMet(r) == false) return ReceiptIssueKind.outOfDate;
    if (minimumSpend > 0 && r.targetCompanyTotal < minimumSpend) {
      return ReceiptIssueKind.belowMinimum;
    }
    return reasons.isNotEmpty ? classifyConditionText(reasons.first) : fromText;
  }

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

  List<ReceiptCheckChip> _receiptChips(
    AiReceiptAnalysisResult r, {
    required double minimumSpend,
    required String currency,
  }) {
    String num(double v) =>
        v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);
    final chain = _chainMet(r);
    final date = _dateMet(r);
    final hasProducts =
        r.extractedProducts.any((p) => p.isTargetCompany) ||
        r.targetCompanyTotal > 0;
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
      if (minimumSpend > 0)
        ReceiptCheckChip(
          'الحد الأدنى',
          'Min. spend',
          r.targetCompanyTotal >= minimumSpend,
          value: '${num(r.targetCompanyTotal)}/${num(minimumSpend)} $currency',
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final activeCountry = ref.watch(activeCountryProvider);
    final strings = AppStrings.of(ref);
    final isAr = ref.isArabic;
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isMobile = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 960;

    if (_isLoadingEvent) {
      return Scaffold(
        backgroundColor: colorScheme.surface,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(color: colorScheme.primary),
              const SizedBox(height: 16),
              Text(
                strings.loadingCampaignData,
                style: GoogleFonts.cairo(color: colorScheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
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
        ),
      );
    }

    final event = _activeEvent!;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: SwitchPointHeader(
        // Header shows the platform name only (no subtitle line).
        subtitle: '',
        companyLogoUrl: event.companyLogoUrl,
        customActions: [
          // 1. Campaign Concept & Offer Rules Action Button (Brief & Conditions)
          Semantics(
            identifier: E2eIds.promoterBrief,
            container: true,
            child: Tooltip(
              message: isAr
                  ? 'فكرة وشروط العرض + دليل وقواعد الحملة'
                  : 'Offer brief, terms & campaign guide',
              waitDuration: const Duration(milliseconds: 400),
              child: IconButton.filledTonal(
                icon: Icon(
                  Icons.campaign_rounded,
                  size: isMobile ? 16 : 20,
                  color: colorScheme.primary,
                ),
                style: isMobile
                    ? IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        minimumSize: const Size(30, 30),
                        padding: const EdgeInsets.all(5),
                      )
                    : null,
                padding: EdgeInsets.all(isMobile ? 5 : 8),
                constraints: isMobile ? const BoxConstraints() : null,
                visualDensity: isMobile
                    ? VisualDensity.compact
                    : VisualDensity.standard,
                onPressed: () {
                  CampaignBriefDialog.show(context, event);
                },
              ),
            ),
          ),
          SizedBox(width: isMobile ? 2 : 6),

          // 2. Remaining Gift Inventory & Branch Balance Action Button
          Semantics(
            identifier: E2eIds.promoterGiftBalance,
            container: true,
            child: Tooltip(
              message: strings.promoterGiftsBalanceTooltip,
              waitDuration: const Duration(milliseconds: 400),
              child: IconButton.filledTonal(
                icon: Icon(
                  Icons.card_giftcard_rounded,
                  size: isMobile ? 16 : 20,
                  color: colorScheme.primary,
                ),
                style: isMobile
                    ? IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        minimumSize: const Size(30, 30),
                        padding: const EdgeInsets.all(5),
                      )
                    : null,
                padding: EdgeInsets.all(isMobile ? 5 : 8),
                constraints: isMobile ? const BoxConstraints() : null,
                visualDensity: isMobile
                    ? VisualDensity.compact
                    : VisualDensity.standard,
                onPressed: () {
                  CampaignGiftBalanceDialog.show(context, event);
                },
              ),
            ),
          ),
          SizedBox(width: isMobile ? 2 : 6),

          // 3. Invoices Log & Branch History Reference Action Button
          Semantics(
            identifier: E2eIds.promoterInvoices,
            container: true,
            child: Tooltip(
              message: strings.promoterInvoicesLogTooltip,
              waitDuration: const Duration(milliseconds: 400),
              child: IconButton.filledTonal(
                icon: Icon(
                  Icons.receipt_long_rounded,
                  size: isMobile ? 16 : 20,
                  color: colorScheme.primary,
                ),
                style: isMobile
                    ? IconButton.styleFrom(
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        minimumSize: const Size(30, 30),
                        padding: const EdgeInsets.all(5),
                      )
                    : null,
                padding: EdgeInsets.all(isMobile ? 5 : 8),
                constraints: isMobile ? const BoxConstraints() : null,
                visualDensity: isMobile
                    ? VisualDensity.compact
                    : VisualDensity.standard,
                onPressed: () {
                  PromoterInvoicesDialog.show(context, event);
                },
              ),
            ),
          ),
          SizedBox(width: isMobile ? 2 : 6),
        ],
      ),

      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: EdgeInsets.only(
                left: isMobile ? 12 : (isTablet ? 20 : 28),
                right: isMobile ? 12 : (isTablet ? 20 : 28),
                top: isMobile ? 10 : 24,
                bottom: isMobile ? 48 : 32,
              ),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 640),
                  child: Card(
                    elevation: isMobile ? 0 : 2,
                    color: isMobile
                        ? colorScheme.surfaceContainerLowest
                        : colorScheme.surfaceContainerLow,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(isMobile ? 20 : 28),
                      side: BorderSide(
                        color: colorScheme.outlineVariant.withValues(
                          alpha: isMobile ? 0.6 : 0.4,
                        ),
                      ),
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(isMobile ? 16 : 26),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 1. Header Banner (M3 Elevated Hero)
                          Container(
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 16 : 24,
                              vertical: isMobile ? 18 : 24,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  colorScheme.primary,
                                  colorScheme.primary.withValues(alpha: 0.88),
                                  colorScheme.tertiary,
                                ],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(
                                isMobile ? 18 : 22,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.28,
                                  ),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                if (event.companyLogoUrl.isNotEmpty) ...[
                                  Container(
                                    width: isMobile ? 64 : 76,
                                    height: isMobile ? 64 : 76,
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                      boxShadow: [
                                        BoxShadow(
                                          color: Colors.black.withValues(
                                            alpha: 0.18,
                                          ),
                                          blurRadius: 10,
                                          offset: const Offset(0, 4),
                                        ),
                                      ],
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.9,
                                        ),
                                        width: 2.5,
                                      ),
                                    ),
                                    child: ClipOval(
                                      child: Image.network(
                                        event.companyLogoUrl,
                                        fit: BoxFit.contain,
                                        errorBuilder:
                                            (context, error, stackTrace) =>
                                                Icon(
                                                  Icons.business_rounded,
                                                  size: isMobile ? 32 : 38,
                                                  color: colorScheme.primary,
                                                ),
                                      ),
                                    ),
                                  ),
                                ],
                                Text(
                                  event.welcomeTitle.isNotEmpty
                                      ? event.welcomeTitle
                                      : strings.campaignOffersTitle,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(
                                    color: colorScheme.onPrimary,
                                    fontSize: isMobile ? 19 : 23,
                                    fontWeight: FontWeight.bold,
                                    height: 1.3,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  event.welcomeMessage.isNotEmpty
                                      ? event.welcomeMessage
                                      : strings.uploadReceiptInstruction,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.cairo(
                                    color: colorScheme.onPrimary.withValues(
                                      alpha: 0.92,
                                    ),
                                    fontSize: isMobile ? 12.5 : 14,
                                    height: 1.4,
                                  ),
                                ),
                                if (event.minimumSpend > 0) ...[
                                  const SizedBox(height: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(
                                        alpha: 0.22,
                                      ),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.white.withValues(
                                          alpha: 0.35,
                                        ),
                                        width: 1,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.local_offer_rounded,
                                          size: 14,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 6),
                                        Flexible(
                                          child: Text(
                                            '${strings.minSpendPrefix} ${event.minimumSpend} ${activeCountry.currencySymbolFor(strings.languageCode)}',
                                            style: GoogleFonts.cairo(
                                              color: Colors.white,
                                              fontWeight: FontWeight.bold,
                                              fontSize: isMobile ? 11.5 : 12.5,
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

                          // 1.5. Dynamic Campaign Selector (Active when company has multiple active campaigns)
                          if (_availableCompanyEvents.length > 1) ...[
                            SizedBox(height: isMobile ? 14 : 18),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: isMobile ? 12 : 16,
                                vertical: isMobile ? 10 : 12,
                              ),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: colorScheme.primary.withValues(
                                    alpha: 0.35,
                                  ),
                                  width: 1.5,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(5),
                                        decoration: BoxDecoration(
                                          color: colorScheme.primary.withValues(
                                            alpha: 0.12,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.layers_rounded,
                                          size: 16,
                                          color: colorScheme.primary,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          isAr
                                              ? 'اختر الحملة / العرض المستهدف للفاتورة:'
                                              : 'Select Target Offer / Campaign:',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.cairo(
                                            fontSize: isMobile ? 9.5 : 10.5,
                                            fontWeight: FontWeight.w600,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 7,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: colorScheme.primaryContainer,
                                          borderRadius: BorderRadius.circular(
                                            8,
                                          ),
                                        ),
                                        child: Text(
                                          '${_availableCompanyEvents.length} ${isAr ? 'عروض متاحة' : 'Offers'}',
                                          style: GoogleFonts.cairo(
                                            fontSize: 10,
                                            fontWeight: FontWeight.bold,
                                            color:
                                                colorScheme.onPrimaryContainer,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  DropdownButtonFormField<String>(
                                    initialValue:
                                        (_isAutoMultiCampaignMode &&
                                            _availableCompanyEvents.length > 1)
                                        ? kAutoAllCampaignsId
                                        : _activeEvent?.id,
                                    isExpanded: true,
                                    decoration: InputDecoration(
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            horizontal: 12,
                                            vertical: 10,
                                          ),
                                      filled: true,
                                      fillColor: colorScheme.surface,
                                      border: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: colorScheme.outlineVariant,
                                        ),
                                      ),
                                      enabledBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: colorScheme.outlineVariant
                                              .withValues(alpha: 0.7),
                                        ),
                                      ),
                                      focusedBorder: OutlineInputBorder(
                                        borderRadius: BorderRadius.circular(12),
                                        borderSide: BorderSide(
                                          color: colorScheme.primary,
                                          width: 2,
                                        ),
                                      ),
                                    ),
                                    items: [
                                      if (_availableCompanyEvents.length > 1)
                                        DropdownMenuItem<String>(
                                          value: kAutoAllCampaignsId,
                                          child: Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(
                                                  3,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: colorScheme
                                                      .secondaryContainer,
                                                  borderRadius:
                                                      BorderRadius.circular(6),
                                                ),
                                                child: Icon(
                                                  Icons.auto_awesome_rounded,
                                                  size: 15,
                                                  color: colorScheme
                                                      .onSecondaryContainer,
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  isAr
                                                      ? '✨ فحص ذكي لكافة عروض الشركة (تحديد تلقائي)'
                                                      : '✨ Smart Auto-Match (All Company Offers)',
                                                  style: GoogleFonts.cairo(
                                                    fontSize: isMobile
                                                        ? 12
                                                        : 13,
                                                    fontWeight: FontWeight.bold,
                                                    color: colorScheme.primary,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ..._availableCompanyEvents.map((ev) {
                                        final minSpendStr = ev.minimumSpend > 0
                                            ? ' (${isAr ? 'حد أدنى' : 'Min'}: ${ev.minimumSpend.toInt()} ${activeCountry.currencySymbolFor(strings.languageCode)})'
                                            : '';
                                        return DropdownMenuItem<String>(
                                          value: ev.id,
                                          child: Row(
                                            children: [
                                              Icon(
                                                ev.gameType == 'wheel'
                                                    ? Icons.donut_large_rounded
                                                    : Icons
                                                          .card_giftcard_rounded,
                                                size: 16,
                                                color: colorScheme.primary,
                                              ),
                                              const SizedBox(width: 8),
                                              Expanded(
                                                child: Text(
                                                  '${ev.eventName}$minSpendStr',
                                                  style: GoogleFonts.cairo(
                                                    fontSize: isMobile
                                                        ? 12
                                                        : 13,
                                                    fontWeight: FontWeight.bold,
                                                    color:
                                                        colorScheme.onSurface,
                                                  ),
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ),
                                            ],
                                          ),
                                        );
                                      }),
                                    ],
                                    onChanged: (selectedId) {
                                      if (selectedId == kAutoAllCampaignsId) {
                                        setState(() {
                                          _isAutoMultiCampaignMode = true;
                                          _resetFormForNextCustomer();
                                        });
                                      } else if (selectedId != null &&
                                          (selectedId != _activeEvent?.id ||
                                              _isAutoMultiCampaignMode)) {
                                        final newActive =
                                            _availableCompanyEvents.firstWhere(
                                              (e) => e.id == selectedId,
                                            );
                                        setState(() {
                                          _isAutoMultiCampaignMode = false;
                                          _activeEvent = newActive;
                                          _resetFormForNextCustomer();
                                        });
                                      }
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ],

                          SizedBox(height: isMobile ? 18 : 24),

                          TextField(
                            controller: _customerNameController,
                            textInputAction: TextInputAction.next,
                            onChanged: (_) => setState(() {}),
                            style: GoogleFonts.cairo(fontSize: 12.5),
                            decoration: InputDecoration(
                              labelText: strings.customerNameOptional,
                              labelStyle: GoogleFonts.cairo(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              prefixIcon: Icon(
                                Icons.person_outline_rounded,
                                color: colorScheme.primary,
                                size: 18,
                              ),
                              suffixIcon:
                                  _customerNameController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 16,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      tooltip: isAr
                                          ? 'مسح اسم العميل'
                                          : 'Clear name',
                                      onPressed: () {
                                        _customerNameController.clear();
                                        setState(() {});
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.35),
                              isDense: true,
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 36,
                              ),
                              suffixIconConstraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: colorScheme.outlineVariant.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: colorScheme.primary,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: isMobile ? 8 : 10),

                          TextField(
                            controller: _customerPhoneController,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.done,
                            onChanged: (_) => setState(() {}),
                            inputFormatters: [
                              const ArabicToEnglishDigitsFormatter.digitsOnly(),
                            ],
                            style: GoogleFonts.cairo(fontSize: 12.5),
                            decoration: InputDecoration(
                              labelText: strings.customerPhoneLabel,
                              labelStyle: GoogleFonts.cairo(
                                fontSize: 12,
                                color: colorScheme.onSurfaceVariant,
                              ),
                              prefixIcon: Icon(
                                Icons.phone_outlined,
                                color: colorScheme.primary,
                                size: 18,
                              ),
                              suffixIcon:
                                  _customerPhoneController.text.isNotEmpty
                                  ? IconButton(
                                      icon: const Icon(
                                        Icons.clear_rounded,
                                        size: 16,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 32,
                                        minHeight: 32,
                                      ),
                                      tooltip: isAr
                                          ? 'مسح رقم الهاتف'
                                          : 'Clear phone',
                                      onPressed: () {
                                        _customerPhoneController.clear();
                                        setState(() {});
                                      },
                                    )
                                  : null,
                              filled: true,
                              fillColor: colorScheme.surfaceContainerHighest
                                  .withValues(alpha: 0.35),
                              isDense: true,
                              prefixIconConstraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 36,
                              ),
                              suffixIconConstraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 10,
                              ),
                              helperText: isAr
                                  ? '📲 يُنصح بكتابة رقم الهاتف لإرسال تهنئة الهدية للعميل عبر الواتساب فوراً'
                                  : '📲 Enter phone number for instant WhatsApp gift notification',
                              helperStyle: GoogleFonts.cairo(
                                fontSize: 10,
                                fontWeight: FontWeight.w500,
                                color: colorScheme.onTertiaryFixedVariant,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: colorScheme.outlineVariant,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: colorScheme.outlineVariant.withValues(
                                    alpha: 0.5,
                                  ),
                                ),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16),
                                borderSide: BorderSide(
                                  color: colorScheme.primary,
                                  width: 2,
                                ),
                              ),
                            ),
                          ),

                          SizedBox(height: isMobile ? 18 : 24),

                          // 3. Receipt Upload Dropzone (M3 Interactive Card)
                          Container(
                            decoration: BoxDecoration(
                              color: colorScheme.surfaceContainerLowest,
                              border: Border.all(
                                color: _receiptImages.isNotEmpty
                                    ? colorScheme.primary
                                    : colorScheme.outlineVariant.withValues(
                                        alpha: 0.7,
                                      ),
                                width: _receiptImages.isNotEmpty ? 2.0 : 1.2,
                              ),
                              borderRadius: BorderRadius.circular(22),
                              boxShadow: [
                                BoxShadow(
                                  color: colorScheme.shadow.withValues(
                                    alpha: 0.04,
                                  ),
                                  blurRadius: 16,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: _receiptImages.isEmpty
                                ? Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: isMobile ? 18 : 28,
                                      vertical: isMobile ? 24 : 32,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Container(
                                          padding: EdgeInsets.all(
                                            isMobile ? 14 : 18,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colorScheme.primaryContainer
                                                .withValues(alpha: 0.5),
                                            shape: BoxShape.circle,
                                          ),
                                          child: Icon(
                                            Icons.receipt_long_rounded,
                                            size: isMobile ? 36 : 44,
                                            color: colorScheme.primary,
                                          ),
                                        ),
                                        const SizedBox(height: 14),
                                        Text(
                                          strings.receiptAuditSubtitle,
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.cairo(
                                            fontSize: isMobile ? 14 : 15.5,
                                            fontWeight: FontWeight.bold,
                                            color: colorScheme.onSurface,
                                            height: 1.3,
                                          ),
                                        ),
                                        const SizedBox(height: 22),
                                        // 1. Primary Action: Camera Capture
                                        SizedBox(
                                          width: double.infinity,
                                          child: AnimatedPressable(
                                            onTap: () =>
                                                _pickImage(ImageSource.camera),
                                            child: FilledButton.icon(
                                              onPressed: () => _pickImage(
                                                ImageSource.camera,
                                              ),
                                              icon: const Icon(
                                                Icons.camera_alt_rounded,
                                                size: 22,
                                              ),
                                              label: Text(
                                                strings.captureReceiptAction,
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.cairo(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: isMobile
                                                      ? 14.5
                                                      : 16,
                                                ),
                                              ),
                                              style: FilledButton.styleFrom(
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 20,
                                                  vertical: isMobile ? 15 : 17,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(18),
                                                ),
                                                elevation: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        // 2. Secondary Action: Pick from Gallery / Files
                                        SizedBox(
                                          width: double.infinity,
                                          child: AnimatedPressable(
                                            onTap: () =>
                                                _pickImage(ImageSource.gallery),
                                            child: FilledButton.tonalIcon(
                                              onPressed: () => _pickImage(
                                                ImageSource.gallery,
                                              ),
                                              icon: const Icon(
                                                Icons.photo_library_rounded,
                                                size: 22,
                                              ),
                                              label: Text(
                                                strings.pickFromGalleryAction,
                                                textAlign: TextAlign.center,
                                                style: GoogleFonts.cairo(
                                                  fontWeight: FontWeight.bold,
                                                  fontSize: isMobile
                                                      ? 14.5
                                                      : 16,
                                                ),
                                              ),
                                              style: FilledButton.styleFrom(
                                                backgroundColor: colorScheme
                                                    .surfaceContainerHighest
                                                    .withValues(alpha: 0.85),
                                                foregroundColor:
                                                    colorScheme.primary,
                                                padding: EdgeInsets.symmetric(
                                                  horizontal: 20,
                                                  vertical: isMobile ? 15 : 17,
                                                ),
                                                shape: RoundedRectangleBorder(
                                                  borderRadius:
                                                      BorderRadius.circular(18),
                                                  side: BorderSide(
                                                    color: colorScheme.primary
                                                        .withValues(
                                                          alpha: 0.25,
                                                        ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (SyntheticReceiptFixture
                                            .enabled) ...[
                                          const SizedBox(height: 12),
                                          Semantics(
                                            identifier:
                                                E2eIds.useSyntheticReceipt,
                                            child: OutlinedButton.icon(
                                              onPressed:
                                                  _useSyntheticReceiptForE2e,
                                              icon: const Icon(
                                                Icons.science_rounded,
                                              ),
                                              label: const Text(
                                                'فاتورة تجريبية (emulator)',
                                              ),
                                            ),
                                          ),
                                        ],
                                        const SizedBox(height: 16),
                                        // Long Receipt Tip
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colorScheme
                                                .surfaceContainerHighest
                                                .withValues(alpha: 0.5),
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: colorScheme.outlineVariant
                                                  .withValues(alpha: 0.4),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                Icons.lightbulb_outline_rounded,
                                                size: 16,
                                                color: colorScheme.primary,
                                              ),
                                              const SizedBox(width: 8),
                                              Flexible(
                                                child: Text(
                                                  strings.longReceiptTip,
                                                  style: GoogleFonts.cairo(
                                                    fontSize: 12,
                                                    color: colorScheme
                                                        .onSurfaceVariant,
                                                    fontWeight: FontWeight.w600,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  )
                                : SizedBox(
                                    height: isMobile ? 300 : 360,
                                    child: Stack(
                                      alignment: Alignment.center,
                                      children: [
                                        ClipRRect(
                                          borderRadius: BorderRadius.circular(
                                            18,
                                          ),
                                          child: _buildReceiptImage(
                                            _receiptImages[_selectedPreviewIndex],
                                            fit: BoxFit.contain,
                                            width: double.infinity,
                                          ),
                                        ),
                                        // Top part indicator badge and remove button
                                        Positioned(
                                          top: 10,
                                          left: 10,
                                          right: 10,
                                          child: Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 10,
                                                      vertical: 4,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.75),
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                ),
                                                child: Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Icon(
                                                      Icons.layers_rounded,
                                                      size: 14,
                                                      color: colorScheme
                                                          .primaryFixedDim,
                                                    ),
                                                    const SizedBox(width: 6),
                                                    Text(
                                                      strings.isAr
                                                          ? 'جزء ${_selectedPreviewIndex + 1} من ${_receiptImages.length}'
                                                          : 'Part ${_selectedPreviewIndex + 1} of ${_receiptImages.length}',
                                                      style: GoogleFonts.cairo(
                                                        color: Colors.white,
                                                        fontSize: 11.5,
                                                        fontWeight:
                                                            FontWeight.bold,
                                                      ),
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              Tooltip(
                                                message:
                                                    strings.deletePartTooltip,
                                                waitDuration: const Duration(
                                                  milliseconds: 400,
                                                ),
                                                child: IconButton.filled(
                                                  icon: const Icon(
                                                    Icons.close_rounded,
                                                    color: Colors.white,
                                                    size: 18,
                                                  ),
                                                  style: IconButton.styleFrom(
                                                    backgroundColor:
                                                        colorScheme.error,
                                                    padding:
                                                        const EdgeInsets.all(6),
                                                  ),
                                                  onPressed: () => _removePart(
                                                    _selectedPreviewIndex,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        // Bottom retake button
                                        Positioned(
                                          bottom: 10,
                                          child: InkWell(
                                            onTap: _showImageSourcePicker,
                                            borderRadius: BorderRadius.circular(
                                              20,
                                            ),
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                    horizontal: 14,
                                                    vertical: 6,
                                                  ),
                                              decoration: BoxDecoration(
                                                color: colorScheme.surface
                                                    .withValues(alpha: 0.9),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                                border: Border.all(
                                                  color: colorScheme.primary
                                                      .withValues(alpha: 0.4),
                                                ),
                                                boxShadow: [
                                                  BoxShadow(
                                                    color: Colors.black
                                                        .withValues(
                                                          alpha: 0.15,
                                                        ),
                                                    blurRadius: 8,
                                                    offset: const Offset(0, 2),
                                                  ),
                                                ],
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.cached_rounded,
                                                    size: 16,
                                                    color: colorScheme.primary,
                                                  ),
                                                  const SizedBox(width: 6),
                                                  Text(
                                                    strings.isAr
                                                        ? 'إعادة التقاط / تغيير'
                                                        : 'Retake / Change',
                                                    style: GoogleFonts.cairo(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      color:
                                                          colorScheme.primary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                          ),

                          // Multi-part thumbnails strip & Add next part controls
                          if (_receiptImages.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            if (_receiptImages.length > 1) ...[
                              SizedBox(
                                height: 74,
                                child: ListView.separated(
                                  scrollDirection: Axis.horizontal,
                                  itemCount: _receiptImages.length,
                                  separatorBuilder: (context, _) =>
                                      const SizedBox(width: 8),
                                  itemBuilder: (context, index) {
                                    final isSelected =
                                        index == _selectedPreviewIndex;
                                    return InkWell(
                                      onTap: () => setState(
                                        () => _selectedPreviewIndex = index,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                      child: Container(
                                        width: 60,
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: isSelected
                                                ? colorScheme.primary
                                                : colorScheme.outlineVariant,
                                            width: isSelected ? 2.5 : 1,
                                          ),
                                          color: isSelected
                                              ? colorScheme.primaryContainer
                                                    .withValues(alpha: 0.3)
                                              : colorScheme
                                                    .surfaceContainerHighest,
                                        ),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            ClipRRect(
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              child: _buildReceiptImage(
                                                _receiptImages[index],
                                                fit: BoxFit.cover,
                                                compact: true,
                                              ),
                                            ),
                                            Positioned(
                                              bottom: 2,
                                              left: 2,
                                              right: 2,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      vertical: 1,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: Colors.black
                                                      .withValues(alpha: 0.75),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                ),
                                                child: Text(
                                                  strings.partIndexLabel(
                                                    index + 1,
                                                  ),
                                                  style: GoogleFonts.cairo(
                                                    fontSize: 10,
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                  ),
                                                  textAlign: TextAlign.center,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              ),
                              const SizedBox(height: 10),
                            ],

                            // Add next part button & Clear all action (Responsive column layout)
                            if (_receiptImages.length < 4) ...[
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.tonalIcon(
                                  onPressed: _showAddPartModal,
                                  icon: const Icon(
                                    Icons.add_a_photo_rounded,
                                    size: 20,
                                  ),
                                  label: Text(
                                    strings.addNextReceiptPartBtn,
                                    style: GoogleFonts.cairo(
                                      fontSize: isMobile ? 13.5 : 14.5,
                                      fontWeight: FontWeight.bold,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  style: FilledButton.styleFrom(
                                    padding: EdgeInsets.symmetric(
                                      vertical: isMobile ? 12 : 14,
                                      horizontal: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 6),
                            ],
                            Center(
                              child: TextButton.icon(
                                onPressed: _clearAllParts,
                                icon: Icon(
                                  Icons.delete_sweep_rounded,
                                  size: 18,
                                  color: colorScheme.error,
                                ),
                                label: Text(
                                  strings.clearAllPartsBtn,
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: colorScheme.error,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: colorScheme.error,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 6,
                                  ),
                                ),
                              ),
                            ),
                          ],

                          // 4. M3 Action Button & Progress Tracker
                          if (_receiptImages.isNotEmpty) ...[
                            SizedBox(height: isMobile ? 16 : 22),
                            if (_isAiLoading) ...[
                              OptimisticReceiptScannerCard(
                                imageBytes: _previewImageBytes,
                                activePhase: _aiPhase,
                                statusText: _aiPhaseText,
                                calibrationResult: _latestCalibration,
                              ),
                              const SizedBox(height: 16),
                            ],
                            M3ActionButton(
                              width: double.infinity,
                              label: _isAiLoading
                                  ? strings.auditingProgressText
                                  : (_receiptImages.length > 1
                                        ? strings.analyzeMultiPartsBtn(
                                            _receiptImages.length,
                                          )
                                        : strings.auditReceiptActionBtn),
                              icon: Icons.auto_awesome_rounded,
                              isLoading: _isAiLoading,
                              variant: M3ButtonVariant.filled,
                              height: isMobile ? 50 : 54,
                              onPressed: _isAiLoading
                                  ? null
                                  : _submitAndValidateReceipt,
                            ),
                          ],

                          // 5. Terms & Conditions (M3 Card Note)
                          if (event.termsAndConditions.isNotEmpty) ...[
                            SizedBox(height: isMobile ? 18 : 24),
                            Container(
                              padding: EdgeInsets.all(isMobile ? 14 : 18),
                              decoration: BoxDecoration(
                                color: colorScheme.surfaceContainerHighest
                                    .withValues(alpha: 0.35),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: colorScheme.outlineVariant.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Icon(
                                        Icons.gavel_rounded,
                                        size: 18,
                                        color: colorScheme.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${strings.participationTermsTitle}:',
                                          style: GoogleFonts.cairo(
                                            fontWeight: FontWeight.bold,
                                            fontSize: isMobile ? 12.5 : 13.5,
                                            color: colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    event.termsAndConditions,
                                    style: GoogleFonts.cairo(
                                      color: colorScheme.onSurfaceVariant,
                                      fontSize: isMobile ? 11.5 : 12.5,
                                      height: 1.45,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (!isMobile) const SwitchPointFooter(),
        ],
      ),
    );
  }

  Future<void> _recordRejectedReceipt({
    required AiReceiptAnalysisResult result,
    required List<Uint8List> allBytesList,
    required List<XFile> allImagesList,
    required EventModel activeEvent,
    required String rejectionReason,
    required List<String> unfulfilledConditions,
    required double totalValue,
  }) async {
    try {
      final firestore = ref.read(firestoreProvider);
      final receiptNumber = result.receiptNumber.trim();
      final cleanReceiptNumber =
          (receiptNumber.isNotEmpty
                  ? receiptNumber
                  : "REJ_${DateTime.now().millisecondsSinceEpoch}")
              .replaceAll(RegExp(r'[/\\?%*:|"<>]'), '_');

      final List<String> uploadedImageUrls = [];
      final List<String> uploadedStoragePaths = [];

      await Future.wait(
        List.generate(allBytesList.length, (index) async {
          final partNum = index + 1;
          final sPath = allBytesList.length == 1
              ? 'receipts/${activeEvent.companySlug}/${activeEvent.id}/$cleanReceiptNumber.jpg'
              : 'receipts/${activeEvent.companySlug}/${activeEvent.id}/${cleanReceiptNumber}_part$partNum.jpg';
          try {
            final storage = ref.read(firebaseStorageProvider);
            final storageRef = storage.ref().child(sPath);
            final metadata = SettableMetadata(
              contentType: 'image/jpeg',
              customMetadata: {
                'receiptNumber': receiptNumber,
                'campaignId': activeEvent.id,
                'companySlug': activeEvent.companySlug,
                'targetCompany': activeEvent.targetCompany,
                'totalValue': totalValue.toString(),
                'status': 'rejected',
                'partIndex': '$partNum',
                'totalParts': '${allBytesList.length}',
                'uploadedAt': DateTime.now().toIso8601String(),
                'uploaderUid':
                    ref.read(firebaseAuthProvider).currentUser?.uid ?? '',
              },
            );

            if (kIsWeb) {
              await storageRef
                  .putData(allBytesList[index], metadata)
                  .timeout(const Duration(seconds: 10));
            } else if (index < allImagesList.length) {
              await storageRef
                  .putFile(File(allImagesList[index].path), metadata)
                  .timeout(const Duration(seconds: 10));
            }
            final url = await storageRef.getDownloadURL().timeout(
              const Duration(seconds: 8),
            );
            uploadedImageUrls.add(url);
            uploadedStoragePaths.add(sPath);
          } catch (e) {
            debugPrint(
              'Storage upload for rejected receipt part $partNum skipped or timed out: $e',
            );
            final fallbackUrl =
                'data:image/jpeg;base64,${base64Encode(allBytesList[index])}';
            uploadedImageUrls.add(fallbackUrl);
            uploadedStoragePaths.add(sPath);
          }
        }),
      );

      final String primaryImageUrl = uploadedImageUrls.isNotEmpty
          ? uploadedImageUrls.first
          : '';
      final String primaryStoragePath = uploadedStoragePaths.isNotEmpty
          ? uploadedStoragePaths.first
          : '';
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
        'extracted_products': result.extractedProducts
            .map((p) => p.toJson())
            .toList(),
        'store_chain_detected': result.storeChainDetected,
        ...ReceiptBranchResolver.firestoreFields(
          _activeEvent ?? widget.event,
          detectedName: result.branchDetected,
          receiptNumber: result.receiptNumber,
        ),
        'is_branch_matched': result.isBranchMatched,
        if (_lastBranchLoad.isNotEmpty) 'branch_load': _lastBranchLoad,
        if (_lastCatalogLoad.isNotEmpty) 'catalog_load': _lastCatalogLoad,
        if (_lastPriceCheck.isNotEmpty) 'price_check': _lastPriceCheck,
        if (_lastNearMiss.isNotEmpty) 'near_miss': _lastNearMiss,
        'is_handwritten': result.isHandwritten,
        'is_thermal_pos_receipt': result.isThermalPosReceipt,
        'is_tampered': result.isTampered,
        'is_screen_capture': result.isScreenCapture,
        'fraud_risk_score': result.fraudRiskScore,
        'fraud_reasons': result.fraudReasons,
        'retail_chain_name': activeEvent.retailChainName,
        if (primaryImageUrl.isNotEmpty) 'image_url': primaryImageUrl,
        if (primaryStoragePath.isNotEmpty) 'storage_path': primaryStoragePath,
        if (uploadedImageUrls.length > 1) 'image_urls': uploadedImageUrls,
        if (uploadedStoragePaths.length > 1)
          'storage_paths': uploadedStoragePaths,
        'parts_count': allBytesList.length,
        'customerPhone': _customerPhoneController.text.toEnglishDigits().trim(),
        'customerName': _customerNameController.text.trim(),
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
      await docRef.set(transactionData);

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
