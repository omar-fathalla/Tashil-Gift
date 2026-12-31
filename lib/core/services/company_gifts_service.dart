import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'claim_callable_fallback.dart';
import 'emulator_callable.dart';
import 'firebase_emulator_config.dart';
import 'firebase_service.dart';
import '../../features/admin/domain/company_gift_model.dart';
import '../../features/admin/domain/event_model.dart';
import '../../features/admin/domain/linked_gift_cleanup.dart';
import 'firebase_scope.dart';
import '../utils/branch_names.dart';

final companyGiftsServiceProvider = Provider<CompanyGiftsService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return CompanyGiftsService(firestore);
});

/// TAG-268: the server did not edit or delete the gift; [message] says why, in
/// Arabic, for the admin.
class GiftChangeException implements Exception {
  final String message;
  const GiftChangeException(this.message);
  @override
  String toString() => message;
}

class CompanyGiftsService {
  final FirebaseFirestore _firestore;

  /// Replaces the callables of the current app in tests.
  final FirebaseFunctions? _functions;

  CompanyGiftsService(this._firestore, {FirebaseFunctions? functions}) : _functions = functions;

  /// Returns a real-time stream of all gifts for a specific company.
  Stream<List<CompanyGiftModel>> giftsStream(String companySlug) {
    return _firestore
        .collection('company_gifts')
        .where('companySlug', isEqualTo: companySlug.toLowerCase())
        .snapshots()
        .map((snap) =>
            snap.docs.map((d) => CompanyGiftModel.fromFirestore(d)).toList());
  }

  /// Returns all gifts for a company with dynamic calculation of allocations
  /// across other active campaigns.
  /// [excludeEventId] allows excluding the current event being edited so its
  /// previous allocations are not counted as "other campaigns".
  Future<List<CompanyGiftModel>> getGiftsForCompany(
    String companySlug, {
    String? excludeEventId,
  }) async {
    final slug = companySlug.toLowerCase().trim();
    if (slug.isEmpty) return [];

    // 1. Fetch master gift records
    final giftsSnap = await _firestore
        .collection('company_gifts')
        .where('companySlug', isEqualTo: slug)
        .get();

    final gifts = giftsSnap.docs.map((d) => CompanyGiftModel.fromFirestore(d)).toList();
    if (gifts.isEmpty) return [];

    // 2. Fetch all active campaigns for this company to calculate active reservations
    final eventsSnap = await _firestore
        .collection('events')
        .where('companySlug', isEqualTo: slug)
        .where('isActive', isEqualTo: true)
        .get();

    final Map<String, int> allocatedInOtherCampaignsMap = {};

    for (final eventDoc in eventsSnap.docs) {
      if (excludeEventId != null && eventDoc.id == excludeEventId) {
        continue;
      }
      final data = eventDoc.data();
      final prizes = (data['allocatedPrizes'] as List<dynamic>?) ?? [];
      for (final p in prizes) {
        if (p is Map<String, dynamic>) {
          final giftId = p['giftId'] as String? ?? '';
          final giftName = (p['name'] as String? ?? '').trim();
          final allocatedQty = (p['allocatedQuantity'] as num?)?.toInt() ?? 0;
          
          if (giftId.isNotEmpty) {
            allocatedInOtherCampaignsMap[giftId] =
                (allocatedInOtherCampaignsMap[giftId] ?? 0) + allocatedQty;
          }
          if (giftName.isNotEmpty) {
            allocatedInOtherCampaignsMap[giftName] =
                (allocatedInOtherCampaignsMap[giftName] ?? 0) + allocatedQty;
          }
        }
      }
    }

    // 3. Return enriched gifts with true available quantities
    return gifts.map((g) {
      final allocatedOthers = allocatedInOtherCampaignsMap[g.id] ??
          allocatedInOtherCampaignsMap[g.giftName] ??
          0;
      final trueAvailable = (g.totalQuantity - allocatedOthers).clamp(0, g.totalQuantity);
      return g.copyWith(
        availableQuantity: trueAvailable,
        allocatedInOtherCampaigns: allocatedOthers,
      );
    }).toList();
  }

  /// Synchronizes `availableQuantity` field in Firestore for all `company_gifts` docs
  /// based on total allocations in active campaigns.
  /// Returns false when the sync failed (TAG-39: callers can tell the admin).
  Future<bool> syncCompanyGiftsAvailableQuantities(String companySlug) async {
    final slug = companySlug.toLowerCase().trim();
    if (slug.isEmpty) return true;

    try {
      final gifts = await getGiftsForCompany(slug);
      final batch = _firestore.batch();
      for (final gift in gifts) {
        final docRef = _firestore.collection('company_gifts').doc(gift.id);
        batch.update(docRef, {
          'availableQuantity': gift.availableQuantity,
        });
      }
      await batch.commit();
      return true;
    } catch (e) {
      // Best-effort sync to keep Firestore persistent fields aligned.
      debugPrint('TAG-39: company gifts sync failed for $slug: $e');
      return false;
    }
  }

  /// Retrieves campaign usage details for a given gift.
  Future<List<Map<String, dynamic>>> getGiftCampaignUsage(String giftId, String companySlug) async {
    final slug = companySlug.toLowerCase().trim();
    if (slug.isEmpty) return [];

    final eventsSnap = await _firestore
        .collection('events')
        .where('companySlug', isEqualTo: slug)
        .get();

    final List<Map<String, dynamic>> usage = [];
    for (final doc in eventsSnap.docs) {
      final data = doc.data();
      final eventName = data['eventName'] as String? ?? 'حملة بدون اسم';
      final isActive = data['isActive'] as bool? ?? true;
      final prizes = (data['allocatedPrizes'] as List<dynamic>?) ?? [];
      int eventAllocated = 0;
      int eventRemaining = 0;

      for (final p in prizes) {
        if (p is Map<String, dynamic>) {
          if (p['giftId'] == giftId || p['name'] == giftId) {
            eventAllocated += (p['allocatedQuantity'] as num?)?.toInt() ?? 0;
            eventRemaining += (p['remainingQuantity'] as num?)?.toInt() ?? 0;
          }
        }
      }

      if (eventAllocated > 0) {
        usage.add({
          'eventId': doc.id,
          'eventName': eventName,
          'isActive': isActive,
          'allocatedQuantity': eventAllocated,
          'remainingQuantity': eventRemaining,
        });
      }
    }
    return usage;
  }

  /// Max movements read per stream (AGENTS.md rule 9: bounded reads).
  static const int stockMovementsLimit = 200;

