// TAG-143: the rep page's welcome card follows the picker. In auto mode it
// names all company offers (not the last picked campaign) and shows no single
// minimum; on one campaign it keeps the name and minimum.
import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/features/client_portal/domain/campaign_picker_mode.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ar = AppStrings('ar');

  ({String name, double? minSpend}) line({
    required bool autoMode,
    required int count,
    String name = 'حملة تجربة شغالة',
    double min = 150,
  }) => repWelcomeCampaignLine(
    autoAll: isAutoAllSelected(autoMode: autoMode, campaignCount: count),
    campaignName: name,
    minimumSpend: min,
    autoAllLabel: ar.repAutoAllCampaigns,
  );

  test('pick a campaign, then auto: all offers and no minimum', () {
    final picked = line(autoMode: false, count: 2);
    expect(picked.name, 'حملة تجربة شغالة');
    expect(picked.minSpend, 150);

    final auto = line(autoMode: true, count: 2);
    expect(auto.name, 'كل عروض الشركة');
    expect(auto.minSpend, isNull);
  });

  test('back to a campaign: its name and minimum come back', () {
    final back = line(autoMode: false, count: 3, name: 'عرض ب', min: 400);
    expect(back.name, 'عرض ب');
    expect(back.minSpend, 400);
  });

  test('first load is auto with several campaigns: all offers', () {
    expect(line(autoMode: true, count: 3).name, 'كل عروض الشركة');
  });

  test('one campaign: its own name even though the page starts in auto', () {
    final one = line(autoMode: true, count: 1);
    expect(one.name, 'حملة تجربة شغالة');
    expect(one.minSpend, 150);
  });

  test('campaign without a minimum shows no minimum line', () {
    expect(line(autoMode: false, count: 2, min: 0).minSpend, isNull);
  });

  test('a live update while on auto keeps the all-offers line (TAG-140)', () {
    final autoAfter = autoModeAfterSnapshot(
      currentAuto: true,
      previousActiveId: 'a',
      campaignIds: const ['a', 'b'],
    );
    final shown = repWelcomeCampaignLine(
      autoAll: isAutoAllSelected(autoMode: autoAfter, campaignCount: 2),
      campaignName: 'a',
      minimumSpend: 150,
      autoAllLabel: ar.repAutoAllCampaigns,
    );
    expect(shown.name, 'كل عروض الشركة');
  });

  test('texts exist in ar, en and hi', () {
    for (final lang in ['ar', 'en', 'hi']) {
      final s = AppStrings(lang);
      expect(s.repAutoAllCampaigns, isNotEmpty);
      expect(s.repAutoAllCampaignsOption, isNotEmpty);
    }
    expect(AppStrings('en').repAutoAllCampaigns, 'All company offers');
    expect(ar.repAutoAllCampaignsOption, 'كل عروض الشركة (تلقائي)');
  });
}
