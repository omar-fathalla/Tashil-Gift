// TAG-205 (AIR-107): one automatic second read before a spend-only refusal.
// The line shapes are reads of real «مهرجان السعاده» receipts (2026-12-27),
// read more than once from the same stored photo.
import 'dart:async';

import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/utils/second_read.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:flutter_test/flutter_test.dart';

const _items = {
  'هوهوز كينج غير مغطى شوكولاته': '6223000556498',
  'اوريو بسكويت شوكولاته 8 ق+2مجانا 80 جم': '7622202831805',
  'فرسكا ميني شوكو بار شير باك 21ق': '6223000557815',
  'ابو عوف معمول تمر ساده 1ق': '6223006311459',
};

ExtractedProductItem _line(String code, double price, int qty, double original,
        {String name = 'صنف', bool company = true}) =>
    ExtractedProductItem(
      name: name,
      price: price,
      quantity: qty,
      isTargetCompany: company,
      barcode: code,
      originalPrice: original,
    );

final _hohos = _line('6223000556498', 95, 4, 110, name: 'هوهوز كينج غير مغطى');
final _oreo = _line('7622202831805', 80, 2, 120, name: 'اوريو بسكويت شوكو');

EventModel _event({List<PromotionalRuleItem>? rules, double minimumSpend = 0}) =>
    EventModel(
      id: 'e1', eventName: 'e1', targetCompany: 'قسم الحلويات',
      minimumSpend: minimumSpend, retailChainId: 'x',
      startDate: DateTime(2026, 12, 1), endDate: DateTime(2027, 1, 31),
      branchNames: const [], isAllBranches: true, isActive: true,
      promotionalRules: rules ??
          [
            PromotionalRuleItem.fromMap({
              'id': 'r1',
              'conditionType': 'by_spend',
              'minSpend': 350,
              'discountTolerance': 5,
              'selectedProductNames': _items.keys.toList(),
              'selectedBarcodes': _items.values.toList(),
              'matchBrandWords': false,
              'rewardType': 'free_product',
              'rewardValue': 'هدية',
            }),
          ],
    );

AiReceiptAnalysisResult _read(
  List<ExtractedProductItem> lines, {
  bool? valid,
  String number = '324/3/232/261226',
  String date = '26/12/2026',
  bool branch = true,
  bool handwritten = false,
  bool screen = false,
  bool tampered = false,
  bool thermal = true,
}) {
  final total = lines.fold<double>(
      0, (s, p) => s + (p.isTargetCompany ? p.actualLineSpend : 0));
  return AiReceiptAnalysisResult(
    isValid: valid ?? total >= 345,
    receiptNumber: number,
    receiptDate: date,
    targetCompanyTotal: total,
    extractedProducts: lines,
    isBranchMatched: branch,
    isHandwritten: handwritten,
    isScreenCapture: screen,
    isTampered: tampered,
    isThermalPosReceipt: thermal,
    message: '',
    durationMs: 1000,
  );
}

String? _reason(
  AiReceiptAnalysisResult r, {
  EventModel? event,
  bool others = true,
  bool catalogFailed = false,
  bool twice = false,
  int seconds = 7,
}) =>
    SecondRead.reasonFor(
      result: r,
      campaigns: [event ?? _event()],
      otherConditionsMet: others,
      catalogFailed: catalogFailed,
      alreadyReadTwice: twice,
      firstRead: Duration(seconds: seconds),
    );

String? _refusal(AiReceiptAnalysisResult a, AiReceiptAnalysisResult b,
        {bool flags = false}) =>
    SecondRead.refusalOf(
        first: a, second: b, campaigns: [_event()], hasPriceFlags: flags);