  /// Stream of the latest stock movements and audit logs for a company (or a
  /// specific gift), newest first, capped at [stockMovementsLimit].
  /// Uses the existing composite indexes `companySlug + timestamp desc` and
  /// `companySlug + giftId + timestamp desc` (firestore.indexes.json).
  Stream<List<GiftStockMovement>> stockMovementsStream(String companySlug, {String? giftId}) {
    final slug = companySlug.toLowerCase().trim();
    if (slug.isEmpty) return Stream.value([]);
    return stockMovementsQuery(slug, giftId: giftId)
        .snapshots()
        .map((snap) => parseStockMovements(snap.docs));
  }

  /// The query behind [stockMovementsStream]; [slug] is lower-case.
  Query stockMovementsQuery(String slug, {String? giftId}) {
    Query query = _firestore
        .collection('gift_stock_movements')
        .where('companySlug', isEqualTo: slug);

    if (giftId != null && giftId.isNotEmpty) {
      query = query.where('giftId', isEqualTo: giftId);
    }
    return query.orderBy('timestamp', descending: true).limit(stockMovementsLimit);
  }

  static List<GiftStockMovement> parseStockMovements(List<QueryDocumentSnapshot> docs) =>
      docs.map((d) => GiftStockMovement.fromFirestore(d)).toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

  /// Adds a new supply batch to an existing gift in the master inventory.
  /// Automatically updates totalQuantity, availableQuantity, and logs to `gift_stock_movements`.
  Future<void> addSupplyBatch({
    required String giftId,
    required int quantity,
    required DateTime supplyDate,
    String referenceNumber = '',
    String notes = '',
    String addedBy = 'مسؤول النظام',
  }) async {
    if (quantity <= 0) return;

    final docRef = _firestore.collection('company_gifts').doc(giftId);
    final docSnap = await docRef.get();
    if (!docSnap.exists) return;

    final gift = CompanyGiftModel.fromFirestore(docSnap);
    final previousTotal = gift.totalQuantity;
    final previousAvailable = gift.availableQuantity;
    final newTotal = previousTotal + quantity;
    final newAvailable = previousAvailable + quantity;

    final nextBatchNum = gift.batches.length + 1;
    final newBatch = GiftSupplyBatch(
      id: 'batch_${DateTime.now().millisecondsSinceEpoch}',
      batchNumber: nextBatchNum,
      quantity: quantity,
      supplyDate: supplyDate,
      referenceNumber: referenceNumber.trim(),
      notes: notes.trim(),
      addedBy: addedBy.trim(),
    );

    final updatedBatches = List<GiftSupplyBatch>.from(gift.batches)..add(newBatch);

    final batch = _firestore.batch();
    batch.update(docRef, {
      'totalQuantity': newTotal,
      'availableQuantity': newAvailable,
      'batches': updatedBatches.map((b) => b.toMap()).toList(),
    });

    // Add movement audit record
    final movementRef = _firestore.collection('gift_stock_movements').doc();
    final movement = GiftStockMovement(
      id: movementRef.id,
      companySlug: gift.companySlug,
      giftId: gift.id,
      giftName: gift.giftName,
      movementType: 'supply_batch',
      quantityChange: quantity,
      previousTotal: previousTotal,
      newTotal: newTotal,
      previousAvailable: previousAvailable,
      newAvailable: newAvailable,
      reference: referenceNumber.trim().isNotEmpty ? referenceNumber.trim() : 'إذن توريد دفعة رقم $nextBatchNum',
      notes: notes.trim(),
      performedBy: addedBy.trim().isNotEmpty ? addedBy.trim() : 'مسؤول النظام',
      timestamp: supplyDate,
    );
    batch.set(movementRef, movement.toFirestore());

    await batch.commit();
  }

  /// Adjusts the stock of a gift (either increase or decrease) with a formal audit reason.
  Future<void> adjustStock({
    required String giftId,
    required bool isIncrease,
    required int quantity,
    required String reason,
    String notes = '',
    String performedBy = 'مسؤول النظام',
  }) async {
    if (quantity <= 0) return;

    final docRef = _firestore.collection('company_gifts').doc(giftId);
    final docSnap = await docRef.get();
    if (!docSnap.exists) return;

    final gift = CompanyGiftModel.fromFirestore(docSnap);
    final previousTotal = gift.totalQuantity;
    final previousAvailable = gift.availableQuantity;

    final qtyChange = isIncrease ? quantity : -quantity;
    final newTotal = (previousTotal + qtyChange).clamp(0, 9999999);
    final newAvailable = (previousAvailable + qtyChange).clamp(0, newTotal);

    final batch = _firestore.batch();
    batch.update(docRef, {
      'totalQuantity': newTotal,
      'availableQuantity': newAvailable,
    });

    // Add movement audit record
    final movementRef = _firestore.collection('gift_stock_movements').doc();
    final movement = GiftStockMovement(
      id: movementRef.id,
      companySlug: gift.companySlug,
      giftId: gift.id,
      giftName: gift.giftName,
      movementType: isIncrease ? 'adjustment_add' : 'adjustment_deduct',
      quantityChange: qtyChange,
      previousTotal: previousTotal,
      newTotal: newTotal,
      previousAvailable: previousAvailable,
      newAvailable: newAvailable,
      reference: reason.trim(),
      notes: notes.trim(),
      performedBy: performedBy.trim().isNotEmpty ? performedBy.trim() : 'مسؤول النظام',
      timestamp: DateTime.now(),
    );
    batch.set(movementRef, movement.toFirestore());

    await batch.commit();
  }

  /// Returns unused remaining prizes from a campaign back to the company master warehouse.
  Future<void> returnUnusedCampaignStock({
    required String eventId,
    required String giftId,
    required int returnQty,
    String eventName = '',
    String performedBy = 'مسؤول النظام',
  }) async {
    if (returnQty <= 0) return;

    final docRef = _firestore.collection('company_gifts').doc(giftId);
    final docSnap = await docRef.get();
    if (!docSnap.exists) return;

    final gift = CompanyGiftModel.fromFirestore(docSnap);
    final previousTotal = gift.totalQuantity;
    final previousAvailable = gift.availableQuantity;
    final newAvailable = (previousAvailable + returnQty).clamp(0, gift.totalQuantity);

    final batch = _firestore.batch();
    batch.update(docRef, {
      'availableQuantity': newAvailable,
    });

    final movementRef = _firestore.collection('gift_stock_movements').doc();
    final movement = GiftStockMovement(
      id: movementRef.id,
      companySlug: gift.companySlug,
      giftId: gift.id,
      giftName: gift.giftName,
      movementType: 'campaign_return',
      quantityChange: returnQty,
      previousTotal: previousTotal,
      newTotal: previousTotal,
      previousAvailable: previousAvailable,
      newAvailable: newAvailable,
      reference: eventName.isNotEmpty ? 'استرجاع من حملة: $eventName' : 'استرجاع فائض حملة',
      notes: 'إرجاع $returnQty قطعة غير مستهلكة إلى الرصيد المتاح للشركة',
      performedBy: performedBy,
      timestamp: DateTime.now(),
    );
    batch.set(movementRef, movement.toFirestore());

    await batch.commit();
  }

