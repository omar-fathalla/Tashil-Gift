// TAG-273: the scan rules also run on the server, compiled to JavaScript. One
// import of Flutter or Firebase anywhere below them breaks that build.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _import = RegExp(r'''^(?:import|export)\s+'([^']+)''', multiLine: true);
const _allowed = {'package:meta/meta.dart', 'dart:async', 'dart:convert', 'dart:math'};

void main() {
  test('nothing below the scan rules imports Flutter or Firebase', () {
    final seen = <String, String>{};
    final queue = ['tool/scan_server/scan_core.dart'];
    final outside = <String>[];
    while (queue.isNotEmpty) {
      final file = queue.removeLast();
      for (final m in _import.allMatches(File(file).readAsStringSync())) {
        final uri = m.group(1)!;
        if (_allowed.contains(uri)) continue;
        final String next;
        if (uri.startsWith('package:al_mraay/')) {
          next = uri.replaceFirst('package:al_mraay/', 'lib/');
        } else if (uri.contains(':')) {
          outside.add('$file imports $uri');
          continue;
        } else {
          next = Uri.parse(file).resolve(uri).path;
        }
        if (seen.containsKey(next)) continue;
        seen[next] = file;
        queue.add(next);
      }
    }
    expect(outside, isEmpty);
    expect(seen.keys, contains('lib/core/scan/promotional_rule_matcher.dart'));
    expect(seen.keys, contains('lib/core/scan/receipt_instructions.dart'));
    expect(seen.keys, contains('lib/core/scan/receipt_reading.dart'));
    expect(seen.keys, contains('lib/core/services/catalog_close_guess.dart'));
  });
}
