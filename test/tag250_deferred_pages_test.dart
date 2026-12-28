import 'dart:async';
import 'dart:io';

import 'package:al_mraay/core/deferred/deferred_page.dart';
import 'package:al_mraay/core/deferred/deferred_part.dart';
import 'package:al_mraay/core/deferred/entry_preload.dart';
import 'package:al_mraay/core/utils/browser_online.dart';
import 'package:al_mraay/core/utils/page_session_storage.dart';
import 'package:al_mraay/features/admin/presentation/admin_dashboard_page.dart';
import 'package:al_mraay/features/company_portal/presentation/company_portal_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Storage extends PageSessionStorage {
  _Storage({this.refuses = false});
  final bool refuses;
  final Map<String, String> values = {};
  @override
  String? read(String key) => values[key];
  @override
  void write(String key, String value) {
    if (!refuses) values[key] = value;
  }
}

/// Files under lib/ that end up in main.dart.js: everything main.dart reaches
/// without crossing a `deferred as` import. Value: the file that imports it.
Map<String, String?> _mainBundleFiles() {
  final directive = RegExp(
    r'''^(?:import|export|part)\s+['"]([^'"]+)['"]([^;]*);''',
    multiLine: true,
  );
  final conditional = RegExp(r'''if\s*\([^)]*\)\s*['"]([^'"]+)['"]''');
  final found = <String, String?>{'lib/main.dart': null};
  final queue = ['lib/main.dart'];
  while (queue.isNotEmpty) {
    final file = queue.removeLast();
    for (final m in directive.allMatches(File(file).readAsStringSync())) {
      if (m[2]!.contains(RegExp(r'\bdeferred\s+as\b'))) continue;
      final uris = [m[1]!, ...conditional.allMatches(m[2]!).map((c) => c[1]!)];
      for (final uri in uris) {
        final String path;
        if (uri.startsWith('package:al_mraay/')) {
          path = 'lib/${uri.substring('package:al_mraay/'.length)}';
        } else if (uri.contains(':')) {
          continue;
        } else {
          // Like Dart, an extra `../` stops at lib/.
          final base = Uri.parse(file.substring('lib'.length));
          path = 'lib${base.resolve(uri).path}';
        }
        if (found.containsKey(path)) continue;
        found[path] = file;
        queue.add(path);
      }
    }
  }
  return found;
}

