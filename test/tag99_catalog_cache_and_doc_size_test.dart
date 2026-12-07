import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/services/company_catalog_cache.dart';
import 'package:al_mraay/core/services/company_products_service.dart';
import 'package:al_mraay/core/utils/firestore_doc_size.dart';
import 'package:al_mraay/features/admin/domain/campaign_doc_size.dart';
import 'package:al_mraay/features/admin/presentation/widgets/campaign_size_warning_dialog.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:flutter_test/flutter_test.dart';

// TAG-99 (phase 1A): catalog cache by version with load diagnostics, and the
// Firestore doc-size check behind the campaign-save warning (parity with
// functions/firestore_doc_size.js on test/fixtures/firestore_doc_size_cases.json).

CompanyProductItem _p(String name, String barcode) =>
    CompanyProductItem(id: barcode, companySlug: 'acme', productName: name, barcode: barcode);

void main() {
  group('CompanyCatalogCache', () {
    setUp(CompanyCatalogCache.clearForTest);

    test('same version: catalog is read once, later loads come from the cache', () async {
      var fetches = 0;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => 7,
        fetch: (_) async {
          fetches++;
          return [_p('شامبو', '622')];
        },
      );
      final a = await cache.load('acme');
      final b = await cache.load('acme');
      expect(fetches, 1);
      expect(a.status, 'ok');
      expect(a.fromCache, isFalse);
      expect(b.fromCache, isTrue);
      expect(b.items.single.barcode, '622');
      expect(b.toDiagnostics()['version'], 'acme@7');
    });

    test('version changed: catalog is read again', () async {
      var version = 1;
      var fetches = 0;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => version,
        fetch: (_) async {
          fetches++;
          return [_p('x', '$fetches')];
        },
      );
      await cache.load('acme');
      version = 2;
      final r = await cache.load('acme');
      expect(fetches, 2);
      expect(r.fromCache, isFalse);
      expect(r.items.single.barcode, '2');
    });

    test('Unilever: both slugs make up the key', () async {
      final asked = <String>[];
      final cache = CompanyCatalogCache(
        readVersion: (s) async {
          asked.add(s);
          return s == '512' ? 3 : null;
        },
        fetch: (_) async => [_p('a', '1')],
      );
      final r = await cache.load('Unilever');
      expect(asked, ['512', 'unilever']);
      expect(r.version, '512@3,unilever@0');
      expect(r.slugs, ['512', 'unilever']);
    });

    test('timeout is reported, not swallowed', () async {
      final cache = CompanyCatalogCache(
        readVersion: (_) async => 1,
        fetch: (_) => Completer<List<CompanyProductItem>>().future,
        timeout: const Duration(milliseconds: 20),
      );
      final r = await cache.load('acme');
      expect(r.status, 'timeout');
      expect(r.items, isEmpty);
      expect(r.toDiagnostics()['status'], 'timeout');
    });

    test('error is reported with its message; failures are not cached', () async {
      var fail = true;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => 1,
        fetch: (_) async {
          if (fail) throw StateError('permission-denied');
          return [_p('a', '1')];
        },
      );
      final r = await cache.load('acme');
      expect(r.status, 'error');
      expect(r.toDiagnostics()['error'], contains('permission-denied'));
      fail = false;
      final ok = await cache.load('acme');
      expect(ok.status, 'ok');
      expect(ok.fromCache, isFalse);
    });

    test('meta unreadable: catalog is still read, without caching', () async {
      var fetches = 0;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => throw StateError('offline'),
        fetch: (_) async {
          fetches++;
          return [_p('a', '1')];
        },
      );
      await cache.load('acme');
      final r = await cache.load('acme');
      expect(fetches, 2);
      expect(r.status, 'ok');
      expect(r.version, '');
    });

    test('empty catalog is reported as empty', () async {
      final cache = CompanyCatalogCache(readVersion: (_) async => 1, fetch: (_) async => []);
      expect((await cache.load('acme')).status, 'empty');
    });

    test('an entry older than maxAge is re-read even with the same version', () async {
      var now = DateTime(2026, 11, 30, 10);
      var fetches = 0;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => 1,
        fetch: (_) async {
          fetches++;
          return [_p('a', '1')];
        },
        maxAge: const Duration(minutes: 30),
        now: () => now,
      );
      await cache.load('acme');
      now = now.add(const Duration(minutes: 31));
      await cache.load('acme');
      expect(fetches, 2);
    });
  });

  group('FirestoreDocSize parity', () {
    final fixture = jsonDecode(File('test/fixtures/firestore_doc_size_cases.json').readAsStringSync()) as Map;
    for (final c in (fixture['cases'] as List).cast<Map>()) {
      test(c['name'] as String, () {
        expect(
          FirestoreDocSize.documentBytes(c['path'] as String, Map<String, dynamic>.from(c['data'] as Map)),
          c['bytes'],
        );
      });
    }
    test('limits match the server (800 / 1000 KiB)', () {
      expect(FirestoreDocSize.warnBytes, 800 * 1024);
      expect(FirestoreDocSize.blockBytes, 1000 * 1024);
    });
  });

  group('CampaignDocSize', () {
    Map<String, dynamic> campaign(int names) => {
          'eventName': 'حملة',
          'requiredProducts': <String>[],
          'customPrompt': '',
          'promotionalRules': [
            {
              'id': 'r1',
              'selectedProductNames': List.generate(names, (i) => 'منتج يونيليفر رقم $i بالحجم الكبير'),
            },
          ],
        };

    test('small campaign is ok', () {
      expect(CampaignDocSize.of('e1', campaign(10)).level, CampaignSizeLevel.ok);
    });

    test('warns from 800 KiB and names the copied rule products', () {
      final size = CampaignDocSize.of('e1', campaign(14000));
      expect(size.bytes, greaterThanOrEqualTo(FirestoreDocSize.warnBytes));
      expect(size.bytes, lessThanOrEqualTo(FirestoreDocSize.blockBytes));
      expect(size.level, CampaignSizeLevel.warn);
      expect(size.ruleProductEntries, 14000);
      expect(size.message, contains('14000'));
    });

    test('blocks above 1000 KiB when the save grows the doc', () {
      final size = CampaignDocSize.of('e1', campaign(23000), opened: campaign(10));
      expect(size.level, CampaignSizeLevel.block);
      expect(size.message, contains('لم يتم حفظ أي شيء'));
    });

    test('does not block an over-limit campaign whose save shrinks it', () {
      final size = CampaignDocSize.of('e1', campaign(23000), opened: campaign(24000));
      expect(size.level, CampaignSizeLevel.warn);
    });

    test('large products/prompt go to content/ and do not count on the doc', () {
      final big = campaign(0)..['requiredProducts'] = List.generate(20000, (i) => 'product $i');
      expect(CampaignDocSize.of('e1', big).level, CampaignSizeLevel.ok);
    });
  });

  group('CampaignSizeWarningDialog', () {
    setUp(() => GoogleFonts.config.allowRuntimeFetching = false);

    Future<bool?> pumpAndTap(WidgetTester tester, String label) async {
      bool? result;
      const size = CampaignDocSize(bytes: 900 * 1024, ruleProductEntries: 9993);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => result = await CampaignSizeWarningDialog.show(context, size),
            child: const Text('open'),
          ),
        ),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('حجم الحملة كبير'), findsOneWidget);
      expect(find.textContaining('9993'), findsOneWidget);
      expect(find.text('900 من 1024 كيلوبايت'), findsOneWidget);
      await tester.tap(find.text(label));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('back cancels the save', (tester) async {
      expect(await pumpAndTap(tester, 'رجوع'), isFalse);
    });

    testWidgets('continue goes on with the save', (tester) async {
      expect(await pumpAndTap(tester, 'كمّل الحفظ'), isTrue);
    });
  });
}
