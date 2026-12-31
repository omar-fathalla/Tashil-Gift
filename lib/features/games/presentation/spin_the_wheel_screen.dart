import 'package:al_mraay/core/utils/claim_retry.dart';
import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart' show GetOptions, Source;
import 'package:cloud_functions/cloud_functions.dart' show FirebaseFunctionsException;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/rep_label.dart';
import '../../../core/services/rep_campaign_source.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/branch_stock_gate.dart';
import '../../../core/services/company_gifts_service.dart';
import '../../../core/services/game_audio_service.dart';
import '../../../core/services/receipt_save_failure.dart' show isLostConnectionOnIphone;
import '../../../core/widgets/game_sound_controls.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/animations/m3_motion.dart';
import '../../../core/widgets/switch_point_branding.dart';
import '../../../core/widgets/rep_app_scope.dart';
import '../../admin/domain/campaign_branding.dart';
import '../../admin/domain/event_model.dart';
import '../../client_portal/presentation/widgets/chances_cancelled_dialog.dart';
import '../../company_portal/domain/whatsapp_gateway_service.dart';
import '../../company_portal/domain/whatsapp_winner_notification_service.dart';
import 'winner_celebration_dialog.dart';
import 'game_demo_banner.dart';
import 'widgets/prize_wheel.dart';
import 'widgets/chances_card.dart';
import 'widgets/wheel_logo_strip.dart';
import '../domain/wheel_palette.dart';
import 'widgets/leave_with_chances_dialog.dart';

class SpinTheWheelScreen extends ConsumerStatefulWidget {
  final String transactionId;
  final String eventId;
  final List<String> prizes;
  final int totalChances;
  /// TAG-211: gifts this receipt already gave (a resumed receipt). They are
  /// counted in [totalChances].
  final List<String> wonPrizes;
  final bool isDemo;
  final String? branchId;
  final String? branchName;
  final String? customerPhone;
  final String? customerName;
  final bool? enableWhatsAppWinnerNotification;

  /// The campaign's stock rows, for what the win message says about the gift.
  final List<AllocatedPrize> stockRows;

  /// TAG-169: the campaign's look, passed by the caller so the first frame is
  /// already right. The campaign read on this screen refreshes both.
  final String brandColor;
  final List<String> wheelLogoUrls;

  /// TAG-182: the campaign rules this receipt met. Their gifts all show on the
  /// wheel. Empty when the caller does not know them.
  final List<PromotionalRuleItem> appliedRules;

  const SpinTheWheelScreen({
    super.key,
    this.transactionId = '',
    this.eventId = '',
    this.prizes = const [],
    this.totalChances = 1,
    this.wonPrizes = const [],
    this.isDemo = false,
    this.branchId,
    this.branchName,
    this.customerPhone,
    this.customerName,
    this.enableWhatsAppWinnerNotification,
    this.stockRows = const [],
    this.brandColor = '',
    this.wheelLogoUrls = const [],
    this.appliedRules = const [],
  });

  @override
  ConsumerState<SpinTheWheelScreen> createState() => _SpinTheWheelScreenState();
}

