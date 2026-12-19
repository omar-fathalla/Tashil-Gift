// TAG-156: each branch stands alone. Branches with similar names
// (سموحة / سموحة ميني, نيس / نيس2, طنطا / طنطا اوت ليت) never share a
// stock row: rows are matched to a branch by id, names only by the whole
// name, and the prompt's branch line follows the saved branches.
import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/core/services/campaign_ai_assistant_service.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';

const sm = 'فرع سموحة (الإسكندرية)';
const smm = 'فرع سموحة ميني (الإسكندرية)';

AllocatedPrize row(String branchId, String branchName, int remaining, {String gift = 'water'}) => AllocatedPrize(
      giftId: gift,
      name: gift,
      allocatedQuantity: 50,
      remainingQuantity: remaining,
      branchId: branchId,
      branchName: branchName,
    );

EventModel saada(List<AllocatedPrize> rows) => EventModel(
      id: 'saada',
      eventName: 'مهرجان السعادة',
      targetCompany: 'قسم الحلويات',
      minimumSpend: 350,
      requiredProducts: const [],
      allocatedPrizes: rows,
      branchIds: const ['fathalla_211', 'fathalla_240'],
      branchNames: const [sm, smm],
    );

void main() {
  group('branch names', () {
    test('similar names are different branches', () {
      const pairs = [
        [sm, smm],
        ['فرع نيس (الإسكندرية / الساحل الشمالي)', 'فرع نيس2 (الإسكندرية / الساحل الشمالي)'],
        ['فرع طنطا (الغربية)', 'فرع طنطا اوت ليت (الغربية)'],
        ['فرع كفر الدوار (البحيرة)', 'فرع كفر الدوار مول (البحيرة)'],
        ['فرع الابراهيمية (الإسكندرية)', 'فرع الابراهيمية ميني (الإسكندرية)'],
        ['فرع الدخيلة ميني (الإسكندرية)', 'فرع الدخيلة ميني2 (الإسكندرية)'],
      ];
      for (final p in pairs) {
        expect(CompanyGiftsService.matchesBranchName(p[0], p[1]), isFalse, reason: '${p[0]} / ${p[1]}');
        expect(CompanyGiftsService.matchesBranchName(p[1], p[0]), isFalse, reason: '${p[1]} / ${p[0]}');
      }
      // The same branch with or without the city and "فرع" still matches.
      expect(CompanyGiftsService.matchesBranchName(sm, 'سموحة'), isTrue);
      expect(CompanyGiftsService.matchesBranchName('أسواق فتح الله - سموحة', sm), isTrue);
    });

    test('resolveBranchName picks the one branch, or none', () {
      const all = [sm, smm, 'فرع سيدي جابر المحطة (الإسكندرية)', 'فرع سيدي جابر ميني (الإسكندرية)'];
      expect(CompanyGiftsService.resolveBranchName('سموحة', all), sm);
      expect(CompanyGiftsService.resolveBranchName('سموحة ميني', all), smm);
      // Two branches hold "سيدي جابر": no guess.
      expect(CompanyGiftsService.resolveBranchName('سيدي جابر', all), isNull);
      expect(CompanyGiftsService.resolveBranchName('سيدي جابر المحطة', all), 'فرع سيدي جابر المحطة (الإسكندرية)');
    });

    test('ids decide when both sides have one', () {
      // Smouha's row carried Smouha Mini's name (Saada, Dec 19 2026).
      expect(
        CompanyGiftsService.isSameBranch(
            rowBranchId: 'fathalla_211', rowBranchName: smm, branchId: 'fathalla_240', branchName: smm),
        isFalse,
      );
      expect(
        CompanyGiftsService.isSameBranch(
            rowBranchId: 'fathalla_211', rowBranchName: smm, branchId: 'fathalla_211', branchName: sm),
        isTrue,
      );
      expect(
        CompanyGiftsService.isSameBranch(rowBranchId: '', rowBranchName: sm, branchId: 'fathalla_240', branchName: smm),
        isFalse,
      );
    });
  });

  group('wheel stock per branch', () {
    test('a row with a wrong name still serves only its own branch id', () {
      final e = saada([row('fathalla_211', smm, 49)]);
      expect(e.availablePrizeNamesForBranch('fathalla_211'), ['water']);
      expect(e.availablePrizeNamesForBranch('fathalla_240'), isEmpty);
      expect(e.availablePrizeNamesForBranch(smm), isEmpty);
    });

    test('Smouha and Smouha Mini each see their own stock', () {
      final e = saada([row('fathalla_211', sm, 0), row('fathalla_240', smm, 50)]);
      expect(e.availablePrizeNamesForBranch('fathalla_211'), isEmpty);
      expect(e.availablePrizeNamesForBranch(sm), isEmpty);
      expect(e.availablePrizeNamesForBranch('fathalla_240'), ['water']);
      expect(e.availablePrizeNamesForBranch(smm), ['water']);
    });
  });

  group('prompt branch line', () {
    const prompt = 'رأس\n- السلسلة/السلاسل المعتمدة: "فتح الله".\n'
        '- الفروع المعتمدة حصراً: [فرع ستانلي، فرع سموحة].\n- الأولوية لكود المتجر.';

    test('all branches removes the line', () {
      final out = CampaignAiAssistantService.syncBranchLine(prompt, const []);
      expect(out.contains('الفروع المعتمدة حصراً'), isFalse);
      expect(out.contains('- الأولوية لكود المتجر.'), isTrue);
    });

    test('chosen branches replace the line', () {
      final out = CampaignAiAssistantService.syncBranchLine(prompt, const ['فرع جاردينيا']);
      expect(out.contains('- الفروع المعتمدة حصراً: [فرع جاردينيا].'), isTrue);
      expect(out.contains('ستانلي'), isFalse);
    });

    test('a prompt without the line gets it after the chain line', () {
      const noLine = 'رأس\n- السلسلة/السلاسل المعتمدة: "فتح الله".\n- الأولوية لكود المتجر.';
      final out = CampaignAiAssistantService.syncBranchLine(noLine, const ['فرع نيس2']);
      final lines = out.split('\n');
      expect(lines[2], '- الفروع المعتمدة حصراً: [فرع نيس2].');
      // A hand-written prompt without a chain line is left as it is.
      expect(CampaignAiAssistantService.syncBranchLine('نص حر', const ['فرع نيس2']), 'نص حر');
    });
  });
}
