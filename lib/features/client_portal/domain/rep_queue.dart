/// TAG-271: what the rep screen knows about receipts taken with no network.
/// The rep app gives it a queue (lib/main_rep.dart); the web link has none,
/// and never loads the code behind it (features/client_portal/offline).
library;

import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'rep_consent.dart';

/// Days after the campaign's last day in which a customer whose receipt
/// arrived in time may still come back and play. 0 = the campaign's last day
/// (Mohamed, 2026-12-30). The server closes the game with the campaign, so another number also needs the claim changed
/// (functions/campaign_eligibility.js, campaignWindow).
const int kPlayDaysAfterCampaignEnd = 0;

/// Null on the web and where there is no queue (iPhone, for now).
final repQueueProvider = Provider<RepQueue?>((_) => null);

/// A receipt to keep on the phone.
class RepCapture {
  const RepCapture({
    required this.companySlug,
    required this.campaignId,
    required this.campaignName,
    required this.auto,
    required this.cutoff,
    required this.name,
    required this.phone,
    required this.photos,
  });

  final String companySlug;
  final String campaignId;
  final String campaignName;

  /// "Every offer of the company" is chosen.
  final bool auto;

  /// First instant after the campaign, or null when it has no end.
  final DateTime? cutoff;
  final String name;
  final String phone;
  final List<Uint8List> photos;
}

/// A receipt that reached the server, opened by the rep to be read or played.
class RepOpenedReceipt {
  const RepOpenedReceipt({
    required this.captureId,
    required this.companySlug,
    required this.campaignId,
    required this.auto,
    required this.name,
    required this.phone,
    required this.photoPaths,
    required this.photos,
    this.receiptId,
    this.customerIsHere = false,
    this.consent,
  });

  final String captureId;
  final String companySlug;
  final String campaignId;
  final bool auto;
  final String name;
  final String phone;

  /// Where the photos already are in Storage. The receipt uses these same
  /// files; they are not uploaded again.
  final List<String> photoPaths;

  /// Read back from the server: the phone no longer has them.
  final Future<List<Uint8List>> Function() photos;

  /// The receipt it was saved as, when it was read before.
  final String? receiptId;

  /// The rep already said the customer is there to play.
  final bool customerIsHere;

  /// Only on a receipt kept by an app version that asked (TAG-272).
  final RepConsent? consent;
}

/// How an opened receipt ended. Anything else (no network, a refusal that a
/// new try may change) is not reported, and the receipt stays as it was.
enum RepOpenedOutcome { accepted, played, refused, duplicate, waitingStock }

class RepOpenedResult {
  const RepOpenedResult(
    this.outcome, {
    this.reason,
    this.reasonCode,
    this.reasonTitles,
    this.receiptId,
    this.chances,
    this.counted,
    this.required,
    this.branch,
  });

  final RepOpenedOutcome outcome;
  final String? reason;

  /// TAG-307: a reason sent by the server: its code, and its title by language
  /// ([reason] is then the Arabic one).
  final String? reasonCode;
  final Map<String, String>? reasonTitles;
  final String? receiptId;
  final int? chances;
  final double? counted;
  final double? required;
  final String? branch;
}

/// "Photograph it again": the customer's data for a new photo.
class RepRetake {
  const RepRetake({required this.companySlug, required this.name, required this.phone});

  final String companySlug;
  final String name;
  final String phone;
}

/// Notifies when [offline] or the receipts change.
abstract class RepQueue implements Listenable {
  /// The receipt the rep opened. The screen of its company takes it.
  ValueNotifier<RepOpenedReceipt?> get opened;
  ValueNotifier<RepRetake?> get retake;

  /// TAG-317: the company whose code signed this phone in; null when any
  /// company may be opened. A receipt of another one is still sent, and waits
  /// for its own company's code to be read or played.
  set signedInCompany(String? slug);

  /// Switched on, and the phone has no internet.
  bool get offline;

  /// TAG-374: a scan that lost the network may offer to keep the receipt. The
  /// iPhone calls a Wi-Fi with no internet behind it "online"; Android does not.
  bool get offersToKeep;

  /// Asks the phone again instead of the last known answer.
  Future<bool> checkOffline();

  /// Shows the photo to check, keeps the receipt and tells the rep what to
  /// say to the customer. True when it was kept.
  Future<bool> keep(BuildContext context, RepCapture capture);

  /// Before any game of an opened receipt. False: the customer is not here.
  Future<bool> askPlay(BuildContext context, RepOpenedReceipt receipt, {required int chances});

  Future<void> report(String captureId, RepOpenedResult result);

  /// Opens the same receipt again ("try again").
  Future<void> reopen(BuildContext context, String captureId);

  /// Drops the receipt and starts a new photo for the same customer.
  Future<void> photographAgain(BuildContext context, String captureId);

  /// Receipts that did not reach the server yet.
  int get notSent;

  /// Receipts on the phone that still need something: to be sent, read or
  /// played.
  int get unfinished;

  /// Tells the rep how many receipts still wait before the company changes.
  Future<bool> confirmLeave(BuildContext context);

  /// The server just said these campaigns are running, and when each closes.
  void campaignsRunning(Map<String, DateTime?> cutoffs);

  /// A scan needs the network for itself.
  void pause();
  void resume();

  /// Null when there is nothing to say.
  Widget? banner(BuildContext context);
  Widget? homeCard(BuildContext context, {required bool Function() formStarted});

  /// The menu line's name with the number of receipts, or null to hide it.
  String? menuLabel(BuildContext context);
  void openList(BuildContext context, {required bool Function() formStarted});
}
