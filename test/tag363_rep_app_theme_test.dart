import 'dart:async';

import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/core/theme/rep_app_theme_mode.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const key = RepAppThemeMode.prefsKey;

  Future<ThemeMode> opened(Object? saved) {
    SharedPreferences.setMockInitialValues({key: ?saved});
    return RepAppThemeMode.load();
  }

  test('the app opens as it was left, and light otherwise', () async {
    expect(await opened('dark'), ThemeMode.dark);
    expect(await opened('light'), ThemeMode.light);
    expect(await opened(null), ThemeMode.light);
    expect(await opened('blue'), ThemeMode.light);
    expect(await opened(7), ThemeMode.light);
  });

  test('a phone that fails or does not answer opens light', () async {
    expect(
      await RepAppThemeMode.load(prefs: () async => throw StateError('no storage')),
      ThemeMode.light,
    );
    expect(
      await RepAppThemeMode.load(
        limit: const Duration(milliseconds: 20),
        prefs: () => Completer<SharedPreferences>().future,
      ),
      ThemeMode.light,
    );
  });

  testWidgets('a change made on any screen is there at the next open', (tester) async {
    SharedPreferences.setMockInitialValues({});
    late WidgetRef page;
    Future<void> open() async {
      final saved = await RepAppThemeMode.load();
      await tester.pumpWidget(ProviderScope(
        key: UniqueKey(),
        overrides: [themeModeProvider.overrideWith((ref) => saved)],
        child: RepApp(
          home: Consumer(builder: (_, ref, _) {
            page = ref;
            return const Scaffold(body: Text('page'));
          }),
        ),
      ));
      await tester.pumpAndSettle();
    }

    Brightness shown() => Theme.of(tester.element(find.text('page'))).brightness;

    await open();
    expect(shown(), Brightness.light);
    expect((await SharedPreferences.getInstance()).getString(key), isNull);
    for (final (mode, look) in [
      (ThemeMode.dark, Brightness.dark),
      (ThemeMode.light, Brightness.light),
    ]) {
      page.read(themeModeProvider.notifier).state = mode;
      await tester.pumpAndSettle();
      await open();
      expect(shown(), look);
    }
  });

  test('the web still opens light, whatever the app saved', () async {
    SharedPreferences.setMockInitialValues({key: 'dark'});
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(container.read(themeModeProvider), ThemeMode.light);
  });
}
