// TAG-244: a rep link from WhatsApp opens in the app: one rep page, no lost
// receipt, and nothing replaced while a receipt is saved or a gift claimed.
import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:al_mraay/core/config/app_env.dart';
import 'package:al_mraay/core/services/anonymous_session_policy.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_links.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry_store.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_home_page.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_start_screen.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _site = 'https://tashil-gift-dev.web.app';
final _question = find.text('تفتح اللينك الجديد؟');

/// Stands in for the rep screen.
class _Page extends StatefulWidget {
  const _Page(this.entry, this.host, {super.key});
  final RepEntry entry;
  final RepAppHost host;
  @override
  State<_Page> createState() => _PageState();
}

bool _started = false, _saving = false;

class _PageState extends State<_Page> {
  @override
  void initState() {
    super.initState();
    widget.host.activity!.attach(
      this,
      started: () => _started,
      saving: () => _saving,
    );
  }

  @override
  void dispose() {
    widget.host.activity!.detach(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(body: Text('${widget.entry}'));
}

Finder _page(String slug, [String event = '']) =>
    find.text('${RepEntry(slug: slug, eventId: event)}', skipOffstage: false);

void main() {
  late RepAppLinks links;

  Future<void> open(
    WidgetTester t, {
    String route = '/',
    String? saved = 'acme',
  }) async {
    SharedPreferences.setMockInitialValues({
      if (saved != null) RepEntryStore.key: jsonEncode({'slug': saved}),
    });
    _started = _saving = false;
    t.binding.platformDispatcher.defaultRouteNameTestValue = route;
    links = RepAppLinks(env: AppEnvironment.dev)..start();
    addTearDown(() {
      t.binding.removeObserver(links);
      t.binding.platformDispatcher.clearDefaultRouteNameTestValue();
    });
    await t.pumpWidget(
      ProviderScope(
        overrides: [repAppLinksProvider.overrideWithValue(links)],
        child: RepApp(
          home: RepHomePage(
            allowLink: true,
            repScreen: (e, h) => _Page(e, h, key: ValueKey(e)),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  /// What Android sends when a link is tapped and the app is open.
  Future<void> tapLink(WidgetTester t, String link) async {
    await t.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        MethodCall('pushRouteInformation', {'location': link, 'state': null}),
      ),
      (_) {},
    );
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
  }

  testWidgets('closed app: the link wins over the saved company', (t) async {
    for (final (route, slug, event) in [
      ('$_site/c/other', 'other', ''),
      ('/c/other', 'other', ''),
      ('$_site/C/Other', 'other', ''),
      ('$_site/submit?company=other', 'other', ''),
      ('$_site/e/Ev9', '', 'Ev9'),
    ]) {
      await open(t, route: route);
      expect(_page(slug, event), findsOneWidget, reason: route);
      expect(find.byType(_Page, skipOffstage: false), findsOneWidget);
      expect(links.waiting.value, isNull);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
      t.binding.removeObserver(links);
    }
  });

  testWidgets('first install: the link opens without the start page', (
    t,
  ) async {
    await open(t, route: '$_site/c/other', saved: null);
    expect(_page('other'), findsOneWidget);
    expect(find.byType(RepStartScreen), findsNothing);
  });

  testWidgets('a link that is not for reps changes nothing', (t) async {
    await open(t, route: '$_site/portal/acme');
    expect(_page('acme'), findsOneWidget);
    await tapLink(t, '$_site/ops/other');
    await tapLink(t, 'https://tashil-gift.web.app/c/other');
    expect(_page('acme'), findsOneWidget);
    expect(find.byType(_Page, skipOffstage: false), findsOneWidget);
  });

  testWidgets('open app, nothing started: switches at once', (t) async {
    await open(t);
    await tapLink(t, '$_site/c/other');
    expect(_question, findsNothing);
    expect(_page('other'), findsOneWidget);
    expect(find.byType(_Page, skipOffstage: false), findsOneWidget);
    // The page that opened is the one asked next.
    _started = true;
    await tapLink(t, '$_site/c/acme');
    expect(_question, findsOneWidget);
  });

  testWidgets('the same company again: no question, same page', (t) async {
    await open(t);
    _started = true;
    final before = t.state(find.byType(_Page));
    await tapLink(t, '$_site/c/ACME');
    expect(_question, findsNothing);
    expect(t.state(find.byType(_Page)), same(before));
  });

  testWidgets('a started receipt asks; no keeps it, yes opens', (t) async {
    await open(t);
    _started = true;
    final before = t.state(find.byType(_Page));
    await tapLink(t, '$_site/c/acme?event=Ev2');
    expect(_question, findsOneWidget);
    await t.tap(find.text('كمّل الفاتورة'));
    await t.pumpAndSettle();
    expect(t.state(find.byType(_Page)), same(before));
    expect(links.waiting.value, isNull);

    await tapLink(t, '$_site/c/acme?event=Ev2');
    await t.tap(find.text('افتح اللينك'));
    await t.pumpAndSettle();
    expect(_page('acme', 'Ev2'), findsOneWidget);
  });

  testWidgets('during the save the link waits, then asks', (t) async {
    await open(t);
    _started = _saving = true;
    await tapLink(t, '$_site/c/other');
    await t.pump(const Duration(seconds: 5));
    expect(_question, findsNothing);
    expect(_page('acme'), findsOneWidget);
    _saving = false;
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 400));
    expect(_question, findsOneWidget);
  });

  testWidgets('a save that starts under the question is not cut', (t) async {
    await open(t);
    _started = true;
    await tapLink(t, '$_site/c/other');
    _saving = true;
    await t.tap(find.text('افتح اللينك'));
    await t.pump();
    await t.pump(const Duration(seconds: 2));
    expect(_page('acme'), findsOneWidget);
    _started = _saving = false;
    await t.pump(const Duration(seconds: 1));
    await t.pumpAndSettle();
    expect(_page('other'), findsOneWidget);
  });

  testWidgets('a game over the page asks, waits for a claim, and closes', (
    t,
  ) async {
    await open(t);
    unawaited(
      Navigator.of(t.element(find.byType(_Page))).push(
        MaterialPageRoute<void>(builder: (_) => const Text('game')),
      ),
    );
    await t.pumpAndSettle();
    _saving = true; // The scan's run is still open under the game.
    final claim = Completer<void>();
    unawaited(CompanyGiftsService.trackClaim(() => claim.future));
    await tapLink(t, '$_site/c/other');
    await t.pump(const Duration(seconds: 3));
    expect(_question, findsNothing);
    claim.complete();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(milliseconds: 400));
    expect(_question, findsOneWidget);
    await t.tap(find.text('افتح اللينك'));
    await t.pumpAndSettle();
    expect(find.text('game'), findsNothing);
    expect(_page('other'), findsOneWidget);
  });

  testWidgets('a second link during the question replaces the first', (
    t,
  ) async {
    await open(t);
    _started = true;
    await tapLink(t, '$_site/c/one');
    await tapLink(t, '$_site/c/two');
    expect(_question, findsOneWidget);
    await t.tap(find.text('افتح اللينك'));
    await t.pumpAndSettle();
    expect(_question, findsOneWidget, reason: 'asks about the new one');
    await t.tap(find.text('افتح اللينك'));
    await t.pumpAndSettle();
    expect(_page('two'), findsOneWidget);
  });

  test('the dev manifest takes the rep paths and no others', () {
    String read(String p) => File('android/app/$p').readAsStringSync();
    final dev = read('src/dev/AndroidManifest.xml');
    final paths = [
      for (final m in RegExp(r'android:path(Prefix)?="([^"]+)"').allMatches(dev))
        m[2]!,
    ];
    expect(paths, contains('/C/'));
    expect(
      {for (final p in paths) p.split('/')[1].toLowerCase()},
      kRepLinkRoots,
    );
    // "/c" as a prefix would take /company/, a portal.
    expect(
      RegExp(r'pathPrefix="([^"]+)"').allMatches(dev).map((m) => m[1]),
      everyElement(endsWith('/')),
    );
    expect(read('src/main/AndroidManifest.xml'), isNot(contains('autoVerify')));
    expect(Directory('android/app/src/prod').existsSync(), isFalse);
    final host = RegExp(
      r'appLinkHost"\] = "([^"]+)"',
    ).allMatches(read('build.gradle.kts'));
    expect(host.map((m) => m[1]), ['tashil-gift-dev.web.app']);
  });
}