class _SpinTheWheelScreenState extends ConsumerState<SpinTheWheelScreen>
    with SingleTickerProviderStateMixin {
  final StreamController<int> selected = StreamController<int>();

  /// The gifts sent to the server as spin candidates.
  List<String> _items = [];

  /// TAG-182: gifts shown beside [_items] and never sent to the server. Only
  /// filled when the server picks, so the device can never pick one of them.
  List<String> _extraItems = const [];

  List<String> get _displayItems {
    final shown = _extraItems.isEmpty ? _items : [..._items, ..._extraItems];
    if (shown.isEmpty) return const [];
    if (shown.length == 1) {
      // FortuneWheel asserts items.length > 1; duplicate single item into 2 slices
      return [shown.first, shown.first];
    }
    return shown;
  }

  /// TAG-185: the tiers this receipt met have no gift left in the branch.
  bool _tierOutOfStock = false;

  bool _isSpinning = false;
  bool _gamePlayed = false;
  int _prizeIndex = 0;
  late int _remainingChances;
  int _currentRound = 1;
  final List<String> _wonPrizes = [];
  final Map<String, String> _prizeImages = {};
  Timer? _tickTimer;

  /// TAG-290, the app: the slice under the pointer and the last tick's time.
  int? _focusedSlice;
  DateTime? _lastTickAt;
  static const Duration _minTickGap = Duration(milliseconds: 90);

  /// TAG-173: true from the moment a spin is sent to the wheel until that spin
  /// stops. Any other animation end must not claim a gift.
  bool _spinSent = false;

  /// TAG-183: chances the server left open after the last spin. It closes the
  /// ones whose gifts ran out in this branch.
  int? _serverRemaining;
  Timer? _spinEndTimer;

  /// TAG-217: no wait before the spin may hold the button for ever. A claim
  /// that passes its limit may still be recorded on the server; the next press
  /// sends the same `spinIndex` and gets that same gift (TAG-190).
  static const _campaignReadLimit = Duration(seconds: 8);
  static const _claimLimit = Duration(seconds: 20);
  static const _receiptReadLimit = Duration(seconds: 5);
  static const _slowHintAfter = Duration(seconds: 6);
  Timer? _slowTimer;
  bool _slowConnection = false;
  bool _whatsappSent = false;
  bool? _enableWhatsAppWinnerNotification;
  String? _resolvedCustomerPhone;
  late String _brandColor;
  late List<String> _wheelLogoUrls;

  /// Keeps the running spin when the layout changes: the wheel's stream has
  /// one listener for its whole life, so a rebuilt wheel would miss the stop.
  final GlobalKey _wheelKey = GlobalKey();

  bool get _isWhatsAppEnabled =>
      _enableWhatsAppWinnerNotification ?? widget.enableWhatsAppWinnerNotification ?? true;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _resolvedCustomerPhone = widget.customerPhone;
    _brandColor = widget.brandColor;
    _wheelLogoUrls = CampaignBranding.normalizeLogos(widget.wheelLogoUrls);
    _enableWhatsAppWinnerNotification = widget.enableWhatsAppWinnerNotification;
    _loadPrizeImages();
    _preloadMetadataForWhatsApp();
    _wonPrizes.addAll(widget.wonPrizes);
    _remainingChances = ((widget.totalChances > 0 ? widget.totalChances : 1) - _wonPrizes.length).clamp(0, 999);
    _currentRound = _wonPrizes.length + 1;
    final rawList = widget.prizes.isNotEmpty
        ? widget.prizes
        : ['قسيمة شراء 100 ج.م', 'خلاط كهربائي', 'شاشة ذكية', 'طقم حافظات طعام', 'ساعة يد فاخرة', 'كوب حراري'];
    final seen = <String>{};
    _items = rawList.where((p) => p.trim().isNotEmpty && seen.add(p.trim())).toList();

    _loadLiveBranchStockPrizes();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.06).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  /// The campaign tracks stock (allocatedPrizes). Then the server picks the
  /// gift for every spin (TAG-154). Legacy campaigns keep the device pick.
  bool _hasAllocation = false;

  /// TAG-175: the campaign was read at least once. Until then nobody knows
  /// who picks the gift, so a real receipt must not spin.
  bool _campaignRead = false;
  Future<void>? _liveLoad;

  /// The gift the server picked for the spin in progress.
  String? _serverPrize;

  /// A real receipt of a campaign: the spin ends in a claim.
  bool get _needsCampaign =>
      !widget.isDemo && widget.transactionId.isNotEmpty && widget.eventId.isNotEmpty;

  bool get _serverPicks => _needsCampaign && _hasAllocation;

  Future<void> _loadLiveBranchStockPrizes() {
    return _liveLoad = _doLoadLiveBranchStockPrizes();
  }

  Future<void> _doLoadLiveBranchStockPrizes() async {
    if (widget.isDemo || widget.eventId.isEmpty) return;
    try {
      final branchIdentifier = (widget.branchName != null && widget.branchName!.trim().isNotEmpty)
          ? widget.branchName!.trim()
          : (widget.branchId ?? '');
      final data = await readCampaignData(ref, widget.eventId, branch: branchIdentifier);
      if (data == null || !mounted) return;
      final event = EventModel.fromFirestoreMap(widget.eventId, data);
      if (event.tracksStock) _hasAllocation = true;
      _campaignRead = true;
      if (event.brandColor != _brandColor || !listEquals(event.wheelLogoUrls, _wheelLogoUrls)) {
        setState(() {
          _brandColor = event.brandColor;
          _wheelLogoUrls = event.wheelLogoUrls;
        });
      }

      if (!event.tracksStock) return;

      final base = _items.isNotEmpty ? _items : widget.prizes;
      final byRule = widget.appliedRules.isNotEmpty && event.giftsDependOnRule;
      final List<String> updatedList;
      if (event.strictBranchStock) {
        // TAG-154: every gift of this branch stays on the wheel, stock or
        // not. The server never lands on one without stock.
        updatedList = event.wheelGiftNamesForBranch(
          shownGifts: base,
          branch: branchIdentifier,
          appliedRules: widget.appliedRules,
        );
      } else {
        final filteredCandidates = event.filterGiftsByBranchStock(
          candidateGifts: base,
          branch: branchIdentifier,
          appliedRules: widget.appliedRules,
        );
        updatedList = filteredCandidates.isNotEmpty || byRule
            ? filteredCandidates
            : event.availablePrizeNamesForBranch(branchIdentifier);
      }

      final seen = <String>{};
      final cleaned = updatedList.where((p) => p.trim().isNotEmpty && seen.add(p.trim())).toList();

      // TAG-185: no gift of its tiers is left, so the wheel doesn't open on
      // old names. After the first spin the server closes the chances itself.
      if (mounted && byRule && cleaned.isEmpty && !_isSpinning &&
          _wonPrizes.length == widget.wonPrizes.length) {
        setState(() {
          _items = [];
          _extraItems = const [];
          _tierOutOfStock = true;
        });
        return;
      }
      if (mounted && cleaned.isNotEmpty && !_isSpinning) {
        setState(() {
          _items = cleaned;
          _tierOutOfStock = false;
        });
      }
      // A spin waits for this load before it asks the server, so the slices
      // may still change until the spin is sent.
      if (mounted && _serverPicks && !_spinSent) {
        final extra = event.extraWheelGiftNames(
          drawNames: _items,
          appliedRules: widget.appliedRules,
          branch: branchIdentifier,
        );
        setState(() => _extraItems = extra);
      }
    } catch (e) {
      debugPrint('⚠️ SpinTheWheelScreen._loadLiveBranchStockPrizes error: $e');
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pulseController.repeatInApp(context, count: 6, reverse: true);
  }

  @override
  void dispose() {
    _tickTimer?.cancel();
    _spinEndTimer?.cancel();
    _slowTimer?.cancel();
    selected.close();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _spin() async {
    if (_isSpinning || _gamePlayed) return;
    if (_remainingChances <= 0 || _wonPrizes.length >= widget.totalChances) return;
    if (_displayItems.isEmpty) return;

    setState(() {
      _isSpinning = true;
      _slowConnection = false;
    });
    _slowTimer?.cancel();
    _slowTimer = Timer(_slowHintAfter, () {
      if (mounted) setState(() => _slowConnection = true);
    });

    _serverPrize = null;
    _serverRemaining = null;
    try {
      await _liveLoad?.timeout(_campaignReadLimit);
    } catch (_) {}
    if (!mounted) return;

    if (_needsCampaign && !_campaignRead) {
      await _loadLiveBranchStockPrizes().timeout(_campaignReadLimit, onTimeout: () {});
      if (!mounted) return;
      if (!_campaignRead) {
        final strings = AppStrings.fromLocale(ref.read(localeProvider).languageCode);
        _stopWithMessage(strings.wheelCampaignNotLoaded, retryLabel: strings.wheelTryAgain);
        return;
      }
    }

    if (_serverPicks) {
      try {
        final label = await _claimServerSpin();
        if (!mounted) return;
        _serverPrize = label;
        _prizeIndex = _sliceIndexFor(label);
      } catch (e) {
        if (!mounted) return;
        final lost = _isConnectionLost(e);
        final strings = AppStrings.fromLocale(ref.read(localeProvider).languageCode);
        _stopWithMessage(
          lost ? strings.wheelSpinConnectionLost : AppErrorHandler.claimFailureMessage(e),
          retryLabel: lost ? strings.wheelSpinAgain : null,
        );
        return;
      }
    } else {
      // Demo and legacy campaigns without tracked stock.
      _prizeIndex = Random().nextInt(_displayItems.length);
    }

    _endSlowHint();

    // The web link: a fixed tick for the first 4.5 seconds. In the app the
    // ticks come from the wheel itself ([_onSliceFocused]).
    _tickTimer?.cancel();
    if (!RepAppScope.of(context)) {
      int ticks = 0;
      _tickTimer = Timer.periodic(const Duration(milliseconds: 150), (timer) {
        ticks++;
        if (ticks > 30 || !_isSpinning || !mounted) {
          timer.cancel();
        } else {
          ref.read(gameAudioServiceProvider).playWheelTick();
        }
      });
    }

    _spinSent = true;
    selected.add(_prizeIndex);
  }

  /// TAG-290: one tick for each slice that passes the pointer, so the sound
  /// slows down and stops with the wheel. Runs inside the wheel's build: no
  /// setState here.
  void _onSliceFocused(int slice) {
    if (slice == _focusedSlice) return;
    _focusedSlice = slice;
    if (!_spinSent) return;
    final audio = ref.read(gameAudioServiceProvider);
    final now = audio.clock();
    final last = _lastTickAt;
    if (last != null && now.difference(last) < _minTickGap) return;
    _lastTickAt = now;
    unawaited(audio.playWheelTick());
  }

  /// Ends a spin that never reached the wheel. The bar covers the spin button,
  /// so with [retryLabel] it carries its own.
  void _stopWithMessage(String message, {String? retryLabel}) {
    final colors = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: colors.error,
        action: retryLabel == null
            ? null
            : SnackBarAction(label: retryLabel, textColor: colors.onError, onPressed: _spin),
      ),
    );
    setState(() {
      _isSpinning = false;
      _endSlowHint();
    });
  }

  void _endSlowHint() {
    _slowTimer?.cancel();
    if (_slowConnection) setState(() => _slowConnection = false);
  }

  /// The wheel stopped. Holds 600ms on the winning slice, then celebrates.
  void _onWheelStopped() {
    if (!_spinSent) return;
    _spinSent = false;
    _spinEndTimer?.cancel();
    _spinEndTimer = Timer(const Duration(milliseconds: 600), () {
      if (!mounted) return;
      _onSpinEnd(_prizeIndex);
    });
  }

  /// TAG-190: a dropped connection may hide a gift the server already
  /// recorded. The next press returns that same gift, so the rep is told to
  /// press again. The web SDK reports a dropped connection as `internal`.
  bool _isConnectionLost(Object e) =>
      e is TimeoutException ||
      isLostConnectionOnIphone(e) ||
      e is FirebaseFunctionsException && const {'internal', 'unavailable', 'deadline-exceeded'}.contains(e.code);

  /// TAG-154: the server picks the gift among the ones with stock in the
  /// receipt branch, deducts it and records it on the receipt, all in one
  /// transaction. Only the last chance is retried; a lost response is
  /// recovered from the receipt so a gift is never deducted twice.
  Future<String> _claimServerSpin() async {
    final giftsService = ref.read(companyGiftsServiceProvider);
    final remainingAfter = (_remainingChances - 1).clamp(0, 999);
    final wonBefore = _wonPrizes.length;
    Future<String> call() async {
      final result = await giftsService.claimWheelSpin(
        eventId: widget.eventId,
        receiptId: widget.transactionId,
        candidates: List<String>.from(_items),
        spinIndex: wonBefore,
        branchId: widget.branchId ?? widget.branchName,
        receiptPatch: {
          'game_played': true,
          'game_type': 'wheel',
          'remaining_chances': remainingAfter,
          'event_id': widget.eventId,
        },
      ).timeout(_claimLimit);
      _serverRemaining = result.remainingChances;
      return result.label;
    }

    try {
      return await call();
    } catch (e) {
      final recovered = await _prizeRecordedAfter(wonBefore);
      if (recovered != null) return recovered;
      // The rep already waited the whole limit: give the button back.
      if (e is TimeoutException) rethrow;
      if (remainingAfter > 0 || AppErrorHandler.isAlreadyClaimedError(e)) rethrow;
      await Future<void>.delayed(const Duration(milliseconds: 1200));
      try {
        return await call();
      } catch (e2) {
        final again = await _prizeRecordedAfter(wonBefore);
        if (again != null) return again;
        rethrow;
      }
    }
  }

  /// Reads the receipt: when the server already recorded more gifts than this
  /// screen knows about, the claim went through and its answer was lost.
  Future<String?> _prizeRecordedAfter(int wonBefore) async {
    try {
      final doc = await ref
          .read(firestoreProvider)
          .collection('receipts_transactions')
          .doc(widget.transactionId)
          .get(const GetOptions(source: Source.server))
          .timeout(_receiptReadLimit);
      final data = doc.data();
      final won = data?['prizes_won'];
      if (won is List && won.length > wonBefore) {
        final label = won[wonBefore].toString().trim();
        if (label.isNotEmpty) {
          final left = data?['remaining_chances'];
          if (left is num && left.isFinite && left >= 0) {
            // Later recorded gifts still have to be shown, one spin each.
            _serverRemaining = left.toInt() + won.length - wonBefore - 1;
          }
          return label;
        }
      }
    } catch (_) {}
    return null;
  }

  /// The slice the wheel stops on for the gift the server picked.
  int _sliceIndexFor(String label) {
    int find() {
      final list = _displayItems;
      for (int i = 0; i < list.length; i++) {
        if (list[i].trim() == label) return i;
      }
      final target = _normalizeGiftName(label);
      for (int i = 0; i < list.length; i++) {
        if (_normalizeGiftName(list[i]) == target) return i;
      }
      return -1;
    }

    var index = find();
    if (index < 0) {
      // The picked gift isn't on the wheel yet: add its slice so the pointer
      // lands on what the customer actually wins.
      setState(() {
        _items = [..._items, label];
      });
      index = find();
    }
    if (index < 0) return 0;
    final count = _displayItems.length;
    if (count > 1 && _displayItems.where((p) => p == _displayItems[index]).length > 1) {
      // A single gift is drawn as two equal slices; pick either at random.
      final same = [for (int i = 0; i < count; i++) if (_displayItems[i] == _displayItems[index]) i];
      return same[Random().nextInt(same.length)];
    }
    return index;
  }

  Future<void> _onSpinEnd(int index) async {
    final displayList = _displayItems;
    if (displayList.isEmpty) return;
    final serverPrize = _serverPrize;
    // TAG-173: when the server picks, the device never claims a slice itself.
    if (_serverPicks && serverPrize == null) return;
    _serverPrize = null;
    final prize = serverPrize ?? displayList[index % displayList.length];

    try {
      _remainingChances = (_remainingChances - 1).clamp(0, 999);
      _wonPrizes.add(prize);
      Future<WhatsAppGatewayResult?>? whatsappFuture;
      ChanceCap? closedChances;

      if (serverPrize != null) {
        // TAG-154: the server already deducted and recorded this gift.
        final open = _serverRemaining;
        if (open != null && open < _remainingChances) {
          closedChances = ChanceCap(
            granted: _wonPrizes.length + open,
            cancelled: _remainingChances - open,
          );
          _remainingChances = open;
        }
        if (_remainingChances > 0) {
          unawaited(_loadLiveBranchStockPrizes());
        }
        if (_remainingChances == 0 && !_whatsappSent) {
          _whatsappSent = true;
          whatsappFuture = _dispatchWhatsAppWinnerNotification();
        }
      } else if (!widget.isDemo && widget.transactionId.isNotEmpty) {
        final giftsService = ref.read(companyGiftsServiceProvider);
        await runGameClaim(
          () => giftsService.decrementCampaignPrize(
          widget.eventId,
          prize,
          branchId: widget.branchId ?? widget.branchName,
          gameType: 'wheel',
          receiptId: widget.transactionId,
          receiptPatch: {
            'game_played': true,
            'game_type': 'wheel',
            'prize_won': _wonPrizes.join(' + '),
            'prizes_won': _wonPrizes,
            'remaining_chances': _remainingChances,
            'event_id': widget.eventId,
            'claimed_gifts': _wonPrizes.map((p) => {
              'giftId': '',
              'giftName': p,
              'quantity': 1,
              'unitValue': 0.0,
              'isVoucher': p.contains('فواتشر') || p.contains('قسيمة') || p.toLowerCase().contains('voucher'),
            }).toList(),
          },
        ),
          isFinalChance: _remainingChances <= 0,
        );
        if (widget.eventId.isNotEmpty) {
          if (_remainingChances > 0) {
            unawaited(_loadLiveBranchStockPrizes());
          }
        }

        // Dispatch celebratory WhatsApp message when all spins are completed
        if (_remainingChances == 0 && !_whatsappSent) {
          _whatsappSent = true;
          whatsappFuture = _dispatchWhatsAppWinnerNotification();
        }
      }

      if (!mounted) return;

      setState(() {
        _gamePlayed = (_remainingChances <= 0 || _wonPrizes.length >= widget.totalChances) && !widget.isDemo;
        _isSpinning = false;
      });

      final imgUrl = _resolvePrizeImage(prize);
      final effectivePhone = (_resolvedCustomerPhone ?? widget.customerPhone ?? '').trim();

      // TAG-186: chances the server closed are told in a dialog, never in a
      // SnackBar over the spin button.
      if (closedChances != null) {
        await showChancesCancelledDialog(
          context,
          strings: AppStrings.fromLocale(
            ref.read(localeProvider).languageCode,
          ),
          cap: closedChances,
        );
        if (!mounted) return;
      }

      // Trigger the world-class winner celebration dialog
      await showWinnerCelebrationDialog(
        context: context,
        prizeName: prize,
        stockRow: AllocatedPrize.rowOf(widget.stockRows, prize),
        remainingChances: _remainingChances,
        wonPrizes: _wonPrizes,
        imageUrl: imgUrl,
        recipientPhone: effectivePhone.isNotEmpty ? effectivePhone : null,
        whatsappEnabled: _isWhatsAppEnabled,
        whatsappDispatchFuture: (_remainingChances == 0 && _isWhatsAppEnabled)
            ? whatsappFuture
            : null,
        onNextChance: () {
          if (!mounted) return;
          if (_remainingChances > 0 && _wonPrizes.length < widget.totalChances) {
            setState(() {
              _gamePlayed = false;
              _currentRound++;
            });
          }
        },
        onNextCustomer: _leaveGame,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppErrorHandler.claimFailureMessage(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      setState(() {
        _isSpinning = false;
      });
    }
  }

  Future<void> _preloadMetadataForWhatsApp() async {
    if (widget.isDemo) return;
    try {
      final firestore = ref.read(firestoreProvider);
      if ((_resolvedCustomerPhone == null || _resolvedCustomerPhone!.trim().isEmpty) &&
          widget.transactionId.isNotEmpty) {
        final txDoc = await firestore.collection('receipts_transactions').doc(widget.transactionId).get();
        if (txDoc.exists && mounted) {
          final data = txDoc.data() ?? {};
          final phone = (data['customerPhone'] ?? data['customer_phone'] ?? data['phone'] ?? '').toString().trim();
          if (phone.isNotEmpty) {
            setState(() => _resolvedCustomerPhone = phone);
          }
        }
      }
      if (_enableWhatsAppWinnerNotification == null && widget.eventId.isNotEmpty) {
        final data = await readCampaignData(ref, widget.eventId);
        if (data != null && mounted) {
          setState(() {
            _enableWhatsAppWinnerNotification = data['enableWhatsAppWinnerNotification'] != false &&
                data['enable_whatsapp_winner_notification'] != false;
          });
        }
      }
    } catch (_) {}
  }

  Future<WhatsAppGatewayResult?> _dispatchWhatsAppWinnerNotification() async {
    if (!_isWhatsAppEnabled || _wonPrizes.isEmpty) return null;
    return await ref.read(whatsappWinnerNotificationServiceProvider).dispatchForTransaction(
      transactionId: widget.transactionId,
      eventId: widget.eventId,
      prizeName: _wonPrizes.join(' + '),
      customerPhone: _resolvedCustomerPhone ?? widget.customerPhone,
      customerName: widget.customerName,
      isEnabledForCampaign: _isWhatsAppEnabled,
    );
  }

  Future<void> _loadPrizeImages() async {
    try {
      final giftsService = ref.read(companyGiftsServiceProvider);
      final resolved = await giftsService.resolvePrizeImagesForEvent(
        eventId: widget.eventId,
        eventData: await ref.read(repCampaignSourceProvider)?.read(widget.eventId),
      );
      if (resolved.isNotEmpty && mounted) {
        setState(() {
          _prizeImages.addAll(resolved);
        });
      }
    } catch (_) {}
  }

  String? _resolvePrizeImage(String prizeName) {
    if (_prizeImages.containsKey(prizeName)) {
      final img = _prizeImages[prizeName];
      if (img != null && img.trim().isNotEmpty) return img.trim();
    }
    final cleanName = _normalizeGiftName(prizeName);
    for (final entry in _prizeImages.entries) {
      final k = _normalizeGiftName(entry.key);
      if (k.isNotEmpty && (k == cleanName || cleanName.contains(k) || k.contains(cleanName))) {
        if (entry.value.trim().isNotEmpty) return entry.value.trim();
      }
    }
    return null;
  }

  String _normalizeGiftName(String name) {
    return name
        .replaceAll(RegExp(r'[\u{1F300}-\u{1F6FF}\u{1F900}-\u{1F9FF}\u{2600}-\u{26FF}\u{2700}-\u{27BF}]', unicode: true), '')
        .replaceAll(RegExp(r'[أإآ]'), 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .replaceAll(RegExp(r'[\s\-_\.]+'), ' ')
        .trim()
        .toLowerCase();
  }

  void _resetDemo() {
    _spinEndTimer?.cancel();
    _spinSent = false;
    setState(() {
      _gamePlayed = false;
      _isSpinning = false;
      _remainingChances = widget.totalChances > 0 ? widget.totalChances : 3;
      _currentRound = 1;
    });
  }

  /// TAG-211: the system back button asks first while chances are left.
  Future<void> _onBack() async {
    final leave = await confirmLeaveWithChances(
      context,
      strings: AppStrings.fromLocale(ref.read(localeProvider).languageCode),
      chances: _remainingChances,
    );
    if (leave && mounted) _leaveGame();
  }

  void _leaveGame() {
    if (!widget.isDemo && !_whatsappSent && _wonPrizes.isNotEmpty) {
      _whatsappSent = true;
      unawaited(_dispatchWhatsAppWinnerNotification());
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final appTheme = Theme.of(context);
    final brand = CampaignBranding.parseColor(_brandColor);
    final palette = WheelPalette.of(brand ?? appTheme.colorScheme.primary);
    // TAG-174: a sideways phone with the browser's own bar showing has about
    // 300 px of height. The header would take 60 of them from the wheel, and
    // long gift names would be cut.
    final screen = MediaQuery.sizeOf(context);
    final hideHeader = screen.height < 400 && screen.width >= 560;

    final strings = AppStrings.fromLocale(ref.watch(localeProvider).languageCode);

    return PopScope(
      canPop: widget.isDemo || _remainingChances <= 0 || _tierOutOfStock,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(_onBack());
      },
      child: Scaffold(
        backgroundColor: appTheme.colorScheme.surface,
        appBar: hideHeader
            ? null
            : SwitchPointHeader(
                subtitle: strings.wheelSubtitle,
                customActions: const [
                  GameSoundToggleButton(),
                ],
              ),
        body: Directionality(
          textDirection: strings.isAr ? TextDirection.rtl : TextDirection.ltr,
          // The header's own SafeArea is gone with it.
          child: SafeArea(
            top: hideHeader,
            left: hideHeader,
            right: hideHeader,
            bottom: false,
            child: Column(
              children: [
                if (widget.isDemo)
                  GameDemoBanner(
                    onReset: _resetDemo,
                    onExit: () => Navigator.of(context).pop(),
                  ),
                Expanded(
                  child: Theme(
                    data: brand == null ? appTheme : palette.applyTo(appTheme, brand),
                    child: Builder(
                      builder: (context) => _displayItems.isEmpty
                          ? _buildNoGifts(context)
                          : LayoutBuilder(
                              builder: (context, constraints) =>
                                  _buildGame(context, constraints.biggest, palette, soundButton: hideHeader),
                            ),
                    ),
                  ),
                ),
                // On a phone held sideways the wheel needs that height.
                if (MediaQuery.sizeOf(context).height >= 600) const SwitchPointFooter(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// TAG-169: the wheel takes all the space the other parts leave. It never
  /// shrinks below a readable size; the page scrolls instead.
  Widget _buildGame(BuildContext context, Size area, WheelPalette palette, {bool soundButton = false}) {
    const gap = 16.0;
    final wheel = KeyedSubtree(
      key: _wheelKey,
      // TAG-299: the page turns with the language, the drawing never does.
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: PrizeWheel(
          items: _displayItems,
          selected: selected.stream,
          palette: palette,
          spinning: _isSpinning,
          onAnimationEnd: _onWheelStopped,
          onSliceFocused: RepAppScope.of(context) ? _onSliceFocused : null,
        ),
      ),
    );

    final wide = area.width >= 560 && area.width > area.height * 1.15;
    if (wide) {
      final side = (area.width * 0.36).clamp(260.0, 420.0);
      // TAG-174: a phone held sideways. Everything beside the wheel gets
      // tighter, so both logo rows show without scrolling.
      final short = area.height < 400;
      final logoGap = short ? 8.0 : WheelLogoStrip.defaultGap;
      return Padding(
        padding: EdgeInsets.all(short ? 8 : gap),
        child: Row(
          spacing: gap,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  wheel,
                  // The header's button, in the empty corner beside the wheel.
                  if (soundButton)
                    const PositionedDirectional(top: 0, start: 0, child: GameSoundToggleButton()),
                ],
              ),
            ),
            SizedBox(
              width: side,
              child: Center(
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(vertical: short ? 0 : 8),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: short ? 8 : gap,
                    children: [
                      _buildHeadline(context, compact: short),
                      _buildAction(context),
                      if (_wheelLogoUrls.isNotEmpty)
                        WheelLogoStrip(
                          urls: _wheelLogoUrls,
                          gap: logoGap,
                          tileSize: WheelLogoStrip.tileFor(
                            width: side,
                            height: area.height * (short ? 0.14 : 0.2),
                            gap: logoGap,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    final width = area.width - gap * 2;
    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: area.height),
        child: IntrinsicHeight(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: gap, vertical: 12),
            child: Column(
              spacing: gap,
              children: [
                _buildHeadline(context),
                Expanded(
                  child: WheelSpace(minHeight: min(width, area.height * 0.5), child: wheel),
                ),
                _buildAction(context),
                if (_wheelLogoUrls.isNotEmpty)
                  WheelLogoStrip(
                    urls: _wheelLogoUrls,
                    tileSize: WheelLogoStrip.tileFor(width: width, height: area.height * 0.092),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeadline(BuildContext context, {bool compact = false}) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final hintStyle = (compact ? textTheme.bodySmall : textTheme.bodyMedium)
        ?.copyWith(color: colorScheme.onPrimaryContainer);
    final strings = AppStrings.fromLocale(ref.watch(localeProvider).languageCode);
    final chancesCard = widget.totalChances > 1 && RepAppScope.of(context);
    // TAG-174: both hints keep their place, so nothing below moves when the
    // spin starts.
    Widget hint(String text, {required bool visible}) => Visibility(
          visible: visible,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Text(text, textAlign: TextAlign.center, style: hintStyle),
        );
    return Container(
      width: double.infinity,
      constraints: const BoxConstraints(maxWidth: 580),
      padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 16, vertical: compact ? 8 : 12),
      decoration: BoxDecoration(
        color: colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 4,
        children: [
          if (chancesCard)
            ChancesCard(
              strings: strings,
              won: _wonPrizes,
              left: _remainingChances,
              boxed: false,
              compact: compact,
            )
          else
          Text(
            strings.wheelQualified,
            textAlign: TextAlign.center,
            style: (compact ? textTheme.titleSmall : textTheme.titleLarge)?.copyWith(
              fontWeight: FontWeight.bold,
              color: colorScheme.onPrimaryContainer,
            ),
          ),
          if (widget.totalChances > 1 && !chancesCard)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: colorScheme.primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                '🎲 ${strings.gameChanceOf(_currentRound, widget.totalChances, _remainingChances)}',
                textAlign: TextAlign.center,
                style: textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onPrimary,
                ),
              ),
            ),
          Stack(
            alignment: Alignment.center,
            children: [
              hint(
                widget.totalChances > 1 && !chancesCard
                    ? strings.wheelUseChance(_currentRound)
                    : strings.wheelPressHint,
                visible: !_isSpinning,
              ),
              hint(strings.wheelSpinningHint, visible: _isSpinning && !_slowConnection),
              hint(
                strings.wheelSlowConnection,
                visible: _isSpinning && _slowConnection,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// The spin button, or the confirmation once every chance is used.
  Widget _buildAction(BuildContext context) {
    final strings = AppStrings.fromLocale(ref.watch(localeProvider).languageCode);
    final colorScheme = Theme.of(context).colorScheme;
    if (_gamePlayed) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          spacing: 8,
          children: [
            Icon(Icons.check_circle_rounded, color: colorScheme.onPrimaryContainer),
            Flexible(
              child: Text(
                strings.wheelPrizeReceived,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onPrimaryContainer,
                    ),
              ),
            ),
          ],
        ),
      );
    }
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: _isSpinning ? 1.0 : _pulseAnimation.value,
          child: child,
        );
      },
      child: Tooltip(
        message: strings.wheelTooltip,
        waitDuration: const Duration(milliseconds: 400),
        // Below the button it would cover the logos.
        preferBelow: false,
        child: Container(
          constraints: const BoxConstraints(maxWidth: 320),
          child: M3ActionButton(
            loadingLabel: strings.gameWorking,
            successLabel: strings.gameDone,
            label: _isSpinning
                ? RepLabel.spinning.or(context, strings.wheelSpinningButton)
                : RepLabel.spin.or(context, strings.wheelSpinButton),
            icon: _isSpinning ? Icons.refresh_rounded : Icons.play_arrow_rounded,
            isLoading: _isSpinning,
            variant: M3ButtonVariant.filled,
            onPressed: _isSpinning ? null : () => _spin(),
          ),
        ),
      ),
    );
  }

  Widget _buildNoGifts(BuildContext context) {
    final strings = AppStrings.fromLocale(ref.watch(localeProvider).languageCode);
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Container(
          constraints: const BoxConstraints(maxWidth: 580),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: colorScheme.error.withValues(alpha: 0.3)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.inventory_2_outlined, size: 48, color: colorScheme.error),
              const SizedBox(height: 16),
              Text(
                strings.wheelNoGiftsTitle(tier: _tierOutOfStock),
                textAlign: TextAlign.center,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                strings.wheelNoGiftsBody(
                  tier: _tierOutOfStock,
                  branch: widget.branchName ?? widget.branchId,
                ),
                textAlign: TextAlign.center,
                style: textTheme.bodyMedium?.copyWith(color: colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back_rounded),
                label: Text(RepLabel.back.or(context, strings.gameBack)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
