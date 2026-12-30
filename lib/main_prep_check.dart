// TAG-301, dev phone check only (this branch never goes to dev): reads each
// photo in the app's files folder `prep_check/` twice, prepared by the
// calibrator and by the engine, and compares what was read. Nothing is saved.
//
//   flutter build apk --profile --flavor dev -t lib/main_prep_check.dart \
//       --dart-define=APP_ENV=dev --target-platform android-arm64
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import 'core/config/app_env.dart';
import 'core/services/ai_receipt_service.dart';
import 'core/services/firebase_scope.dart';
import 'core/services/rep_app_session.dart';
import 'core/services/rep_firebase_start.dart';
import 'core/utils/receipt_engine_prep.dart';
import 'core/utils/receipt_image_calibrator.dart';

const _tag = '[PrepCheck]';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (!kIsDevEnv) throw StateError('dev only');
  final progress = ValueNotifier('starting');
  runApp(
    MaterialApp(
      home: Scaffold(
        body: Center(
          child: ValueListenableBuilder(
            valueListenable: progress,
            builder: (_, text, _) => Text(text),
          ),
        ),
      ),
    ),
  );
  await startRepFirebase();
  await startRepAppSession(scopedAuth());
  final ai = ProviderContainer().read(aiReceiptServiceProvider);
  final folder = Directory(
    '${(await getApplicationSupportDirectory()).path}/prep_check',
  );
  debugPrint('$_tag folder ${folder.path}');
  if (!folder.existsSync()) {
    progress.value = 'no photos';
    return;
  }
  final files = folder.listSync().whereType<File>().toList()
    ..sort((a, b) => a.path.compareTo(b.path));
  var same = 0;
  var failed = 0;
  for (final (i, file) in files.indexed) {
    final name = file.uri.pathSegments.last;
    try {
      final raw = await file.readAsBytes();
      final old = await ReceiptImageCalibrator.calibrateReceiptBytes(raw);
      final now = await prepareReceiptInApp(raw);
      debugPrint(
        '$_tag $name old ${old.duration.inMilliseconds} ms '
        '${old.width}x${old.height} ${old.calibratedSize}, '
        'new ${now.duration.inMilliseconds} ms '
        '${now.width}x${now.height} ${now.calibratedSize}',
      );
      final a = await _read(ai, old);
      final b = await _read(ai, now);
      if (a == b) {
        same++;
        debugPrint('$_tag $name SAME ${a.split('\n').length - 1} lines');
      } else {
        // The reading itself may change from one time to the next.
        final again = await _read(ai, old);
        debugPrint(
          '$_tag $name DIFFERENT (old photo read again: '
          '${again == a ? 'same as old' : again == b ? 'same as new' : 'a third answer'})'
          '\nOLD\n$a\nNEW\n$b',
        );
      }
    } catch (e) {
      failed++;
      debugPrint('$_tag $name FAILED $e');
    }
    progress.value = '${i + 1}/${files.length}, same $same, failed $failed';
    // The reading limit is 20 a minute.
    await Future<void>.delayed(const Duration(seconds: 6));
  }
  debugPrint('$_tag DONE same $same of ${files.length}, failed $failed');
}

Future<String> _read(AiReceiptService ai, CalibratedImageResult photo) async {
  final r = await ai.analyzeReceiptImage(
    photo.bytes,
    photo.mimeType,
    targetCompany: 'devco-choco',
    minimumSpend: 0,
    forceRefresh: true,
  );
  return [
    'number ${r.receiptNumber} date ${r.receiptDate} total ${r.targetCompanyTotal}',
    for (final p in r.extractedProducts)
      '${p.name} | ${p.barcode} | ${p.quantity} x ${p.price}',
  ].join('\n');
}
