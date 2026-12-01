import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/utils/server_norm.dart';
import 'package:flutter_test/flutter_test.dart';

// TAG-99 (phase 2): serverNorm must give the same product-set name keys as
// the server's norm() (functions/test/tag99_product_set.test.js reads the
// same fixture).
void main() {
  final fixture = jsonDecode(File('test/fixtures/server_norm_cases.json').readAsStringSync()) as Map;
  for (final c in (fixture['cases'] as List).cast<Map>()) {
    test('serverNorm(${jsonEncode(c['input'])})', () {
      expect(serverNorm(c['input']), c['expected']);
    });
  }
  test('null is empty', () => expect(serverNorm(null), ''));
}