void main() {
  tearDown(() => browserOnline.value = true);

  test('main.dart.js does not contain the admin or portal screens', () {
    final files = _mainBundleFiles();
    // The walk itself works: it reaches the rep page and its dialogs.
    expect(
      files.keys,
      contains(
        'lib/features/client_portal/presentation/client_receipt_upload_screen.dart',
      ),
    );
    // Small files the rep page is meant to share.
    const shared = {
      'lib/features/admin/presentation/admin_dashboard_page.dart',
      'lib/features/company_portal/presentation/company_portal_page.dart',
      'lib/features/company_portal/presentation/widgets/portal_branch_scope.dart',
    };
    final leaked = {
      for (final e in files.entries)
        if (!shared.contains(e.key) &&
            (e.key.startsWith('lib/features/admin/presentation/') ||
                e.key.startsWith('lib/features/company_portal/presentation/')))
          e.key: e.value,
    };
    expect(
      leaked,
      isEmpty,
      reason: 'A normal import (file: imported by) puts these screens back in '
          'the rep download. Import the *_page.dart wrapper instead.',
    );
  });

  test('only admin and portal links download another part', () {
    for (final rep in [
      '/c/2027', '/C/2027', '/client/x', '/promoter/x', '/submit?company=x',
      '/event/e1', '/e/e1', '/#/c/2027', //
    ]) {
      expect(entryPartFor(Uri.parse(rep)), isNull, reason: rep);
    }
    for (final portal in [
      '/portal/x', '/p/x', '/brand/x', '/company/x', '/ops/x', '/agency/x',
      '/operations/x', '/ep/e1', '/event-portal/e1', '/#/ops/x', //
    ]) {
      expect(entryPartFor(Uri.parse(portal)), companyPortalPart, reason: portal);
    }
    for (final admin in ['/', '/admin', '/login', '/anything']) {
      expect(entryPartFor(Uri.parse(admin)), adminDashboardPart, reason: admin);
    }
  });

  group('DeferredPart', () {
    test('callers share one download, a failed one can start again', () async {
      var calls = 0;
      var works = false;
      final part = DeferredPart('t', () async {
        calls++;
        if (!works) throw StateError('no file');
      }, storage: _Storage());

      final first = part.load();
      expect(identical(first, part.load()), isTrue);
      await expectLater(first, throwsStateError);
      expect(calls, 1);
      expect(part.isLoaded, isFalse);

      works = true;
      await part.load();
      await part.load();
      expect(calls, 2);
      expect(part.isLoaded, isTrue);
    });

    test('reloads by itself once until a load succeeds', () async {
      var reloads = 0;
      final storage = _Storage();
      DeferredPart open() => DeferredPart('t', () async {},
          storage: storage, siteAnswers: () async => true, reload: () => reloads++);

      expect(await open().reloadForNewBuild(automatic: true), isTrue);
      expect(await open().reloadForNewBuild(automatic: true), isFalse);
      expect(reloads, 1);
      // The button is the user's own choice, so it may reload again.
      expect(await open().reloadForNewBuild(automatic: false), isTrue);
      expect(reloads, 2);

      await open().load();
      expect(await open().reloadForNewBuild(automatic: true), isTrue);
      expect(reloads, 3);
    });

    test('never reloads without a network, or when no flag can be kept',
        () async {
      var reloads = 0;
      DeferredPart open({bool answers = true, bool refuses = false}) =>
          DeferredPart('t', () async {},
              storage: _Storage(refuses: refuses),
              siteAnswers: () async => answers,
              reload: () => reloads++);

      expect(await open(answers: false).reloadForNewBuild(automatic: true), isFalse);
      expect(await open(refuses: true).reloadForNewBuild(automatic: true), isFalse);
      browserOnline.value = false;
      expect(await open().reloadForNewBuild(automatic: false), isFalse);
      expect(reloads, 0);
    });
  });

  group('DeferredPage', () {
    Future<void> pump(WidgetTester tester, DeferredPart part) =>
        tester.pumpWidget(ProviderScope(
          child: MaterialApp(
            home: DeferredPage(part: part, builder: (_) => const Text('opened')),
          ),
        ));

    testWidgets('waits, says it is slow, then opens', (tester) async {
      final download = Completer<void>();
      await pump(tester,
          DeferredPart('t', () => download.future, storage: _Storage()));
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(Text), findsNothing);

      await tester.pump(DeferredPage.slowAfter);
      expect(find.textContaining('وقت أطول'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);

      download.complete();
      await tester.pump();
      await tester.pump();
      expect(find.text('opened'), findsOneWidget);
    });

    testWidgets('a failure without a network shows a retry that works',
        (tester) async {
      var works = false;
      var reloads = 0;
      final part = DeferredPart('t', () async {
        if (!works) throw StateError('no file');
      },
          storage: _Storage(),
          siteAnswers: () async => false,
          reload: () => reloads++);
      await pump(tester, part);
      await tester.pumpAndSettle();
      expect(find.textContaining('ما كملتش تحميل'), findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);

      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.byType(FilledButton), findsOneWidget);

      works = true;
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(find.text('opened'), findsOneWidget);
      expect(reloads, 0);
    });

    testWidgets('after a release: one reload, then the message', (tester) async {
      var reloads = 0;
      final storage = _Storage();
      DeferredPart gone() => DeferredPart('t', () async => throw StateError('no file'),
          storage: storage, siteAnswers: () async => true, reload: () => reloads++);

      await pump(tester, gone());
      await tester.pump();
      await tester.pump();
      expect(reloads, 1);
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
      expect(find.byType(FilledButton), findsNothing);

      // The same tab after that reload.
      await tester.pumpWidget(const SizedBox());
      await pump(tester, gone());
      await tester.pumpAndSettle();
      expect(reloads, 1);
      expect(find.byType(FilledButton), findsOneWidget);
    });
  });
}
