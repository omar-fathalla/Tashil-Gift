// TAG-239: the code or link a rep opens the app with.
import 'package:al_mraay/core/config/app_env.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry.dart';
import 'package:al_mraay/features/client_portal/domain/rep_entry_store.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _dev = 'https://tashil-gift-dev.web.app';

RepEntryResult _parse(String s, [AppEnvironment env = AppEnvironment.dev]) =>
    parseRepEntry(s, env: env);

void main() {
  const accepted = <String, RepEntry>{
    'devco-choco': RepEntry(slug: 'devco-choco'),
    '  DevCo-Choco \n': RepEntry(slug: 'devco-choco'),
    '٢٠٢٧': RepEntry(slug: '2027'),
    'أدكو': RepEntry(slug: 'أدكو'),
    '$_dev/c/2027': RepEntry(slug: '2027'),
    '$_dev/c/2027/': RepEntry(slug: '2027'),
    '$_dev/client/2027': RepEntry(slug: '2027'),
    '$_dev/promoter/2027': RepEntry(slug: '2027'),
    '$_dev/C/2027': RepEntry(slug: '2027'),
    '$_dev/c/Unilever': RepEntry(slug: 'unilever'),
    '$_dev/c/%D8%A3%D8%AF%D9%83%D9%88': RepEntry(slug: 'أدكو'),
    '$_dev/c/2027?event=Ab12': RepEntry(slug: '2027', eventId: 'Ab12'),
    '$_dev/promoter/2027?id=Ab12': RepEntry(slug: '2027', eventId: 'Ab12'),
    '$_dev/e/Ab12Cd': RepEntry(eventId: 'Ab12Cd'),
    '$_dev/event/Ab12Cd': RepEntry(eventId: 'Ab12Cd'),
    '$_dev/submit?company=2027': RepEntry(slug: '2027'),
    '$_dev/submit?slug=2027&event=Ab': RepEntry(slug: '2027', eventId: 'Ab'),
    '$_dev/c?company=2027': RepEntry(slug: '2027'),
    '$_dev/client?slug=2027': RepEntry(slug: '2027'),
    '$_dev/promoter?company=%20X1%20': RepEntry(slug: 'x1'),
    '$_dev/#/c/2027': RepEntry(slug: '2027'),
    '$_dev/#/c/2027?event=Ab12': RepEntry(slug: '2027', eventId: 'Ab12'),
    '$_dev/?event=Ab12#/c/2027': RepEntry(slug: '2027', eventId: 'Ab12'),
    'https://tashil-gift-dev.firebaseapp.com/c/2027': RepEntry(slug: '2027'),
    'HTTPS://TASHIL-GIFT-DEV.WEB.APP/c/2027': RepEntry(slug: '2027'),
    'tashil-gift-dev.web.app/c/2027': RepEntry(slug: '2027'),
    '/c/2027': RepEntry(slug: '2027'),
    'ده لينك الفرع: $_dev/c/2027 وشكرًا': RepEntry(slug: '2027'),
  };
  accepted.forEach((input, entry) {
    test('opens: ${input.trim()}', () {
      final r = _parse(input);
      expect(r.rejection, isNull);
      expect(r.entry, entry);
    });
  });

  final rejected = <String, RepEntryRejection>{
    '': RepEntryRejection.empty,
    '  \n ': RepEntryRejection.empty,
    for (final root in [
      'portal', 'p', 'brand', 'company', 'ops', 'agency', 'operations', 'ep',
      'event-portal', 'admin', 'login', 'auth', 'other',
    ])
      '$_dev/$root/2027': RepEntryRejection.notRepLink,
    _dev: RepEntryRejection.notRepLink,
    '$_dev/#/portal/2027': RepEntryRejection.notRepLink,
    'https://example.com/c/2027': RepEntryRejection.invalid,
    'https://tashil-gift-dev.web.app.example.com/c/1':
        RepEntryRejection.invalid,
    'https://tashil-gift-dev.web.app@example.com/c/1':
        RepEntryRejection.invalid,
    'tel:0100': RepEntryRejection.invalid,
    'javascript:alert(1)': RepEntryRejection.invalid,
    '$_dev/c': RepEntryRejection.invalid,
    '$_dev/e/': RepEntryRejection.invalid,
    '$_dev/e/a%2Fb': RepEntryRejection.invalid,
    '$_dev/c/2027?event=a/b': RepEntryRejection.invalid,
    '$_dev/c/%E0%A4%A': RepEntryRejection.invalid,
    'كود الشركة 2027': RepEntryRejection.invalid,
  };
  rejected.forEach((input, reason) {
    test('refuses ($reason): ${input.trim()}', () {
      final r = _parse(input);
      expect(r.entry, isNull);
      expect(r.rejection, reason);
    });
  });

  test('a link of the other environment is refused both ways', () {
    for (final host in kRepLinkHosts[AppEnvironment.prod]!) {
      final link = 'https://$host/c/2027';
      expect(_parse(link).rejection, RepEntryRejection.otherEnvironment);
      expect(
        _parse(link, AppEnvironment.prod).entry,
        const RepEntry(slug: '2027'),
      );
    }
    expect(
      _parse('$_dev/c/2027', AppEnvironment.prod).rejection,
      RepEntryRejection.otherEnvironment,
    );
  });

  test('the store keeps one entry and survives a damaged value', () async {
    SharedPreferences.setMockInitialValues({});
    final store = RepEntryStore();
    expect(await store.load(), isNull);
    const entry = RepEntry(slug: '2027', eventId: 'Ab12');
    await store.save(entry);
    expect(await RepEntryStore().load(), entry);
    await store.clear();
    expect(await store.load(), isNull);
    for (final bad in ['x', '[]', '{}', '{"slug":1}']) {
      SharedPreferences.setMockInitialValues({RepEntryStore.key: bad});
      expect(await RepEntryStore().load(), isNull, reason: bad);
    }
  });
}
