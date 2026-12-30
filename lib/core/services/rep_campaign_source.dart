import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/admin/domain/event_model.dart';
import '../utils/firestore_same_data.dart';
import 'company_gifts_service.dart';
import 'firebase_service.dart';
import 'pending_stock.dart';

/// A document as followed: its data, null when there is none, and whether this
/// is only the phone's [saved] copy.
typedef RepDocAnswer = ({Map<String, dynamic>? data, bool saved});

/// TAG-277: the rep app's campaigns, with the stock of its own branch only.
///
/// The server keeps a small copy of each campaign (`functions/rep_view.js`):
/// one doc without stock rows and one doc per branch. This follows both for
/// the campaigns of the signed-in branch and joins them into one
/// [EventModel] whose [EventModel.repStock] says what was not loaded.
///
/// Where the copy is not there, or this app can't read its version, the whole
/// campaign document is followed as before. So the server side can be switched
/// off without a new app.
///
/// Null on the web, and not used for a company code or link of the dev build.
final repCampaignSourceProvider = Provider<RepCampaignSource?>((ref) => null);

/// The data of one campaign: from the source where it follows the campaign,
/// else one read of its document. Null when there is no such campaign.
/// [branch] is the receipt's branch: its stock is loaded first.
Future<Map<String, dynamic>?> readCampaignData(WidgetRef ref, String eventId, {String? branch}) async {
  final source = ref.read(repCampaignSourceProvider);
  final firestore = ref.read(firestoreProvider);
  final own = await source?.read(eventId, branch: branch);
  return own ?? (await firestore.collection('events').doc(eventId).get()).data();
}

class RepCampaignSource extends ChangeNotifier {
  RepCampaignSource(FirebaseFirestore db)
    : this.using(
        listen: (path) => db.doc(path).snapshots(includeMetadataChanges: true).map(_answer),
        readSaved: (path) async => (await db.doc(path).get(const GetOptions(source: Source.cache))).data(),
      );

  /// [listen] follows one document, [readSaved] reads the phone's own copy.
  @visibleForTesting
  RepCampaignSource.using({
    required Stream<RepDocAnswer> Function(String path) listen,
    required Future<Map<String, dynamic>?> Function(String path) readSaved,
  }) : _listen = listen,
       _readSaved = readSaved;

  final Stream<RepDocAnswer> Function(String path) _listen;
  final Future<Map<String, dynamic>?> Function(String path) _readSaved;

  static RepDocAnswer _answer(DocumentSnapshot<Map<String, dynamic>> doc) =>
      (data: doc.data(), saved: doc.metadata.isFromCache);

  /// The server refused a campaign: it was stopped, or the phone's answer from
  /// the sign-in is old. The app asks for the branch's campaigns again.
  VoidCallback? onRefused;

  /// After a refused or broken read the document is asked for again.
  static const retryAfter = Duration(seconds: 10);

  /// A campaign that is stopped is looked at now and then.
  static const stoppedRetry = Duration(minutes: 1);

  /// How long a receipt waits for the stock of another branch. After that the
  /// server decides, as it does for every claim.
  static const branchWait = Duration(seconds: 6);

  StockBranch? _branch;
  Map<String, List<String>> _campaigns = const {};

  Object? _owner;
  String _slug = '';
  final Map<String, _Followed> _open = {};

  /// The branch the phone is signed in with, and its running campaigns by
  /// company. Called again with every answer of the server.
  void signedIn(StockBranch branch, Map<String, List<String>> campaigns) {
    final moved = _branch != branch;
    _branch = branch;
    _campaigns = {for (final e in campaigns.entries) e.key.trim().toLowerCase(): e.value};
    if (moved) _closeAll();
    if (_owner != null && _sync()) notifyListeners();
  }

  void signedOut() {
    _branch = null;
    _campaigns = const {};
    _closeAll();
  }

  /// The branch's campaigns of this company are known.
  bool knows(String slug) => _branch != null && (_campaigns[slug]?.isNotEmpty ?? false);

  /// Follows the campaigns of [slug] for one page. The next page takes over
  /// before the one before it closes, so only the owner can [release].
  void follow(String slug, Object owner) {
    _owner = owner;
    _slug = slug;
    _closeAll();
    _sync();
  }

