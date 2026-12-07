import 'dart:convert';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:http/http.dart' as http;

import 'firebase_emulator_config.dart';
import 'firebase_scope.dart';

/// TAG-90: calls a callable on the functions emulator (loopback only) with a
/// local App Check header, like `_callDecrementOnLoopback` in
/// company_gifts_service.dart. Emulator builds do not activate App Check, so
/// the SDK call to an `enforceAppCheck` callable is refused there and the
/// caller sees "unauthenticated". Only for `kFirebaseEmulator` builds: the
/// deployed functions still require a real App Check token.
///
/// Returns the callable's `result`; throws [FirebaseFunctionsException] with
/// the callable's status on an error.
Future<Object?> callEmulatorCallable(
  String name,
  Map<String, Object?> data,
) async {
  if (!kFirebaseEmulator) {
    throw StateError('callEmulatorCallable is for emulator builds only');
  }
  final host = kFirebaseEmulatorHost;
  if (host != '127.0.0.1' && host != 'localhost' && host != '::1') {
    throw FirebaseFunctionsException(
      code: 'failed-precondition',
      message: 'Emulator host is not loopback.',
    );
  }
  final token = await scopedAuth().currentUser?.getIdToken();
  if (token == null || token.isEmpty) {
    throw FirebaseFunctionsException(
      code: 'unauthenticated',
      message: 'Sign-in is required.',
    );
  }
  final projectId = FirebaseScope.app.options.projectId;
  final res = await http
      .post(
        Uri.parse('http://$host:5001/$projectId/us-central1/$name'),
        headers: {
          'content-type': 'application/json',
          'authorization': 'Bearer $token',
          'x-firebase-appcheck': 'local.emulator.token',
        },
        body: jsonEncode({'data': data}),
      )
      .timeout(const Duration(seconds: 20));
  final decoded = res.body.isEmpty ? null : jsonDecode(res.body);
  if (res.statusCode >= 200 && res.statusCode < 300 && decoded is Map) {
    return decoded['result'];
  }
  final error = decoded is Map ? decoded['error'] : null;
  throw FirebaseFunctionsException(
    code:
        (error is Map ? error['status'] : null)
            ?.toString()
            .toLowerCase()
            .replaceAll('_', '-') ??
        'unknown',
    message: (error is Map ? error['message'] : null)?.toString() ?? res.body,
  );
}
