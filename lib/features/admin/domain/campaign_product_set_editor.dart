import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/services/reading_product_names.dart';
import '../../../core/utils/firestore_doc_size.dart';
import 'event_model.dart';

/// Writes one product-set version for [rules] (each `{id, selectedBarcodes,
/// selectedProductNames}`) and returns `{setVersion, summaries}` as the
/// `saveCampaignProductSet` callable does.
typedef ProductSetWriter = Future<Map<String, dynamic>> Function(
  String eventId,
  List<Map<String, dynamic>> rules,
);

class CampaignProductSetLoadFailed implements Exception {
  final String message;
  const CampaignProductSetLoadFailed([
    this.message = 'تعذر تحميل منتجات قواعد الحملة. اقفل الصفحة وافتحها تاني قبل الحفظ.',
  ]);
  @override
  String toString() => message;
}

/// TAG-101 (TAG-99 phase 2) in the campaign editor.
///
/// * Opening a campaign whose rules are set-backed loads each rule's lists
///   from `events/{id}/products` (admin read), so the editor shows and edits
///   them as before. Saving stays blocked until they are loaded.
/// * Saving: when any rule is set-backed or [needsSets] says the lists are
///   too large for the campaign doc, every rule with lists is stored as a set (no mixed campaign, the
///   server refuses one). A rule whose lists did not change keeps its
///   version; otherwise one new version is written for the rules that need
///   it, before the campaign write, and the rules carry the new summary.
/// * Small campaigns (every rule under the limit, none set-backed) are saved
///   exactly as before.
class CampaignProductSetEditor {
  CampaignProductSetEditor._();

  /// A rule with this many items ([limitCount]) or more is stored as a set.
  static const int inlineLimit = 500;

  /// TAG-309: spellings do not count as items, but every open page downloads
  /// them with the campaign, so these two bound the lists themselves: names
  /// in one rule, and bytes of the lists of all rules together.
  static const int inlineNamesLimit = 2000;
  static const int inlineListsBytes = 300 * 1024;
  static const int _page = 2000;

  /// Barcodes + names, as the server counts a set.
  static int itemCount(PromotionalRuleItem r) => r.selectedBarcodes.length + r.selectedProductNames.length;

  /// TAG-309: the rule's items for [inlineLimit]. A barcode counts once
  /// however many spellings it has, and a name without a barcode counts once.
  /// Lists that do not line up count every entry, as before.
  static int limitCount(PromotionalRuleItem r) {
    final paired = ReadingProductNames.pairs(r);
    if (paired == null) return itemCount(r);
    return {
      for (final p in paired) p.barcode.isEmpty ? 'n:${p.name}' : 'b:${p.barcode}',
    }.length;
  }

  static int _listsBytes(PromotionalRuleItem r) =>
      FirestoreDocSize.valueBytes(r.selectedBarcodes) +
      FirestoreDocSize.valueBytes(r.selectedProductNames) +
      FirestoreDocSize.valueBytes(r.selectedProductIds);

  static bool hasLists(PromotionalRuleItem r) => r.selectedBarcodes.isNotEmpty || r.selectedProductNames.isNotEmpty;

  /// True when the campaign must keep its rule products as sets. A save asks
  /// once, on the full rules, and passes the answer to [previewCompact] and
  /// [prepareForSave], so the size check and the write never disagree.
  static bool needsSets(Iterable<PromotionalRuleItem> rules) =>
      rules.any((r) =>
          r.isSetBacked || limitCount(r) >= inlineLimit || r.selectedProductNames.length >= inlineNamesLimit) ||
      rules.fold<int>(0, (sum, r) => sum + _listsBytes(r)) >= inlineListsBytes;

  /// Same lists in any order, ignoring duplicates.
  static String fingerprint(PromotionalRuleItem r) {
    final b = r.selectedBarcodes.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList()..sort();
    final n = r.selectedProductNames.map((e) => e.trim()).where((e) => e.isNotEmpty).toSet().toList()..sort();
    return '${b.join('\u0001')}\u0002${n.join('\u0001')}';
  }