void main() {
  group('when the photo is read again', () {
    test('only the amount is short', () {
      expect(_reason(_read([_oreo])), 'short_amount');
    });

    test('no company line at all came back', () {
      expect(_reason(_read(const [])), 'no_company_lines');
      expect(
        _reason(_read([_line('1', 60, 1, 60, company: false)])),
        'no_company_lines',
      );
    });

    test('company total is enough but the offer items are not', () {
      final r = _read([_oreo, _line('', 300, 1, 300)], valid: true);
      expect(r.targetCompanyTotal, 460);
      expect(_reason(r), 'short_amount');
    });

    test('never when the receipt already earns the offer', () {
      expect(_reason(_read([_hohos, _oreo])), isNull);
    });

    test('never when something other than the amount is wrong', () {
      expect(_reason(_read([_oreo], handwritten: true)), isNull);
      expect(_reason(_read([_oreo], tampered: true)), isNull);
      expect(_reason(_read([_oreo], screen: true)), isNull);
      expect(_reason(_read([_oreo], thermal: false)), isNull);
      expect(_reason(_read([_oreo], branch: false)), isNull);
      expect(_reason(_read([_oreo]), others: false), isNull);
      expect(_reason(_read([_oreo], number: 'غير واضح')), isNull);
    });

    test('at most one extra read, and not after a slow first one', () {
      expect(_reason(_read([_oreo]), twice: true), isNull);
      expect(_reason(_read([_oreo]), seconds: 25), isNull);
      expect(_reason(_read([_oreo]), catalogFailed: true), isNull);
    });

    test('a campaign with a minimum spend and no rules', () {
      final e = _event(rules: const [], minimumSpend: 200);
      expect(_reason(_read([_oreo]), event: e), 'short_amount');
      expect(_reason(_read([_hohos]), event: e), isNull);
    });

    test('a quantity-only campaign is left alone', () {
      final e = _event(rules: [
        PromotionalRuleItem.fromMap({
          'id': 'q', 'conditionType': 'by_quantity', 'minQuantity': 5,
          'selectedProductNames': _items.keys.toList(),
          'selectedBarcodes': _items.values.toList(),
          'matchBrandWords': false,
        }),
      ]);
      expect(_reason(_read([_oreo]), event: e), isNull);
    });
  });

  group('when the second read is used', () {
    test('324/3/232: the dropped line came back (160 then 540)', () {
      expect(_refusal(_read([_oreo]), _read([_oreo, _hohos])), isNull);
    });

    test('the first read had no lines', () {
      expect(_refusal(_read(const []), _read([_oreo, _hohos])), isNull);
    });

    test('still short, or refused for another reason: not used', () {
      expect(_refusal(_read([_oreo]), _read([_oreo], valid: true)), 'still_short');
      expect(
        _refusal(_read([_oreo]), _read([_oreo, _hohos], valid: false)),
        'not_valid',
      );
    });

    test('293/4/243: another receipt number means another reading', () {
      final first = _read([_line('', 349, 1, 349)], number: '293/4/243/261226');
      final second = _read(
        [_line('6223000557815', 349, 1, 349)],
        number: '295/4/243/261226',
      );
      expect(_refusal(first, second), 'other_number');
    });

    test('the number may be written with other separators or digits', () {
      expect(
        _refusal(
          _read([_oreo], number: '٣٢٤/3/232/261226'),
          _read([_oreo, _hohos], number: '324-3-232-261226'),
        ),
        isNull,
      );
    });

    test('another date is not used', () {
      expect(
        _refusal(_read([_oreo]), _read([_oreo, _hohos], date: '27/12/2026')),
        'other_date',
      );
    });

    test('259/1/227: prices before the discount are not used', () {
      final first = _read([
        _line('6223000557815', 95, 1, 111),
        _line('6223006311459', 70, 2, 116),
      ]);
      final second = _read([
        _line('6223000557815', 111, 1, 111),
        _line('6223006311459', 116, 3, 116),
      ]);
      expect(second.targetCompanyTotal, 459);
      expect(_refusal(first, second), 'lost_discounts');
    });

    test('prices far from the catalog are not used', () {
      expect(
        _refusal(_read([_oreo]), _read([_oreo, _hohos]), flags: true),
        'price_flags',
      );
    });

    test('a read that shares too few lines is not used', () {
      final first = _read([
        _line('111', 10, 1, 12, name: 'ا'),
        _line('222', 20, 1, 22, name: 'ب'),
        _oreo,
      ]);
      expect(_refusal(first, _read([_oreo, _hohos])), 'other_lines');
    });
  });

  group('run', () {
    final first = _read([_oreo]);
    final better = _read([_oreo, _hohos]);

    Future<(AiReceiptAnalysisResult, Map<String, dynamic>, int, List<int>)> go(
      Future<AiReceiptAnalysisResult> Function() read,
    ) async {
      var reads = 0;
      final hydrated = <int>[];
      final (r, log) = await SecondRead.run(
        reason: 'short_amount',
        first: first,
        read: () {
          reads++;
          return read();
        },
        hydrate: (p) async => hydrated.add(p.length),
        hasPriceFlags: (_) async => false,
        campaigns: () => [_event()],
      );
      return (r, log, reads, hydrated);
    }

    test('a better read is used once and logged', () async {
      final (r, log, reads, hydrated) = await go(() async => better);
      expect(r.targetCompanyTotal, 540);
      expect(r.durationMs, 2000);
      expect(reads, 1);
      expect(hydrated, [2]);
      expect(log['used'], isTrue);
      expect(log.containsKey('not_used'), isFalse);
      expect(log['first_total'], 160);
      expect(log['second_total'], 540);
    });

    test('a short second read leaves the first one and its rules', () async {
      final (r, log, reads, hydrated) =
          await go(() async => _read(const [], valid: false));
      expect(identical(r, first), isTrue);
      expect(reads, 1);
      expect(hydrated, [0, 1]);
      expect(log['not_used'], 'not_valid');
    });

    test('a slow or failed second read leaves the first one', () async {
      final (r, log, _, _) = await go(() async => throw TimeoutException('x'));
      expect(identical(r, first), isTrue);
      expect(log['not_used'], 'timeout');
      final (r2, log2, _, _) = await go(() async => throw StateError('x'));
      expect(identical(r2, first), isTrue);
      expect(log2['not_used'], 'error');
    });

    test('the prompt gives no hint about the offer', () {
      for (final w in ['عرض', 'مبلغ', 'ناقص', 'أقل', 'حد']) {
        expect(SecondRead.prompt.contains(w), isFalse, reason: w);
      }
    });
  });
}
