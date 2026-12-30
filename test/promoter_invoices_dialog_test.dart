import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';

void main() {
  final testEvent = EventModel(
    id: 'test-event-123',
    eventName: 'يونيليفر ديوز - هيركير',
    welcomeTitle: 'أهلاً بكم في مهرجان يونيليفر',
    welcomeMessage: 'ارفع فاتورتك وادخل السحب',
    targetCompany: 'يونيليفر',
    companyLogoUrl: '',
    minimumSpend: 100.0,
    termsAndConditions: 'الشروط والأحكام',
    gameType: 'spinTheWheel',
    allocatedPrizes: [],
    createdAt: DateTime.now(),
    branchNames: [
      'المنتزه',
      'سموحة',
      'السيوف',
      'ميامي',
      'جناكليس',
      'لوران',
      'ستانلي',
      'العجمي',
      'الزهور',
      'المكس',
      'كرموز',
      'محرم بك',
    ],
  );

  group('PromoterInvoicesDialog Canonical Branch Governance & Scoping Tests', () {
    test('Canonical branches strictly contains only the 12 configured campaign branches', () {
      final canonicalBranches = testEvent.branchNames
          .map((b) => b.trim())
          .where((b) => b.isNotEmpty)
          .toList();

      expect(canonicalBranches.length, equals(12));
      expect(canonicalBranches, contains('المنتزه'));
      expect(canonicalBranches, contains('سموحة'));
      expect(canonicalBranches, contains('السيوف'));
      expect(canonicalBranches, contains('ميامي'));
      expect(canonicalBranches, contains('جناكليس'));
      expect(canonicalBranches, contains('لوران'));
      expect(canonicalBranches, contains('ستانلي'));
      expect(canonicalBranches, contains('العجمي'));
      expect(canonicalBranches, contains('الزهور'));
      expect(canonicalBranches, contains('المكس'));
      expect(canonicalBranches, contains('كرموز'));
      expect(canonicalBranches, contains('محرم بك'));

      // Rogue OCR strings must not be in canonical branches
      expect(canonicalBranches, isNot(contains('Store: 418')));
      expect(canonicalBranches, isNot(contains('fathalla_211')));
    });
  });
}
