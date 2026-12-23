// TAG-169: campaign brand colour and wheel logos as data, and the wheel colours.
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/core/design/color_schemes.dart';
import 'package:al_mraay/core/design/tokens.dart';
import 'package:al_mraay/features/admin/domain/campaign_branding.dart';
import 'package:al_mraay/features/admin/domain/campaign_edit_save.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/games/domain/wheel_palette.dart';

EventModel campaign({String color = '', List<String> logos = const []}) => EventModel(
      id: 'e1',
      eventName: 'مهرجان',
      targetCompany: 'شركة',
      minimumSpend: 350,
      brandColor: color,
      wheelLogoUrls: logos,
    );

void main() {
  group('campaign fields', () {
    test('an old campaign without the fields has no colour and no logos', () {
      final e = EventModel.fromFirestoreMap('e1', {'eventName': 'x', 'targetCompany': 'y'});
      expect(e.brandColor, '');
      expect(e.wheelLogoUrls, isEmpty);
    });

    test('odd stored values never break the page', () {
      final e = EventModel.fromFirestoreMap('e1', {
        'eventName': 'x',
        'brandColor': 12,
        'wheelLogoUrls': ['http://a/b.png', 5, null, ' https://a/1.png ', 'https://a/1.png', 'not a link'],
      });
      expect(e.brandColor, '');
      expect(e.wheelLogoUrls, ['https://a/1.png']);
      expect(EventModel.fromFirestoreMap('e1', {'wheelLogoUrls': 'x'}).wheelLogoUrls, isEmpty);
      expect(CampaignBranding.normalizeColor('orange'), '');
      expect(CampaignBranding.normalizeColor('ef6c00'), '#EF6C00');
      expect(
        CampaignBranding.normalizeLogos([for (var i = 0; i < 12; i++) 'https://a/$i.png']),
        hasLength(CampaignBranding.maxWheelLogos),
      );
    });

    test('colour text and colour value round trip', () {
      expect(CampaignBranding.parseColor('#EF6C00'), const Color(0xFFEF6C00));
      expect(CampaignBranding.toHex(const Color(0xFF00838F)), '#00838F');
      expect(CampaignBranding.parseColor(''), isNull);
    });

    test('saved and read back, and always written so they can be cleared', () {
      final saved = campaign(color: '#EF6C00', logos: ['https://a/1.png']).toFirestore();
      final back = EventModel.fromFirestoreMap('e1', saved);
      expect(back.brandColor, '#EF6C00');
      expect(back.wheelLogoUrls, ['https://a/1.png']);
      expect(campaign().toFirestore(), containsPair('brandColor', ''));
      expect(campaign().toFirestore(), containsPair('wheelLogoUrls', isEmpty));
    });

    test('an edit sends only what changed, including a clear', () {
      final opened = campaign(color: '#EF6C00', logos: ['https://a/1.png', 'https://a/2.png']);
      Map<String, dynamic> fieldsFor(EventModel draft) => Map<String, dynamic>.from(
          CampaignEditSave.buildRequest(draft: draft, opened: opened, saveToken: 't')['fields'] as Map);

      final untouched = fieldsFor(opened.copyWith(eventName: 'اسم جديد'));
      expect(untouched.keys, isNot(contains('brandColor')));
      expect(untouched.keys, isNot(contains('wheelLogoUrls')));

      final cleared = fieldsFor(opened.copyWith(brandColor: '', wheelLogoUrls: ['https://a/2.png']));
      expect(cleared['brandColor'], '');
      expect(cleared['wheelLogoUrls'], ['https://a/2.png']);
    });
  });

  group('wheel colours', () {
    final seeds = [
      ...storeColorPresets,
      const Color(0xFFFFEB3B), // yellow
      const Color(0xFF0B6B3A), // app green
      const Color(0xFF808080),
      const Color(0xFF000000),
      const Color(0xFFFFFFFF),
    ];

    test('gift names are readable on every slice of every colour', () {
      for (final seed in seeds) {
        final palette = WheelPalette.of(seed);
        for (final count in [1, 2, 3, 9, 12, 20]) {
          for (final slice in palette.slices(count)) {
            expect(contrastRatio(slice, palette.onLight), greaterThanOrEqualTo(4.5), reason: '$seed $count');
          }
        }
        expect(contrastRatio(palette.action, palette.onLight), greaterThanOrEqualTo(4.5));
        expect(contrastRatio(palette.hub, palette.onHub), greaterThanOrEqualTo(3));
      }
    });

    test('slices next to each other never share a colour', () {
      for (final seed in seeds) {
        for (var count = 2; count <= 20; count++) {
          final slices = WheelPalette.of(seed).slices(count);
          expect(slices, hasLength(count));
          for (var i = 0; i < count; i++) {
            expect(slices[i], isNot(slices[(i + 1) % count]), reason: '$seed $count/$i');
          }
        }
      }
    });

    test('orange stays orange and grey stays grey', () {
      for (final slice in WheelPalette.of(const Color(0xFFEF6C00)).slices(9)) {
        final hue = HSLColor.fromColor(slice).hue;
        expect(hue, inInclusiveRange(10, 45));
      }
      for (final slice in WheelPalette.of(const Color(0xFF808080)).slices(9)) {
        expect(HSVColor.fromColor(slice).saturation, lessThan(0.05));
      }
    });
  });
}
