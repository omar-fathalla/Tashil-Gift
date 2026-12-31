import 'package:al_mraay/core/utils/claim_retry.dart';
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/design/bidi.dart';
import '../../admin/domain/event_model.dart';
import '../../../core/localization/rep_label.dart';
import '../../../core/services/rep_campaign_source.dart';
import '../../../core/services/claim_callable_fallback.dart';
import '../../../core/services/claim_ledger_resume.dart';
import '../../../core/services/firebase_service.dart';
import '../../../core/services/company_gifts_service.dart';
import '../../../core/services/game_audio_service.dart';
import '../../../core/widgets/game_sound_controls.dart';
import '../../../core/utils/error_handler.dart';
import '../../../core/localization/locale_provider.dart';
import '../../../core/localization/app_strings.dart';
import '../../../core/widgets/switch_point_branding.dart';
import '../../../core/widgets/rep_app_scope.dart';
import 'widgets/chances_card.dart';
import '../../company_portal/domain/whatsapp_gateway_service.dart';
import '../../company_portal/domain/whatsapp_winner_notification_service.dart';
import 'winner_celebration_dialog.dart';
import 'game_demo_banner.dart';

/// Screen displayed when an event uses the "Choose Your Gift" (اختر هديتك - شبكة الاختيارات) game type.
/// The customer freely picks and confirms their favorite reward from an interactive grid of available gifts.
class ChooseGiftScreen extends ConsumerStatefulWidget {
  final String transactionId;
  final String eventId;
  final String? companySlug;
  final List<String> prizes;
  /// One gift list per round. Empty keeps the shared [prizes] list.
  final List<List<String>> roundPrizeNames;
  final List<List<String>> roundGiftIds;
  final List<List<double>> roundUnitValues;
  final List<String> roundRuleIds;
  final List<double> roundTierMinSpends;
  final int totalChances;
  final bool isDemo;
  final String? branchId;
  final Map<String, String>? prizeImages;
  final String? customerPhone;
  final String? customerName;
  final bool? enableWhatsAppWinnerNotification;

  /// The campaign's stock rows, for what the win message says about the gift.
  final List<AllocatedPrize> stockRows;

  const ChooseGiftScreen({
    super.key,
    this.transactionId = '',
    this.eventId = '',
    this.companySlug,
    this.prizes = const [],
    this.roundPrizeNames = const [],
    this.roundGiftIds = const [],
    this.roundUnitValues = const [],
    this.roundRuleIds = const [],
    this.roundTierMinSpends = const [],
    this.totalChances = 1,
    this.isDemo = false,
    this.branchId,
    this.prizeImages,
    this.customerPhone,
    this.customerName,
    this.enableWhatsAppWinnerNotification,
    this.stockRows = const [],
  });

  @override
  ConsumerState<ChooseGiftScreen> createState() => _ChooseGiftScreenState();
}

