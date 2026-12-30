// TAG-365: the official offer terms and the privacy policy link in the rep
// app. Google Play asks for the rules, with how a gift is picked, in the app.
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/e2e_semantics.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/privacy_policy.dart';
import 'package:al_mraay/features/client_portal/domain/rep_consent.dart';
import 'package:al_mraay/features/client_portal/domain/rep_gift_pick.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_app_menu.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/rep_terms_page.dart';
import 'package:al_mraay/main_rep.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _channel = MethodChannel('plugins.flutter.io/url_launcher');

Map<String, dynamic> _row(String gift, String branch, int units) => {
  'giftId': gift,
  'name': gift,
  'branchId': branch,
  'branchName': branch.isEmpty ? '' : 'Branch $branch',
  'allocatedQuantity': units,
  'remainingQuantity': 1,
};

EventModel _event({
  List<Map<String, dynamic>> rows = const [],
  List<String> branches = const ['b1', 'b2'],
  Map<String, dynamic>? repView,
  String game = 'wheel',
}) => EventModel.fromFirestoreMap('Ev1', {
  'eventName': 'Winter',
  'targetCompany': 'Acme',
  'companySlug': 'acme',
  'isActive': true,
  'gameType': game,
  'minimumSpend': 250,
  'isAllBranches': branches.isEmpty,
  'branchIds': branches,
  'branchNames': [for (final b in branches) 'Branch $b'],
  'allocatedPrizes': rows,
  'repView': ?repView,
});

Future<void> _show(WidgetTester t, Widget home, {String lang = 'ar', double text = 1}) async {
  t.view.physicalSize = const Size(360, 780);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  t.platformDispatcher.textScaleFactorTestValue = text;
  addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(localeProvider.notifier).state = Locale(lang);
  await t.pumpWidget(
    UncontrolledProviderScope(container: container, child: RepApp(home: home)),
  );
  await t.pump(const Duration(seconds: 1));
}

/// What was opened, answering [opens].
List<String> _launcher(WidgetTester t, {required bool opens}) {
  final urls = <String>[];
  t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, (call) async {
    if (call.method == 'launch') urls.add('${(call.arguments as Map)['url']}');
    return opens;
  });
  addTearDown(() => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(_channel, null));
  return urls;
}

Future<void> _scrollTo(WidgetTester t, Finder what) async {
  await t.scrollUntilVisible(what, 300, scrollable: find.byType(Scrollable).first);
  await t.ensureVisible(what);
  await t.pump(const Duration(milliseconds: 400));
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('the texts are final and complete in the three languages', () {
    expect(kRepTermsVersion, isNot(contains('draft')));
    final lines = {for (final l in ['ar', 'en', 'hi']) l: AppStrings(l).repTermsGeneral};
    expect({for (final l in lines.values) l.length}, hasLength(1));
    for (final MapEntry(key: lang, value: general) in lines.entries) {
      final strings = AppStrings(lang);
      final all = [
        strings.repTermsOrganiser('Acme'),
        ...general,
        for (final p in RepGiftPick.values) strings.repTermsPick(p),
        strings.repTermsGiftUnits('30'),
      ].join('\n');
      for (final part in ['Switch Point', 'Acme', '18', 'support@sw-point.com', 'Google', 'Apple', '30']) {
        expect(all, contains(part), reason: lang);
      }
      expect(all, isNot(contains('[')), reason: 'no blank left to fill in');
      expect(all, isNot(matches(RegExp('[٠-٩०-९]'))), reason: 'English digits');
      if (lang != 'ar') expect(all, isNot(matches(RegExp('[\u0621-\u064A]'))));
    }
  });

  group('the number of gifts of the whole offer', () {
    test('sums every branch of the offer', () {
      expect(_event(rows: [_row('Mug', 'b1', 5), _row('Mug', 'b2', 7), _row('Pen', 'b2', 3)]).giftUnits, 15);
    });
    test('leaves out a removed branch and a general row that serves nobody', () {
      expect(_event(rows: [_row('Mug', 'b1', 5), _row('Mug', 'gone', 7), _row('Mug', '', 9)]).giftUnits, 5);
    });
    test('counts one stock for all branches', () {
      expect(_event(branches: const [], rows: [_row('Mug', '', 9)]).giftUnits, 9);
    });
    test('is not known without stock or from an older small copy', () {
      expect(_event().giftUnits, isNull);
      final small = {'schemaVersion': 1, 'tracksStock': true, 'strictBranchStock': true};
      expect(_event(rows: [_row('Mug', 'b1', 5)], repView: small).giftUnits, isNull);
      expect(_event(rows: [_row('Mug', 'b1', 5)], repView: {...small, 'giftUnits': 40}).giftUnits, 40);
    });
  });

  testWidgets('the offer shows its number of gifts, and only its own game', (t) async {
    final strings = AppStrings('en');
    await _show(t, RepTermsPage(events: [_event(rows: [_row('Mug', 'b1', 5), _row('Mug', 'b2', 7)])], currency: 'EGP'), lang: 'en');
    expect(find.textContaining('at the moment is \u206612\u2069', skipOffstage: false), findsOneWidget);
    expect(find.text(strings.repTermsPick(RepGiftPick.wheel), skipOffstage: false), findsOneWidget);
    expect(find.text(strings.repTermsPick(RepGiftPick.scratch), skipOffstage: false), findsNothing);
  });

  testWidgets('the number of gifts is left out when not known', (t) async {
    await _show(t, RepTermsPage(events: [_event()], currency: 'EGP'), lang: 'en');
    expect(find.byType(RepTermsPage), findsOneWidget);
    expect(find.textContaining('at the moment is', skipOffstage: false), findsNothing);
  });

  for (final lang in ['ar', 'en', 'hi']) {
    testWidgets('the privacy policy opens from under the terms ($lang)', (t) async {
      final urls = _launcher(t, opens: true);
      await _show(t, RepTermsPage(events: [_event()], currency: 'EGP'), lang: lang, text: 1.3);
      final link = find.byKey(const ValueKey(E2eIds.repTermsPrivacy));
      await _scrollTo(t, link);
      expect(find.descendant(of: link, matching: find.text(AppStrings(lang).privacyPolicy)), findsOneWidget);
      await t.tap(link);
      await t.pump();
      expect(urls, [kPrivacyPolicyUrl]);
      expect(find.textContaining(kPrivacyPolicyUrl), findsNothing);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('the settings have it too, and show the address when it does not open', (t) async {
    final urls = _launcher(t, opens: false);
    await _show(t, Scaffold(body: RepAppMenu(items: const [], onChangeBranch: () {})));
    await t.tap(find.text(AppStrings('ar').repMenuSettings));
    await t.pump(const Duration(seconds: 1));
    final link = find.byKey(const ValueKey(E2eIds.repPrivacy));
    await _scrollTo(t, link);
    await t.tap(link);
    await t.pump();
    expect(urls, [kPrivacyPolicyUrl]);
    expect(find.textContaining(kPrivacyPolicyUrl), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
