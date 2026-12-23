// TAG-174: after a save the links dialog says the campaign went live only when
// it did: a new campaign, or an edit that was activated.
import 'dart:io';

import 'package:al_mraay/features/admin/domain/campaign_save_confirmation.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the two titles', () {
    expect(CampaignSaveTexts.savedTitle(wentLive: true, isAr: true), 'تم تفعيل الحملة!');
    expect(CampaignSaveTexts.savedTitle(wentLive: false, isAr: true), 'تم حفظ التعديل');
    expect(CampaignSaveTexts.savedTitle(wentLive: true, isAr: false), contains('Live'));
    expect(CampaignSaveTexts.savedTitle(wentLive: false, isAr: false), isNot(contains('Live')));
  });

  // The save needs Firebase, so the wiring is read from the source.
  test('a new campaign, an activation and a failed activation reach the dialog', () {
    final src = File('lib/features/admin/presentation/create_event_screen.dart').readAsStringSync();
    final start = src.indexOf('Future<void> _finishConfirmedSave(');
    final finish = src.substring(start, src.indexOf('Future<void> _onLateSaveConfirmed('));
    final isNew = finish.indexOf('var wentLive = widget.eventToEdit == null;');
    final activated = finish.indexOf('wentLive = activated;');
    final dialog = finish.indexOf('wentLive: wentLive');
    expect(isNew, greaterThan(0));
    expect(activated, greaterThan(isNew));
    expect(dialog, greaterThan(activated));
    expect(src, contains('CampaignSaveTexts.savedTitle(wentLive: wentLive, isAr: isAr)'));
    expect(src, isNot(contains("'تم تفعيل الحملة!'")));
  });
}
