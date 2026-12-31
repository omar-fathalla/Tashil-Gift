import 'dart:async';
import 'dart:math' as math;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'firebase_service.dart';
import 'chain_products_intelligence_service.dart';
import 'company_gifts_service.dart';
import '../utils/arabic_numbers_utils.dart';
import '../../features/admin/domain/retail_chain_model.dart';
import '../utils/confirmed_write.dart';
import '../utils/store_code_branch_resolver.dart';

final retailChainsServiceProvider = Provider<RetailChainsService>((ref) {
  final firestore = ref.watch(firestoreProvider);
  return RetailChainsService(firestore);
});

class RetailChainsService {
  final FirebaseFirestore _firestore;

  RetailChainsService(this._firestore);

  CollectionReference<Map<String, dynamic>> get _chainsCollection =>
      _firestore.collection('retail_chains');

  CollectionReference<Map<String, dynamic>> get _branchesCollection =>
      _firestore.collection('branches');

  static GetOptions? _getOptions(bool fromServer) =>
      fromServer ? const GetOptions(source: Source.server) : null;

  // --- DEDUPLICATION HELPERS ---

  /// Sanitizes a list of branches by removing any duplicate records in memory.
  /// Precedence is given to records with rich AI POS signatures or newer timestamps.
  List<BranchModel> _deduplicateBranchList(List<BranchModel> rawList) {
    final Map<String, BranchModel> uniqueMap = {};

    for (final branch in rawList) {
      final chainId = branch.retailChainId.trim().toLowerCase();
      final cleanCode = branch.branchCode.trim().toLowerCase().toEnglishDigits();
      final cleanName = branch.branchName.trim().toLowerCase();
      final storeId = branch.receiptSignature?.storeId.trim().toLowerCase().toEnglishDigits() ?? '';

      // Determine deduplication composite key
      String primaryKey;
      if (cleanCode.isNotEmpty && cleanCode != 'DEF' && cleanCode != '0') {
        primaryKey = '$chainId:code:$cleanCode';
      } else if (storeId.isNotEmpty) {
        primaryKey = '$chainId:store:$storeId';
      } else {
        primaryKey = '$chainId:name:$cleanName';
      }

      if (!uniqueMap.containsKey(primaryKey)) {
        uniqueMap[primaryKey] = branch;
      } else {
        final existing = uniqueMap[primaryKey]!;
        // Prefer branch with receiptSignature, or newer record
        final existingHasSig = existing.receiptSignature != null;
        final currentHasSig = branch.receiptSignature != null;

        if (!existingHasSig && currentHasSig) {
          uniqueMap[primaryKey] = branch;
        } else if (existingHasSig == currentHasSig) {
          final existingTime = existing.createdAt ?? DateTime(2000);
          final currentTime = branch.createdAt ?? DateTime(2000);
          if (currentTime.isAfter(existingTime)) {
            uniqueMap[primaryKey] = branch;
          }
        }
      }
    }

    final result = uniqueMap.values.toList();
    result.sort((a, b) => a.branchName.compareTo(b.branchName));
    return result;
  }

  // --- RETAIL CHAINS STREAMS & QUERIES ---

  Stream<List<RetailChainModel>> getRetailChainsStream() {
    return _chainsCollection
        .snapshots()
        .map((snapshot) {
          final Map<String, RetailChainModel> uniqueChains = {};
          for (final doc in snapshot.docs) {
            final chain = RetailChainModel.fromFirestore(doc);
            final key = chain.slug.trim().toLowerCase().isNotEmpty
                ? chain.slug.trim().toLowerCase()
                : chain.name.trim().toLowerCase();
            if (!uniqueChains.containsKey(key)) {
              uniqueChains[key] = chain;
            }
          }
          final list = uniqueChains.values.toList();
          list.sort((a, b) => a.name.compareTo(b.name));
          return list;
        });
  }

  Future<List<RetailChainModel>> getRetailChains() async {
    final snapshot = await _chainsCollection.get();
    final Map<String, RetailChainModel> uniqueChains = {};
    for (final doc in snapshot.docs) {
      final chain = RetailChainModel.fromFirestore(doc);
      final key = chain.slug.trim().toLowerCase().isNotEmpty
          ? chain.slug.trim().toLowerCase()
          : chain.name.trim().toLowerCase();
      if (!uniqueChains.containsKey(key)) {
        uniqueChains[key] = chain;
      }
    }
    final list = uniqueChains.values.toList();
    list.sort((a, b) => a.name.compareTo(b.name));
    return list;
  }

  /// Adds a new retail chain.
  /// Returns `true` if duplicate was detected and addition was rejected.
  /// Returns `false` on successful addition of new unique chain.
  ///
  /// N-01: with [confirmWrite] the write must be acknowledged by the server
  /// within the wait; otherwise [WriteNotConfirmedException] is thrown with
  /// the document path (no silent success).
  Future<bool> addRetailChain(RetailChainModel chain, {bool confirmWrite = false}) async {
    final cleanSlug = chain.slug.toLowerCase().trim().toEnglishDigits().replaceAll(RegExp(r'\s+'), '-');
    final deterministicId = cleanSlug.isNotEmpty ? cleanSlug : chain.name.toLowerCase().trim().toEnglishDigits().replaceAll(RegExp(r'\s+'), '-');
    
    // Check if chain already exists by slug or name
    final existingChains = await getRetailChains();
    final existing = existingChains.where((c) =>
        c.id == deterministicId ||
        c.slug.toLowerCase() == cleanSlug ||
        c.name.trim().toLowerCase() == chain.name.trim().toLowerCase()
    ).firstOrNull;

    if (existing != null) {
      // Reject duplicate creation
      return true;
    }

    final docId = deterministicId.isNotEmpty ? deterministicId : _chainsCollection.doc().id;
    final docRef = _chainsCollection.doc(docId);
    
    final toSave = chain.copyWith(
      id: docId,
      slug: cleanSlug.isNotEmpty ? cleanSlug : docId,
      createdAt: chain.createdAt ?? DateTime.now(),
    );

    final write = docRef.set(toSave.toFirestore(), SetOptions(merge: true));
    // TAG-35 (N-01b): every save waits for the server; [confirmWrite] is kept
    // for callers but no longer allows an unconfirmed «success».
    await _confirmedWrite(write, docRef.path);

    return false;
  }

