// TAG-140: the rep's campaign choice survives live campaign updates.
import 'package:al_mraay/features/client_portal/domain/campaign_picker_mode.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const three = ['a', 'b', 'c'];

  test('first load with several campaigns stays auto (page default)', () {
    expect(autoModeAfterSnapshot(currentAuto: true, previousActiveId: null, campaignIds: three), isTrue);
  });

  test('a picked campaign stays picked when another campaign updates (e.g. a claim)', () {
    expect(autoModeAfterSnapshot(currentAuto: false, previousActiveId: 'a', campaignIds: three), isFalse);
  });

  test('auto chosen by the rep stays auto', () {
    expect(autoModeAfterSnapshot(currentAuto: true, previousActiveId: 'a', campaignIds: three), isTrue);
  });

  test('the picked campaign is gone and several are left: back to auto', () {
    expect(autoModeAfterSnapshot(currentAuto: false, previousActiveId: 'a', campaignIds: ['b', 'c']), isTrue);
  });

  test('the picked campaign is gone and one is left: single campaign, no auto', () {
    expect(autoModeAfterSnapshot(currentAuto: false, previousActiveId: 'a', campaignIds: ['b']), isFalse);
  });

  test('one campaign grows to two after a pick: the pick stays', () {
    expect(autoModeAfterSnapshot(currentAuto: false, previousActiveId: 'a', campaignIds: ['a', 'b']), isFalse);
  });
}