  void release(Object owner) {
    if (!identical(_owner, owner)) return;
    _owner = null;
    _slug = '';
    _closeAll();
  }

  bool _sync() {
    final ids = _branch == null ? const <String>{} : {...?_campaigns[_slug]};
    var changed = false;
    for (final id in _open.keys.toList()) {
      if (ids.contains(id)) continue;
      _open.remove(id)!.close();
      changed = true;
    }
    for (final id in ids) {
      if (_open.containsKey(id)) continue;
      _open[id] = _Followed(this, id, _branch!)..start();
      changed = true;
    }
    return changed;
  }

  void _changed() => notifyListeners();

  void _closeAll() {
    for (final c in _open.values) {
      c.close();
    }
    _open.clear();
  }

  /// [eventOf] now and after every change, for a window above the page.
  Stream<EventModel> watch(String id) {
    late final StreamController<EventModel> out;
    void tell() {
      final event = eventOf(id);
      if (event != null) out.add(event);
    }

    out = StreamController<EventModel>(
      onListen: () {
        addListener(tell);
        tell();
      },
      onCancel: () => removeListener(tell),
    );
    return out.stream;
  }

  /// The campaigns that can be shown now.
  List<EventModel> get events => [
    for (final c in _open.values)
      if (c.event != null && !c.refused) c.event!,
  ];

  EventModel? eventOf(String id) => _open[id]?.event;

  /// Something is still on its way, so an empty list says nothing yet.
  bool get loading => _open.values.any((c) => c.loading);

  /// The server confirmed every number, not only the phone's own copy.
  bool get confirmed => _open.values.every((c) => c.refused || c.confirmed);

  /// Every campaign of the company was stopped, or left this branch.
  bool get stopped => _open.values.every((c) => c.refused);

  Object? get error => _open.values.map((c) => c.error).nonNulls.firstOrNull;

  /// Loads the stock of the branch each campaign reads a receipt as. Returns
  /// when it is here, or after [branchWait]; then
  /// [EventModel.coversBranch] is false.
  Future<void> loadBranches(Map<String, String> branchOfCampaign) async {
    final waits = [for (final e in branchOfCampaign.entries) ...?_open[e.key]?.loadBranch(e.value)];
    if (waits.isEmpty) return;
    await Future.wait(waits).timeout(branchWait, onTimeout: () => const []);
  }

  Future<Map<String, dynamic>?> read(String eventId, {String? branch}) async {
    if (_open[eventId]?.data == null) return null;
    if ((branch ?? '').trim().isNotEmpty) await loadBranches({eventId: branch!.trim()});
    final c = _open[eventId];
    return c == null || c.refused ? null : c.data;
  }

  @override
  void dispose() {
    _owner = null;
    _closeAll();
    super.dispose();
  }
}

/// One document that is followed. [data] is null while it is not known, and
/// when the server says there is none ([missing]).
class _Doc {
  _Doc(this.path);

  final String path;
  StreamSubscription<RepDocAnswer>? sub;
  Timer? retry;
  Map<String, dynamic>? data;
  bool missing = false;

  /// The phone has no copy of it and the server did not answer yet.
  bool notSaved = false;
  bool confirmed = false;

  /// Completed by the first answer of the server.
  final Completer<void> answered = Completer<void>();

  void close() {
    sub?.cancel();
    retry?.cancel();
    if (!answered.isCompleted) answered.complete();
  }
}

class _Followed {
  _Followed(this._source, this.id, this._branch);

  final RepCampaignSource _source;
  final String id;
  final StockBranch _branch;

  late final _Doc _base = _Doc('events/$id/rep_view/base');
  final Map<String, _Doc> _branches = {};
  _Doc? _whole;

  /// The doc that must be here before the small copy is shown.
  late String _own = PendingStock.docIdOf(_branch.id, _branch.name);
  Map<String, dynamic>? _savedWhole;
  bool _closed = false;

  Map<String, dynamic>? data;
  EventModel? event;
  bool confirmed = false;
  bool refused = false;
  Object? error;

  bool get loading => event == null && !refused && error == null;

  void start() {
    _listen(_base);
    // Asked for beside the base, not after it: a branch is nearly always
    // called what the sign-in calls it.
    _follow(_own);
  }