  /// See [BranchNames.normalizeBranchToken].
  static String normalizeBranchToken(String raw) =>
      BranchNames.normalizeBranchToken(raw);

  /// Branch id of the balances-screen branch [name] in [event]: the campaign's
  /// own branch list first, then [extra] (all-branches campaigns).
  static String _branchIdOf(String name, EventModel event, Map<String, String> extra) {
    final fromEvent = branchIdForName(name, event.branchNames, event.branchIds);
    if (fromEvent.isNotEmpty) return fromEvent;
    final key = resolveBranchName(name, extra.keys);
    return key == null ? '' : (extra[key] ?? '').trim();
  }

  /// See [BranchNames.matchesBranchName].
  static bool matchesBranchName(String b1, String b2) =>
      BranchNames.matchesBranchName(b1, b2);

  /// See [BranchNames.resolveBranchName].
  static String? resolveBranchName(String raw, Iterable<String> candidates) =>
      BranchNames.resolveBranchName(raw, candidates);

  /// See [BranchNames.branchIdForName].
  static String branchIdForName(String name, List<String> names, List<String> ids) =>
      BranchNames.branchIdForName(name, names, ids);

  /// See [BranchNames.isSameBranch].
  static bool isSameBranch({
    required String rowBranchId,
    required String rowBranchName,
    required String branchId,
    required String branchName,
  }) =>
      BranchNames.isSameBranch(
        rowBranchId: rowBranchId,
        rowBranchName: rowBranchName,
        branchId: branchId,
        branchName: branchName,
      );

  /// Saves the balance cells the user changed and returns how many were sent.
  ///
  /// TAG-216: only a changed cell goes to the server, with the allocation the
  /// user saw in it ([shownAllocations]). The server works out what the branch
  /// has left from the stock stored at that moment, so a gift given meanwhile
  /// stays off, and it refuses the whole save ([StockBalanceChangedException])
  /// when somebody else changed one of these cells.
  Future<int> bulkUpdateBranchPrizeAllocations({
    required String companySlug,
    required List<EventModel> events,
    required List<CompanyGiftModel> masterGifts,
    required Map<String, int> cellAllocations,
    required Map<String, int> shownAllocations,
    required Map<String, int> claimedCache,
    List<String> branches = const [],
    // TAG-156: ids of branches that are not in the campaign's own branch list
    // (all-branches campaigns list every chain branch on the screen).
    Map<String, String> branchIdsByName = const {},
    String notes = '',
    String performedBy = 'مدير الشركة',
  }) async {
    final slug = companySlug.toLowerCase().trim();
    if (slug.isEmpty || events.isEmpty) return 0;

    var count = 0;
    final eventPayloads = <Map<String, dynamic>>[];
    for (final event in events) {
      final branchNames = {
        for (final b in [...branches, ...event.branchNames, for (final p in event.allocatedPrizes) p.branchName])
          if (b.trim().isNotEmpty) b.trim(),
      };
      final edits = <Map<String, dynamic>>[];
      for (final gift in masterGifts) {
        final giftKey = gift.id.isNotEmpty ? gift.id : gift.giftName;
        for (final branchName in branchNames) {
          final cellKey = '${event.id}_${branchName}_$giftKey';
          final to = cellAllocations[cellKey];
          if (to == null) continue;

          final isShared = sharedStockBranchNames.contains(branchName);
          final branchId = isShared ? '' : _branchIdOf(branchName, event, branchIdsByName);
          final row = event.allocatedPrizes.where((p) {
            final sameGift = p.name.trim().toLowerCase() == gift.giftName.trim().toLowerCase() ||
                (gift.id.isNotEmpty && p.giftId.trim().toLowerCase() == gift.id.trim().toLowerCase());
            if (!sameGift) return false;
            if (p.isGeneral) return isShared;
            return isSameBranch(
              rowBranchId: p.branchId,
              rowBranchName: p.branchName,
              branchId: branchId,
              branchName: branchName,
            );
          }).firstOrNull;
          final from = shownAllocations[cellKey] ?? row?.allocatedQuantity ?? 0;
          if (to == from) continue;

          final claimed = claimedCache[cellKey] ?? 0;
          if (to < claimed) {
            throw Exception('لا يمكن تعيين رصيد فرع ($branchName) لصنف (${gift.giftName}) أقل من المنصرف ($claimed قطعة)');
          }
          final target = row ??
              AllocatedPrize(
                giftId: giftKey,
                name: gift.giftName,
                allocatedQuantity: to,
                remainingQuantity: to,
                branchId: branchId,
                branchName: isShared ? '' : branchName,
                giftType: gift.giftType,
                unitValue: gift.unitValue,
              );
          edits.add({
            'giftId': target.giftId.isNotEmpty ? target.giftId : giftKey,
            'name': target.name.isNotEmpty ? target.name : gift.giftName,
            'branchId': target.branchId.isNotEmpty ? target.branchId : branchId,
            'branchName': target.branchName.isNotEmpty || isShared ? target.branchName : branchName,
            'giftType': target.giftType,
            'unitValue': target.unitValue,
            'from': from,
            'to': to,
          });
        }
      }
      if (edits.isEmpty) continue;
      count += edits.length;
      final listed = [for (final b in branchNames) if (!sharedStockBranchNames.contains(b)) b];
      eventPayloads.add({
        'eventId': event.id,
        'edits': edits,
        if (listed.isNotEmpty) 'branchNames': listed,
      });
    }

    if (eventPayloads.isEmpty) return 0;
    await _callUpdateBranchAllocations({
      'action': 'bulk',
      'companySlug': slug,
      'events': eventPayloads,
      'notes': notes.trim(),
      'performedBy': performedBy.trim(),
    });
    return count;
  }

  /// The balances screen's one line for a campaign without branches: its cells
  /// are the campaign's shared stock, not a branch.
  static const Set<String> sharedStockBranchNames = {'كافة الفروع / عام', 'All Branches'};

