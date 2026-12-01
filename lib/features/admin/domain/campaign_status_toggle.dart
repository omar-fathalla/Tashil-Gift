import 'package:cloud_firestore/cloud_firestore.dart';

/// TAG-18: what the admin dashboard switch writes on a campaign.
///
/// Turning a campaign off marks it `pausedManually`, so the daily
/// auto-activate (Cloud Function, Cairo 00:10) never turns it back on.
/// Turning it on clears the mark. Both record who and when in
/// `statusUpdatedAt` / `statusUpdatedBy` (the system writes
/// 'system:auto-activate' or 'system:auto-close' there).
///
/// TAG-115: a client write always puts the signed-in admin's uid in
/// `statusUpdatedBy` (firestore.rules refuses anything else). Why the app
/// switched a campaign off goes in `statusReason` (e.g. 'gift_deleted');
/// any switch without a reason clears an old one.
class CampaignStatusToggle {
  const CampaignStatusToggle._();

  static const String fieldPausedManually = 'pausedManually';
  static const String fieldStatusUpdatedAt = 'statusUpdatedAt';
  static const String fieldStatusUpdatedBy = 'statusUpdatedBy';
  static const String fieldStatusReason = 'statusReason';

  /// TAG-115: deleting a campaign's last linked gift switched it off.
  static const String reasonGiftDeleted = 'gift_deleted';

  /// The update for the switch. [timestamp] defaults to the server time.
  static Map<String, Object?> patch({
    required bool active,
    required String uid,
    Object? timestamp,
    String? reason,
  }) =>
      {
        'isActive': active,
        fieldPausedManually: !active,
        fieldStatusUpdatedAt: timestamp ?? FieldValue.serverTimestamp(),
        fieldStatusUpdatedBy: uid,
        fieldStatusReason: reason ?? FieldValue.delete(),
      };
}

/// TAG-112: «حفظ وتفعيل دلوقتي» on the edit review. Called only after the
/// server confirmed the edit; writes the same patch as the dashboard switch.
class CampaignActivateNow {
  const CampaignActivateNow._();

  static const String doneText = 'التعديل اتحفظ والحملة اتفعّلت.';
  static const String failedText =
      'التعديل اتحفظ، بس التفعيل ماتمّش. فعّل الحملة من مفتاح الحالة في لوحة التحكم.';

  /// True when the switch was written; false (never throws) otherwise.
  static Future<bool> run(
    FirebaseFirestore firestore, {
    required String eventId,
    required String uid,
    Object? timestamp,
  }) async {
    if (eventId.isEmpty) return false;
    try {
      await firestore
          .collection('events')
          .doc(eventId)
          .update(CampaignStatusToggle.patch(active: true, uid: uid, timestamp: timestamp));
      return true;
    } catch (_) {
      return false;
    }
  }
}
