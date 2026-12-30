import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// TAG-336: a message (SnackBar) without its own background sits on
/// `inverseSurface`, so its text and icon must be `onInverseSurface` (or take
/// the default). A container colour there is dark on dark.
void main() {
  test('admin messages without a background use the message colours', () {
    final files = [
      for (final dir in ['lib/features/admin', 'lib/features/company_portal'])
        ...Directory(dir).listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart')),
    ];
    final wrong = <String>[];
    var seen = 0;
    for (final file in files) {
      final source = file.readAsStringSync();
      for (final m in RegExp(r'(?<![\w.])SnackBar\(').allMatches(source)) {
        seen++;
        var depth = 0;
        var end = m.end - 1;
        do {
          if (source[end] == '(') depth++;
          if (source[end] == ')') depth--;
          end++;
        } while (depth > 0);
        final body = source.substring(m.start, end);
        if (body.contains('backgroundColor:')) continue;
        if (RegExp(r'\.on(Primary|Secondary|Tertiary|Error|Surface)(Container|Variant)?\b').hasMatch(body)) {
          wrong.add('${file.path}:${'\n'.allMatches(source.substring(0, m.start)).length + 1}');
        }
      }
    }
    expect(seen, greaterThan(20));
    expect(wrong, isEmpty);
  });
}
