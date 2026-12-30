import 'dart:async';

import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/localization/rep_app_language.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const key = RepAppLanguage.prefsKey;

  Future<String> opened(Object? saved) async {
    SharedPreferences.setMockInitialValues({key: ?saved});
    return (await RepAppLanguage.load()).languageCode;
  }

  test('the app opens in the saved language, and in Arabic otherwise',
      () async {
    expect(await opened('en'), 'en');
    expect(await opened('hi'), 'hi');
    expect(await opened('ar'), 'ar');
    expect(await opened(null), 'ar');
    expect(await opened(''), 'ar');
    expect(await opened('fr'), 'ar');
    expect(await opened(7), 'ar');
  });

  test('a phone that fails or does not answer opens in Arabic', () async {
    final failed = await RepAppLanguage.load(
      prefs: () async => throw StateError('no storage'),
    );
    expect(failed.languageCode, 'ar');
    final silent = await RepAppLanguage.load(
      limit: const Duration(milliseconds: 20),
      prefs: () => Completer<SharedPreferences>().future,
    );
    expect(silent.languageCode, 'ar');
  });

  testWidgets('a change made on any screen is there at the next open',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    late WidgetRef page;
    await tester.pumpWidget(ProviderScope(
      child: RepApp(
        home: Consumer(builder: (_, ref, _) {
          page = ref;
          return const Scaffold(body: Text('page'));
        }),
      ),
    ));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(key), isNull);

    for (final code in ['en', 'hi', 'ar']) {
      page.read(localeProvider.notifier).state = Locale(code, '');
      await tester.pumpAndSettle();
      expect((await RepAppLanguage.load()).languageCode, code);
      expect(
        Directionality.of(tester.element(find.text('page'))),
        code == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      );
    }
  });
}