class _ChooseGiftScreenState extends ConsumerState<ChooseGiftScreen>
    with TickerProviderStateMixin {
  ColorScheme get colorScheme => Theme.of(context).colorScheme;

  late final List<String> _flatItems;

  List<String> get _items {
    if (widget.roundPrizeNames.isNotEmpty) {
      final index = (_currentRound - 1).clamp(0, widget.roundPrizeNames.length - 1);
      final round = widget.roundPrizeNames[index]
          .map((name) => name.trim())
          .where((name) => name.isNotEmpty)
          .toList();
      if (round.isNotEmpty) return round;
    }
    return _flatItems;
  }
  int? _selectedGiftIndex;
  bool _isConfirming = false;
  late int _remainingChances;
  int _currentRound = 1;
  final List<String> _wonPrizes = [];
  int _claimedUnits = 0;
  bool _ledgerReady = true;
  bool _ledgerFailed = false;
  bool _ledgerMissing = false;
  bool _ledgerUncertain = false;
  int _ledgerRequest = 0;
  int _claimAttempt = 0;
  static const Duration _authoritativeReadBound = Duration(seconds: 8);
  Map<String, String> _prizeImages = {};
  bool _whatsappSent = false;
  bool? _enableWhatsAppWinnerNotification;
  String? _resolvedCustomerPhone;

  bool get _isWhatsAppEnabled =>
      _enableWhatsAppWinnerNotification ?? widget.enableWhatsAppWinnerNotification ?? true;

  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _resolvedCustomerPhone = widget.customerPhone;
    _enableWhatsAppWinnerNotification = widget.enableWhatsAppWinnerNotification;
    if (widget.prizeImages != null && widget.prizeImages!.isNotEmpty) {
      _prizeImages = Map.from(widget.prizeImages!);
    }
    _loadEventPrizeImages();
    _preloadMetadataForWhatsApp();
    _remainingChances = widget.totalChances > 0 ? widget.totalChances : 1;
    if (!widget.isDemo && widget.transactionId.trim().isNotEmpty) {
      _ledgerReady = false;
      _resumeFromAuthoritativeLedger();
    }
    final rawPrizes = widget.prizes.isNotEmpty
        ? widget.prizes
        : [
            'ساعة ذكية فاخرة ⌚',
            'قسيمة مشتريات 150 ج.م 🎟️',
            'سماعات لاسلكية Pro 🎧',
            'ماكينة قهوة اسبريسو ☕',
            'خلاط كهربائي سريع ⚡',
            'طقم أواني فاخر 🍳',
          ];
    final seen = <String>{};
    _flatItems = rawPrizes.where((p) => p.trim().isNotEmpty && seen.add(p.trim())).toList();

    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.03).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _pulseController.repeatInApp(context, count: 6, reverse: true);
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  int get _roundCount => widget.roundPrizeNames.isNotEmpty
      ? widget.roundPrizeNames.length
      : (widget.totalChances > 0 ? widget.totalChances : 1);

  void _applyResume(GiftResume resume) {
    _currentRound = resume.currentRound;
    _remainingChances = resume.remaining;
    _claimedUnits = resume.claimedUnits;
    _wonPrizes
      ..clear()
      ..addAll(resume.wonNames);
    _ledgerReady = true;
    _ledgerFailed = false;
    _ledgerMissing = false;
    _ledgerUncertain = false;
  }

  /// Server read only. A cached copy is not the authoritative ledger.
  Future<GiftResume> _readAuthoritativeResume() async {
    final snap = await ref
        .read(firestoreProvider)
        .collection('receipts_transactions')
        .doc(widget.transactionId)
        .get(const GetOptions(source: Source.server))
        .timeout(_authoritativeReadBound);
    if (!snap.exists) {
      throw StateError('receipt-ledger-missing');
    }
    return resumeFromLedger(
      claimedGifts: snap.data()?['claimed_gifts'],
      totalRounds: _roundCount,
    );
  }

  void _markLedgerUnread({required bool missing, required bool uncertain}) {
    _ledgerReady = false;
    _ledgerFailed = true;
    _ledgerMissing = missing;
    _ledgerUncertain = uncertain;
  }

  Future<void> _resumeFromAuthoritativeLedger() async {
    final request = ++_ledgerRequest;
    try {
      final resume = await _readAuthoritativeResume();
      if (!mounted || request != _ledgerRequest) return;
      setState(() => _applyResume(resume));
    } catch (error) {
      if (!mounted || request != _ledgerRequest) return;
      setState(() {
        _markLedgerUnread(
          missing: error is StateError && error.message == 'receipt-ledger-missing',
          uncertain: false,
        );
      });
    }
  }

  void _retryAuthoritativeLedger() {
    setState(() {
      _ledgerReady = false;
      _ledgerFailed = false;
      _ledgerMissing = false;
      _ledgerUncertain = false;
      _isConfirming = false;
    });
    _resumeFromAuthoritativeLedger();
  }

  bool _claimMayHaveCommitted(Object error) {
    if (error is FirebaseFunctionsException) {
      const uncertain = {
        'deadline-exceeded',
        'unavailable',
        'aborted',
        'cancelled',
        'unknown',
        'internal',
      };
      return uncertain.contains(error.code);
    }
    final text = error.toString().toLowerCase();
    return text.contains('timeout') ||
        text.contains('socket') ||
        text.contains('xmlhttprequest') ||
        text.contains('failed host');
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
      companySlug: widget.companySlug,
      isEnabledForCampaign: _isWhatsAppEnabled,
    );
  }

  Future<void> _loadEventPrizeImages() async {
    try {
      final giftsService = ref.read(companyGiftsServiceProvider);
      final resolved = await giftsService.resolvePrizeImagesForEvent(
        eventId: widget.eventId,
        companySlug: widget.companySlug,
        eventData: await ref.read(repCampaignSourceProvider)?.read(widget.eventId),
      );
      if (resolved.isNotEmpty && mounted) {
        setState(() {
          _prizeImages.addAll(resolved);
        });
      }
    } catch (_) {}
  }

  String _currentTierSuffix(AppStrings strings) {
    final index = _currentRound - 1;
    if (index < 0 || index >= widget.roundTierMinSpends.length) return '';
    final tier = widget.roundTierMinSpends[index];
    if (tier <= 0) return '';
    return strings.chooseTierSuffix(tier.toStringAsFixed(0));
  }

  String _roundChipLabel({
    required int roundNum,
    required AppStrings strings,
    required bool completed,
    required bool current,
    required String? wonGift,
  }) {
    final index = roundNum - 1;
    final names = index >= 0 && index < widget.roundPrizeNames.length
        ? widget.roundPrizeNames[index].map((name) => name.trim()).where((name) => name.isNotEmpty).join(' / ')
        : '';
    if (names.isEmpty) {
      if (completed) return strings.chooseChipDone(roundNum, wonGift);
      return current ? strings.chooseChipNow(roundNum) : strings.chooseChipWaiting(roundNum);
    }
    final tierLabel = index < widget.roundTierMinSpends.length && widget.roundTierMinSpends[index] > 0
        ? strings.chooseTierPrefix(widget.roundTierMinSpends[index].toStringAsFixed(0))
        : '';
    if (completed) {
      final picked = wonGift != null && wonGift.isNotEmpty ? wonGift : names;
      return strings.chooseRound(roundNum, '$tierLabel$picked ✓');
    }
    return current
        ? strings.chooseRoundNow(roundNum, '$tierLabel$names')
        : strings.chooseRound(roundNum, '$tierLabel$names');
  }

  String? _resolvePrizeImage(String prizeName) {
    if (_prizeImages.containsKey(prizeName)) {
      final img = _prizeImages[prizeName];
      if (img != null && img.trim().isNotEmpty) return img.trim();
    }
    // Clean and phonetically normalized comparison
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

  IconData _getPrizeIcon(String prizeName) {
    final lower = prizeName.toLowerCase();
    if (lower.contains('فواتشر') || lower.contains('قسيمة') || lower.contains('voucher') || lower.contains('coupon')) {
      return Icons.confirmation_number_rounded;
    }
    if (lower.contains('ساعة') || lower.contains('watch')) {
      return Icons.watch_rounded;
    }
    if (lower.contains('سماعة') || lower.contains('headphone') || lower.contains('audio')) {
      return Icons.headphones_rounded;
    }
    if (lower.contains('قهوة') || lower.contains('شاي') || lower.contains('coffee')) {
      return Icons.coffee_rounded;
    }
    if (lower.contains('شاشة') || lower.contains('tv') || lower.contains('تلفزيون')) {
      return Icons.tv_rounded;
    }
    if (lower.contains('شامبو') || lower.contains('بلسم') || lower.contains('كريم') || lower.contains('عناية')) {
      return Icons.spa_rounded;
    }
    if (lower.contains('اسبراي') || lower.contains('رول') || lower.contains('مزيل')) {
      return Icons.sanitizer_rounded;
    }
    return Icons.card_giftcard_rounded;
  }

  Color _getPrizeAccentColor(BuildContext context, int index) {
    final cs = Theme.of(context).colorScheme;
    final colors = [
      cs.primary,
      cs.tertiary,
      cs.secondary,
      cs.onPrimaryFixedVariant,
      cs.onTertiaryFixedVariant,
      cs.onSecondaryFixedVariant,
    ];
    // The gift picture keeps a white tile in both themes (TAG-361), and the
    // first three are pale in the dark one.
    if (cs.brightness == Brightness.dark) return colors[3 + index % 3];
    return colors[index % colors.length];
  }

  Future<void> _handleConfirmSelection() async {
    if (_selectedGiftIndex == null || _isConfirming || !_ledgerReady || _ledgerFailed || _remainingChances <= 0) return;

    final selectedPrize = _items[_selectedGiftIndex!.clamp(0, _items.length - 1)];
    final roundIndex = _currentRound - 1;
    final roundGiftId = roundIndex >= 0 &&
            roundIndex < widget.roundGiftIds.length &&
            _selectedGiftIndex! < widget.roundGiftIds[roundIndex].length
        ? widget.roundGiftIds[roundIndex][_selectedGiftIndex!]
        : '';
    final roundUnit = roundIndex >= 0 &&
            roundIndex < widget.roundUnitValues.length &&
            _selectedGiftIndex! < widget.roundUnitValues[roundIndex].length
        ? widget.roundUnitValues[roundIndex][_selectedGiftIndex!]
        : 0.0;
    final roundRuleId = roundIndex >= 0 && roundIndex < widget.roundRuleIds.length
        ? widget.roundRuleIds[roundIndex]
        : '';
    final audioService = ref.read(gameAudioServiceProvider);

    setState(() {
      _isConfirming = true;
    });

    if (!widget.isDemo && widget.transactionId.trim().isNotEmpty) {
      final request = ++_ledgerRequest;
      try {
        final fresh = await _readAuthoritativeResume();
        if (!mounted || request != _ledgerRequest) return;
        final stale = fresh.claimedUnits != _claimedUnits ||
            fresh.currentRound != _currentRound ||
            fresh.remaining != _remainingChances;
        if (stale) {
          final strings = AppStrings.fromLocale(ref.read(localeProvider).languageCode);
          setState(() {
            _applyResume(fresh);
            _selectedGiftIndex = null;
            _isConfirming = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                strings.chooseLedgerChanged,
              ),
            ),
          );
          return;
        }
      } catch (error) {
        if (!mounted || request != _ledgerRequest) return;
        setState(() {
          _markLedgerUnread(
            missing: error is StateError && error.message == 'receipt-ledger-missing',
            uncertain: false,
          );
          _isConfirming = false;
        });
        return;
      }
    }

    bool claimApplied = false;
    bool claimSaved = false;
    var resumedCommit = false;
    final int? claimSlot = widget.roundPrizeNames.isNotEmpty ? _claimedUnits : null;
    try {
      audioService.playWinFanfare();

      _remainingChances = (_remainingChances - 1).clamp(0, 999);
      _claimedUnits += 1;
      _wonPrizes.add(selectedPrize);
      claimApplied = true;
      Future<WhatsAppGatewayResult?>? whatsappFuture;

      if (!widget.isDemo && widget.transactionId.isNotEmpty) {
        final giftsService = ref.read(companyGiftsServiceProvider);
        Future<void> sendClaim() {
          return giftsService.decrementCampaignPrize(
          widget.eventId,
          roundGiftId.isNotEmpty ? roundGiftId : selectedPrize,
          branchId: widget.branchId,
          unitValue: roundUnit > 0 ? roundUnit : null,
          isVoucher: selectedPrize.contains('فواتشر') ||
              selectedPrize.contains('قسيمة') ||
              selectedPrize.toLowerCase().contains('voucher'),
          gameType: 'chooseGift',
          receiptId: widget.transactionId,
          claimSlot: claimSlot,
          receiptPatch: {
            'game_played': true,
            'game_type': 'chooseGift',
            'prize_won': _wonPrizes.join(' + '),
            'prizes_won': _wonPrizes,
            'remaining_chances': _remainingChances,
            'event_id': widget.eventId,
            'claimed_gifts': _wonPrizes.asMap().entries.map((entry) {
              final index = entry.key;
              final name = entry.value;
              final giftId = index == roundIndex ? roundGiftId : '';
              final unit = index == roundIndex ? roundUnit : 0.0;
              return {
                'giftId': giftId,
                'giftName': name,
                'quantity': 1,
                'unitValue': unit,
                if (roundRuleId.isNotEmpty && index == roundIndex) 'ruleId': roundRuleId,
                'isVoucher': name.contains('فواتشر') || name.contains('قسيمة') || name.toLowerCase().contains('voucher'),
              };
            }).toList(),
          },
        );
        }
        final attempt = ++_claimAttempt;
        if (claimSlot != null) {
          try {
            await sendClaim();
          } catch (error) {
            if (!mounted || attempt != _claimAttempt) return;
            if (!_claimMayHaveCommitted(error)) rethrow;
            final request = ++_ledgerRequest;
            try {
              final resume = await _readAuthoritativeResume();
              if (!mounted || attempt != _claimAttempt || request != _ledgerRequest) return;
              if (resume.claimedUnits > claimSlot) {
                resumedCommit = true;
                setState(() => _applyResume(resume));
              } else {
                throw ClaimCallableException(
                  code: 'failed-precondition',
                  message: 'لم يُحفظ صرف هذه الجولة على السجل. يمكنك تأكيد الهدية نفسها مرة أخرى.',
                );
              }
            } catch (readError) {
              if (readError is ClaimCallableException) rethrow;
              if (!mounted || attempt != _claimAttempt || request != _ledgerRequest) return;
              setState(() {
                _markLedgerUnread(missing: false, uncertain: true);
                _isConfirming = false;
              });
              return;
            }
          }
          if (!mounted || attempt != _claimAttempt) return;
        } else {
          await runGameClaim(
            sendClaim,
            isFinalChance: _remainingChances <= 0,
          );
        }
        claimSaved = true;

        if (_remainingChances == 0 && !_whatsappSent) {
          _whatsappSent = true;
          whatsappFuture = _dispatchWhatsAppWinnerNotification();
        }
      }

      if (!mounted) return;

      final imgUrl = _resolvePrizeImage(selectedPrize);
      final effectivePhone = (_resolvedCustomerPhone ?? widget.customerPhone ?? '').trim();

      final strings = AppStrings.fromLocale(ref.read(localeProvider).languageCode);
      await showWinnerCelebrationDialog(
        context: context,
        prizeName: selectedPrize,
        stockRow: AllocatedPrize.rowOf(widget.stockRows, selectedPrize, giftId: roundGiftId),
        remainingChances: _remainingChances,
        wonPrizes: _wonPrizes,
        nextChanceLabel: strings.chooseNextGift(_remainingChances),
        imageUrl: imgUrl,
        recipientPhone: effectivePhone.isNotEmpty ? effectivePhone : null,
        whatsappEnabled: _isWhatsAppEnabled,
        whatsappDispatchFuture: (_remainingChances == 0 && _isWhatsAppEnabled)
            ? whatsappFuture
            : null,
        onNextChance: () {
          if (!mounted) return;
          setState(() {
            _selectedGiftIndex = null;
            _isConfirming = false;
            if (!resumedCommit) _currentRound++;
          });
        },
        onNextCustomer: () {
          if (!widget.isDemo && !_whatsappSent && _wonPrizes.isNotEmpty) {
            _whatsappSent = true;
            unawaited(_dispatchWhatsAppWinnerNotification());
          }
          Navigator.of(context).pop();
        },
      );

      if (mounted) {
        setState(() {
          _isConfirming = false;
        });
      }
    } catch (e) {
      // The claim was not saved: undo the local pick so the counters stay in
      // step with the server (otherwise "remaining" drops on every failed try).
      if (claimApplied && !claimSaved) {
        if (_wonPrizes.isNotEmpty) _wonPrizes.removeLast();
        _remainingChances = (_remainingChances + 1).clamp(0, 999);
        _claimedUnits = (_claimedUnits - 1).clamp(0, 999);
      }
      if (!mounted) return;
      if (!widget.isDemo && widget.transactionId.trim().isNotEmpty) {
        await _resumeFromAuthoritativeLedger();
        if (!mounted) return;
        if (!_ledgerReady) {
          setState(() => _isConfirming = false);
          return;
        }
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppErrorHandler.claimFailureMessage(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
      setState(() {
        _isConfirming = false;
      });
    }
  }

  Future<void> _handleBackNavigation() async {
    if (_isConfirming) return;
    // TAG-211: until the stored gifts are read nobody knows whether this
    // receipt was played, so leaving must not treat it as unplayed and delete it.
    if (!_ledgerReady) {
      Navigator.of(context).pop();
      return;
    }

    final strings = AppStrings.fromLocale(ref.read(localeProvider).languageCode);
    final isAr = strings.isAr;
    final totalChances = widget.totalChances > 0 ? widget.totalChances : 1;

    if (_wonPrizes.isEmpty) {
      final shouldLeave = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) {
          final dCs = Theme.of(dialogCtx).colorScheme;
          return Directionality(
            textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
            child: AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              icon: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: dCs.secondaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.arrow_back_rounded, color: dCs.secondary, size: 30),
              ),
              title: Text(
                strings.chooseLeaveTitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              content: Text(
                strings.chooseLeaveBody,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(fontSize: 13.5, height: 1.5),
              ),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: Text(
                    RepLabel.pickGift.or(context, strings.chooseStay),
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
                FilledButton.tonalIcon(
                  style: FilledButton.styleFrom(
                    backgroundColor: dCs.errorContainer,
                    foregroundColor: dCs.onErrorContainer,
                  ),
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  icon: const Icon(Icons.exit_to_app_rounded, size: 18),
                  label: Text(
                    RepLabel.cancel.or(context, strings.chooseLeaveConfirm),
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (shouldLeave != true) return;

      // Clean up uncompleted pending transaction if not demo
      if (!widget.isDemo && widget.transactionId.isNotEmpty) {
        try {
          final firestore = ref.read(firestoreProvider);
          await firestore.collection('receipts_transactions').doc(widget.transactionId).delete();
        } catch (e) {
          debugPrint('Error cleaning up uncompleted transaction doc: $e');
        }
      }

      if (mounted) {
        Navigator.of(context).pop();
      }
    } else {
      final shouldLeave = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) {
          final dCs = Theme.of(dialogCtx).colorScheme;
          return Directionality(
            textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
            child: AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              icon: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: dCs.primaryContainer,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.check_circle_outline_rounded, color: dCs.primary, size: 30),
              ),
              title: Text(
                strings.chooseFinishTitle,
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 17),
              ),
              content: Text(
                strings.chooseFinishBody(_wonPrizes.length, totalChances),
                textAlign: TextAlign.center,
                style: GoogleFonts.cairo(fontSize: 13.5, height: 1.5),
              ),
              actionsAlignment: MainAxisAlignment.spaceBetween,
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  child: Text(
                    RepLabel.goOn.or(context, strings.chooseGoOn),
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  child: Text(
                    RepLabel.enough.or(context, strings.chooseEnough),
                    style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          );
        },
      );

      if (shouldLeave == true && mounted) {
        Navigator.of(context).pop();
      }
    }
  }

  void _resetDemo() {
    setState(() {
      _selectedGiftIndex = null;
      _isConfirming = false;
      _remainingChances = widget.totalChances > 0 ? widget.totalChances : 2;
      _currentRound = 1;
      _wonPrizes.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = RepAppScope.of(context);
    final chancesCard = widget.totalChances > 1 && app;
    final colorScheme = Theme.of(context).colorScheme;
    final isAr = ref.isArabic;
    final strings = AppStrings.of(ref);
    final audioService = ref.watch(gameAudioServiceProvider);

    final totalChances = widget.totalChances > 0 ? widget.totalChances : 1;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 600;

    return Directionality(
      textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, result) async {
          if (didPop) return;
          await _handleBackNavigation();
        },
        child: Scaffold(
          backgroundColor: colorScheme.surface,
          appBar: AppBar(
            leading: BackButton(
              onPressed: _handleBackNavigation,
            ),
            title: Text(
              RepTitle.chooseGift.or(
                context,
                strings.chooseTitle(totalChances),
              ),
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: isMobile ? 16 : 18),
            ),
            centerTitle: true,
            elevation: 0,
            // TAG-292: the phone's status bar icons follow this colour, and a
            // transparent one counts as dark.
            backgroundColor: app ? colorScheme.surface : Colors.transparent,
            scrolledUnderElevation: app ? 0 : null,
            actions: [
              // The app has the back arrow only; it does the same.
              if (!app) TextButton.icon(
                onPressed: _handleBackNavigation,
                icon: const Icon(Icons.close_rounded, size: 18),
                label: Text(
                  strings.chooseCancel,
                  style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: colorScheme.error,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
              const SizedBox(width: 4),
              const GameSoundToggleButton(),
              const SizedBox(width: 8),
            ],
          ),
        bottomNavigationBar: _selectedGiftIndex != null
            ? Container(
                padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 24, vertical: isMobile ? 10 : 16),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 16,
                      offset: const Offset(0, -4),
                    ),
                  ],
                  border: Border(
                    top: BorderSide(color: colorScheme.outlineVariant.withValues(alpha: 0.5)),
                  ),
                ),
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              totalChances > 1
                                  ? strings.chooseSelectedFor(_currentRound, totalChances)
                                  : strings.chooseSelected,
                              style: GoogleFonts.cairo(
                                fontSize: isMobile ? 11 : 12,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                            Text(
                              _items[_selectedGiftIndex!],
                              maxLines: RepAppScope.of(context) ? 2 : 1,
                              textDirection: RepAppScope.of(context)
                                  ? Bidi.directionOf(_items[_selectedGiftIndex!])
                                  : null,
                              textAlign: RepAppScope.of(context) ? Bidi.pageStart(context) : null,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.cairo(
                                fontSize: isMobile ? 14 : 16,
                                fontWeight: FontWeight.bold,
                                color: colorScheme.primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      SizedBox(width: isMobile ? 10 : 16),
                      FilledButton.icon(
                        icon: _isConfirming
                            ? SizedBox(
                                width: isMobile ? 16 : 20,
                                height: isMobile ? 16 : 20,
                                // TAG-387: it stays on behind the win message; the
                                // app doesn't keep turning it there.
                                child: TickerMode(
                                  enabled: !RepAppScope.of(context) || (ModalRoute.isCurrentOf(context) ?? true),
                                  child: const CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                ),
                              )
                            : Icon(Icons.check_circle_rounded, size: isMobile ? 18 : 20),
                        label: Text(
                          _isConfirming
                              ? RepLabel.confirming.or(context, strings.chooseConfirming)
                              : RepLabel.confirmGift.or(context, totalChances > 1
                                  ? (_remainingChances > 1
                                      ? strings.chooseConfirmOf(_currentRound, totalChances)
                                      : strings.chooseConfirmLast(_currentRound, totalChances))
                                  : strings.chooseConfirm),
                          style: GoogleFonts.cairo(fontWeight: FontWeight.bold, fontSize: isMobile ? 12.5 : 14.5),
                        ),
                        style: FilledButton.styleFrom(
                          padding: EdgeInsets.symmetric(horizontal: isMobile ? 14 : 24, vertical: isMobile ? 10 : 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: (_isConfirming || !_ledgerReady || _ledgerFailed || _remainingChances <= 0)
                            ? null
                            : _handleConfirmSelection,
                      ),
                    ],
                  ),
                ),
              )
            : null,
        body: !_ledgerReady
            ? Center(
                child: _ledgerFailed
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.cloud_off_rounded, color: colorScheme.error, size: 36),
                            const SizedBox(height: 12),
                            Text(
                              _ledgerMissing
                                  ? strings.chooseLedgerMissing
                                  : _ledgerUncertain
                                      ? strings.chooseLedgerUncertain
                                      : strings.chooseLedgerUnread,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: _retryAuthoritativeLedger,
                              child: Text(RepLabel.retry.or(context, strings.chooseReadAgain)),
                            ),
                          ],
                        ),
                      )
                    : const CircularProgressIndicator(),
              )
            : SafeArea(
          child: Column(
            children: [
              if (widget.isDemo)
                GameDemoBanner(
                  onReset: _resetDemo,
                ),

              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(
                    isMobile ? 12.0 : 20.0,
                    isMobile ? 8.0 : 12.0,
                    isMobile ? 12.0 : 20.0,
                    isMobile ? 90.0 : 32.0,
                  ),
                  child: Center(
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 860),
                      child: Column(
                        children: [
                          // Status & Qualified Wins Indicator Banner
                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal: isMobile ? 14 : 20,
                              vertical: isMobile ? 12 : 16,
                            ),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  colorScheme.primaryContainer.withValues(alpha: 0.85),
                                  colorScheme.secondaryContainer.withValues(alpha: 0.6),
                                ],
                                begin: AlignmentDirectional.topStart,
                                end: AlignmentDirectional.bottomEnd,
                              ),
                              borderRadius: BorderRadius.circular(isMobile ? 16 : 22),
                              border: Border.all(
                                color: totalChances > 1 ? colorScheme.primary : colorScheme.primary.withValues(alpha: 0.3),
                                width: totalChances > 1 ? 2.0 : 1.2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: colorScheme.primary.withValues(alpha: 0.12),
                                  blurRadius: 14,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (chancesCard) ...[
                                  ChancesCard(
                                    strings: strings,
                                    won: _wonPrizes,
                                    left: _remainingChances,
                                    boxed: false,
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                // 1. Top Badges Row: Total Qualified Wins & Remaining Counter
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    if (!chancesCard)
                                    Container(
                                      padding: EdgeInsets.symmetric(
                                        horizontal: isMobile ? 10 : 14,
                                        vertical: isMobile ? 5 : 7,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: LinearGradient(
                                          colors: totalChances > 1
                                              ? [
                                                  colorScheme.primary,
                                                  colorScheme.brightness == Brightness.dark
                                                      ? colorScheme.primaryFixed
                                                      : colorScheme.onPrimaryFixedVariant,
                                                ]
                                              : [colorScheme.primary, colorScheme.primary.withValues(alpha: 0.85)],
                                        ),
                                        borderRadius: BorderRadius.circular(30),
                                        boxShadow: [
                                          BoxShadow(
                                            color: colorScheme.primary.withValues(alpha: 0.35),
                                            blurRadius: 8,
                                            offset: const Offset(0, 2),
                                          ),
                                        ],
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            totalChances > 1 ? Icons.emoji_events_rounded : Icons.card_giftcard_rounded,
                                            color: colorScheme.onPrimary,
                                            size: isMobile ? 16 : 18,
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            strings.chooseTotalWins(totalChances),
                                            style: GoogleFonts.cairo(
                                              color: colorScheme.onPrimary,
                                              fontWeight: FontWeight.w900,
                                              fontSize: isMobile ? 11.5 : 13,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (totalChances > 1 && !chancesCard) ...[
                                          Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: isMobile ? 8 : 12,
                                              vertical: isMobile ? 4 : 6,
                                            ),
                                            decoration: BoxDecoration(
                                              color: colorScheme.surfaceContainerLowest.withValues(alpha: 0.92),
                                              borderRadius: BorderRadius.circular(20),
                                              border: Border.all(
                                                color: colorScheme.primary.withValues(alpha: 0.3),
                                              ),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(
                                                  Icons.hourglass_top_rounded,
                                                  size: isMobile ? 13 : 15,
                                                  color: colorScheme.primary,
                                                ),
                                                const SizedBox(width: 4),
                                                Text(
                                                  strings.chooseLeft(_remainingChances),
                                                  style: GoogleFonts.cairo(
                                                    color: colorScheme.primary,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: isMobile ? 10.5 : 12,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                        ],
                                        // Direct Back / Return Quick Action Chip
                                        Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            onTap: _handleBackNavigation,
                                            borderRadius: BorderRadius.circular(20),
                                            child: Container(
                                              padding: EdgeInsets.symmetric(
                                                horizontal: isMobile ? 8 : 12,
                                                vertical: isMobile ? 4 : 6,
                                              ),
                                              decoration: BoxDecoration(
                                                color: colorScheme.errorContainer,
                                                borderRadius: BorderRadius.circular(20),
                                                border: Border.all(
                                                  color: colorScheme.error.withValues(alpha: 0.3),
                                                ),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    Icons.exit_to_app_rounded,
                                                    size: isMobile ? 13 : 15,
                                                    color: colorScheme.onErrorContainer,
                                                  ),
                                                  const SizedBox(width: 4),
                                                  Text(
                                                    strings.chooseBackToReceipts,
                                                    style: GoogleFonts.cairo(
                                                      color: colorScheme.onErrorContainer,
                                                      fontWeight: FontWeight.bold,
                                                      fontSize: isMobile ? 10.5 : 12,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),

                                SizedBox(height: isMobile ? 10 : 12),

                                // 2. Instructions & Current Round Explanation
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: EdgeInsets.all(isMobile ? 8 : 10),
                                      decoration: BoxDecoration(
                                        color: colorScheme.primary,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(Icons.touch_app_rounded, color: colorScheme.onPrimary, size: isMobile ? 18 : 22),
                                    ),
                                    SizedBox(width: isMobile ? 10 : 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            totalChances > 1
                                                ? strings.chooseRoundHeading(_currentRound, totalChances, _currentTierSuffix(strings))
                                                : strings.chooseTapFavourite,
                                            style: GoogleFonts.cairo(
                                              fontWeight: FontWeight.w900,
                                              fontSize: isMobile ? 13.5 : 15.5,
                                              color: colorScheme.onSurface,
                                            ),
                                          ),
                                          Text(
                                            totalChances > 1
                                                ? strings.chooseRoundHelp(_currentRound)
                                                : strings.chooseHelp,
                                            style: GoogleFonts.cairo(
                                              fontSize: isMobile ? 11 : 12.5,
                                              fontWeight: FontWeight.w600,
                                              color: colorScheme.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                // 3. Multi-chance Step Indicators
                                if (totalChances > 1 && !chancesCard) ...[
                                  SizedBox(height: isMobile ? 12 : 14),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: List.generate(totalChances, (i) {
                                      final roundNum = i + 1;
                                      final isCompleted = _remainingChances == 0 || roundNum < _currentRound;
                                      final isCurrent = _remainingChances > 0 && roundNum == _currentRound;
                                      final wonGift = isCompleted && i < _wonPrizes.length ? _wonPrizes[i] : null;

                                      return Container(
                                        padding: EdgeInsets.symmetric(
                                          horizontal: isMobile ? 8 : 12,
                                          vertical: isMobile ? 4 : 6,
                                        ),
                                        decoration: BoxDecoration(
                                          color: isCurrent
                                              ? colorScheme.primary
                                              : isCompleted
                                                  ? colorScheme.tertiary
                                                  : colorScheme.surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(
                                            color: isCurrent
                                                ? colorScheme.primary
                                                : isCompleted
                                                    ? colorScheme.tertiary
                                                    : colorScheme.outlineVariant,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              isCompleted
                                                  ? Icons.check_circle_rounded
                                                  : isCurrent
                                                      ? Icons.radio_button_checked_rounded
                                                      : Icons.radio_button_unchecked_rounded,
                                              size: isMobile ? 13 : 15,
                                              color: isCurrent
                                                  ? colorScheme.onPrimary
                                                  : isCompleted
                                                      ? colorScheme.onTertiary
                                                      : colorScheme.onSurfaceVariant,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              _roundChipLabel(
                                                roundNum: roundNum,
                                                strings: strings,
                                                completed: isCompleted,
                                                current: isCurrent,
                                                wonGift: wonGift,
                                              ),
                                              style: GoogleFonts.cairo(
                                                fontSize: isMobile ? 10 : 11.5,
                                                fontWeight: FontWeight.bold,
                                                color: isCurrent
                                                  ? colorScheme.onPrimary
                                                  : isCompleted
                                                      ? colorScheme.onTertiary
                                                      : colorScheme.onSurfaceVariant,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ),
                                ],

                                // 4. Claimed gifts history summary
                                if (_wonPrizes.isNotEmpty && !chancesCard) ...[
                                  SizedBox(height: isMobile ? 10 : 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: colorScheme.tertiaryContainer,
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(color: colorScheme.tertiary.withValues(alpha: 0.4)),
                                    ),
                                    child: Row(
                                      children: [
                                        Icon(Icons.inventory_2_rounded, size: 16, color: colorScheme.onTertiaryContainer),
                                        const SizedBox(width: 6),
                                        Expanded(
                                          child: Text(
                                            strings.chooseSoFar(_wonPrizes.join(' + ')),
                                            style: GoogleFonts.cairo(
                                              fontSize: isMobile ? 10.5 : 12,
                                              fontWeight: FontWeight.bold,
                                              color: colorScheme.onTertiaryContainer,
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

                          SizedBox(height: isMobile ? 10 : 20),

                          // Responsive Grid of Gift Squares / Cards
                          LayoutBuilder(
                            builder: (context, constraints) {
                              // ALWAYS 2 columns on mobile/phones (2 under 2 under 2 = 6), 3 columns on tablet/desktop!
                              final crossAxisCount = constraints.maxWidth > 700 ? 3 : 2;

                              return GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: _items.length,
                                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: crossAxisCount,
                                  childAspectRatio: isMobile ? 0.78 : 0.85,
                                  crossAxisSpacing: isMobile ? 10 : 16,
                                  mainAxisSpacing: isMobile ? 10 : 16,
                                ),
                                itemBuilder: (context, index) {
                                  final prize = _items[index];
                                  final isSelected = _selectedGiftIndex == index;
                                  final accentColor = _getPrizeAccentColor(context, index);
                                  final prizeIcon = _getPrizeIcon(prize);

                                  return AnimatedBuilder(
                                    animation: _pulseAnimation,
                                    builder: (context, child) {
                                      final scale = isSelected ? _pulseAnimation.value : 1.0;
                                      return Transform.scale(
                                        scale: scale,
                                        child: child,
                                      );
                                    },
                                    child: InkWell(
                                      onTap: () {
                                        audioService.playWheelTick();
                                        setState(() {
                                          _selectedGiftIndex = index;
                                          _pulseController.repeatInApp(context, count: 6, reverse: true);
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(isMobile ? 18 : 22),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 250),
                                        curve: Curves.easeOutCubic,
                                        clipBehavior: Clip.antiAlias,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(isMobile ? 18 : 22),
                                          border: Border.all(
                                            color: isSelected
                                                ? colorScheme.primary
                                                : colorScheme.surfaceContainerHighest,
                                            width: isSelected ? 2.5 : 1.2,
                                          ),
                                          boxShadow: [
                                            if (isSelected)
                                              BoxShadow(
                                                color: colorScheme.primary.withValues(alpha: 0.22),
                                                blurRadius: 16,
                                                offset: const Offset(0, 4),
                                              )
                                            else
                                              BoxShadow(
                                                color: Colors.black.withValues(alpha: 0.04),
                                                blurRadius: 10,
                                                offset: const Offset(0, 3),
                                              ),
                                          ],
                                        ),
                                        child: Stack(
                                          children: [
                                            // Main Content: Expanded Product Image + Bottom Details Label
                                            Column(
                                              crossAxisAlignment: CrossAxisAlignment.stretch,
                                              children: [
                                                // 1. Prominent Product Image filling the upper/center of the card
                                                Expanded(
                                                  child: Center(
                                                    child: Padding(
                                                      padding: EdgeInsets.fromLTRB(
                                                        isMobile ? 12 : 16,
                                                        isMobile ? 14 : 18,
                                                        isMobile ? 12 : 16,
                                                        isMobile ? 8 : 12,
                                                      ),
                                                      child: Builder(
                                                        builder: (context) {
                                                          final prizeImg = _resolvePrizeImage(prize);
                                                          if (prizeImg != null && prizeImg.isNotEmpty) {
                                                            return Image.network(
                                                              prizeImg,
                                                              fit: BoxFit.contain,
                                                              errorBuilder: (context, error, stackTrace) => Container(
                                                                width: isMobile ? 64 : 76,
                                                                height: isMobile ? 64 : 76,
                                                                decoration: BoxDecoration(
                                                                  shape: BoxShape.circle,
                                                                  color: accentColor.withValues(alpha: 0.12),
                                                                ),
                                                                child: Icon(
                                                                  prizeIcon,
                                                                  color: accentColor,
                                                                  size: isMobile ? 32 : 38,
                                                                ),
                                                              ),
                                                            );
                                                          }
                                                          return Container(
                                                            width: isMobile ? 64 : 76,
                                                            height: isMobile ? 64 : 76,
                                                            decoration: BoxDecoration(
                                                              shape: BoxShape.circle,
                                                              color: accentColor.withValues(alpha: 0.12),
                                                            ),
                                                            child: Icon(
                                                              prizeIcon,
                                                              color: accentColor,
                                                              size: isMobile ? 32 : 38,
                                                            ),
                                                          );
                                                        },
                                                      ),
                                                    ),
                                                  ),
                                                ),

                                                // 2. Distinct Bottom Label Panel (Title & Action Button Pill)
                                                AnimatedContainer(
                                                  duration: const Duration(milliseconds: 200),
                                                  width: double.infinity,
                                                  padding: EdgeInsets.symmetric(
                                                    horizontal: isMobile ? 8 : 12,
                                                    vertical: isMobile ? 8 : 10,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: isSelected
                                                        ? colorScheme.primaryContainer.withValues(alpha: 0.85)
                                                        : colorScheme.surfaceContainerLow,
                                                    borderRadius: BorderRadius.vertical(
                                                      bottom: Radius.circular(isMobile ? 16 : 20),
                                                    ),
                                                    border: Border(
                                                      top: BorderSide(
                                                        color: isSelected
                                                            ? colorScheme.primary.withValues(alpha: 0.3)
                                                            : colorScheme.surfaceContainerHighest,
                                                        width: 1,
                                                      ),
                                                    ),
                                                  ),
                                                  child: Column(
                                                    mainAxisSize: MainAxisSize.min,
                                                    children: [
                                                      // Prize Title
                                                      Padding(
                                                        padding: const EdgeInsets.symmetric(horizontal: 2),
                                                        child: Text(
                                                          prize,
                                                          textAlign: TextAlign.center,
                                                          textDirection: RepAppScope.of(context)
                                                              ? Bidi.directionOf(prize)
                                                              : null,
                                                          maxLines: RepAppScope.of(context) ? 2 : 1,
                                                          overflow: TextOverflow.ellipsis,
                                                          style: GoogleFonts.cairo(
                                                            fontWeight: FontWeight.bold,
                                                            fontSize: isMobile ? 12 : 13.5,
                                                            height: 1.25,
                                                            color: !isSelected
                                                                ? colorScheme.onSurface
                                                                : colorScheme.brightness == Brightness.dark
                                                                    ? colorScheme.onPrimaryContainer
                                                                    : colorScheme.primary,
                                                          ),
                                                        ),
                                                      ),
                                                      SizedBox(height: isMobile ? 4 : 6),

                                                      // Interactive Action Pill ("اضغط للاختيار" / "تم الاختيار ✓")
                                                      AnimatedContainer(
                                                        duration: const Duration(milliseconds: 200),
                                                        padding: EdgeInsets.symmetric(
                                                          horizontal: isMobile ? 10 : 14,
                                                          vertical: isMobile ? 3 : 4,
                                                        ),
                                                        decoration: BoxDecoration(
                                                          color: isSelected
                                                              ? colorScheme.primary
                                                              : colorScheme.primary.withValues(alpha: 0.08),
                                                          borderRadius: BorderRadius.circular(20),
                                                          border: Border.all(
                                                            color: isSelected
                                                                ? Colors.transparent
                                                                : colorScheme.primary.withValues(alpha: 0.25),
                                                            width: 1,
                                                          ),
                                                          boxShadow: isSelected
                                                              ? [
                                                                  BoxShadow(
                                                                    color: colorScheme.primary.withValues(alpha: 0.3),
                                                                    blurRadius: 6,
                                                                    offset: const Offset(0, 2),
                                                                  ),
                                                                ]
                                                              : null,
                                                        ),
                                                        child: Row(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                              isSelected ? Icons.check_circle_rounded : Icons.touch_app_rounded,
                                                              size: isMobile ? 12 : 14,
                                                              color: isSelected ? colorScheme.onPrimary : colorScheme.primary,
                                                            ),
                                                            const SizedBox(width: 4),
                                                            Flexible(
                                                              child: Text(
                                                                isSelected
                                                                    ? (totalChances > 1
                                                                        ? strings.choosePicked(_currentRound)
                                                                        : strings.choosePicked(null))
                                                                    : (totalChances > 1
                                                                        ? strings.choosePick(_currentRound)
                                                                        : strings.choosePick(null)),
                                                                overflow: TextOverflow.ellipsis,
                                                                maxLines: 1,
                                                                style: GoogleFonts.cairo(
                                                                  fontSize: isMobile ? 9.5 : 11,
                                                                  fontWeight: FontWeight.bold,
                                                                  height: 1.2,
                                                                  color: isSelected ? colorScheme.onPrimary : colorScheme.primary,
                                                                ),
                                                              ),
                                                            ),
                                                          ],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),

                                            // 3. Top Selection Corner Indicator
                                            PositionedDirectional(
                                              top: 10,
                                              end: 10,
                                              child: AnimatedContainer(
                                                duration: const Duration(milliseconds: 200),
                                                width: isMobile ? 24 : 28,
                                                height: isMobile ? 24 : 28,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  color: isSelected
                                                      ? colorScheme.primary
                                                      : Colors.white.withValues(alpha: 0.85),
                                                  border: Border.all(
                                                    color: isSelected
                                                        ? colorScheme.primary
                                                        : colorScheme.outlineVariant,
                                                    width: 1.5,
                                                  ),
                                                  boxShadow: [
                                                    BoxShadow(
                                                      color: isSelected
                                                          ? colorScheme.primary.withValues(alpha: 0.35)
                                                          : Colors.black.withValues(alpha: 0.06),
                                                      blurRadius: 4,
                                                      offset: const Offset(0, 1),
                                                    ),
                                                  ],
                                                ),
                                                child: isSelected
                                                    ? Icon(
                                                        Icons.check_rounded,
                                                        color: colorScheme.onPrimary,
                                                        size: isMobile ? 15 : 18,
                                                      )
                                                    : null,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),

                          SizedBox(height: isMobile ? 14 : 36),

                          // SwitchPoint Branding Footer
                          const SwitchPointFooter(),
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
      ),
    );
  }
}
