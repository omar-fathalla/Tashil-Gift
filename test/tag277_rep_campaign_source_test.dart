// TAG-277: how the rep app follows its campaigns: the small copies first, the
// whole campaign where they are not there, and what a stopped campaign, a lost
// network or another branch does.
import 'dart:async';

import 'package:al_mraay/core/services/rep_campaign_source.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

const _mine = (id: 'b1', name: 'سموحة');

Map<String, dynamic> _row(String id, String name, int left) => {
  'giftId': 'cup',
  'name': 'كوب',
  'branchId': id,
  'branchName': name,
  'giftType': 'product',
  'allocatedQuantity': 20,
  'remainingQuantity': left,
};

Map<String, dynamic> _fields({List<String> ids = const ['b1', 'b2'], List<String> names = const ['سموحة', 'نيس']}) => {
  'eventName': 'عرض',
  'companySlug': 'acme',
  'targetCompany': 'acme',
  'isActive': true,
  'isPromoterActive': true,
  'branchIds': ids,
  'branchNames': names,
};

Map<String, dynamic> _base({
  int schema = 1,
  bool strict = true,
  List<(String, String)> stock = const [('b1', 'سموحة'), ('b2', 'نيس')],
  Map<String, dynamic>? fields,
}) => {
  ...fields ?? _fields(),
  'repView': {
    'schemaVersion': schema,
    'tracksStock': true,
    'strictBranchStock': strict,
    'anyStockLeft': true,
    'gifts': [
      {'giftId': 'cup', 'name': 'كوب', 'giftType': 'product'},
    ],
    'stockBranches': [
      for (final (id, name) in stock) {'id': id, 'name': name},
    ],
  },
};

Map<String, dynamic> _doc(String id, String name, int left) => {
  'schemaVersion': 1,
  'branchId': id,
  'branchName': name,
  'rows': [_row(id, name, left)],
};

Map<String, dynamic> _wholeDoc([int left = 5]) => {
  ..._fields(),
  'allocatedPrizes': [_row('b1', 'سموحة', left), _row('b2', 'نيس', 9)],
};

final _denied = FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');

/// One stream per document, answered by hand.
class _Db {
  final streams = <String, StreamController<RepDocAnswer>>{};
  final saved = <String, Map<String, dynamic>>{};

  /// Every time a document was asked for.
  final asked = <String>[];

  late final source = RepCampaignSource.using(
    listen: (path) {
      asked.add(path);
      return (streams[path] = StreamController<RepDocAnswer>()).stream;
    },
    readSaved: (path) async => saved[path],
  );

  bool open(String path) => streams[path]?.hasListener ?? false;

  Future<void> put(String path, Map<String, dynamic>? data, {bool saved = false}) async {
    streams[path]!.add((data: data, saved: saved));
    await pumpEventQueue();
  }

  Future<void> fail(String path, [Object? error]) async {
    streams[path]!.addError(error ?? _denied);
    await pumpEventQueue();
  }
}

const _b = 'events/ev/rep_view/base';
const _b1 = 'events/ev/rep_view/b_b1';
const _b2 = 'events/ev/rep_view/b_b2';
const _all = 'events/ev';

