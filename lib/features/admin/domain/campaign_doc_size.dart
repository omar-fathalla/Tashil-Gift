import '../../../core/utils/firestore_doc_size.dart';
import '../data/campaign_content_repository.dart';

enum CampaignSizeLevel { ok, warn, block }

/// TAG-99 (phase 1A): how close a campaign doc is to Firestore's 1 MiB limit.
///
/// The save used to fail with a generic error once the doc passed the limit
/// (TAG-50). The editor now warns from [FirestoreDocSize.warnBytes] (800 KiB)
/// and refuses from [FirestoreDocSize.blockBytes] (1,000 KiB). The server does
/// the same check in saveCampaignEdit (functions/campaign_edit_save.js).
///
/// A save that does not make an already-large doc bigger is never blocked,
/// otherwise a campaign above the limit (Unilever, ~1,035,598 bytes) could not
/// even be edited to remove products.
class CampaignDocSize {
  final int bytes;
  final int? openedBytes;
  final int ruleProductEntries;

  const CampaignDocSize({
    required this.bytes,
    required this.ruleProductEntries,
    this.openedBytes,
  });

  /// Size of `events/{eventId}` as it would be stored from [payload]
  /// (EventModel.toFirestore): large products/prompt go to `content/`.
  static int storedBytes(String eventId, Map<String, dynamic> payload) {
    final doc = Map<String, dynamic>.from(payload);
    final products = (doc['requiredProducts'] as List?)?.map((e) => e.toString()).toList() ?? const <String>[];
    final prompt = doc['customPrompt'] is String ? doc['customPrompt'] as String : '';
    if (!CampaignContentRepository.fitsInline(products, prompt)) {
      doc.remove('requiredProducts');
      doc.remove('customPrompt');
    }
    doc.addAll({
      'hasExternalContent': true,
      'contentVersion': 0,
      'contentChunks': 0,
      'requiredProductsCount': products.length,
    });
    return FirestoreDocSize.documentBytes('events/${eventId.isEmpty ? 'x' * 20 : eventId}', doc);
  }

  /// Product ids / barcodes / names copied into the promotional rules.
  static int countRuleProductEntries(Map<String, dynamic> payload) {
    final rules = payload['promotionalRules'];
    if (rules is! List) return 0;
    var n = 0;
    for (final r in rules) {
      if (r is! Map) continue;
      for (final k in const ['selectedProductIds', 'selectedBarcodes', 'selectedProductNames']) {
        final v = r[k];
        if (v is List) n += v.length;
      }
    }
    return n;
  }

  static CampaignDocSize of(String eventId, Map<String, dynamic> payload, {Map<String, dynamic>? opened}) =>
      CampaignDocSize(
        bytes: storedBytes(eventId, payload),
        openedBytes: opened == null ? null : storedBytes(eventId, opened),
        ruleProductEntries: countRuleProductEntries(payload),
      );

  /// Firestore's own per-document limit (1 MiB).
  static const int firestoreLimitBytes = 1024 * 1024;

  bool get grows => openedBytes == null || bytes > openedBytes!;

  CampaignSizeLevel get level {
    if (bytes > FirestoreDocSize.blockBytes && grows) return CampaignSizeLevel.block;
    if (bytes >= FirestoreDocSize.warnBytes) return CampaignSizeLevel.warn;
    return CampaignSizeLevel.ok;
  }

  int get kib => (bytes / 1024).round();

  String get message {
    final reason = ruleProductEntries > 0
        ? ' وأغلبه من قواعد العرض: فيها $ruleProductEntries منتج/باركود منسوخ جوه الحملة.'
        : '';
    switch (level) {
      case CampaignSizeLevel.block:
        return 'حجم الحملة حوالي $kib كيلوبايت، وده فوق الحد الآمن (1000 كيلوبايت من حد Firestore 1 ميجا)$reason '
            'قلّل المنتجات المختارة في القواعد وجرّب تاني. لم يتم حفظ أي شيء.';
      case CampaignSizeLevel.warn:
        return 'حجم الحملة حوالي $kib كيلوبايت، وقرّب من حد Firestore (1 ميجا)$reason '
            'أي زيادة كمان ممكن تمنع الحفظ.';
      case CampaignSizeLevel.ok:
        return '';
    }
  }
}
