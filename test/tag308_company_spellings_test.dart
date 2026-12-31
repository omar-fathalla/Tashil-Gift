// TAG-308: the spellings dialog of the catalog page, and the correct names of a
// big offer in the reading's instructions.
import 'package:al_mraay/core/services/reading_product_names.dart';
import 'package:al_mraay/features/admin/data/company_spellings_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/presentation/widgets/company_spellings_dialog.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Server {
  final asked = <Map<String, Object?>>[];
  final spellings = <String, bool>{};
  List<String> campaigns = ['عرض الشتا'];
  Object? failWith;

  Future<Object?> call(Map<String, Object?> data) async {
    asked.add(data);
    if (failWith != null) throw failWith!;
    if (data['action'] == 'list') {
      return {
        'spellings': [
          for (final e in spellings.entries) {'spelling': e.key, 'active': e.value},
        ],
      };
    }
    final on = data['action'] == 'add' || data['active'] == true;
    if (on && data['confirm'] != true) return {'needsConfirm': true, 'campaigns': campaigns};
    spellings[data['spelling'] as String] = on;
    return {'ok': true, 'changed': true};
  }

  Iterable<Map<String, Object?>> get writes => asked.where((a) => a['action'] != 'list');
}

Future<_Server> _open(WidgetTester tester, {Map<String, bool> spellings = const {}, Object? failWith}) async {
  final server = _Server()
    ..spellings.addAll(spellings)
    ..failWith = failWith;
  await tester.pumpWidget(
    ProviderScope(
      overrides: [companySpellingsServiceProvider.overrideWithValue(CompanySpellingsService(call: server.call))],
      child: const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: CompanySpellingsDialog(companySlug: '77', barcode: '622', productName: 'كيت كات مينتشرز'),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return server;
}

final _field = find.byKey(const ValueKey('company-spelling-field'));

PromotionalRuleItem _setBacked(List<String>? readingNames) => PromotionalRuleItem.fromMap({
  'id': 'r',
  'ruleTitle': 'x',
  'triggerProduct': 'x',
  'conditionType': 'by_spend',
  'minSpend': 100,
  'matchBrandWords': false,
  'rewardType': 'game_spin',
  'rewardValue': 'x',
  'productSetVersion': 'v1',
  'productSetCount': 600,
  'productSetBrandHints': ['جوي'],
  'productSetReadingNames': ?readingNames,
});

void main() {
  testWidgets('adding: the campaigns are named first, and nothing is written before the confirmation', (tester) async {
    final server = await _open(tester);
    expect(find.text('مفيش كتابات متسجلة للصنف ده.'), findsOneWidget);
    await tester.enterText(_field, 'كبت كاث');
    await tester.tap(find.widgetWithText(FilledButton, 'إضافة'));
    await tester.pumpAndSettle();
    expect(find.textContaining('عرض الشتا'), findsOneWidget);
    await tester.tap(find.widgetWithText(TextButton, 'إلغاء'));
    await tester.pumpAndSettle();
    expect(server.spellings, isEmpty);
    expect(find.text('كبت كاث'), findsOneWidget, reason: 'the text stays after a cancel');

    await tester.tap(find.widgetWithText(FilledButton, 'إضافة'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'تأكيد'));
    await tester.pumpAndSettle();
    expect(server.writes.last, {
      'action': 'add', 'companySlug': '77', 'barcode': '622', 'spelling': 'كبت كاث', 'confirm': true,
    });
    expect(find.widgetWithText(SwitchListTile, 'كبت كاث'), findsOneWidget);
    expect(tester.widget<TextField>(_field).controller!.text, isEmpty);
  });

  testWidgets('stopping asks nothing; turning on again is confirmed', (tester) async {
    final server = await _open(tester, spellings: {'كبت كاث': true});
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(server.spellings, {'كبت كاث': false});
    expect(find.text('موقوفة'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    expect(server.spellings, {'كبت كاث': false});
    await tester.tap(find.widgetWithText(FilledButton, 'تأكيد'));
    await tester.pumpAndSettle();
    expect(server.spellings, {'كبت كاث': true});
  });

  testWidgets("the server's reason is shown, and a failed list can be asked again", (tester) async {
    final server = await _open(tester, failWith: Exception('down'));
    expect(find.text('القايمة ما اتحمّلتش'), findsOneWidget);
    server.failWith = null;
    await tester.tap(find.text('حاول تاني'));
    await tester.pumpAndSettle();
    expect(find.text('القايمة ما اتحمّلتش'), findsNothing);

    server.failWith = FirebaseFunctionsException(code: 'failed-precondition', message: 'ده اسم صنف تاني: جوي');
    await tester.enterText(_field, 'جوي');
    await tester.tap(find.widgetWithText(FilledButton, 'إضافة'));
    await tester.pumpAndSettle();
    expect(find.text('ده اسم صنف تاني: جوي'), findsOneWidget);
    expect(server.spellings, isEmpty);
  });

  test('a big offer: the correct names reach the reading, always with the open sentence', () {
    final names = ReadingProductNames.of(const [], [_setBacked(['جوي فادج', 'كلوريل'])]);
    final text = names.condition('شركة');
    expect(text, allOf(contains('جوي فادج'), contains('كلوريل'), contains('ابحث عن كافة أصناف')));
    expect(text, isNot(contains('المنتجات المشمولة في هذا العرض هي')));
    // Without them: the brand words only, as before.
    expect(ReadingProductNames.of(const [], [_setBacked(null)]).all, ['جوي']);
  });

  test("the names are the server's own scan only: never written on the campaign", () {
    expect(_setBacked(['جوي فادج']).toMap().containsKey('productSetReadingNames'), isFalse);
  });
}