  /// Adds a new gift to a company's master inventory with initial batch creation.
  Future<void> addGift({
    required String companySlug,
    required String companyName,
    required String giftName,
    required int quantity,
    String giftType = 'product',
    double unitValue = 0.0,
    String? imageUrl,
    String referenceNumber = '',
    String notes = '',
    String addedBy = 'مسؤول النظام',
  }) async {
    if (quantity < 0) {
      throw Exception('الكمية لا يمكن أن تكون سالبة');
    }

    final docRef = _firestore.collection('company_gifts').doc();
    final now = DateTime.now();

    final List<Map<String, dynamic>> batchesList = [];
    if (quantity > 0) {
      final initialBatch = GiftSupplyBatch(
        id: 'batch_${now.millisecondsSinceEpoch}',
        batchNumber: 1,
        quantity: quantity,
        supplyDate: now,
        referenceNumber: referenceNumber.trim().isNotEmpty ? referenceNumber.trim() : 'الرصيد الافتتاحي (دفعة 1)',
        notes: notes.trim().isNotEmpty ? notes.trim() : 'دفعة التوريد الافتتاحية الأولى',
        addedBy: addedBy.trim(),
      );
      batchesList.add(initialBatch.toMap());
    }

    final batch = _firestore.batch();
    batch.set(docRef, {
      'id': docRef.id,
      'companySlug': companySlug.toLowerCase().trim(),
      'companyName': companyName,
      'giftName': giftName.trim(),
      'name': giftName.trim(),
      'totalQuantity': quantity,
      'availableQuantity': quantity,
      'giftType': giftType,
      'unitValue': unitValue,
      if (imageUrl != null && imageUrl.trim().isNotEmpty) 'imageUrl': imageUrl.trim(),
      'orderIndex': now.millisecondsSinceEpoch ~/ 1000,
      'batches': batchesList,
      'createdAt': FieldValue.serverTimestamp(),
    });

    final movementRef = _firestore.collection('gift_stock_movements').doc();
    final movement = GiftStockMovement(
      id: movementRef.id,
      companySlug: companySlug.toLowerCase().trim(),
      giftId: docRef.id,
      giftName: giftName.trim(),
      movementType: quantity > 0 ? 'supply_batch' : 'gift_registered_zero_stock',
      quantityChange: quantity,
      previousTotal: 0,
      newTotal: quantity,
      previousAvailable: 0,
      newAvailable: quantity,
      reference: referenceNumber.trim().isNotEmpty ? referenceNumber.trim() : (quantity > 0 ? 'الرصيد الافتتاحي (دفعة 1)' : 'تكويد صنف جديد'),
      notes: notes.trim().isNotEmpty ? notes.trim() : (quantity > 0 ? 'تكويد وتوريد أولي للهدية' : 'تكويد الصنف في مخزون الشركة برصيد افتتاحي 0'),
      performedBy: addedBy,
      timestamp: now,
    );
    batch.set(movementRef, movement.toFirestore());

    await batch.commit();
  }

  /// Edits a gift of the catalog (name, voucher value, picture), and its name
  /// and picture in the company's campaigns with it.
  ///
  /// TAG-268: done by the server in one transaction. The page used to write
  /// each campaign's whole stock list back, which could undo a gift handed out
  /// in between. Throws [GiftChangeException].
  Future<void> updateGiftDetails({
    required String giftId,
    String? giftName,
    double? unitValue,
    String? imageUrl,
    bool removeImage = false,
  }) =>
      _callGiftChange('updateCompanyGift', {
        'giftId': giftId,
        if (giftName != null && giftName.trim().isNotEmpty) 'giftName': giftName.trim(),
        if (unitValue != null) 'unitValue': unitValue,
        if (removeImage)
          'removeImage': true
        else if (imageUrl != null && imageUrl.trim().isNotEmpty)
          'imageUrl': imageUrl.trim(),
      });

  /// Resolves all prize image URLs for an event.
  /// Combines event.allocatedPrizes, event.promotionalRules.linkedGifts,
  /// and live master records from `company_gifts`. Reads only: opening a game
  /// must never write the campaign (TAG-268).
  Future<Map<String, String>> resolvePrizeImagesForEvent({
    String? eventId,
    String? companySlug,
    Map<String, dynamic>? eventData,
  }) async {
    final Map<String, String> nameToImageMap = {};
    final cleanSlug = (companySlug ?? '').trim().toLowerCase();
    String resolvedSlug = cleanSlug;

    if (eventData != null || (eventId != null && eventId.isNotEmpty)) {
      try {
        // TAG-277: [eventData] is what the rep app already holds of the campaign.
        final data = eventData ?? (await _firestore.collection('events').doc(eventId).get()).data();
        if (data != null) {
          if (resolvedSlug.isEmpty) {
            resolvedSlug = (data['companySlug'] ?? '').toString().trim().toLowerCase();
          }

          // 1. Direct from event allocatedPrizes
          final view = data[RepStock.key];
          final rawAllocated = (view is Map ? view['gifts'] : data['allocatedPrizes']) as List<dynamic>? ?? [];
          for (final p in rawAllocated) {
            if (p is Map<String, dynamic>) {
              final name = (p['name'] ?? '').toString().trim();
              final img = (p['imageUrl'] ?? '').toString().trim();
              final giftId = (p['giftId'] ?? '').toString().trim();
              if (img.isNotEmpty) {
                if (name.isNotEmpty) nameToImageMap[name] = img;
                if (giftId.isNotEmpty) nameToImageMap[giftId] = img;
              }
            }
          }

          // 2. Direct from event promotionalRules linkedGifts
          final rawRules = data['promotionalRules'] as List<dynamic>? ?? [];
          for (final r in rawRules) {
            if (r is Map<String, dynamic>) {
              final linkedGifts = r['linkedGifts'] as List<dynamic>? ?? [];
              for (final lg in linkedGifts) {
                if (lg is Map<String, dynamic>) {
                  final gName = (lg['giftName'] ?? '').toString().trim();
                  final gImg = (lg['imageUrl'] ?? '').toString().trim();
                  final giftId = (lg['giftId'] ?? '').toString().trim();
                  if (gImg.isNotEmpty) {
                    if (gName.isNotEmpty) nameToImageMap[gName] = gImg;
                    if (giftId.isNotEmpty) nameToImageMap[giftId] = gImg;
                  }
                }
              }
            }
          }
        }
      } catch (_) {}
    }

    // 3. Query company_gifts collection (live master catalog)
    if (resolvedSlug.isNotEmpty) {
      try {
        final giftsSnap = await _firestore
            .collection('company_gifts')
            .where('companySlug', isEqualTo: resolvedSlug)
            .get();

        for (final doc in giftsSnap.docs) {
          final data = doc.data();
          final gName = (data['giftName'] ?? data['name'] ?? '').toString().trim();
          final gImg = (data['imageUrl'] ?? '').toString().trim();
          if (gImg.isNotEmpty) {
            if (gName.isNotEmpty) nameToImageMap[gName] = gImg;
            nameToImageMap[doc.id] = gImg;
          }
        }
      } catch (_) {}
    }

    return nameToImageMap;
  }

