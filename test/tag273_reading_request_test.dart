import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-273: the server reads a photo with the app's own request. After a change
/// to the fast reading: UPDATE_READING_REQUEST=1 flutter test test/tag273_reading_request_test.dart
void main() {
  test('functions/scan/reading_request.json is the app\'s fast reading', () {
    final file = File('functions/scan/reading_request.json');
    final now = '${const JsonEncoder.withIndent(' ').convert(AiReceiptService.readingRequest())}\n';
    if (Platform.environment['UPDATE_READING_REQUEST'] == '1') file.writeAsStringSync(now);
    expect(file.readAsStringSync(), now);
  });
}