  void close() {
    _closed = true;
    for (final d in [_base, ..._branches.values, ?_whole]) {
      d.close();
    }
  }

  _Doc _follow(String docId) => _branches.putIfAbsent(docId, () {
    final doc = _Doc('events/$id/rep_view/$docId');
    _listen(doc);
    return doc;
  });

  void _listen(_Doc doc) {
    doc.sub = _source._listen(doc.path).listen((snap) {
      if (_closed) return;
      final fromServer = !snap.saved;
      final next = snap.data;
      final same = sameFirestoreData(next, doc.data) && doc.missing == (next == null && fromServer);
      if (next != null || fromServer) {
        if (!sameFirestoreData(next, doc.data)) doc.data = next;
        doc.missing = next == null;
      }
      doc
        ..notSaved = next == null && !fromServer
        ..confirmed = fromServer;
      final back = (identical(doc, _base) || identical(doc, _whole)) && (refused || error != null);
      if (back) {
        refused = false;
        error = null;
      }
      _update(changed: !same || event == null);
      if (back) _source._changed();
      if (fromServer && !doc.answered.isCompleted) doc.answered.complete();
    }, onError: (Object e) => _failed(doc, e));
  }

  /// An error ends the stream, for example when the campaign was stopped.
  void _failed(_Doc doc, Object e) {
    if (_closed) return;
    debugPrint('[RepCampaign] ${doc.path}: $e');
    final denied = e is FirebaseException && e.code == 'permission-denied';
    final main = identical(doc, _base) || identical(doc, _whole);
    if (!doc.answered.isCompleted) doc.answered.complete();
    doc.retry?.cancel();
    doc.retry = Timer(main && denied ? RepCampaignSource.stoppedRetry : RepCampaignSource.retryAfter, () {
      if (!_closed) _listen(doc);
    });
    if (!main) return;
    if (denied) {
      final first = !refused;
      refused = true;
      _source._changed();
      if (first) _source.onRefused?.call();
    } else {
      // What is on the page stays; a page with nothing yet shows a retry.
      error = event == null ? e : null;
      confirmed = false;
      _source._changed();
    }
  }

  void _update({required bool changed}) {
    final base = _base.data;
    final view = base?[RepStock.key];
    final readable = view is Map && view['schemaVersion'] == RepStock.schemaVersion;
    Map<String, dynamic>? next;
    var sure = false;
    var needsWhole = _base.missing || (base != null && !readable);

    if (readable) {
      final own = _ownDoc(base!, view);
      if (own != null && own != _own) {
        _branches.remove(_own)?.close();
        _own = own;
      }
      final mine = own == null ? null : _follow(own);
      if (mine == null || _usable(mine)) {
        final docs = [
          ?mine,
          for (final d in _branches.values)
            if (!identical(d, mine) && _usable(d)) d,
        ];
        next = _join(base, view, [for (final d in docs) d.data!]);
        sure = _base.confirmed && docs.every((d) => d.confirmed);
      } else {
        needsWhole = mine.missing || mine.data != null;
      }
    }

    if (next != null) {
      _whole?.close();
      _whole = null;
      _savedWhole = null;
    } else if (needsWhole) {
      final whole = _whole;
      if (whole == null) {
        _listen(_whole = _Doc('events/$id'));
      } else {
        next = whole.data ?? _savedWhole;
        sure = whole.confirmed && whole.data != null;
        if (whole.missing) _gone();
      }
    } else if (_base.notSaved || (_branches[_own]?.notSaved ?? false)) {
      // No network and no small copy on the phone yet: an older version of the
      // app may have left the whole campaign there.
      unawaited(_readSavedWhole());
      next = _savedWhole;
    }

    if (next == null) {
      if ((_whole?.notSaved ?? false) && event == null && error == null) _notHere();
      return;
    }
    final fresh = changed && !sameFirestoreData(next, data);
    if (fresh) {
      try {
        event = EventModel.fromFirestoreMap(id, next);
        data = next;
        error = null;
      } catch (e) {
        debugPrint('[RepCampaign] $id not readable: $e');
        return;
      }
    }
    if (fresh || sure != confirmed) {
      confirmed = sure;
      _source._changed();
    }
  }