  /// Updates the quantity of an existing gift in the master inventory.
  Future<void> updateGiftQuantity(String giftId, int newTotal) async {
    final doc = await _firestore.collection('company_gifts').doc(giftId).get();
    if (!doc.exists) return;

    final data = doc.data()!;
    final currentTotal = data['totalQuantity'] ?? 0;
    final currentAvailable = data['availableQuantity'] ?? 0;

    // Adjust available by the same delta as the total change
    final delta = newTotal - currentTotal;
    final newAvailable = (currentAvailable + delta).clamp(0, newTotal);

    await _firestore.collection('company_gifts').doc(giftId).update({
      'totalQuantity': newTotal,
      'availableQuantity': newAvailable,
    });
  }

  static const String giftNoAnswerText =
      'ماوصلش رد من السيرفر. حدّث الصفحة وشوف التغيير حصل ولا لأ قبل ما تجرّب تاني.';

  /// Deletes a gift from the catalog, and its stock rows and rule links from
  /// the company's campaigns. A campaign whose last rule goes with it is
  /// switched off (TAG-100, TAG-115).
  ///
  /// TAG-268: done by the server in one transaction (`company_gift_edit.js`).
  /// Throws [GiftChangeException].
  Future<void> deleteCompanyGift(String giftId) => _callGiftChange('deleteCompanyGift', {'giftId': giftId});

  Future<void> _callGiftChange(String name, Map<String, Object?> payload) async {
    try {
      await _callFunction(name, payload);
    } catch (e) {
      debugPrint('$name failed: $e');
      final text = e is FirebaseFunctionsException ? (e.message ?? '').trim() : '';
      // The refusals of the function are in Arabic; anything else (no net, a
      // function not deployed yet, a crash) says nothing useful to the admin.
      throw GiftChangeException(RegExp('[\u0600-\u06FF]').hasMatch(text) ? text : giftNoAnswerText);
    }
  }

  static String _normalizePrizeText(String text) => LinkedGiftCleanup.normalizeName(text);

  static List<int> _extractNumbers(String text) {
    final matches = RegExp(r'\d+').allMatches(text);
    return matches.map((m) => int.tryParse(m.group(0)!) ?? 0).where((n) => n > 0).toList();
  }

  static double _extractNumericValue(String text) {
    final match = RegExp(r'(\d+(\.\d+)?)').firstMatch(text);
    return match != null ? double.tryParse(match.group(1)!) ?? 0.0 : 0.0;
  }

  /// A branch key matches one prize row by id or by the full branch name.
  /// A shorter sibling token, a partial name, an unknown code, or a foreign
  /// id does not match a different row.
  static bool _prizeBranchAccepted(
    Map<String, dynamic> prize,
    String branchId,
    String? pickedBranchName, {
    bool strict = false,
  }) {
    final id = (prize['branchId'] ?? '').toString().trim();
    final name = (prize['branchName'] ?? '').toString().trim();
    // TAG-152: in a campaign with branch rows a general row backs no branch.
    if (id.isEmpty && name.isEmpty) return !strict;
    if (branchId.isEmpty) return true;
    if (id == branchId || name == branchId) return true;
    if (pickedBranchName != null && name == pickedBranchName) return true;
    if (name.isNotEmpty &&
        _normalizePrizeText(name) == _normalizePrizeText(branchId)) {
      return true;
    }
    return false;
  }

  static bool _prizeIdentityMatches(
    Map<String, dynamic> prize,
    String prizeIdentifier,
  ) {
    final id = prizeIdentifier.trim();
    if (id.isEmpty) return true;
    final pGiftId = (prize['giftId'] ?? '').toString().trim();
    final pName = (prize['name'] ?? '').toString().trim();
    final cleanTarget = _normalizePrizeText(id);
    final cleanName = _normalizePrizeText(pName);
    if (pGiftId.isNotEmpty && (pGiftId == id || pGiftId == cleanTarget)) {
      return true;
    }
    if (pName == id) return true;
    if (cleanName.isNotEmpty && cleanName == cleanTarget) return true;
    if (cleanTarget.isNotEmpty &&
        (cleanName.contains(cleanTarget) || cleanTarget.contains(cleanName))) {
      return true;
    }
    final targetVal = _extractNumericValue(id);
    final pUnit = (prize['unitValue'] as num?)?.toDouble() ?? 0.0;
    if (targetVal > 0 && pUnit > 0 && (targetVal - pUnit).abs() < 0.01) {
      return true;
    }
    return false;
  }

  static String? _pickedPrizeBranchName(
    List<Map<String, dynamic>> prizes,
    String branchId,
  ) {
    if (branchId.isEmpty) return null;
    final names = <String>[];
    for (final prize in prizes) {
      final name = (prize['branchName'] ?? '').toString().trim();
      if (name.isNotEmpty) names.add(name);
    }
    if (names.isEmpty) return null;
    final exact = names.where((name) => name == branchId).toList();
    if (exact.length == 1) return exact.first;
    final normalized = _normalizePrizeText(branchId);
    if (normalized.isEmpty) return null;
    final normalizedHits =
        names.where((name) => _normalizePrizeText(name) == normalized).toList();
    if (normalizedHits.length == 1) return normalizedHits.first;
    return null;
  }

