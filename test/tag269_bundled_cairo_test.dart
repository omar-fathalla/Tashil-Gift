// TAG-269: the rep app carries every Cairo weight its screens draw with, and
// the web does not carry the files.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _dir = 'assets/fonts/cairo_static';
const _files = {
  400: 'Cairo-Regular.ttf',
  500: 'Cairo-Medium.ttf',
  600: 'Cairo-SemiBold.ttf',
  700: 'Cairo-Bold.ttf',
  800: 'Cairo-ExtraBold.ttf',
  900: 'Cairo-Black.ttf',
};

/// Every Dart file lib/main_rep.dart reaches.
Set<String> _reached() {
  final seen = <String>{};
  final todo = ['lib/main_rep.dart'];
  final import = RegExp(
    r"^(?:import|export|part)\s+'([^']+)'|if \(dart\.library\.[\w.]+\)\s*'([^']+)'",
    multiLine: true,
  );
  while (todo.isNotEmpty) {
    final path = todo.removeLast();
    if (!seen.add(path)) continue;
    for (final m in import.allMatches(File(path).readAsStringSync())) {
      final uri = m[1] ?? m[2]!;
      if (uri.startsWith('dart:')) continue;
      final next = uri.startsWith('package:al_mraay/')
          ? 'lib/${uri.substring('package:al_mraay/'.length)}'
          : uri.startsWith('package:')
          ? null
          : Uri.parse(path).resolve(uri).path;
      if (next != null && File(next).existsSync()) todo.add(next);
    }
  }
  return seen;
}

void main() {
  final code = {for (final f in _reached()) f: File(f).readAsStringSync()};

  test('every weight the app uses has a font file', () {
    final used = <int>{400, 700};
    for (final s in code.values) {
      used.addAll(RegExp(r'FontWeight\.w(\d)00').allMatches(s).map((m) => int.parse(m[1]!) * 100));
    }
    expect(_files.keys.toSet().containsAll(used), isTrue, reason: '$used');
    for (final name in _files.values) {
      final bytes = File('$_dir/$name').readAsBytesSync();
      expect(bytes.take(4), [0, 1, 0, 0], reason: name);
    }
    expect(File('$_dir/OFL.txt').existsSync(), isTrue);
  });

  test('the app asks google_fonts for Cairo only', () {
    final other = <String>[
      for (final e in code.entries)
        for (final m in RegExp(r'GoogleFonts\.(\w+)').allMatches(e.value))
          if (!const {'cairo', 'cairoTextTheme', 'config', 'pendingFonts'}.contains(m[1])) '${m[1]} ${e.key}',
    ];
    // Neither is drawn in the app: its logo is a picture (AppLogoScope), and
    // the receipt number is Cairo under RepAppScope.
    expect(other, unorderedEquals([
      'inter lib/core/widgets/tashil_gift_logo.dart',
      'robotoMono lib/features/client_portal/presentation/widgets/unified_multi_campaign_claim_screen.dart',
    ]));
  });

  test('downloads are off in the app, and only the Android flavors carry the files', () {
    expect(code['lib/main_rep.dart'], contains('allowRuntimeFetching = false'));
    expect(File('lib/main.dart').readAsStringSync(), isNot(contains('allowRuntimeFetching')));
    expect(
      File('pubspec.yaml').readAsStringSync(),
      contains('    - path: $_dir/\n      flavors:\n        - dev\n        - prod\n'),
    );
  });
}
