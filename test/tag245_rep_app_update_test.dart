// TAG-245: an old version of the rep app stops, never in the middle of a receipt.
import 'dart:async';

import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/update/app_update_checker.dart' show BuildId;
import 'package:al_mraay/features/client_portal/domain/rep_access.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_host.dart';
import 'package:al_mraay/features/client_portal/domain/rep_app_update.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry_store.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_home_page.dart';
import 'package:al_mraay/features/client_portal/presentation/rep_update_screen.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _running = BuildId(2, 0, 260, 320);

/// The settings document, and the network.
class _Server {
  _Server([this.data]);
  Map<String, dynamic>? data;
  bool offline = false;
  int reads = 0;

  /// Null: at once.
  Future<void>? answer;

  Future<Map<String, dynamic>?> read() async {
    reads++;
    await answer;
    if (offline) throw TimeoutException('no network');
    return data;
  }
}

/// Registers and leaves like the real rep page.
class _Rep extends StatefulWidget {
  const _Rep(this.host, this.idle);
  final RepAppHost host;
  final bool Function()? idle;
  @override
  State<_Rep> createState() => _RepState();
}

class _RepState extends State<_Rep> {
  @override
  void initState() {
    super.initState();
    widget.host.page!.attach(
      this,
      () => mounted && (widget.idle?.call() ?? true),
    );
  }

  @override
  void dispose() {
    widget.host.page!.detach(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('rep page'));
}

final _button = find.byKey(const ValueKey(E2eIds.repUpdate));
final _rep = find.text('rep page');

Future<void> _settle(WidgetTester t, [int tenths = 12]) async {
  for (var i = 0; i < tenths; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> _open(
  WidgetTester t,
  RepAppUpdate update, {
  bool Function()? idle,
  String language = 'ar',
  Future<Object?> Function()? status,
}) async {
  t.view.physicalSize = const Size(360, 780);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final auth = MockFirebaseAuth(
    signedIn: true,
    mockUser: MockUser(isAnonymous: true, uid: 'rep-anon'),
  );
  await t.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        firebaseAuthProvider.overrideWithValue(auth),
        if (status != null)
          repAccessServiceProvider.overrideWithValue(
            RepAccessService(auth, call: (_, _) => status()),
          ),
        repAppUpdateProvider.overrideWithValue(update),
        localeProvider.overrideWith((ref) => Locale(language, '')),
      ],
      child: RepApp(
        home: RepHomePage(
          allowLink: true,
          repScreen: (RepEntry entry, RepAppHost host) {
            return _Rep(host, idle);
          },
        ),
      ),
    ),
  );
  await _settle(t);
}

Future<void> _comeBack(WidgetTester t) async {
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
  t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  await _settle(t);
}

