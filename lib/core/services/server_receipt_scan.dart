import 'dart:async';
import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/foundation.dart';

import '../scan/receipt_lines.dart';
import '../scan/receipt_scan_flow.dart';
import '../utils/screen_wake_lock.dart';
import 'ai_receipt_service.dart';
import 'firebase_scope.dart';
import 'receipt_scan_scope.dart';

/// One receipt as the server read and judged it.
class ServerScanAnswer {
  final ScanFlowAnswer scan;

  /// The server's own copy of this reading (`receipt_scans/{id}`), which the
  /// claim counts from. Saved on the receipt as `server_scan_id`.
  final String scanId;
  final Map<String, dynamic> catalogLoad;
  final bool catalogFailed;
  final Map<String, dynamic> branchLoad;
  final int readingNames;

  /// Campaign id to the set members the server used, as
  /// `resolveReceiptProductSets` answers them.
  final Map<String, Object?> members;

  const ServerScanAnswer({
    required this.scan,
    required this.scanId,
    this.catalogLoad = const {},
    this.catalogFailed = false,
    this.branchLoad = const {},
    this.readingNames = 0,
    this.members = const {},
  });

  factory ServerScanAnswer.fromMap(Map<String, dynamic> m) {
    Map<String, dynamic> map(String key) => Map<String, dynamic>.from((m[key] as Map?) ?? const {});
    return ServerScanAnswer(
      scan: ScanFlowAnswer(
        AiReceiptAnalysisResult.exact(map('result')),
        map('price_check'),
        map('second_read'),
      ),
      scanId: '${m['scanId']}',
      catalogLoad: map('catalog_load'),
      catalogFailed: m['catalog_failed'] == true,
      branchLoad: map('branch_load'),
      readingNames: (m['reading_names'] as num?)?.toInt() ?? 0,
      members: map('members'),
    );
  }
}

/// `scanReceipt` with a wait limit.
typedef ServerScanCaller = Future<Map<String, dynamic>> Function(
  Map<String, dynamic> data,
  Duration timeout,
);

/// TAG-273: the whole scan in one call. The server decides per campaign and
/// branch whether it is on (system_settings/scan_server); when it is off, or
/// does not answer, the phone scans as before.
class ServerReceiptScan {
  ServerReceiptScan({required ServerScanCaller call}) : _call = call;

  factory ServerReceiptScan.firebase() => ServerReceiptScan(
        call: (data, timeout) async {
          final res = await scopedFunctions()
              .httpsCallable('scanReceipt', options: HttpsCallableOptions(timeout: timeout))
              .call<dynamic>(data);
          // Nested maps come back untyped.
          return Map<String, dynamic>.from(jsonDecode(jsonEncode(res.data)) as Map);
        },
      );

  final ServerScanCaller _call;

  static const Duration statusTimeout = Duration(seconds: 10);

  /// How long a scan waits for [isOn] when the page has not heard yet.
  static const Duration statusWait = Duration(seconds: 2);
  static const Duration statusFresh = Duration(minutes: 5);

  /// Over the function's own worst case (functions/scan_receipt.js).
  static const Duration timeout = Duration(seconds: 90);

  /// After this long a failed scan is not started again on the phone.
  static const Duration tooLateForPhone = Duration(seconds: 40);

  String _askedFor = '';
  DateTime _askedAt = DateTime(0);
  Future<bool>? _asked;

  /// Asked when the page opens, so a scan does not wait for it. [branchId] is
  /// the rep's own branch, for the rollout list only.
  Future<bool> isOn(List<String> eventIds, {String branchId = ''}) {
    final key = '${eventIds.join(',')}|$branchId';
    final fresh = DateTime.now().difference(_askedAt) < statusFresh;
    if (_asked != null && key == _askedFor && fresh) return _asked!;
    _askedFor = key;
    _askedAt = DateTime.now();
    return _asked = _status(eventIds, branchId);
  }

  Future<bool> _status(List<String> eventIds, String branchId) async {
    try {
      final res = await _call(
        {'mode': 'status', 'eventIds': eventIds, 'branchId': branchId},
        statusTimeout,
      );
      return res['on'] == true;
    } catch (_) {
      _asked = null;
      return false;
    }
  }

  /// Null when the phone should scan by itself. Throws only the usual
  /// "took too long".
  Future<ServerScanAnswer?> scan({
    required List<String> eventIds,
    required String primaryId,
    required bool isMulti,
    required Future<List<(String, Uint8List)>> Function() photos,
    String branchId = '',
  }) async {
    final on = await isOn(eventIds, branchId: branchId).timeout(statusWait, onTimeout: () => false);
    if (!on) return null;
    final data = {
      'mode': 'scan',
      'tier': 'receipt_fast',
      'scanId': ReceiptScanScope.current?.scanId ?? ReceiptScanScope.newScanId(),
      'eventIds': eventIds,
      'primaryId': primaryId,
      'isMulti': isMulti,
      'branchId': branchId,
      'images': [
        for (final (mime, bytes) in await photos()) {'mimeType': mime, 'data': base64Encode(bytes)},
      ],
    };
    final watch = Stopwatch()..start();
    TimeoutException tooLong() =>
        TimeoutException(AiReceiptService.stage2TimeoutMessage, timeout);
    PageVisibility.ensureListening();
    for (var attempt = 1; ; attempt++) {
      try {
        final res = await PageVisibility.visibleTimeout(
          _call(data, timeout + const Duration(seconds: 10)),
          timeout,
          onTimeout: () => throw tooLong(),
        );
        if (res['on'] != true) {
          _asked = Future.value(false);
          return null;
        }
        return ServerScanAnswer.fromMap(res);
      } on TimeoutException {
        rethrow;
      } catch (e) {
        final code = e is FirebaseFunctionsException ? e.code : 'internal';
        debugPrint('scanReceipt failed ($code), attempt $attempt');
        // The same scanId: the server answers with what it already read.
        if (attempt == 1 && kScanResumableErrorCodes.contains(code)) {
          await PageVisibility.untilVisible();
          continue;
        }
        if (watch.elapsed >= tooLateForPhone) throw tooLong();
        return null;
      }
    }
  }
}