  /// N-01: waits for the server; a write still pending after the wait throws
  /// [WriteNotConfirmedException] instead of counting as saved.
  Future<void> _confirmedWrite(Future<void> write, String path) => confirmedWrite(write, path);

  Future<void> updateRetailChain(RetailChainModel chain) async {
    final cleanSlug = chain.slug.toLowerCase().trim().toEnglishDigits();
    final ref = _chainsCollection.doc(chain.id);
    await confirmedWrite(
      ref.set(chain.copyWith(slug: cleanSlug).toFirestore(), SetOptions(merge: true)),
      ref.path,
    );
  }

  /// TAG-270: the chain's name in the rep app. Changes nothing else.
  Future<void> setChainNameEn(String chainId, String nameEn) async {
    final ref = _chainsCollection.doc(chainId);
    await confirmedWrite(ref.update({'nameEn': nameEn.trim()}), ref.path);
  }

  Future<void> deleteRetailChain(String chainId) async {
    // Delete all branches associated with this chain
    final branchesSnap = await _branchesCollection.where('retailChainId', isEqualTo: chainId).get();
    final batch = _firestore.batch();
    
    for (final doc in branchesSnap.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_chainsCollection.doc(chainId));

    await confirmedWrite(batch.commit(), _chainsCollection.doc(chainId).path, isDelete: true);
  }

  // --- BRANCHES STREAMS & QUERIES ---

  Stream<List<BranchModel>> getBranchesStreamForChain(String retailChainId) {
    if (retailChainId.trim().isEmpty) {
      return Stream.value([]);
    }
    return _branchesCollection
        .where('retailChainId', isEqualTo: retailChainId)
        .snapshots()
        .map((snapshot) {
          final rawList = snapshot.docs
              .map((doc) => BranchModel.fromFirestore(doc))
              .toList();
          return _deduplicateBranchList(rawList);
        });
  }