void main() {
  setUp(
    () => SharedPreferences.setMockInitialValues({
      'rep_app_entry_v1': '{"slug":"acme","eventId":""}',
    }),
  );

  group('which versions stop', () {
    Future<RepAppUpdate> asked(Map<String, dynamic>? data) async {
      final update = RepAppUpdate(read: _Server(data).read, running: _running);
      await update.check();
      return update;
    }

    test('older than the minimum stops; the same or newer goes on', () async {
      expect((await asked({'minVersion': '2.0.260+321'})).required, isTrue);
      expect((await asked({'minVersion': '2.0.261+1'})).required, isTrue);
      expect((await asked({'minVersion': '2.0.260+320'})).required, isFalse);
      expect((await asked({'minVersion': '2.0.99+900'})).required, isFalse);
    });

    test('missing or unreadable settings stop nobody', () async {
      for (final data in [
        null,
        <String, dynamic>{},
        {'offlineQueueEnabled': true},
        {'minVersion': 'soon'},
        {'minVersion': 9},
        {'minVersion': null, 'latestVersion': ''},
      ]) {
        final update = await asked(data);
        expect(update.required, isFalse, reason: '$data');
        expect(update.offer, isNull, reason: '$data');
      }
    });

    test('a minimum above the newest version is a mistake', () async {
      final update = await asked({
        'minVersion': '2.0.999+999',
        'latestVersion': '2.0.260+320',
      });
      expect(update.required, isFalse);
    });

    test('a newer version is offered once, and the next one again', () async {
      final server = _Server({'latestVersion': '2.0.261+321'});
      var now = DateTime(2026, 12, 30);
      final update = RepAppUpdate(
        read: server.read,
        running: _running,
        now: () => now,
      );
      await update.check();
      expect(update.offer.toString(), '2.0.261+321');
      await update.offered();
      now = now.add(RepAppUpdate.every);
      await update.check();
      expect(update.offer, isNull);
      server.data = {'latestVersion': '2.0.262+322'};
      now = now.add(RepAppUpdate.every);
      await update.check();
      expect(update.offer.toString(), '2.0.262+322');
    });

    test(
      'the minimum is kept without network until the app is updated',
      () async {
        await asked({'minVersion': '2.0.261+321'});
        final offline = _Server()..offline = true;
        final again = RepAppUpdate(read: offline.read, running: _running);
        await again.load();
        await again.check();
        expect(offline.reads, 1);
        expect(again.required, isTrue);

        final updated = RepAppUpdate(
          read: offline.read,
          running: const BuildId(2, 0, 261, 321),
        );
        await updated.load();
        expect(updated.required, isFalse);
      },
    );

    test(
      'asks at most every 10 minutes, unless this version is stopped',
      () async {
        final server = _Server({});
        final update = RepAppUpdate(read: server.read, running: _running);
        await update.check();
        await update.check();
        expect(server.reads, 1);
        final old = _Server({'minVersion': '9.0.0+1'});
        final stopped = RepAppUpdate(read: old.read, running: _running);
        await stopped.check();
        await stopped.check();
        expect(old.reads, 2);
      },
    );
  });

  testWidgets(
    'an old version sees only the update page, until the minimum goes down',
    (t) async {
      final server = _Server({'minVersion': '2.0.261+321'});
      await _open(t, RepAppUpdate(read: server.read, running: _running));
      expect(_button, findsOneWidget);
      expect(_rep, findsNothing);
      server.data = {'minVersion': '2.0.260+320'};
      await _comeBack(t);
      expect(_button, findsNothing);
      expect(_rep, findsOneWidget);
    },
  );

  testWidgets('a rep who is busy finishes first', (t) async {
    var idle = false;
    // The answer comes when the rep is already on the page.
    final answer = Completer<void>();
    final server = _Server({'minVersion': '2.0.261+321'})
      ..answer = answer.future;
    await _open(
      t,
      RepAppUpdate(read: server.read, running: _running),
      idle: () => idle,
    );
    answer.complete();
    await _settle(t, 120);
    expect(_rep, findsOneWidget);
    expect(_button, findsNothing);
    idle = true;
    await _settle(t, 60);
    expect(_button, findsOneWidget);
    expect(_rep, findsNothing);
  });

  testWidgets('TAG-337: shown while the app is open, it leaves by itself too', (
    t,
  ) async {
    final answer = Completer<void>();
    final server = _Server({'minVersion': '2.0.261+321'})
      ..answer = answer.future;
    await _open(t, RepAppUpdate(read: server.read, running: _running));
    expect(_rep, findsOneWidget);
    answer.complete();
    await _settle(t);
    expect(_button, findsOneWidget);
    server.data = {};
    await _comeBack(t);
    expect(_button, findsNothing);
    expect(_rep, findsOneWidget);
  });

  testWidgets('TAG-337: a stopped code signs out behind the update page', (
    t,
  ) async {
    const branch = RepBranch(
      id: 'fathalla_211',
      name: 'سموحة',
      chainId: 'fathalla',
      chainName: 'Fathalla Market',
    );
    final store = RepEntryStore();
    await store.saveSignIn(branch, signedIn: true);
    final answer = Completer<void>();
    final status = Completer<Object?>();
    final server = _Server({'minVersion': '2.0.261+321'})
      ..answer = answer.future;
    await _open(
      t,
      RepAppUpdate(read: server.read, running: _running),
      status: () => status.future,
    );
    expect(_rep, findsOneWidget);
    answer.complete();
    await _settle(t);
    expect(_button, findsOneWidget);
    status.complete({'state': 'revoked'});
    await _settle(t);
    expect((await store.loadSignIn())!.signedIn, isFalse);
    expect(await store.load(), isNull);
  });

  test('TAG-337: the next page keeps its own check', () {
    final probe = RepPageProbe();
    final old = Object(), next = Object();
    probe.attach(old, () => true);
    probe.attach(next, () => false);
    probe.detach(old);
    expect(probe.mayClose, isFalse);
    probe.detach(next);
    expect(probe.mayClose, isTrue);
  });

  testWidgets('no network at the first open: the rep goes on', (t) async {
    final server = _Server()..offline = true;
    await _open(t, RepAppUpdate(read: server.read, running: _running));
    expect(_rep, findsOneWidget);
  });

  testWidgets(
    'a newer version is a message that closes and does not come back',
    (t) async {
      final server = _Server({'latestVersion': '2.0.261+321'});
      await _open(t, RepAppUpdate(read: server.read, running: _running));
      expect(find.text('فيه نسخة جديدة'), findsOneWidget);
      await t.tap(find.text('بعدين'));
      await _settle(t);
      expect(find.text('فيه نسخة جديدة'), findsNothing);
      expect(_rep, findsOneWidget);
      await _open(t, RepAppUpdate(read: server.read, running: _running));
      expect(find.text('فيه نسخة جديدة'), findsNothing);
    },
  );

  for (final language in ['ar', 'en', 'hi']) {
    testWidgets('the page fits a small phone with large text ($language)', (
      t,
    ) async {
      t.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      final server = _Server({'minVersion': '2.0.261+321'});
      await _open(
        t,
        RepAppUpdate(read: server.read, running: _running),
        language: language,
      );
      expect(_button, findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('says so when the store does not open', (t) async {
    await t.pumpWidget(
      ProviderScope(
        child: RepApp(home: RepUpdateScreen(openStore: () async => false)),
      ),
    );
    await _settle(t);
    await t.tap(_button);
    await _settle(t);
    expect(find.textContaining('المتجر ما فتحش'), findsOneWidget);
  });

  test('the store page is the app of this build', () {
    expect(
      repAppStoreUrl.toString(),
      'https://play.google.com/store/apps/details?id=com.tashil.gift',
    );
  });
}