  static int findBestPrizeMatchIndex(
    List<Map<String, dynamic>> prizes,
    String prizeIdentifier, {
    String? branchId,
    double? unitValue,
    bool? isVoucher,
    bool preferWithRemaining = true,
  }) {
    if (prizes.isEmpty || prizeIdentifier.trim().isEmpty) return -1;
    final queriedBranch = (branchId ?? '').trim();
    final pickedBranchName = _pickedPrizeBranchName(prizes, queriedBranch);
    // TAG-152: same strict branch-stock rule as the server.
    final strict = prizes.any((p) =>
        (p['branchId'] ?? '').toString().trim().isNotEmpty ||
        (p['branchName'] ?? '').toString().trim().isNotEmpty);

    final cleanTarget = _normalizePrizeText(prizeIdentifier);
    final targetVal = unitValue ?? _extractNumericValue(prizeIdentifier);
    final targetNums = _extractNumbers(prizeIdentifier);

    int bestIndex = -1;
    int highestScore = -1;

    for (int i = 0; i < prizes.length; i++) {
      final p = prizes[i];
      final pGiftId = (p['giftId'] ?? '').toString().trim();
      final pName = (p['name'] ?? '').toString().trim();
      final pBranchId = (p['branchId'] ?? '').toString().trim();
      final pUnitVal = (p['unitValue'] as num?)?.toDouble() ?? 0.0;
      final pType = (p['giftType'] ?? '').toString();
      final cleanPNameForCheck = pName.toLowerCase();
      final pIsVoucher = pType == 'voucher' ||
          (pType != 'product' &&
              pUnitVal > 0 &&
              (cleanPNameForCheck.contains('فواتشر') ||
                  cleanPNameForCheck.contains('فوتشر') ||
                  cleanPNameForCheck.contains('قسيمة') ||
                  cleanPNameForCheck.contains('قسائم') ||
                  cleanPNameForCheck.contains('كارت مشتريات') ||
                  cleanPNameForCheck.contains('كوبون') ||
                  cleanPNameForCheck.contains('voucher') ||
                  cleanPNameForCheck.contains('coupon')));
      final pRemaining = (p['remainingQuantity'] as num?)?.toInt() ?? 0;
      final pIsGeneralRow = (p['branchId'] ?? '').toString().trim().isEmpty &&
          (p['branchName'] ?? '').toString().trim().isEmpty;
      if (strict && pIsGeneralRow) continue;

      int score = 0;

      // 1. Branch match weighting. Exact id or the full branch name only.
      // A token inside a longer sibling ("طنطا" inside "طنطا اوت ليت") is not a match.
      final pBranchName = (p['branchName'] ?? '').toString().trim();
      final isExactBranch = _prizeBranchAccepted(p, queriedBranch, pickedBranchName) &&
          queriedBranch.isNotEmpty &&
          !(pBranchId.isEmpty && pBranchName.isEmpty);
      final isGeneralBranch = pBranchId.isEmpty && pBranchName.isEmpty;
      if (isExactBranch) {
        score += 120;
      } else if (isGeneralBranch) {
        score += 60;
      } else if (queriedBranch.isNotEmpty && (pBranchId.isNotEmpty || pBranchName.isNotEmpty) && !isExactBranch) {
        // Different specific branch penalty
        score -= 80;
      }

      // 2. Direct exact matches
      if (pGiftId.isNotEmpty && (pGiftId == prizeIdentifier || pGiftId == cleanTarget)) {
        score += 200;
      } else if (pName == prizeIdentifier) {
        score += 160;
      }

      // 3. Normalized string matching
      final cleanPName = _normalizePrizeText(pName);
      if (cleanPName == cleanTarget && cleanTarget.isNotEmpty) {
        score += 140;
      } else if (cleanTarget.isNotEmpty && (cleanPName.contains(cleanTarget) || cleanTarget.contains(cleanPName))) {
        score += 95;
      }

      // 4. Voucher Denomination matching
      if ((isVoucher == true || pIsVoucher) && targetVal > 0 && pUnitVal > 0) {
        if ((targetVal - pUnitVal).abs() < 0.01) {
          score += 110;
        }
      }

      // 5. Product size / numeric token match (e.g. 90, 250, 360, 50, 25)
      final pNums = _extractNumbers(pName);
      if (targetNums.isNotEmpty && pNums.isNotEmpty && targetNums.any((n) => pNums.contains(n))) {
        score += 50;
      }

      // 6. Remaining quantity preference during decrement
      if (preferWithRemaining && pRemaining > 0) {
        score += 15;
      }

      if (score > highestScore && score > 30) {
        highestScore = score;
        bestIndex = i;
      }
    }

    if (bestIndex == -1) return -1;
    final winner = prizes[bestIndex];
    if (!_prizeBranchAccepted(winner, queriedBranch, pickedBranchName, strict: strict)) {
      return -1;
    }
    if (!_prizeIdentityMatches(winner, prizeIdentifier)) return -1;
    return bestIndex;
  }

  bool _isAnonymousCaller() {
    try {
      final user = scopedAuth().currentUser;
      return user == null || user.isAnonymous;
    } catch (_) {
      return false;
    }
  }

  /// Sends the claim to `decrementCampaignPrize`. TAG-268: nobody deducts stock
  /// or marks a receipt from the device. When the function could not be
  /// reached, staff are told so; its refusals pass through as they are.
  Future<void> _claimViaCallable({
    required String eventId,
    String? receiptId,
    Map<String, dynamic>? receiptPatch,
    required List<Map<String, dynamic>> decrements,
  }) async {
    final body = {
      'eventId': eventId,
      if (receiptId != null && receiptId.isNotEmpty) 'receiptId': receiptId,
      if (receiptPatch != null && receiptPatch.isNotEmpty) 'receiptPatch': receiptPatch,
      'decrements': decrements,
    };
    try {
      await _invokeDecrementCallable(body);
    } on FirebaseFunctionsException catch (e) {
      if (!_isAnonymousCaller() &&
          claimServerUnreachable(
            code: e.code,
            message: e.message ?? '',
            emulator: kFirebaseEmulator,
          )) {
        throw _claimNotSent();
      }
      rethrow;
    } catch (e) {
      if (!_isAnonymousCaller() &&
          kFirebaseEmulator &&
          claimServerUnreachable(
            code: 'unknown',
            message: e.toString(),
            emulator: true,
          )) {
        throw _claimNotSent();
      }
      rethrow;
    }
  }

  static ClaimCallableException _claimNotSent() => ClaimCallableException(
        code: 'unavailable',
        message: 'لم يصل رد الخادم. لم يُخصم رصيد من هذا الجهاز.',
      );

  /// Calls `decrementCampaignPrize` and returns its result map.
  Future<Map<String, dynamic>> _invokeDecrementCallable(Map<String, dynamic> body) async {
    return trackClaim(() => _sendDecrement(body));
  }

  /// Public for tests.
  static Future<T> trackClaim<T>(Future<T> Function() send) async {
    _claimsOnTheWay++;
    try {
      return await send();
    } finally {
      _claimsOnTheWay--;
    }
  }

  /// TAG-244: a gift is being claimed right now, on any screen.
  static bool get claimOnTheWay => _claimsOnTheWay > 0;
  static int _claimsOnTheWay = 0;

