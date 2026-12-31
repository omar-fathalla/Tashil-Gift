import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:al_mraay/core/services/branch_device_copy.dart';
import 'package:al_mraay/core/services/campaign_branch_cache.dart';
import 'package:al_mraay/core/services/server_catalog_summary_cache.dart';
import 'package:al_mraay/core/services/server_receipt_catalog.dart';
import 'package:al_mraay/core/utils/receipt_engine_prep.dart';
import 'package:al_mraay/core/utils/receipt_image_calibrator.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

/// A receipt-like photo: grey blocks from dark to light, then noise so the
/// prepared file is smaller than the photo.
Uint8List photo(int width, int height, {int orientation = 1, int quality = 98}) {
  final image = img.Image(width: width, height: height);
  for (final p in image) {
    final block = 30 + (p.x * 8 ~/ width) * 26;
    final noise = p.y > height ~/ 2 ? (p.x * 7 + p.y * 13) % 40 : 0;
    p.setRgb(block + noise ~/ 2, block + noise ~/ 3, block);
  }
  image.exif.imageIfd.orientation = orientation;
  return img.encodeJpg(image, quality: quality);
}

CalibratedImageResult result(int id) => CalibratedImageResult(
  bytes: Uint8List.fromList([id]),
  originalSize: 1,
  calibratedSize: 1,
  width: 1,
  height: 1,
  duration: Duration.zero,
);