  /// TAG-96: [fromServer] skips the local cache. Offline on web a normal
  /// `.get()` answers from the cache (empty or old) without an error; with
  /// [fromServer] it throws, so the caller can tell the admin. Default `false`
  /// keeps the cache for the other callers.
  Future<List<BranchModel>> getBranchesForChain(String retailChainId, {bool fromServer = false}) async {
    if (retailChainId.trim().isEmpty) return [];
    final chainIds = retailChainId
        .split(RegExp(r'[,،]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (chainIds.isEmpty) return [];
    if (chainIds.length == 1) {
      final snapshot = await _branchesCollection
          .where('retailChainId', isEqualTo: chainIds.first)
          .get(_getOptions(fromServer));
      final rawList = snapshot.docs
          .map((doc) => BranchModel.fromFirestore(doc))
          .toList();
      return _deduplicateBranchList(rawList);
    }
    final allBranches = await getAllBranches(fromServer: fromServer);
    final filtered = allBranches.where((b) {
      final bChain = b.retailChainId.trim().toLowerCase();
      return chainIds.any((cid) => cid.toLowerCase() == bChain);
    }).toList();
    return _deduplicateBranchList(filtered);
  }

  /// Fetches all branches matching the event's chains, branch IDs, and branch names with their POS signatures.
  /// 2.0.170: loads only the given campaign branch docs (a few small doc
  /// reads) instead of the whole `branches` collection. With no ids, falls
  /// back to the campaign's chains (all-branches campaigns). Throws on a
  /// read failure so callers can retry and log instead of silently
  /// continuing with an empty list.
  Future<List<BranchModel>> getCampaignBranches({
    List<String> branchIds = const [],
    String retailChainId = '',
  }) => campaignBranchesFrom(
    Source.serverAndCache,
    branchIds: branchIds,
    retailChainId: retailChainId,
  );

  /// TAG-301: [getCampaignBranches] from one [source]. [onPhoneCopy] is called
  /// when any of the answer came from the copy Firestore keeps on the phone.
  Future<List<BranchModel>> campaignBranchesFrom(
    Source source, {
    List<String> branchIds = const [],
    String retailChainId = '',
    void Function()? onPhoneCopy,
  }) async {
    final ids = branchIds.map((s) => s.trim()).where((s) => s.isNotEmpty).toSet().toList();
    final chainIds = retailChainId
        .split(RegExp(r'[,،]'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    if (ids.isNotEmpty) {
      List<BranchModel> found = const [];
      if (chainIds.isNotEmpty) {
        // TAG-164: one chain query instead of one read per branch (37 reads
        // timed out on slow shop networks). Ids outside the chains are
        // still read one by one. A failed query falls back to the per-doc
        // reads below.
        try {
          final byId = <String, BranchModel>{};
          for (final b in await _queryChains(chainIds, source, onPhoneCopy)) {
            if (ids.contains(b.id)) byId[b.id] = b;
          }
          final missing = [for (final id in ids) if (!byId.containsKey(id)) id];
          final extra = await _readBranchIds(missing, source, onPhoneCopy);
          found = [
            for (final id in ids)
              if (byId[id] != null) byId[id]!,
            ...extra,
          ];
        } catch (_) {
          found = const [];
        }
      }
      if (found.isEmpty) found = await _readBranchIds(ids, source, onPhoneCopy);
      if (found.isNotEmpty) return _deduplicateBranchList(found);
    }
    if (chainIds.isEmpty) return const [];
    return _deduplicateBranchList(await _queryChains(chainIds, source, onPhoneCopy));
  }

  Future<List<BranchModel>> _readBranchIds(
    List<String> ids,
    Source source,
    void Function()? onPhoneCopy,
  ) async {
    if (ids.isEmpty) return const [];
    final options = GetOptions(source: source);
    final snaps = await Future.wait(ids.map((id) => _branchesCollection.doc(id).get(options)));
    if (snaps.any((d) => d.metadata.isFromCache)) onPhoneCopy?.call();
    return [
      for (final d in snaps)
        if (d.exists) BranchModel.fromFirestore(d),
    ];
  }

  Future<List<BranchModel>> _queryChains(
    List<String> chainIds,
    Source source,
    void Function()? onPhoneCopy,
  ) async {
    final out = <BranchModel>[];
    for (int i = 0; i < chainIds.length; i += 30) {
      final chunk = chainIds.sublist(i, math.min(i + 30, chainIds.length));
      final q = await _branchesCollection.where('retailChainId', whereIn: chunk).get(GetOptions(source: source));
      if (q.metadata.isFromCache) onPhoneCopy?.call();
      out.addAll(q.docs.map((d) => BranchModel.fromFirestore(d)));
    }
    return out;
  }

  /// TAG-71: anonymous (rep link) sessions can no longer list the whole
  /// `branches` collection. For a campaign with no branchIds and no chain the
  /// rep page calls the `listCampaignBranches` callable instead, which returns
  /// the same branches as [getBranchesForEvent] with only the fields the scan
  /// uses. This turns its response into models.
  static List<BranchModel> parseCampaignBranches(dynamic data) {
    if (data is! Map || data['branches'] is! List) return const [];
    final out = <BranchModel>[];
    for (final raw in data['branches'] as List) {
      if (raw is! Map) continue;
      final m = <String, dynamic>{
        for (final e in raw.entries) e.key.toString(): e.value,
      };
      final sig = m['receiptSignature'];
      if (sig is Map) {
        m['receiptSignature'] = <String, dynamic>{
          for (final e in sig.entries) e.key.toString(): e.value,
        };
      }
      final id = (m.remove('id') ?? '').toString();
      if (id.isEmpty) continue;
      out.add(BranchModel.fromMap(m, id));
    }
    return out;
  }

  Future<List<BranchModel>> getBranchesForEvent({
    String retailChainId = '',
    List<String> branchIds = const [],
    List<String> branchNames = const [],
  }) async {
    final allBranches = await getAllBranches();
    if (allBranches.isEmpty) return [];

    final cleanChainIds = retailChainId
        .split(RegExp(r'[,،]'))
        .map((s) => s.trim().toLowerCase())
        .where((s) => s.isNotEmpty)
        .toSet();
    final cleanBranchIds = branchIds.map((s) => s.trim().toLowerCase()).where((s) => s.isNotEmpty).toSet();
    final cleanBranchNames = branchNames.map((s) => s.trim().toLowerCase()).where((s) => s.isNotEmpty).toSet();

    if (cleanChainIds.isEmpty && cleanBranchIds.isEmpty && cleanBranchNames.isEmpty) {
      return allBranches;
    }

    final filtered = allBranches.where((b) {
      final bId = b.id.trim().toLowerCase();
      final bName = b.branchName.trim().toLowerCase();
      final bChain = b.retailChainId.trim().toLowerCase();
      
      if (cleanBranchIds.contains(bId)) return true;
      if (cleanBranchNames.contains(bName)) return true;
      if (cleanChainIds.contains(bChain)) return true;
      return false;
    }).toList();

    return _deduplicateBranchList(filtered.isNotEmpty ? filtered : allBranches);
  }

  /// [withDuplicates] keeps every document: a receipt saved on one copy of a
  /// branch still finds it (TAG-341).
  Stream<List<BranchModel>> getAllBranchesStream({bool withDuplicates = false}) {
    return _branchesCollection
        .snapshots()
        .map((snapshot) {
          final rawList = snapshot.docs
              .map((doc) => BranchModel.fromFirestore(doc))
              .toList();
          return withDuplicates ? rawList : _deduplicateBranchList(rawList);
        });
  }

  /// TAG-96: see [getBranchesForChain] for [fromServer].
  Future<List<BranchModel>> getAllBranches({bool fromServer = false, bool withDuplicates = false}) async {
    final snapshot = await _branchesCollection.get(_getOptions(fromServer));
    final rawList = snapshot.docs
        .map((doc) => BranchModel.fromFirestore(doc))
        .toList();
    return withDuplicates ? rawList : _deduplicateBranchList(rawList);
  }

  /// Adds a branch with strict deduplication validation.
  /// If a branch with the same code, name, or storeId already exists in this chain,
  /// the addition is rejected (returns `true` for isDuplicate) and no duplicate doc is created.
  ///
  /// N-01: see [addRetailChain] for [confirmWrite].
  Future<bool> addBranch(BranchModel branch, {bool confirmWrite = false}) async {
    final chainId = branch.retailChainId.trim().toLowerCase();
    final cleanCode = branch.branchCode.trim().toUpperCase().toEnglishDigits();
    final cleanName = branch.branchName.trim().toLowerCase();
    final storeId = branch.receiptSignature?.storeId.trim().toEnglishDigits() ?? '';

    // Check for existing branch in the same chain
    final existingBranchesSnap = await _branchesCollection
        .where('retailChainId', isEqualTo: branch.retailChainId)
        .get();

    for (final doc in existingBranchesSnap.docs) {
      final data = doc.data();
      final existingCode = (data['branchCode']?.toString() ?? '').trim().toUpperCase().toEnglishDigits();
      final existingName = (data['branchName']?.toString() ?? '').trim().toLowerCase();
      final sigMap = data['receiptSignature'] as Map<String, dynamic>?;
      final existingStoreId = (sigMap?['storeId']?.toString() ?? '').trim().toEnglishDigits();

      final matchesCode = cleanCode.isNotEmpty && cleanCode != 'DEF' && cleanCode != '0' && existingCode == cleanCode;
      final matchesStoreId = storeId.isNotEmpty && existingStoreId.isNotEmpty && existingStoreId == storeId;
      final matchesName = cleanName.isNotEmpty && existingName == cleanName;

      if (matchesCode || matchesStoreId || matchesName) {
        // Reject duplicate addition
        return true;
      }
    }

    // Deterministic ID for new branch
    final deterministicDocId = branch.id.isNotEmpty
        ? branch.id
        : '${chainId}_${cleanCode.isNotEmpty ? cleanCode.toLowerCase() : cleanName.replaceAll(RegExp(r'\s+'), '_')}';

    final docRef = _branchesCollection.doc(deterministicDocId);

    final toSave = branch.copyWith(
      id: docRef.id,
      branchCode: cleanCode,
      createdAt: branch.createdAt ?? DateTime.now(),
    );

    final write = docRef.set(toSave.toFirestore(), SetOptions(merge: true));
    // TAG-35 (N-01b): every save waits for the server; [confirmWrite] is kept
    // for callers but no longer allows an unconfirmed «success».
    await _confirmedWrite(write, docRef.path);

    // Update branches count in parent chain
    await _recalculateChainBranchesCount(branch.retailChainId);

    return false;
  }

  /// Finds an existing registered branch matching by code, storeId, or branch name.
  Future<BranchModel?> findMatchingBranch(BranchModel branch) async {
    final cleanCode = branch.branchCode.trim().toUpperCase().toEnglishDigits();
    final cleanName = branch.branchName.trim().toLowerCase();
    final storeId = branch.receiptSignature?.storeId.trim().toEnglishDigits() ?? '';

    final existingBranchesSnap = await _branchesCollection
        .where('retailChainId', isEqualTo: branch.retailChainId)
        .get();

    for (final doc in existingBranchesSnap.docs) {
      final data = doc.data();
      final existingCode = (data['branchCode']?.toString() ?? '').trim().toUpperCase().toEnglishDigits();
      final existingName = (data['branchName']?.toString() ?? '').trim().toLowerCase();
      final sigMap = data['receiptSignature'] as Map<String, dynamic>?;
      final existingStoreId = (sigMap?['storeId']?.toString() ?? '').trim().toEnglishDigits();

      final matchesCode = cleanCode.isNotEmpty && cleanCode != 'DEF' && cleanCode != '0' && existingCode == cleanCode;
      final matchesStoreId = storeId.isNotEmpty && existingStoreId.isNotEmpty && existingStoreId == storeId;
      final matchesName = cleanName.isNotEmpty && existingName == cleanName;

      if (matchesCode || matchesStoreId || matchesName) {
        return BranchModel.fromFirestore(doc);
      }
    }
    return null;
  }

  /// Adds or updates (upserts) a branch with smart receipt signature merging.
  /// If a branch with matching code, storeId, or name exists in the chain, it is updated
  /// with the new AI signature and details without duplicating records.
  /// Returns `true` if an existing branch was updated, and `false` if newly created.
  Future<bool> upsertBranch(BranchModel branch) async {
    final chainId = branch.retailChainId.trim().toLowerCase();
    final cleanCode = branch.branchCode.trim().toUpperCase().toEnglishDigits();
    final cleanName = branch.branchName.trim().toLowerCase();
    final storeId = branch.receiptSignature?.storeId.trim().toEnglishDigits() ?? '';

    // Check for existing branch in the same chain
    final existingBranchesSnap = await _branchesCollection
        .where('retailChainId', isEqualTo: branch.retailChainId)
        .get();

    DocumentSnapshot<Map<String, dynamic>>? existingDoc;
    for (final doc in existingBranchesSnap.docs) {
      final data = doc.data();
      final existingCode = (data['branchCode']?.toString() ?? '').trim().toUpperCase().toEnglishDigits();
      final existingName = (data['branchName']?.toString() ?? '').trim().toLowerCase();
      final sigMap = data['receiptSignature'] as Map<String, dynamic>?;
      final existingStoreId = (sigMap?['storeId']?.toString() ?? '').trim().toEnglishDigits();

      final matchesCode = cleanCode.isNotEmpty && cleanCode != 'DEF' && cleanCode != '0' && existingCode == cleanCode;
      final matchesStoreId = storeId.isNotEmpty && existingStoreId.isNotEmpty && existingStoreId == storeId;
      final matchesName = cleanName.isNotEmpty && existingName == cleanName;

      if (matchesCode || matchesStoreId || matchesName) {
        existingDoc = doc;
        break;
      }
    }

    if (existingDoc != null) {
      final existingData = existingDoc.data() ?? {};
      final mergedBranch = branch.copyWith(
        id: existingDoc.id,
        branchCode: cleanCode.isNotEmpty ? cleanCode : (existingData['branchCode']?.toString() ?? ''),
        city: branch.city.isNotEmpty ? branch.city : (existingData['city']?.toString() ?? ''),
        address: branch.address.isNotEmpty ? branch.address : (existingData['address']?.toString() ?? ''),
      );
      final existingRef = _branchesCollection.doc(existingDoc.id);
      await confirmedWrite(
        existingRef.set(mergedBranch.toFirestore(), SetOptions(merge: true)),
        existingRef.path,
      );
      await _recalculateChainBranchesCount(branch.retailChainId);
      return true; // updated
    }

    // Deterministic ID for new branch
    final deterministicDocId = branch.id.isNotEmpty
        ? branch.id
        : '${chainId}_${cleanCode.isNotEmpty ? cleanCode.toLowerCase() : cleanName.replaceAll(RegExp(r'\s+'), '_')}';

    final docRef = _branchesCollection.doc(deterministicDocId);
    final toSave = branch.copyWith(
      id: docRef.id,
      branchCode: cleanCode,
      createdAt: branch.createdAt ?? DateTime.now(),
    );

    await confirmedWrite(docRef.set(toSave.toFirestore(), SetOptions(merge: true)), docRef.path);

    await _recalculateChainBranchesCount(branch.retailChainId);
    return false; // newly created
  }

  Future<void> updateBranch(BranchModel branch) async {
    final cleanCode = branch.branchCode.trim().toUpperCase().toEnglishDigits();
    final ref = _branchesCollection.doc(branch.id);
    await confirmedWrite(
      ref.set(branch.copyWith(branchCode: cleanCode).toFirestore(), SetOptions(merge: true)),
      ref.path,
    );
  }

  Future<void> deleteBranch(String branchId, String retailChainId) async {
    final ref = _branchesCollection.doc(branchId);
    await confirmedWrite(ref.delete(), ref.path, isDelete: true);

    await _recalculateChainBranchesCount(retailChainId);
  }

  Future<void> _recalculateChainBranchesCount(String retailChainId) async {
    if (retailChainId.trim().isEmpty) return;
    try {
      final snap = await _branchesCollection
          .where('retailChainId', isEqualTo: retailChainId)
          .get();
      final uniqueBranches = _deduplicateBranchList(
        snap.docs.map((d) => BranchModel.fromFirestore(d)).toList(),
      );
      await _chainsCollection.doc(retailChainId).set({
        'branchesCount': uniqueBranches.length,
      }, SetOptions(merge: true)).timeout(
        const Duration(seconds: 3),
        onTimeout: () {},
      );
    } catch (_) {}
  }

  /// System-wide cleanup: Scans all branches in Firestore, identifies duplicate documents,
  /// merges data into one canonical document, and deletes redundant duplicate documents.
  Future<int> deduplicateAllBranchesInFirestore() async {
    try {
      final snapshot = await _branchesCollection.get();
      final Map<String, List<DocumentSnapshot<Map<String, dynamic>>>> grouped = {};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final chainId = (data['retailChainId']?.toString() ?? '').trim().toLowerCase();
        final cleanCode = (data['branchCode']?.toString() ?? '').trim().toUpperCase().toEnglishDigits();
        final cleanName = (data['branchName']?.toString() ?? '').trim().toLowerCase();
        final sigMap = data['receiptSignature'] as Map<String, dynamic>?;
        final storeId = (sigMap?['storeId']?.toString() ?? '').trim().toEnglishDigits();

        String primaryKey;
        if (cleanCode.isNotEmpty && cleanCode != 'DEF' && cleanCode != '0') {
          primaryKey = '$chainId:code:$cleanCode';
        } else if (storeId.isNotEmpty) {
          primaryKey = '$chainId:store:$storeId';
        } else {
          primaryKey = '$chainId:name:$cleanName';
        }

        grouped.putIfAbsent(primaryKey, () => []).add(doc);
      }

      final batch = _firestore.batch();
      int deletedDuplicates = 0;
      final Set<String> affectedChains = {};

      for (final entry in grouped.entries) {
        final docList = entry.value;
        if (docList.length > 1) {
          // Sort to find the richest document
          docList.sort((a, b) {
            final aSig = a.data()?['receiptSignature'] != null ? 1 : 0;
            final bSig = b.data()?['receiptSignature'] != null ? 1 : 0;
            if (aSig != bSig) return bSig.compareTo(aSig); // Prefer doc with signature
            return b.id.compareTo(a.id);
          });

          // Keep docList.first, delete the rest
          for (int i = 1; i < docList.length; i++) {
            batch.delete(docList[i].reference);
            deletedDuplicates++;
            final chainId = docList[i].data()?['retailChainId']?.toString() ?? '';
            if (chainId.isNotEmpty) affectedChains.add(chainId);
          }
        }
      }

      if (deletedDuplicates > 0) {
        await batch.commit().timeout(
          const Duration(seconds: 6),
          onTimeout: () {},
        );

        // Recalculate for affected chains
        for (final chainId in affectedChains) {
          await _recalculateChainBranchesCount(chainId);
        }
      }

      return deletedDuplicates;
    } catch (_) {
      return 0;
    }
  }

  // --- PRE-SEEDED FAMOUS CHAINS & BRANCHES INITIALIZATION ---

  Future<int> seedPredefinedRetailChains() async {
    final predefinedData = <String, Map<String, dynamic>>{
      'fathalla': {
        'name': 'أسواق فتح الله',
        'slug': 'fathalla',
        'branches': [
          {'name': 'فرع سموحة', 'city': 'الإسكندرية', 'code': 'FAT-SMH'},
          {'name': 'فرع الهانوفيل', 'city': 'الإسكندرية (العجمي)', 'code': 'FAT-HNF'},
          {'name': 'فرع عجمي ستار', 'city': 'الإسكندرية (العجمي)', 'code': 'FAT-AGM'},
          {'name': 'فرع كفر الدوار', 'city': 'البحيرة', 'code': 'FAT-KFR'},
          {'name': 'فرع لوران', 'city': 'الإسكندرية', 'code': 'FAT-LRN'},
          {'name': 'فرع جناكليس', 'city': 'الإسكندرية', 'code': 'FAT-JNK'},
          {'name': 'فرع السيوف', 'city': 'الإسكندرية', 'code': 'FAT-SYF'},
          {'name': 'فرع ميامي', 'city': 'الإسكندرية', 'code': 'FAT-MIA'},
          {'name': 'فرع العصافرة', 'city': 'الإسكندرية', 'code': 'FAT-ASF'},
          {'name': 'فرع محرم بك', 'city': 'الإسكندرية', 'code': 'FAT-MHR'},
        ],
      },
      'carrefour': {
        'name': 'كارفور مصر',
        'slug': 'carrefour',
        'branches': [
          {'name': 'فرع سيتي سنتر الإسكندرية', 'city': 'الإسكندرية', 'code': 'CRF-ALX'},
          {'name': 'فرع سيتي سنتر المعادي', 'city': 'القاهرة', 'code': 'CRF-MAD'},
          {'name': 'فرع مول مصر', 'city': 'الجيزة (6 أكتوبر)', 'code': 'CRF-MOE'},
          {'name': 'فرع مول العرب', 'city': 'الجيزة (6 أكتوبر)', 'code': 'CRF-MOA'},
          {'name': 'فرع سيتي سنتر ألماظة', 'city': 'القاهرة', 'code': 'CRF-ALM'},
          {'name': 'فرع مدينتي', 'city': 'القاهرة', 'code': 'CRF-MDN'},
          {'name': 'فرع الشروق', 'city': 'القاهرة', 'code': 'CRF-SHR'},
          {'name': 'فرع داندي مول', 'city': 'الجيزة', 'code': 'CRF-DND'},
        ],
      },
      'spinneys': {
        'name': 'سبينس',
        'slug': 'spinneys',
        'branches': [
          {'name': 'فرع سان ستيفانو', 'city': 'الإسكندرية', 'code': 'SPN-SAN'},
          {'name': 'فرع مول العرب', 'city': 'الجيزة (6 أكتوبر)', 'code': 'SPN-MOA'},
          {'name': 'فرع سيتي سكيب مول', 'city': 'الجيزة (6 أكتوبر)', 'code': 'SPN-CTY'},
          {'name': 'فرع أرينا مول', 'city': 'القاهرة (التجمع الخامس)', 'code': 'SPN-ARN'},
          {'name': 'فرع جراندا الشروق', 'city': 'القاهرة (الشروق)', 'code': 'SPN-GRN'},
        ],
      },
      'seoudi': {
        'name': 'سعودي ماركت',
        'slug': 'seoudi',
        'branches': [
          {'name': 'فرع الشيخ زايد (هايبر ون)', 'city': 'الجيزة (الشيخ زايد)', 'code': 'SOD-ZYD'},
          {'name': 'فرع الدقي (مصدق)', 'city': 'الجيزة', 'code': 'SOD-DQK'},
          {'name': 'فرع المهندسين (لبنان)', 'city': 'الجيزة', 'code': 'SOD-MHD'},
          {'name': 'فرع المعادي (اللاسلكي)', 'city': 'القاهرة', 'code': 'SOD-MAD'},
          {'name': 'فرع التجمع الخامس (الواتر واي)', 'city': 'القاهرة', 'code': 'SOD-TGM'},
        ],
      },
      'zahran': {
        'name': 'زهران ماركت',
        'slug': 'zahran',
        'branches': [
          {'name': 'فرع كفر عبده', 'city': 'الإسكندرية', 'code': 'ZAH-KFR'},
          {'name': 'فرع رشدي', 'city': 'الإسكندرية', 'code': 'ZAH-RSH'},
          {'name': 'فرع ستانلي', 'city': 'الإسكندرية', 'code': 'ZAH-STN'},
          {'name': 'فرع الساحل الشمالي (مارينا)', 'city': 'الساحل الشمالي', 'code': 'ZAH-MRN'},
          {'name': 'فرع سموحة (جرين بلازا)', 'city': 'الإسكندرية', 'code': 'ZAH-SMH'},
        ],
      },
      'beit-elgomla': {
        'name': 'بيت الجملة',
        'slug': 'beit-elgomla',
        'branches': [
          {'name': 'فرع العصافرة', 'city': 'الإسكندرية', 'code': 'BGM-ASF'},
          {'name': 'فرع فيكتوريا', 'city': 'الإسكندرية', 'code': 'BGM-VCT'},
          {'name': 'فرع المندرة', 'city': 'الإسكندرية', 'code': 'BGM-MND'},
          {'name': 'فرع سيدي بشر', 'city': 'الإسكندرية', 'code': 'BGM-SDB'},
        ],
      },
      'gomla-market': {
        'name': 'جملة ماركت',
        'slug': 'gomla-market',
        'branches': [
          {'name': 'فرع سيدي جابر', 'city': 'الإسكندرية', 'code': 'GML-SDJ'},
          {'name': 'فرع لوران', 'city': 'الإسكندرية', 'code': 'GML-LRN'},
          {'name': 'فرع الشاطبي', 'city': 'الإسكندرية', 'code': 'GML-SHT'},
        ],
      },
    };

    final batch = _firestore.batch();
    int addedCount = 0;

    for (final entry in predefinedData.entries) {
      final slug = entry.key;
      final chainData = entry.value;
      final chainName = chainData['name'] as String;
      final branchesList = chainData['branches'] as List<Map<String, String>>;

      final chainDocRef = _chainsCollection.doc(slug);
      batch.set(chainDocRef, {
        'name': chainName,
        'slug': slug,
        'branchesCount': branchesList.length,
        'createdAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      for (final b in branchesList) {
        final branchDocRef = _branchesCollection.doc('$slug-${b['code']!.toLowerCase()}');
        batch.set(branchDocRef, {
          'retailChainId': slug,
          'retailChainName': chainName,
          'branchName': b['name']!,
          'city': b['city']!,
          'branchCode': b['code']!,
          'address': '',
          'createdAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));
        addedCount++;
      }
    }

    await batch.commit().timeout(
      const Duration(seconds: 6),
      onTimeout: () {},
    );

    return addedCount;
  }

  // --- AUTOMATED BRANCH ENRICHMENT & MERGE GOVERNANCE ---

  /// The one branch a receipt's data may be suggested on, or null (TAG-343).
  ///
  /// [branchId] wins. Without it only the whole name counts, and only when a
  /// single branch has it: «كفر الدوار» is not «كفر الدوار مول». A printed
  /// store number that is not the branch's own, or that belongs to another
  /// branch of the chain, means the name was read wrong: nothing is suggested.
  static BranchModel? branchForEnrichment(
    List<BranchModel> branches, {
    String branchId = '',
    required String chainName,
    required String branchName,
    required String storeId,
  }) {
    String chainOf(String name) => name.trim().isEmpty
        ? ''
        : ChainProductsIntelligenceService.normalizeRetailChain(name).toLowerCase();
    final chain = chainOf(chainName);
    // Two chains can use the same store number, so an id counts only in the
    // receipt's own chain. An unknown chain on either side rules nothing out.
    bool sameChain(BranchModel b) {
      final own = chainOf(b.retailChainName);
      return chain.isEmpty || own.isEmpty || own == chain;
    }

    final id = branchId.trim();
    var found = id.isEmpty ? null : branches.where((b) => b.id == id && sameChain(b)).firstOrNull;
    if (found == null) {
      final named = [
        for (final b in branches)
          if (CompanyGiftsService.matchesBranchName(b.branchName, branchName) && sameChain(b)) b,
      ];
      if (named.length != 1) return null;
      found = named.single;
    }

    return StoreCodeBranchResolver.mayBelongTo(storeId, found, branches) ? found : null;
  }

  /// Finds an existing branch that matches the detected chain and branch name (or direct branchId),
  /// checks if the branch is missing any metadata (storeId, posNumber, taxNumber, address, hotline),
  /// and if so, writes a pendingEnrichment proposal to the branch document in Firestore.
  Future<bool> stageBranchEnrichment({
    String branchId = '',
    required String chainName,
    required String branchName,
    required String storeId,
    required String posNumber,
    required String taxNumber,
    required String commercialReg,
    required String hotline,
    required String branchAddress,
    required String receiptNumber,
    required String receiptDate,
    String sourceReceiptUrl = '',
  }) async {
    final cleanChain = chainName.trim();
    final cleanBranch = branchName.trim();
    if (branchId.isEmpty && cleanChain.isEmpty && cleanBranch.isEmpty) return false;

    // Check if at least one actionable field was extracted
    final hasHarvestedData = storeId.trim().isNotEmpty ||
        posNumber.trim().isNotEmpty ||
        taxNumber.trim().isNotEmpty ||
        commercialReg.trim().isNotEmpty ||
        hotline.trim().isNotEmpty ||
        branchAddress.trim().isNotEmpty;
    if (!hasHarvestedData) return false;

    var branches = await getAllBranches();
    // The list drops duplicate documents, so an id missing from it is read.
    final id = branchId.trim();
    if (id.isNotEmpty && !branches.any((b) => b.id == id)) {
      final doc = await _branchesCollection.doc(id).get();
      if (doc.exists) branches = [...branches, BranchModel.fromFirestore(doc)];
    }
    final matchedBranch = branchForEnrichment(
      branches,
      branchId: id,
      chainName: cleanChain,
      branchName: cleanBranch,
      storeId: storeId,
    );
    if (matchedBranch == null) return false;

    // Check if the branch actually misses any of these data points
    final existingSig = matchedBranch.receiptSignature;
    final bool missingStoreId = (matchedBranch.branchCode.isEmpty || matchedBranch.branchCode == 'DEF') &&
        (existingSig == null || existingSig.storeId.isEmpty) &&
        storeId.trim().isNotEmpty;
    final bool missingPos = (existingSig == null || existingSig.posNumberPattern.isEmpty) && posNumber.trim().isNotEmpty;
    final bool missingTax = (existingSig == null || existingSig.taxNumber.isEmpty) && taxNumber.trim().isNotEmpty;
    final bool missingComm = (existingSig == null || existingSig.commercialReg.isEmpty) && commercialReg.trim().isNotEmpty;
    final bool missingHotline = (existingSig == null || existingSig.hotline.isEmpty) && hotline.trim().isNotEmpty;
    final bool missingAddress = matchedBranch.address.isEmpty && branchAddress.trim().isNotEmpty;

    final bool hasNewData = missingStoreId || missingPos || missingTax || missingComm || missingHotline || missingAddress;
    if (!hasNewData) return false;

    final enrichment = BranchPendingEnrichment(
      storeId: storeId.trim(),
      posNumber: posNumber.trim(),
      taxNumber: taxNumber.trim(),
      commercialReg: commercialReg.trim(),
      hotline: hotline.trim(),
      branchAddress: branchAddress.trim(),
      receiptNumber: receiptNumber.trim(),
      receiptDate: receiptDate.trim(),
      // 2.0.170: never store inline base64 images on branch docs (they made
      // every branch read megabytes); only real URLs are kept.
      sourceReceiptUrl: sourceReceiptUrl.trim().startsWith('data:') ? '' : sourceReceiptUrl.trim(),
      detectedAt: DateTime.now(),
    );

    await _branchesCollection.doc(matchedBranch.id).set({
      'pendingEnrichment': enrichment.toMap(),
    }, SetOptions(merge: true));

    return true;
  }

  /// Merges pending enrichment into official branch fields and clears the pending state
  ///
  /// False when nothing was merged.
  Future<bool> applyBranchEnrichment(String branchId) async {
    final doc = await _branchesCollection.doc(branchId).get();
    if (!doc.exists) return false;
    final branch = BranchModel.fromFirestore(doc);
    final pe = branch.pendingEnrichment;
    if (pe == null) return false;
    // Read from another branch's receipt: none of it belongs here (TAG-343).
    // Asked again here because older suggestions were matched by part of the
    // name, and another branch may have taken the number since.
    final chain = await _branchesCollection
        .where('retailChainId', isEqualTo: branch.retailChainId)
        .get();
    if (!StoreCodeBranchResolver.mayBelongTo(
        pe.storeId, branch, chain.docs.map(BranchModel.fromFirestore))) {
      await dismissBranchEnrichment(branchId);
      return false;
    }

    final existingSig = branch.receiptSignature ?? BranchReceiptSignature(
      storeId: '',
      posNumberPattern: '',
      receiptPattern: '',
      headerKeywords: [],
      footerKeywords: [],
      taxNumber: '',
      commercialReg: '',
      hotline: '',
      sampleReceiptUrl: '',
      extractedSummary: '',
    );

    // Only what is missing: a value the branch already has is never replaced.
    String fill(String current, String found) => current.trim().isEmpty ? found : current;
    final noCode = branch.branchCode.isEmpty || branch.branchCode == 'DEF';
    // A short number next to a known code may be the till, not the store.
    final storeIdFits = noCode || StoreCodeBranchResolver.printedStoreCode(pe.storeId).isNotEmpty;
    final updatedSig = existingSig.copyWith(
      storeId: storeIdFits ? fill(existingSig.storeId, pe.storeId) : existingSig.storeId,
      posNumberPattern: fill(existingSig.posNumberPattern, pe.posNumber),
      taxNumber: fill(existingSig.taxNumber, pe.taxNumber),
      commercialReg: fill(existingSig.commercialReg, pe.commercialReg),
      hotline: fill(existingSig.hotline, pe.hotline),
      sampleReceiptUrl: fill(existingSig.sampleReceiptUrl, pe.sourceReceiptUrl),
      scannedAt: DateTime.now(),
    );

    final updatedBranch = branch.copyWith(
      branchCode: noCode && updatedSig.storeId.isNotEmpty
          ? updatedSig.storeId
          : branch.branchCode,
      address: branch.address.isEmpty && pe.branchAddress.isNotEmpty
          ? pe.branchAddress
          : branch.address,
      receiptSignature: updatedSig,
      clearPendingEnrichment: true,
    );

    await _branchesCollection.doc(branchId).update({
      'branchCode': updatedBranch.branchCode,
      'address': updatedBranch.address,
      'receiptSignature': updatedSig.toMap(),
      'pendingEnrichment': FieldValue.delete(),
    });
    return true;
  }

  /// Dismisses / deletes a pending enrichment from a branch
  Future<void> dismissBranchEnrichment(String branchId) async {
    await _branchesCollection.doc(branchId).update({
      'pendingEnrichment': FieldValue.delete(),
    });
  }

  /// Bulk merges all pending enrichments across all branches. `removed` counts
  /// the suggestions read from another branch's receipt.
  Future<({int merged, int removed})> applyAllPendingEnrichments() async {
    final branches = await getAllBranches();
    int merged = 0, removed = 0;
    for (final b in branches) {
      if (b.pendingEnrichment != null && b.pendingEnrichment!.hasActionableData) {
        await applyBranchEnrichment(b.id) ? merged++ : removed++;
      }
    }
    return (merged: merged, removed: removed);
  }
}