  /// No network, and the phone has no copy of the campaign.
  void _notHere() {
    error = FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
    _source._changed();
  }

  void _gone() {
    if (refused) return;
    refused = true;
    _source._changed();
    _source.onRefused?.call();
  }

  bool _askedSaved = false;
  Future<void> _readSavedWhole() async {
    if (_askedSaved) return;
    _askedSaved = true;
    Map<String, dynamic>? saved;
    try {
      saved = await _source._readSaved('events/$id');
    } catch (_) {}
    if (_closed || event != null || !(_base.notSaved || (_branches[_own]?.notSaved ?? false))) return;
    if (saved == null) {
      return _notHere();
    }
    _savedWhole = saved;
    _update(changed: true);
  }

  static bool _usable(_Doc doc) => doc.data?['schemaVersion'] == RepStock.schemaVersion;

  Map<String, dynamic> _join(Map<String, dynamic> base, Map<dynamic, dynamic> view, List<Map<String, dynamic>> docs) =>
      {
        ...base,
        'allocatedPrizes': [for (final d in docs) ...?(d['rows'] as List?)],
        RepStock.key: {
          ...view,
          // Two reads of one campaign with the same numbers are the same.
          'sourceUpdatedAt': null,
          RepStock.loadedKey: [
            for (final d in docs) {'id': d['branchId'], 'name': d['branchName']},
          ],
        },
      };

  /// The doc with the rows this phone's branch draws from; null when there are
  /// none.
  String? _ownDoc(Map<String, dynamic> base, Map<dynamic, dynamic> view) {
    if (view['tracksStock'] != true) return null;
    if (view['strictBranchStock'] != true) return PendingStock.docIdOf('', '');
    final campaign = _probe(base);
    final own = _branchesOf(campaign);
    if (_wholeChain(campaign)) {
      // No branch list: a branch with no stock row has no doc, and no stock.
      final row = campaign.stockBranches
          .where(
            (b) => CompanyGiftsService.isSameBranch(
              rowBranchId: b.id,
              rowBranchName: b.name,
              branchId: _branch.id,
              branchName: _branch.name,
            ),
          )
          .firstOrNull;
      return row == null ? null : PendingStock.docIdOf(row.id, row.name);
    }
    final hit =
        own.where((b) => b.id.toLowerCase() == _branch.id.toLowerCase()).firstOrNull ??
        _byName(own) ??
        _byName(campaign.stockBranches.toSet());
    return hit == null ? PendingStock.docIdOf(_branch.id, _branch.name) : PendingStock.docIdOf(hit.id, hit.name);
  }

  StockBranch? _byName(Iterable<StockBranch> branches) {
    final hits = branches.where((b) => CompanyGiftsService.matchesBranchName(b.name, _branch.name)).toList();
    return hits.length == 1 ? hits.single : null;
  }

  static EventModel _probe(Map<String, dynamic> base) => EventModel.fromFirestoreMap('', {
    for (final k in ['branchIds', 'branchNames', 'isAllBranches', RepStock.key]) k: base[k],
  });

  static List<StockBranch> _branchesOf(EventModel e) => [
    for (var i = 0; i < e.branchNames.length; i++)
      (id: i < e.branchIds.length ? e.branchIds[i] : '', name: e.branchNames[i]),
  ];

  static bool _wholeChain(EventModel e) => e.isAllBranches || e.branchNames.isEmpty;

  /// Starts loading what [branch] still misses. Each future ends with the
  /// server's first answer.
  List<Future<void>> loadBranch(String branch) {
    final campaign = event;
    if (campaign == null || refused || branch.trim().isEmpty) return const [];
    final own = _branchesOf(campaign);
    final ids = <String>{};
    for (final s in campaign.missingBranches(branch)) {
      final hit = own
          .where(
            (b) => CompanyGiftsService.isSameBranch(
              rowBranchId: s.id,
              rowBranchName: s.name,
              branchId: b.id,
              branchName: b.name,
            ),
          )
          .firstOrNull;
      // A branch that left the campaign has rows and no doc.
      if (hit == null && !_wholeChain(campaign)) continue;
      ids.add(PendingStock.docIdOf((hit ?? s).id, (hit ?? s).name));
    }
    return [for (final d in ids) _follow(d).answered.future];
  }
}