void main() {
  late _Db db;
  late RepCampaignSource source;
  late int told;
  final owner = Object();

  setUp(() {
    db = _Db();
    source = db.source;
    told = 0;
    source
      ..signedIn(_mine, {
        'Acme': ['ev'],
      })
      ..follow('acme', owner)
      ..addListener(() => told++);
  });

  int? left([String branch = 'سموحة']) => source.eventOf('ev')?.remainingUnitsForBranch(branch);

  Future<void> opened() async {
    await db.put(_b, _base());
    await db.put(_b1, _doc('b1', 'سموحة', 5));
  }

  test('both documents are asked for at once, and nothing is shown before both are here', () async {
    expect(db.asked, [_b, _b1]);
    expect(source.loading, isTrue);
    await db.put(_b, _base());
    expect(source.events, isEmpty);
    expect(source.loading, isTrue);
    await db.put(_b1, _doc('b1', 'سموحة', 5));
    expect(left(), 5);
    expect(left('نيس'), isNull, reason: 'not known, so never «no stock»');
    expect(source.confirmed, isTrue);
    expect(db.asked, isNot(contains(_all)));
  });

  test('the phone copy shows at once and is confirmed later, without a second change', () async {
    await db.put(_b, _base(), saved: true);
    await db.put(_b1, _doc('b1', 'سموحة', 5), saved: true);
    expect(left(), 5);
    expect(source.confirmed, isFalse);
    final before = source.eventOf('ev');
    await db.put(_b, _base());
    await db.put(_b1, _doc('b1', 'سموحة', 5));
    expect(source.confirmed, isTrue);
    expect(identical(source.eventOf('ev'), before), isTrue);
    told = 0;
    await db.put(_b1, _doc('b1', 'سموحة', 5));
    expect(told, 0);
  });

  test('a gift given in the branch is one small change', () async {
    await opened();
    told = 0;
    await db.put(_b1, _doc('b1', 'سموحة', 4));
    expect(left(), 4);
    expect(told, 1);
  });

  test('no small copy: the whole campaign, and back when the copy appears', () async {
    await db.put(_b, null);
    await db.put(_b1, null);
    await db.put(_all, _wholeDoc());
    expect(left(), 5);
    expect(left('نيس'), 9);
    expect(source.eventOf('ev')!.repStock, isNull);
    await db.put(_b1, _doc('b1', 'سموحة', 3));
    expect(left(), 5, reason: 'the base is still missing');
    await db.put(_b, _base());
    expect(left(), 3);
    expect(db.open(_all), isFalse, reason: 'the whole campaign is closed again');
  });

  test('the copy is taken away while the page is open: the numbers stay until the campaign is here', () async {
    await opened();
    await db.put(_b1, null);
    await db.put(_b, null);
    expect(left(), 5);
    await db.put(_all, _wholeDoc(2));
    expect(left(), 2);
  });

  test('a version this app does not know: the whole campaign', () async {
    await db.put(_b, _base(schema: 2));
    await db.put(_all, _wholeDoc());
    expect(left(), 5);
    expect(source.eventOf('ev')!.repStock, isNull);
  });

  test('the branch document is missing: the whole campaign', () async {
    await db.put(_b, _base());
    await db.put(_b1, null);
    await db.put(_all, _wholeDoc());
    expect(left(), 5);
  });

  test('one stock for all branches', () async {
    await db.put(_b, _base(strict: false, stock: const []));
    expect(db.open(_b1), isFalse);
    await db.put('events/ev/rep_view/general', {
      'schemaVersion': 1,
      'rows': [_row('', '', 8)],
    });
    expect(left(), 8);
    expect(left('نيس'), 8);
  });

  test('a campaign that names its branches and has no ids', () async {
    await db.put(_b, _base(fields: _fields(ids: const []), stock: const [('', 'سموحة'), ('', 'نيس')]));
    final own = db.asked.last;
    expect(own, startsWith('events/ev/rep_view/h_'));
    await db.put(own, _doc('', 'سموحة', 6));
    expect(left(), 6);
  });

  test('a whole chain where this branch has no stock row: nothing left, and nothing more to read', () async {
    await db.put(_b, _base(fields: _fields(ids: const [], names: const []), stock: const [('b2', 'نيس')]));
    expect(source.eventOf('ev')!.coversBranch('b1'), isTrue);
    expect(left('b1'), 0);
    expect(db.asked, isNot(contains(_all)));
  });

  test('the stock of another branch is asked for once, and kept fresh', () async {
    await opened();
    var done = false;
    unawaited(source.loadBranches({'ev': 'نيس'}).then((_) => done = true));
    unawaited(source.loadBranches({'ev': 'نيس'}));
    await pumpEventQueue();
    expect(db.asked.where((p) => p == _b2), hasLength(1));
    expect(done, isFalse);
    await db.put(_b2, _doc('b2', 'نيس', 0));
    expect(done, isTrue);
    expect(left('نيس'), 0);
    expect(left(), 5);
    await db.put(_b2, _doc('b2', 'نيس', 7));
    expect(left('نيس'), 7);
  });

  testWidgets('no answer about another branch: the receipt goes on and the server decides', (t) async {
    await t.runAsync(opened);
    var done = false;
    unawaited(source.loadBranches({'ev': 'نيس'}).then((_) => done = true));
    await t.pump(RepCampaignSource.branchWait - const Duration(milliseconds: 100));
    expect(done, isFalse);
    await t.pump(const Duration(milliseconds: 200));
    expect(done, isTrue);
    expect(left('نيس'), isNull);
    source.dispose();
    await t.pump(const Duration(minutes: 2));
  });

  test('a refused read of another branch does not stop the campaign', () async {
    await opened();
    final wait = source.loadBranches({'ev': 'نيس'});
    await db.fail(_b2);
    await wait;
    expect(source.events, hasLength(1));
    expect(left('نيس'), isNull);
  });

  test('a stopped campaign leaves the list and the server is asked again, once', () async {
    var refused = 0;
    source.onRefused = () => refused++;
    await opened();
    await db.fail(_b);
    await db.fail(_b1);
    expect(source.events, isEmpty);
    expect(source.stopped, isTrue);
    expect(source.loading, isFalse);
    expect(refused, 1);
    expect(await source.read('ev'), isNull, reason: 'a game must not use the old copy');
  });

  testWidgets('a campaign that runs again comes back by itself', (t) async {
    await t.runAsync(opened);
    await t.runAsync(() => db.fail(_b));
    expect(source.stopped, isTrue);
    await t.pump(RepCampaignSource.stoppedRetry + const Duration(seconds: 1));
    await t.runAsync(() => db.put(_b, _base()));
    expect(source.events, hasLength(1));
    expect(source.stopped, isFalse);
    source.dispose();
    await t.pump(const Duration(minutes: 2));
  });

  test('a lost read keeps the page, and says nothing is confirmed', () async {
    await opened();
    await db.fail(_b, FirebaseException(plugin: 'cloud_firestore', code: 'unavailable'));
    expect(left(), 5);
    expect(source.confirmed, isFalse);
    expect(source.error, isNull);
  });

  test('no network, and the phone holds the whole campaign of an older version', () async {
    db.saved[_all] = _wholeDoc(3);
    await db.put(_b, null, saved: true);
    expect(left(), 3);
    expect(source.confirmed, isFalse);
  });

  test('no network and nothing saved: an error to retry, not an endless wait', () async {
    await db.put(_b, null, saved: true);
    await db.put(_b1, null, saved: true);
    expect(source.loading, isFalse);
    expect(source.error, isNotNull);
    await opened();
    expect(left(), 5);
    expect(source.error, isNull);
  });

  test('the branch has other campaigns now', () async {
    await opened();
    source.signedIn(_mine, {
      'acme': ['ev2'],
    });
    expect(db.open(_b), isFalse);
    expect(db.open('events/ev2/rep_view/base'), isTrue);
    source.signedIn(_mine, {});
    expect(source.stopped, isTrue);
    expect(source.knows('acme'), isFalse);
  });

  test('another branch or a stopped code closes everything and keeps no old copy', () async {
    await opened();
    source.signedIn((id: 'b2', name: 'نيس'), {
      'acme': ['ev'],
    });
    expect(source.events, isEmpty);
    expect(db.open(_b1), isFalse);
    expect(db.open(_b2), isTrue);
    source.signedOut();
    expect(db.open(_b), isFalse);
    expect(db.open(_b2), isFalse);
    expect(source.knows('acme'), isFalse);
  });

  test('a page that closes late does not close the next page', () async {
    final next = Object();
    source.follow('acme', next);
    source.release(owner);
    expect(db.open(_b), isTrue);
    source.release(next);
    expect(db.open(_b), isFalse);
  });

  test('a window above the page hears the campaign now and after each change', () async {
    await opened();
    final seen = <int?>[];
    final sub = source.watch('ev').listen((e) => seen.add(e.remainingUnitsForBranch('سموحة')));
    await pumpEventQueue();
    await db.put(_b1, _doc('b1', 'سموحة', 4));
    expect(seen, [5, 4]);
    await sub.cancel();
    await db.put(_b1, _doc('b1', 'سموحة', 1));
    expect(seen, [5, 4]);
  });
}
