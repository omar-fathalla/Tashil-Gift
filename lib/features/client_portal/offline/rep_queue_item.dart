/// TAG-271: one receipt photographed with no network, as kept on the phone.
library;

import '../domain/rep_consent.dart';

/// Kept by name in the file: never rename one.
enum RepQueueStatus {
  /// On the phone only.
  waiting,
  sending,

  /// The campaign was switched off when it was sent. Tried again later.
  campaignPaused,

  /// The server has it. Everything below needs the rep to open it.
  arrived,

  /// Read and accepted; the customer has not played.
  accepted,

  /// Accepted or about to be, and the branch has no gifts now.
  waitingStock,

  /// Final. Nothing is sent or read again.
  refused,
  duplicate,
  campaignEnded,

  /// Photographed by a session this phone no longer has. Its photos stay until
  /// the rep closes it (TAG-374).
  wrongRep,

  /// TAG-374: the photo's file is gone or can never be read again.
  photoLost;

  bool get notSent => this == waiting || this == sending || this == campaignPaused;
  bool get isFinal =>
      this == refused ||
      this == duplicate ||
      this == campaignEnded ||
      this == wrongRep ||
      this == photoLost;
}

class RepQueueItem {
  RepQueueItem({
    required this.id,
    required this.uid,
    required this.slug,
    required this.campaignId,
    required this.campaignName,
    required this.auto,
    required this.cutoffMs,
    required this.capturedAtMs,
    required this.sha256,
    required this.name,
    required this.phone,
    this.consent,
    this.status = RepQueueStatus.waiting,
  }) : phoneTail = _tail(phone);

  RepQueueItem.fromJson(Map<String, dynamic> json)
    : id = json['id'] as String,
      uid = json['uid'] as String,
      slug = json['slug'] as String,
      campaignId = json['campaignId'] as String,
      campaignName = json['campaignName'] as String? ?? '',
      auto = json['auto'] == true,
      cutoffMs = json['cutoffMs'] as int?,
      capturedAtMs = json['capturedAtMs'] as int,
      sha256 = [...(json['sha256'] as List).cast<String>()],
      name = json['name'] as String? ?? '',
      phone = json['phone'] as String?,
      phoneTail = json['phoneTail'] as String? ?? '',
      consent = RepConsent.fromJson(json['consent']),
      status = RepQueueStatus.values.asNameMap()[json['status']] ?? RepQueueStatus.waiting,
      reason = json['reason'] as String?,
      reasonCode = json['reasonCode'] as String?,
      reasonTitles = (json['reasonTitles'] as Map?)?.cast<String, String>(),
      receiptId = json['receiptId'] as String?,
      chances = json['chances'] as int?,
      counted = (json['counted'] as num?)?.toDouble(),
      required = (json['required'] as num?)?.toDouble(),
      branch = json['branch'] as String?,
      sentParts = json['sentParts'] as int? ?? 0,
      arrivedAtMs = json['arrivedAtMs'] as int?,
      seenAtMs = json['seenAtMs'] as int?,
      attempts = json['attempts'] as int? ?? 0,
      nextTryMs = json['nextTryMs'] as int? ?? 0;

  final String id;

  /// The anonymous session that photographed it: only that one may send it.
  final String uid;
  final String slug;

  /// The campaign whose dates decide. With [auto], one of the running ones.
  final String campaignId;
  final String campaignName;

  /// "Every offer of the company" was chosen.
  final bool auto;

  /// First instant after the campaign, by the dates known at the photo.
  int? cutoffMs;
  final int capturedAtMs;

  /// One per photo part.
  final List<String> sha256;
  final String name;

  /// In full until the receipt is closed (TAG-314). Null on a receipt kept by
  /// an older version, until it is read back from the server.
  String? phone;
  final String phoneTail;
  final RepConsent? consent;

  RepQueueStatus status;

  /// Why it was refused, in the words the rep saw.
  String? reason;
  String? reasonCode;
  Map<String, String>? reasonTitles;

  String? reasonIn(String lang) => reasonTitles?[lang] ?? reasonTitles?['en'] ?? reason;
  String? receiptId;
  int? chances;
  double? counted;
  double? required;
  String? branch;

  /// Photos the server already has.
  int sentParts = 0;

  /// The server's time for a late receipt, the phone's otherwise.
  int? arrivedAtMs;

  /// When the rep first saw a final result.
  int? seenAtMs;
  int attempts = 0;
  int nextTryMs = 0;

  int get parts => sha256.length;

  static String _tail(String? phone) {
    final digits = phone ?? '';
    return digits.length <= 3 ? digits : digits.substring(digits.length - 3);
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'uid': uid,
    'slug': slug,
    'campaignId': campaignId,
    'campaignName': campaignName,
    'auto': auto,
    'cutoffMs': cutoffMs,
    'capturedAtMs': capturedAtMs,
    'sha256': sha256,
    'name': name,
    'phone': phone,
    'phoneTail': phoneTail,
    'consent': consent?.toJson(),
    'status': status.name,
    'reason': reason,
    'reasonCode': reasonCode,
    'reasonTitles': reasonTitles,
    'receiptId': receiptId,
    'chances': chances,
    'counted': counted,
    'required': required,
    'branch': branch,
    'sentParts': sentParts,
    'arrivedAtMs': arrivedAtMs,
    'seenAtMs': seenAtMs,
    'attempts': attempts,
    'nextTryMs': nextTryMs,
  };

  /// Never the customer's data: this ends up in logs.
  @override
  String toString() => 'RepQueueItem($id, ${status.name})';
}