BranchModel branch(String id, [String name = 'فرع']) =>
    BranchModel.fromMap({'branchName': name, 'retailChainId': 'c'}, id);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('photo', () {
    for (final (name, w, h, turn) in [
      ('upright', 1536, 2048, 1),
      ('wide', 2048, 1536, 1),
      ('turned, saved wide', 2048, 1536, 6),
      ('turned, saved upright', 1536, 2048, 8),
      ('very large', 3000, 4000, 1),
      ('small', 600, 800, 1),
    ]) {
      test('$name: same size and tones as the calibrator', () async {
        final raw = photo(w, h, orientation: turn);
        final before = await ReceiptImageCalibrator.calibrateReceiptBytes(raw);
        final now = await prepareReceiptInApp(raw);
        expect((now.width, now.height), (before.width, before.height));
        expect(now.mimeType, 'image/jpeg');
        expect(now.calibratedSize, now.bytes.lengthInBytes);
        final a = img.decodeJpg(before.bytes)!;
        final b = img.decodeJpg(now.bytes)!;
        expect((b.width, b.height), (a.width, a.height));
        var difference = 0.0;
        var points = 0;
        for (var y = 5; y < a.height; y += 37) {
          for (var x = 5; x < a.width; x += 37) {
            difference +=
                (a.getPixel(x, y).luminance - b.getPixel(x, y).luminance).abs();
            points++;
          }
        }
        expect(difference / points, lessThan(6));
      });
    }

    test('the photo itself is kept when the prepared one is bigger', () async {
      final raw = photo(600, 800, quality: 20);
      final before = await ReceiptImageCalibrator.calibrateReceiptBytes(raw);
      final now = await prepareReceiptInApp(raw);
      expect(before.bytes, raw, reason: 'the calibrator does the same');
      expect(now.bytes, same(raw));
      expect(now.mimeType, before.mimeType);
    });

    test('a file the engine cannot open goes to the calibrator', () async {
      final raw = Uint8List.fromList(List.filled(64, 7));
      await expectLater(ui.instantiateImageCodec(raw), throwsA(anything));
      final now = await prepareReceiptInApp(raw);
      expect(now.bytes, raw);
      expect(now.width, 0);
    });

    test('the image prepared early is the one sent', () async {
      final early = result(9);
      final sent = await ReceiptImageCalibrator.reusePreparedOrCalibrate(
        photo(600, 800),
        ready: Future.value(early),
      );
      expect(sent, same(early));
    });

    for (final (name, ready) in <(String, Future<CalibratedImageResult?> Function())>[
      ('failed', () => Future.error(StateError('x'))),
      ('was dropped', () => Future.value()),
    ]) {
      test('early image $name: prepared at the scan', () async {
        final raw = photo(1536, 2048);
        final sent = await ReceiptImageCalibrator.reusePreparedOrCalibrate(
          raw,
          ready: ready(),
        );
        expect((sent.width, sent.height), (1200, 1600));
      });
    }
  });

  group('several photos', () {
    late List<int> started;
    late Map<int, Completer<CalibratedImageResult>> work;
    late ReceiptPrepQueue queue;
    Uint8List raw(int id) => Uint8List.fromList([id]);
    setUp(() {
      started = [];
      work = {};
      queue = ReceiptPrepQueue(
        prepare: (raw) {
          started.add(raw.single);
          return (work[raw.single] = Completer()).future;
        },
      );
    });

    test('one after another, and the scan shares the same work', () async {
      final a = queue.start('a', raw(1));
      final b = queue.start('b', raw(2));
      expect(queue.start('a', raw(1)), same(a));
      await pumpEventQueue();
      expect(started, [1]);
      work[1]!.complete(result(1));
      expect((await a)!.bytes, [1]);
      await pumpEventQueue();
      expect(started, [1, 2]);
      work[2]!.complete(result(2));
      expect((await b)!.bytes, [2]);
    });

    test('a removed photo is never opened, the others are', () async {
      unawaited(queue.start('a', raw(1)));
      final b = queue.start('b', raw(2));
      final c = queue.start('c', raw(3));
      await pumpEventQueue();
      queue.remove('b');
      work[1]!.complete(result(1));
      expect(await b, isNull);
      await pumpEventQueue();
      expect(started, [1, 3]);
      work[3]!.complete(result(3));
      expect((await c)!.bytes, [3]);
    });

    test('a photo replaced on the same path is prepared again', () async {
      final old = queue.start('a', raw(1));
      await pumpEventQueue();
      queue.clear();
      final fresh = queue.start('a', raw(2));
      work[1]!.complete(result(1));
      await old;
      await pumpEventQueue();
      work[2]!.complete(result(2));
      expect((await fresh)!.bytes, [2]);
    });

    test('one failure does not stop the next photo', () async {
      final a = queue.start('a', raw(1));
      final b = queue.start('b', raw(2));
      await pumpEventQueue();
      work[1]!.completeError(StateError('x'));
      expect(await a, isNull);
      await pumpEventQueue();
      work[2]!.complete(result(2));
      expect((await b)!.bytes, [2]);
    });
  });

  group('catalog size', () {
    var clock = DateTime(2026, 12, 30, 9);
    var asked = 0;
    Future<ServerCatalogResult> answer(String status) async {
      asked++;
      return ServerCatalogResult(status: status, count: asked);
    }

    setUp(() {
      ServerCatalogSummaryCache.clear();
      clock = DateTime(2026, 12, 30, 9);
      ServerCatalogSummaryCache.now = () => clock;
      asked = 0;
    });
    tearDown(() => ServerCatalogSummaryCache.now = DateTime.now);

    test('one shared call, kept for 30 minutes per campaign', () async {
      final both = await Future.wait([
        ServerCatalogSummaryCache.load('e1', () => answer('ok')),
        ServerCatalogSummaryCache.load('e1', () => answer('ok')),
      ]);
      expect(both.map((r) => r.count), [1, 1]);
      await ServerCatalogSummaryCache.load('e2', () => answer('ok'));
      expect(asked, 2);
      clock = clock.add(const Duration(minutes: 30));
      await ServerCatalogSummaryCache.load('e1', () => answer('ok'));
      expect(asked, 2);
      clock = clock.add(const Duration(seconds: 1));
      await ServerCatalogSummaryCache.load('e1', () => answer('ok'));
      expect(asked, 3);
    });

    test('a failure is asked again', () async {
      for (final status in ['timeout', 'error']) {
        final r = await ServerCatalogSummaryCache.load('e', () => answer(status));
        expect(r.status, status);
      }
      await expectLater(
        ServerCatalogSummaryCache.load('e', () => throw StateError('x')),
        throwsStateError,
      );
      final r = await ServerCatalogSummaryCache.load('e', () => answer('ok'));
      expect(r.isOk, isTrue);
    });
  });

  group('branches on the phone', () {
    var clock = DateTime(2026, 12, 30, 9);
    late BranchDeviceCopy copy;
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      clock = DateTime(2026, 12, 30, 9);
      copy = BranchDeviceCopy(now: () => clock);
    });
    Future<List<BranchModel>> phone() async => [branch('1', 'قديم'), branch('2')];

    test('used only after a server answer, up to 12 hours', () async {
      expect(await copy.read('k', phone), isNull);
      await copy.answered('k', [branch('1'), branch('2')]);
      expect((await copy.read('k', phone))!.length, 2);
      expect(await copy.read('other campaign', phone), isNull);
      clock = clock.add(const Duration(hours: 12));
      expect(await copy.read('k', phone), isNotNull);
      clock = clock.add(const Duration(minutes: 1));
      expect(await copy.read('k', phone), isNull);
    });

    test('not used when a branch is missing, e.g. added to the chain', () async {
      await copy.answered('k', [branch('1'), branch('2'), branch('3')]);
      expect(await copy.read('k', phone), isNull);
    });

    test('not used when the phone cannot read it', () async {
      await copy.answered('k', [branch('1')]);
      expect(await copy.read('k', () => throw StateError('none')), isNull);
    });

    test('a wrong branch, or leaving the branch, stops its use', () async {
      await copy.answered('k', [branch('1')]);
      await copy.answered('k2', [branch('1')]);
      await copy.distrust('k');
      expect(await copy.read('k', phone), isNull);
      expect(await copy.read('k2', phone), isNotNull);
      await CampaignBranchCache.load('k2', () async => [branch('1')]);
      await copy.forgetAll();
      expect(await copy.read('k2', phone), isNull);
      expect(CampaignBranchCache.peek('k2'), isNull);
    });

    test('an empty answer is not kept', () async {
      await copy.answered('k', []);
      expect(await copy.read('k', () async => []), isNull);
    });
  });
}