  Future<Map<String, dynamic>> _sendDecrement(Map<String, dynamic> body) async {
    if (kFirebaseEmulator) {
      return await _callDecrementOnLoopback(body);
    }
    final callable = (_functions ?? scopedFunctions()).httpsCallable('decrementCampaignPrize');
    final result = await callable.call(body);
    final data = result.data;
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  /// TAG-154: asks the server to pick the wheel gift for one spin, deduct it
  /// from the receipt branch and record it on the receipt in one transaction.
  /// The device only sends the slice names it shows; the server picks among
  /// the gifts that still have stock in that branch. No local fallback: a
  /// device must never decide or deduct a wheel gift by itself.
  ///
  /// [spinIndex] is how many gifts the screen already showed (TAG-190). When
  /// the receipt holds more, the answer of this spin was lost before, and the
  /// server returns that gift again without a new deduction.
  Future<WheelSpinResult> claimWheelSpin({
    required String eventId,
    required String receiptId,
    required List<String> candidates,
    required int spinIndex,
    String? branchId,
    Map<String, dynamic>? receiptPatch,
  }) async {
    final body = <String, dynamic>{
      'eventId': eventId,
      'receiptId': receiptId,
      if (receiptPatch != null && receiptPatch.isNotEmpty) 'receiptPatch': receiptPatch,
      'decrements': [
        {
          'prizeIdentifier': wheelPickSentinel,
          'wheelPick': true,
          'spinIndex': spinIndex,
          'candidates': candidates,
          'branchId': branchId,
          'count': 1,
          'gameType': 'wheel',
        },
      ],
    };
    final data = await _invokeDecrementCallable(body);
    final pick = data['wheelPick'];
    if (pick is! Map || (pick['label'] ?? '').toString().trim().isEmpty) {
      throw ClaimCallableException(
        code: 'unimplemented',
        message: 'السيرفر ما رجّعش الهدية. حدّث الصفحة وجرّب تاني.',
      );
    }
    return WheelSpinResult(
      label: pick['label'].toString().trim(),
      giftName: (pick['giftName'] ?? '').toString().trim(),
      giftId: (pick['giftId'] ?? '').toString().trim(),
      remainingChances: (pick['remainingChances'] as num?)?.toInt(),
    );
  }

  /// Marker the server reads as "pick the wheel gift for me" (TAG-154).
  static const String wheelPickSentinel = '__wheel_pick__';

  /// Calls the functions emulator on the loopback host with a local App Check
  /// header. Production builds never take this path. The deployed function
  /// still requires a real App Check token.
  Future<Map<String, dynamic>> _callDecrementOnLoopback(Map<String, dynamic> body) async {
    final host = kFirebaseEmulatorHost;
    if (host != '127.0.0.1' && host != 'localhost' && host != '::1') {
      throw ClaimCallableException(
        code: 'failed-precondition',
        message: 'Emulator claim host is not loopback.',
      );
    }
    final user = scopedAuth().currentUser;
    final token = await user?.getIdToken();
    if (token == null || token.isEmpty) {
      throw ClaimCallableException(code: 'unauthenticated', message: 'Sign-in is required.');
    }
    final projectId = FirebaseScope.app.options.projectId;
    final uri = Uri.parse('http://$host:5001/$projectId/us-central1/decrementCampaignPrize');
    http.Response response;
    try {
      response = await http
          .post(
            uri,
            headers: {
              'content-type': 'application/json',
              'authorization': 'Bearer $token',
              'x-firebase-appcheck': 'local.emulator.token',
            },
            body: jsonEncode({'data': body}),
          )
          .timeout(const Duration(seconds: 20));
    } on TimeoutException catch (e) {
      throw ClaimCallableException(code: 'deadline-exceeded', message: e.toString());
    } catch (e) {
      throw ClaimCallableException(code: 'unavailable', message: e.toString());
    }
    if (response.statusCode >= 200 && response.statusCode < 300) {
      try {
        final ok = jsonDecode(response.body);
        final result = ok is Map ? ok['result'] : null;
        if (result is Map) return Map<String, dynamic>.from(result);
      } catch (_) {}
      return <String, dynamic>{};
    }
    Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } catch (_) {
      decoded = null;
    }
    final error = decoded is Map ? decoded['error'] : null;
    final status = error is Map ? (error['status'] ?? '').toString() : '';
    final message = error is Map ? (error['message'] ?? response.body).toString() : response.body;
    throw ClaimCallableException(
      code: _callableStatusCode(status, response.statusCode),
      message: message,
      details: error is Map ? error['details'] : null,
    );
  }

  String _callableStatusCode(String status, int httpStatus) {
    const codes = {
      'CANCELLED': 'cancelled',
      'UNKNOWN': 'unknown',
      'INVALID_ARGUMENT': 'invalid-argument',
      'DEADLINE_EXCEEDED': 'deadline-exceeded',
      'NOT_FOUND': 'not-found',
      'ALREADY_EXISTS': 'already-exists',
      'PERMISSION_DENIED': 'permission-denied',
      'RESOURCE_EXHAUSTED': 'resource-exhausted',
      'FAILED_PRECONDITION': 'failed-precondition',
      'ABORTED': 'aborted',
      'OUT_OF_RANGE': 'out-of-range',
      'UNIMPLEMENTED': 'unimplemented',
      'INTERNAL': 'internal',
      'UNAVAILABLE': 'unavailable',
      'DATA_LOSS': 'data-loss',
      'UNAUTHENTICATED': 'unauthenticated',
    };
    final mapped = codes[status];
    if (mapped != null) return mapped;
    if (httpStatus == 401) return 'unauthenticated';
    if (httpStatus == 403) return 'permission-denied';
    if (httpStatus == 404) return 'not-found';
    return 'internal';
  }

  /// Records a gift claim and decrements campaign stock on the server.
  ///
  /// Anonymous field reps cannot update the receipt or the prize counters
  /// themselves. The callable writes both with the Admin SDK.
  Future<void> claimCampaignPrizes({
    required String eventId,
    String? receiptId,
    Map<String, dynamic>? receiptPatch,
    required List<Map<String, dynamic>> decrements,
  }) async {
    final cleanDecrements = decrements.where((item) {
      final id = (item['prizeIdentifier'] ?? '').toString().trim();
      final count = (item['count'] as num?)?.toInt() ?? 0;
      return eventId.isNotEmpty && id.isNotEmpty && count > 0;
    }).toList();
    final patch = receiptPatch ?? const <String, dynamic>{};
    if (cleanDecrements.isEmpty && patch.isEmpty) return;

    await _claimViaCallable(
      eventId: eventId,
      receiptId: receiptId,
      receiptPatch: patch,
      decrements: cleanDecrements,
    );
  }

  /// Decrements the remaining quantity of a prize in a specific campaign after a win.
  /// [prizeIdentifier] can be a giftId or a prize name.
  /// If [branchId] is provided, prioritizes matching the specific branch prize.
  /// [count] is the quantity to decrement (defaults to 1).
  Future<void> decrementCampaignPrize(
    String eventId,
    String prizeIdentifier, {
    String? branchId,
    int count = 1,
    double? unitValue,
    bool? isVoucher,
    String gameType = 'claim',
    String? receiptId,
    Map<String, dynamic>? receiptPatch,
    int? claimSlot,
  }) {
    return claimCampaignPrizes(
      eventId: eventId,
      receiptId: receiptId,
      receiptPatch: receiptPatch,
      decrements: [
        {
          'prizeIdentifier': prizeIdentifier,
          'branchId': branchId,
          'count': count,
          'unitValue': unitValue,
          'isVoucher': isVoucher,
          'gameType': gameType,
          if (claimSlot != null) 'claimSlot': claimSlot,
        },
      ],
    );
  }