  /// [rules] with each set-backed rule's lists read from the campaign's
  /// product docs. Throws [CampaignProductSetLoadFailed] when a version is
  /// missing or incomplete (never edits on empty lists).
  static Future<List<PromotionalRuleItem>> loadLists(
    FirebaseFirestore db,
    String eventId,
    List<PromotionalRuleItem> rules,
  ) async {
    final versions = {for (final r in rules) if (r.isSetBacked) r.productSet!.version};
    if (versions.isEmpty) return rules;
    if (eventId.isEmpty) throw const CampaignProductSetLoadFailed();
    final products = db.collection('events').doc(eventId).collection('products');
    final barcodes = <String, List<String>>{};
    final names = <String, List<String>>{};
    try {
      for (final version in versions) {
        final meta = await products.doc('_meta_$version').get();
        if (!meta.exists || meta.data()?['complete'] != true) throw const CampaignProductSetLoadFailed();
        DocumentSnapshot<Map<String, dynamic>>? last;
        while (true) {
          Query<Map<String, dynamic>> q =
              products.where('setVersion', isEqualTo: version).orderBy(FieldPath.documentId).limit(_page);
          if (last != null) q = q.startAfterDocument(last);
          final snap = await q.get();
          for (final doc in snap.docs) {
            final d = doc.data();
            final ruleIds = (d['ruleIds'] as List?)?.map((e) => e.toString()) ?? const <String>[];
            for (final id in ruleIds) {
              final k = '$id|$version';
              if (d['kind'] == 'barcode' && (d['barcode']?.toString() ?? '').isNotEmpty) {
                barcodes.putIfAbsent(k, () => []).add(d['barcode'].toString());
              } else if (d['kind'] == 'name' && (d['name']?.toString() ?? '').isNotEmpty) {
                names.putIfAbsent(k, () => []).add(d['name'].toString());
              }
            }
          }
          if (snap.docs.length < _page) break;
          last = snap.docs.last;
        }
      }
    } on CampaignProductSetLoadFailed {
      rethrow;
    } catch (_) {
      throw const CampaignProductSetLoadFailed();
    }
    return [
      for (final r in rules)
        if (!r.isSetBacked)
          r
        else
          r.copyWith(
            selectedBarcodes: barcodes['${r.id}|${r.productSet!.version}'] ?? const [],
            selectedProductNames: names['${r.id}|${r.productSet!.version}'] ?? const [],
            selectedProductIds: const [],
          ),
    ];
  }

  /// Fingerprints of the loaded set-backed rules, by rule id.
  static Map<String, ({String fingerprint, ProductSetSummary summary})> loadedState(
    Iterable<PromotionalRuleItem> rules,
  ) =>
      {
        for (final r in rules)
          if (r.isSetBacked) r.id: (fingerprint: fingerprint(r), summary: r.productSet!),
      };

  /// Rules as they will be stored, with a local summary in place of the
  /// sets not written yet: for the doc-size check before the save.
  static List<PromotionalRuleItem> previewCompact(List<PromotionalRuleItem> rules, {required bool asSets}) {
    if (!asSets) return rules;
    return [
      for (final r in rules)
        if (r.isSetBacked || !hasLists(r))
          r
        else
          r.copyWith(
            productSet: ProductSetSummary(
              version: 'pending',
              count: itemCount(r),
              barcodeCount: r.selectedBarcodes.length,
              nameCount: r.selectedProductNames.length,
            ),
          ),
    ];
  }

  /// TAG-391: a summary saved while the server kept 40 brand words only, for a
  /// rule that has more. The next save writes it again with all of them.
  static bool _brandsCut(ProductSetSummary summary, PromotionalRuleItem r) =>
      summary.brandHints.length == 40 &&
      {
            for (final n in r.selectedProductNames)
              if (n.trim().split(RegExp(r'\s+')).first case final w when w.length >= 3) w,
          }.length >
          40;

  /// Rules ready to store under [eventId]. Writes one new version (through
  /// [write]) for the rules whose lists changed; unchanged set-backed rules
  /// keep their summary. Returns [rules] unchanged unless [asSets].
  static Future<List<PromotionalRuleItem>> prepareForSave({
    required List<PromotionalRuleItem> rules,
    required String eventId,
    required Map<String, ({String fingerprint, ProductSetSummary summary})> loaded,
    required ProductSetWriter write,
    required bool asSets,
  }) async {
    if (!asSets) return rules;
    final out = List<PromotionalRuleItem>.from(rules);
    final toWrite = <int>[];
    for (var i = 0; i < out.length; i++) {
      final r = out[i];
      if (!hasLists(r)) {
        // A rule with no products keeps no set (brands only).
        if (r.isSetBacked) out[i] = r.copyWith(clearProductSet: true);
        continue;
      }
      final prior = loaded[r.id];
      if (prior != null && prior.fingerprint == fingerprint(r) && !_brandsCut(prior.summary, r)) {
        out[i] = r.copyWith(productSet: _withEvent(prior.summary, eventId));
      } else {
        toWrite.add(i);
      }
    }
    if (toWrite.isEmpty) return out;
    final res = await write(eventId, [
      for (final i in toWrite)
        {
          'id': out[i].id,
          'selectedBarcodes': out[i].selectedBarcodes,
          'selectedProductNames': out[i].selectedProductNames,
        },
    ]);
    final summaries = Map<String, dynamic>.from((res['summaries'] as Map?) ?? const {});
    for (final i in toWrite) {
      final raw = summaries[out[i].id];
      final summary = raw is Map ? ProductSetSummary.fromRuleMap(Map<String, dynamic>.from(raw), eventId: eventId) : null;
      if (summary == null) throw StateError('product set summary missing for rule ${out[i].id}');
      out[i] = out[i].copyWith(productSet: summary);
    }
    return out;
  }

  static ProductSetSummary _withEvent(ProductSetSummary s, String eventId) => ProductSetSummary(
        version: s.version,
        count: s.count,
        barcodeCount: s.barcodeCount,
        nameCount: s.nameCount,
        hash: s.hash,
        coveredBrandTokens: s.coveredBrandTokens,
        brandHints: s.brandHints,
        mentionsRollOn: s.mentionsRollOn,
        brandsInNames: s.brandsInNames,
        eventId: eventId,
      );
}
