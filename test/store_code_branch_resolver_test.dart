import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/core/services/ai_receipt_service.dart';
import 'package:al_mraay/core/utils/receipt_branch_resolver.dart';
import 'package:al_mraay/core/utils/store_code_branch_resolver.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';

BranchModel _b(String code, String name, {String pattern = ''}) => BranchModel(
      id: 'fathalla_$code',
      retailChainId: 'fathalla',
      retailChainName: 'أسواق فتح الله',
      branchName: name,
      branchCode: code,
      receiptSignature: BranchReceiptSignature(storeId: code, receiptPattern: pattern),
    );

void main() {
  final branches = [
    _b('272', 'فرع بدر', pattern: '272/YYMMDD'),
    _b('224', 'فرع عجمي ستار', pattern: '224/YYMMDD'),
    _b('10', 'فرع عشرة', pattern: '10/YYMMDD'),
  ];

  test('Fathalla 145/10/224/301026 resolves to 224 (عجمي ستار), not Badr', () {
    final b = StoreCodeBranchResolver.resolve('145/10/224/301026', branches);
    expect(b?.id, 'fathalla_224');
    expect(b?.branchName, 'فرع عجمي ستار');
  });

  test('Arabic digits are normalized', () {
    expect(StoreCodeBranchResolver.resolve('١٤٥/١٠/٢٢٤/٣٠١٠٢٦', branches)?.id, 'fathalla_224');
  });

  test('no match keeps the AI branch (null)', () {
    expect(StoreCodeBranchResolver.resolve('145/10/999/301026', branches), isNull);
    expect(StoreCodeBranchResolver.resolve('', branches), isNull);
    expect(StoreCodeBranchResolver.resolve('INV-55', branches), isNull);
  });

  test('without a pattern, default layout is code before trailing date', () {
    final noPattern = [_b('224', 'فرع عجمي ستار'), _b('272', 'فرع بدر')];
    expect(StoreCodeBranchResolver.resolve('145/10/224/301026', noPattern)?.id, 'fathalla_224');
    expect(StoreCodeBranchResolver.resolve('145/10/224/ABC', noPattern), isNull);
  });

  // TAG-225: receipt 116/3/245/261226 was read as «116» with Store:245, and
  // the name put it on the other كفر الدوار branch.
  test('TAG-225: the printed store code names the branch', () {
    const ids = ['fathalla_232', 'fathalla_245'];
    const names = ['فرع كفر الدوار (البحيرة)', 'فرع كفر الدوار مول'];
    String? name(String store, [List<String> of = ids]) =>
        StoreCodeBranchResolver.campaignBranchNameOfStoreId(store, of, names);
    for (final read in ['245', 'Store:245', ' Store: ٢٤٥ ', '0245']) {
      expect(name(read), 'فرع كفر الدوار مول', reason: read);
    }
    for (final read in ['', '3', '45', '999', '245/3', 'Store', '24500000']) {
      expect(name(read), isNull, reason: read);
    }
    expect(name('245', const ['fathalla_245', 'gomla_245']), isNull, reason: 'two branches own the code');
    final docs = [_b('232', names[0]), _b('245', names[1]), _b('3', 'فرع تلاتة')];
    expect(StoreCodeBranchResolver.resolveStoreId('Store:245', docs)?.id, 'fathalla_245');
    expect(StoreCodeBranchResolver.resolveStoreId('3', docs), isNull, reason: 'could be the till');
  });

  test('campaign resolver: store code overrides AI branch name', () {
    final event = EventModel(
      id: 'e1',
      eventName: 'بريكي',
      targetCompany: 'نستله',
      companySlug: 'x',
      minimumSpend: 250,
      branchNames: const ['فرع بدر', 'فرع عجمي ستار'],
      branchIds: const ['fathalla_272', 'fathalla_224'],
      allocatedPrizes: const [],
      createdAt: DateTime(2026),
    );
    final r = ReceiptBranchResolver.resolve(event, 'فرع بدر', receiptNumber: '145/10/224/301026');
    expect(r.id, 'fathalla_224');
    expect(r.name, 'فرع عجمي ستار');
    final fallback = ReceiptBranchResolver.resolve(event, 'فرع بدر', receiptNumber: '145/10/999/301026');
    expect(fallback.id, 'fathalla_272');
  });

  test('prompt branch-source rule forbids footer ads', () {
    expect(AiReceiptService.branchSourceRule, contains('كود المتجر'));
    expect(AiReceiptService.branchSourceRule, contains('تم افتتاح فرع'));
  });

  test('locked receipt title', () {
    expect(receiptIssueSpecs[ReceiptIssueKind.alreadyRedeemed]!.titleAr, 'الفاتورة دي اترفعت واتقبلت قبل كده');
  });
}