  /// The stock rows of the wave that starts after a settlement: every row gets
  /// [quota]. TAG-210: the empty rows of a branch taken out of [event] stay
  /// empty, or that branch could give gifts again.
  static List<AllocatedPrize> nextWaveRows(EventModel event, List<AllocatedPrize> rows, int quota) => [
        for (final p in rows)
          p.allocatedQuantity == 0 && p.remainingQuantity == 0 && event.isRemovedBranchRow(p)
              ? p
              : p.copyWith(allocatedQuantity: quota, remainingQuantity: quota),
      ];

  /// Records an immutable audit snapshot for a completed weekend/wave cycle,
  /// saves the settlement to `campaign_stock_settlements`, and updates the active campaign quota for the new wave.
  Future<String> recordWeekendSettlement({
    required String companySlug,
    required EventModel event,
    required String cycleTitle,
    required List<String> branches,
    required List<CompanyGiftModel> masterGifts,
    required Map<String, int> cellAllocations,
    required Map<String, int> claimedCache,
    required int newAllocatedQuota,
    String performedBy = 'مدير الشركة',
  }) async {
    final slug = companySlug.toLowerCase().trim();
    final eventRef = _firestore.collection('events').doc(event.id);
    final eventSnap = await eventRef.get();
    if (!eventSnap.exists) {
      throw Exception('الفعالية غير موجودة في قاعدة البيانات');
    }

    final eventData = eventSnap.data() ?? {};
    final rawPrizes = (eventData['allocatedPrizes'] as List<dynamic>?) ?? [];
    List<AllocatedPrize> livePrizes = rawPrizes
        .map((p) => AllocatedPrize.fromMap(Map<String, dynamic>.from(p as Map)))
        .toList();

    int totalAllocatedBefore = 0;
    int totalClaimed = 0;
    int totalReturned = 0;

    final Map<String, dynamic> branchSnapshots = {};

    for (final branchName in branches) {
      int branchAlloc = 0;
      int branchClaim = 0;
      final Map<String, dynamic> branchGifts = {};

      for (final gift in masterGifts) {
        final giftKey = gift.id.isNotEmpty ? gift.id : gift.giftName;
        final cellKey = '${event.id}_${branchName}_$giftKey';
        final alloc = cellAllocations[cellKey] ?? 0;
        final claimed = claimedCache[cellKey] ?? 0;
        final returned = (alloc - claimed).clamp(0, alloc);

        branchAlloc += alloc;
        branchClaim += claimed;

        branchGifts[giftKey] = {
          'giftId': gift.id,
          'giftName': gift.giftName,
          'allocated': alloc,
          'claimed': claimed,
          'returned': returned,
          'unitValue': gift.unitValue,
          'isVoucher': gift.isVoucher,
          'giftType': gift.giftType,
        };
      }

      final branchRet = (branchAlloc - branchClaim).clamp(0, branchAlloc);
      totalAllocatedBefore += branchAlloc;
      totalClaimed += branchClaim;
      totalReturned += branchRet;

      branchSnapshots[branchName] = {
        'branchName': branchName,
        'totalAllocated': branchAlloc,
        'totalClaimed': branchClaim,
        'totalReturned': branchRet,
        'gifts': branchGifts,
      };
    }

    // 1. Settlement snapshot (written server-side by updateBranchAllocations)
    final settlementData = {
      'campaignName': event.eventName,
      'cycleTitle': cycleTitle.trim().isNotEmpty ? cycleTitle.trim() : 'تسوية دورة الويك إند',
      'settledBy': performedBy,
      'totalAllocatedBefore': totalAllocatedBefore,
      'totalClaimed': totalClaimed,
      'totalReturned': totalReturned,
      'newAllocatedStock': newAllocatedQuota,
      'branchSnapshots': branchSnapshots,
    };

    // 2. Update the event with the new wave quotas
    final newPrizes = nextWaveRows(event, livePrizes, newAllocatedQuota);

    // 3. Audit entry in gift_stock_movements (reference = settlement id, set by server)
    final movement = GiftStockMovement(
      id: '',
      companySlug: slug,
      giftId: event.id,
      giftName: cycleTitle,
      movementType: 'settlement_cycle',
      quantityChange: totalReturned,
      previousTotal: totalAllocatedBefore,
      newTotal: newAllocatedQuota * branches.length * masterGifts.length,
      previousAvailable: totalReturned,
      newAvailable: newAllocatedQuota * branches.length * masterGifts.length,
      reference: '',
      notes: 'تم اعتماد وإغلاق $cycleTitle (منصرف: $totalClaimed, مرتجع: $totalReturned, جديد: $newAllocatedQuota)',
      performedBy: performedBy,
      timestamp: DateTime.now(),
    );
    final result = await _callUpdateBranchAllocations({
      'action': 'settlement',
      'companySlug': slug,
      'eventId': event.id,
      'allocatedPrizes': newPrizes.map((p) => p.toMap()).toList(),
      'settlement': settlementData,
      'movement': Map<String, dynamic>.from(movement.toFirestore())..remove('timestamp'),
    });
    return (result['settlementId'] ?? '').toString();
  }

  Future<Map<String, dynamic>> _callUpdateBranchAllocations(Map<String, dynamic> payload) async {
    try {
      return await _callFunction('updateBranchAllocations', payload);
    } on FirebaseFunctionsException catch (e) {
      final msg = (e.message ?? '').trim();
      if (e.details case {'reason': 'balance_changed'}) throw StockBalanceChangedException(msg);
      throw Exception(msg.isNotEmpty ? msg : e.code);
    }
  }

  Future<Map<String, dynamic>> _callFunction(String name, Map<String, Object?> payload) async {
    // TAG-91: the callables enforce App Check, and an emulator build has no
    // App Check provider, so it goes through the loopback path with the
    // local emulator header, like decrementCampaignPrize. Production and dev
    // builds never take this path.
    final Object? data;
    if (kFirebaseEmulator) {
      data = await callEmulatorCallable(name, payload);
    } else {
      final res = await (_functions ?? scopedFunctions()).httpsCallable(name).call(payload);
      data = res.data;
    }
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }
}

/// TAG-216: a cell of the balances screen was changed by someone else after
/// the user saw it. Nothing was saved.
class StockBalanceChangedException implements Exception {
  const StockBalanceChangedException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// The gift the server picked for one wheel spin (TAG-154).
class WheelSpinResult {
  const WheelSpinResult({
    required this.label,
    required this.giftName,
    required this.giftId,
    this.remainingChances,
  });

  /// Slice text to land on, with the voucher value suffix when relevant.
  final String label;
  final String giftName;
  final String giftId;

  /// Chances the receipt still has, as the server saved them. Null from an
  /// older server.
  final int? remainingChances;
}
