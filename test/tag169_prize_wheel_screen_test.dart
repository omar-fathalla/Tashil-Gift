// TAG-169: the wheel fills the screen, its names stay inside, the campaign's
// logos are equal squares that never move, and a running spin survives a
// layout change.
import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_fortune_wheel/flutter_fortune_wheel.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:al_mraay/core/animations/m3_motion.dart';
import 'package:al_mraay/core/services/company_gifts_service.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/game_audio_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/core/widgets/game_sound_controls.dart';
import 'package:al_mraay/core/widgets/switch_point_branding.dart';
import 'package:al_mraay/features/games/presentation/game_demo_banner.dart';
import 'package:al_mraay/features/games/presentation/spin_the_wheel_screen.dart';
import 'package:al_mraay/features/games/presentation/widgets/prize_wheel.dart';
import 'package:al_mraay/features/games/presentation/widgets/wheel_logo_strip.dart';

const _names = [
  'شامبو كلير للرجال ضد القشرة 400 مل',
  'فواتشر 50 جنيه',
  'طقم حافظات طعام زجاج 5 قطع',
  'كيت كات',
  'ساعة يد فاخرة',
  'كوب حراري ستانلس',
  'خلاط كهربائي 600 وات بمطحنة',
  'شاشة ذكية',
  'فواتشر 100 جنيه',
  'بسكويت أولكر بالشوكولاتة',
  'طقم أكواب',
  'عرض خاص على منتجات العناية الشخصية',
];

List<String> logos(int n) => [for (var i = 0; i < n; i++) 'https://logos.test/$i.png'];

/// Serves one image to every https link except the ones with "broken".
class _FakeHttp extends Fake implements HttpClient {
  _FakeHttp(this.png);
  final Uint8List png;
  @override
  set autoUncompress(bool value) {}
  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakeRequest(png, !url.path.contains('broken'));
}

class _FakeRequest extends Fake implements HttpClientRequest {
  _FakeRequest(this.png, this.ok);
  final Uint8List png;
  final bool ok;
  @override
  final HttpHeaders headers = _FakeHeaders();
  @override
  Future<HttpClientResponse> close() async => _FakeResponse(png, ok);
}

class _FakeHeaders extends Fake implements HttpHeaders {}

class _FakeResponse extends Fake implements HttpClientResponse {
  _FakeResponse(this.png, this.ok);
  final Uint8List png;
  final bool ok;
  @override
  int get statusCode => ok ? 200 : 404;
  @override
  int get contentLength => png.length;
  @override
  HttpClientResponseCompressionState get compressionState => HttpClientResponseCompressionState.notCompressed;
  @override
  StreamSubscription<List<int>> listen(void Function(List<int>)? onData,
          {Function? onError, void Function()? onDone, bool? cancelOnError}) =>
      Stream<List<int>>.value(png).listen(onData, onError: onError, onDone: onDone, cancelOnError: cancelOnError);
  @override
  Future<E> drain<E>([E? futureValue]) async => futureValue as E;
}

class _FakeGifts extends CompanyGiftsService {
  _FakeGifts(super.firestore, this.prize);
  final String prize;
  int claims = 0;
  @override
  Future<WheelSpinResult> claimWheelSpin({
    required String eventId,
    required String receiptId,
    required List<String> candidates,
    required int spinIndex,
    String? branchId,
    Map<String, dynamic>? receiptPatch,
  }) async {
    claims++;
    return WheelSpinResult(giftId: 'g', giftName: prize, label: prize);
  }
}

void main() {
  late Uint8List png;

  setUpAll(() async {
    TestWidgetsFlutterBinding.ensureInitialized();
    GoogleFonts.config.allowRuntimeFetching = false;
    // The real font: the test font is much wider than Cairo.
    final font = File('assets/fonts/cairo/Cairo-Variable.ttf').readAsBytesSync();
    for (final family in ['Cairo_regular', 'Cairo_500', 'Cairo_600', 'Cairo_700', 'Cairo']) {
      await (FontLoader(family)..addFont(Future.value(ByteData.sublistView(font)))).load();
    }
    final recorder = ui.PictureRecorder();
    Canvas(recorder).drawRect(const Rect.fromLTWH(0, 0, 40, 20), Paint()..color = Colors.red);
    final image = await recorder.endRecording().toImage(40, 20);
    png = (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer.asUint8List();
  });

  setUp(() => debugNetworkImageHttpClientProvider = () => _FakeHttp(png));

  void size(WidgetTester tester, Size value) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = value;
    addTearDown(tester.view.reset);
  }

  Widget app(Widget screen, {List<Override> overrides = const []}) => ProviderScope(
        overrides: [
          soundEnabledProvider.overrideWith((ref) => false),
          if (overrides.isEmpty) firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
          ...overrides,
        ],
        child: MaterialApp(theme: AppTheme.lightTheme, home: screen),
      );

  /// The tests finish before Flutter checks this debug variable.
  void testScreen(String name, Future<void> Function(WidgetTester) body) {
    testWidgets(name, (tester) async {
      try {
        await body(tester);
      } finally {
        await tester.pumpWidget(const SizedBox());
        imageCache.clear();
        debugNetworkImageHttpClientProvider = null;
      }
    });
  }

  Rect wheelRect(WidgetTester tester) => tester.getRect(find.byType(FortuneWheel));

  for (final screen in const [Size(360, 640), Size(412, 915), Size(800, 1130), Size(1280, 720), Size(915, 412)]) {
    for (final count in [2, 9, 12]) {
      testScreen('${screen.width.toInt()}x${screen.height.toInt()} with $count gifts and 8 logos', (tester) async {
        size(tester, screen);
        await tester.pumpWidget(app(SpinTheWheelScreen(
          prizes: _names.sublist(0, count),
          brandColor: '#EF6C00',
          wheelLogoUrls: logos(8),
        )));
        await tester.pump(const Duration(milliseconds: 100));
        expect(tester.takeException(), isNull);

        final button = tester.getRect(find.byType(M3ActionButton));
        expect(button.top, greaterThanOrEqualTo(0));
        expect(button.bottom, lessThanOrEqualTo(screen.height), reason: 'spin button is off screen');

        final wheel = wheelRect(tester);
        expect(wheel.left, greaterThanOrEqualTo(0));
        expect(wheel.right, lessThanOrEqualTo(screen.width));
        expect(wheel.width, closeTo(wheel.height, 0.5));
        expect(wheel.overlaps(button), isFalse);

        // No name is cut, and none is too small to read.
        final labels = tester.renderObjectList<RenderParagraph>(
          find.descendant(of: find.byType(FortuneWheel), matching: find.byType(RichText)),
        );
        for (final label in labels) {
          final text = label.text.toPlainText();
          if (!_names.contains(text)) continue;
          expect(label.didExceedMaxLines, isFalse, reason: '$text is cut at ${wheel.width}');
        }
      });
    }
  }

  testScreen('the wheel grows with the screen', (tester) async {
    Future<double> widthAt(Size s) async {
      size(tester, s);
      await tester.pumpWidget(app(SpinTheWheelScreen(prizes: _names)));
      await tester.pump(const Duration(milliseconds: 100));
      return wheelRect(tester).width;
    }

    final phone = await widthAt(const Size(412, 915));
    final tablet = await widthAt(const Size(800, 1130));
    expect(phone, greaterThan(350));
    expect(tablet, greaterThan(650));
    expect(WheelLabels.fit(_names, tablet / 2).fontSize, greaterThan(WheelLabels.fit(_names, phone / 2).fontSize));
  });

  testScreen('logos are equal squares and do not move during a spin', (tester) async {
    size(tester, const Size(800, 1130));
    await tester.pumpWidget(app(SpinTheWheelScreen(
      isDemo: true,
      prizes: _names,
      wheelLogoUrls: logos(8),
    )));
    await tester.pump(const Duration(milliseconds: 100));
    List<Rect> tiles() => [
          for (final url in logos(8)) tester.getRect(find.byKey(ValueKey('wheel_logo_$url'))),
        ];
    final before = tiles();
    for (final tile in before) {
      expect(tile.width, closeTo(before.first.width, 0.01));
      expect(tile.height, closeTo(before.first.width, 0.01));
    }

    await tester.tap(find.byType(M3ActionButton));
    await tester.pump();
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(seconds: 2));
      expect(tiles(), before);
    }
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 1));
    expect(tiles(), before);
  });

  testScreen('a broken logo leaves no empty square', (tester) async {
    size(tester, const Size(412, 915));
    await tester.pumpWidget(app(SpinTheWheelScreen(
      prizes: _names,
      wheelLogoUrls: const ['https://logos.test/1.png', 'https://logos.test/broken.png'],
    )));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await tester.pump();
    await tester.pump();
    expect(find.byKey(const ValueKey('wheel_logo_https://logos.test/1.png')), findsOneWidget);
    expect(find.byKey(const ValueKey('wheel_logo_https://logos.test/broken.png')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(milliseconds: 1)); // sound download timer (TAG-251)
  });

  testScreen('colour and logos come from the campaign, also without tracked stock', (tester) async {
    size(tester, const Size(412, 915));
    final db = FakeFirebaseFirestore();
    await db.collection('events').doc('saada').set({
      'eventName': 'مهرجان السعاده',
      'companySlug': '2027',
      'brandColor': '#EF6C00',
      'wheelLogoUrls': logos(8),
    });
    // Same company, no logos of its own.
    await db.collection('events').doc('other').set({'eventName': 'عرض تاني', 'companySlug': '2027'});
    Future<void> open(String id) async {
      await tester.pumpWidget(app(
        SpinTheWheelScreen(key: ValueKey(id), eventId: id, transactionId: 'r1', prizes: _names),
        overrides: [firestoreProvider.overrideWithValue(db)],
      ));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
    }

    await open('saada');
    expect(find.descendant(of: find.byType(WheelLogoStrip), matching: find.byType(Image)), findsNWidgets(8));
    final orange = tester.widget<PrizeWheel>(find.byType(PrizeWheel)).palette.action;
    expect(HSLColor.fromColor(orange).hue, inInclusiveRange(10, 45));

    await open('other');
    expect(find.descendant(of: find.byType(SpinTheWheelScreen), matching: find.byType(Image)), findsNothing);
    expect(tester.widget<PrizeWheel>(find.byType(PrizeWheel)).palette.action, isNot(orange));
  });

  testScreen('turning the device mid-spin keeps one spin, one claim and the right gift', (tester) async {
    size(tester, const Size(412, 915));
    final db = FakeFirebaseFirestore();
    await db.collection('events').doc('e1').set({
      'eventName': 'مهرجان',
      'brandColor': '#EF6C00',
      'wheelLogoUrls': logos(8),
      'isAllBranches': false,
      'branchIds': ['b1'],
      'branchNames': ['فرع 1'],
      'allocatedPrizes': [
        for (final (i, name) in _names.indexed)
          {
            'giftId': 'g$i',
            'name': name,
            'allocatedQuantity': 5,
            'remainingQuantity': 5,
            'branchId': 'b1',
            'branchName': 'فرع 1',
          },
      ],
    });
    final gifts = _FakeGifts(db, _names[4]);
    await tester.pumpWidget(app(
      SpinTheWheelScreen(
        eventId: 'e1',
        transactionId: 'r1',
        branchId: 'b1',
        prizes: _names,
        enableWhatsAppWinnerNotification: false,
      ),
      overrides: [
        firestoreProvider.overrideWithValue(db),
        companyGiftsServiceProvider.overrideWithValue(gifts),
      ],
    ));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(M3ActionButton));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(seconds: 3));
    final wheel = tester.element(find.byType(FortuneWheel));

    for (final turned in const [Size(915, 412), Size(412, 915), Size(1280, 720)]) {
      tester.view.physicalSize = turned;
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(tester.element(find.byType(FortuneWheel)), same(wheel));
    }
    expect(find.byType(Dialog), findsNothing, reason: 'the spin ended early');

    await tester.pump(const Duration(seconds: 9));
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(gifts.claims, 1);
    expect(find.textContaining(_names[4]), findsWidgets);
    expect(find.text('تم استلام الجائزة بنجاح'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  // TAG-174: a phone held sideways, and the small fixes beside the wheel.
  List<Rect> tileRects(WidgetTester tester) => [
        for (final url in logos(8)) tester.getRect(find.byKey(ValueKey('wheel_logo_$url'))),
      ];

  for (final chances in [1, 3]) {
    testScreen('800x360 with $chances chance(s): all shows without scrolling and stays put', (tester) async {
      size(tester, const Size(800, 360));
      await tester.pumpWidget(app(SpinTheWheelScreen(
        totalChances: chances,
        prizes: _names.sublist(0, 8),
        wheelLogoUrls: logos(8),
      )));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      final side = tester.state<ScrollableState>(
        find.ancestor(of: find.byType(WheelLogoStrip), matching: find.byType(Scrollable)).first,
      );
      expect(side.position.maxScrollExtent, 0);
      final before = tileRects(tester);
      for (final tile in before) {
        expect(tile.width, before.first.width);
        expect(tile.width, greaterThanOrEqualTo(44));
        expect(tile.bottom, lessThanOrEqualTo(360));
        expect(tile.left, greaterThanOrEqualTo(0));
      }
      final strip = tester.getRect(find.byType(WheelLogoStrip));
      await tester.tap(find.byType(M3ActionButton));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.widget<M3ActionButton>(find.byType(M3ActionButton)).isLoading, isTrue);
      expect(tester.getRect(find.byType(WheelLogoStrip)), strip);
      expect(tileRects(tester), before);
      await tester.pump(const Duration(seconds: 20));
    });
  }

  // Real names from the M31, with Chrome's address bar showing (812x331).
  const longNames = [
    'بسكويت أوريو كلاسيك عبوة عائلية 12 قطعة',
    'كيت كات شيكولاته باللبن 4 أصابع 41.5 جم',
    'نوتيلا كريمة البندق بالكاكاو 350 جم',
    'شامبو كلير للرجال ضد القشرة 400 مل',
    'عرض خاص على منتجات العناية الشخصية',
    'طقم حافظات طعام زجاج 5 قطع',
    'خلاط كهربائي 600 وات بمطحنة',
    'بسكويت أولكر بالشوكولاتة',
  ];
  for (final height in [360.0, 331.0, 300.0]) {
    testScreen('800x${height.toInt()}: 8 long names are whole and the logos fit', (tester) async {
      size(tester, Size(800, height));
      await tester.pumpWidget(app(SpinTheWheelScreen(prizes: longNames, wheelLogoUrls: logos(8))));
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      final labels = tester
          .renderObjectList<RenderParagraph>(
            find.descendant(of: find.byType(FortuneWheel), matching: find.byType(RichText)),
          )
          .where((label) => longNames.contains(label.text.toPlainText()))
          .toList();
      expect(labels, hasLength(greaterThanOrEqualTo(8)));
      for (final label in labels) {
        expect(label.didExceedMaxLines, isFalse,
            reason: '${label.text.toPlainText()} is cut at ${wheelRect(tester).width}');
      }
      for (final tile in tileRects(tester)) {
        expect(tile.bottom, lessThanOrEqualTo(height));
      }
      // The header gives its height to the wheel; its sound button stays.
      expect(find.byType(SwitchPointHeader), findsNothing);
      expect(find.byType(GameSoundToggleButton), findsOneWidget);
    });
  }

  // Distance from the wheel's centre to the closest point of the sound button.
  void expectButtonOffWheel(WidgetTester tester) {
    final wheel = wheelRect(tester);
    final button = tester.getRect(find.byType(GameSoundToggleButton));
    final nearest = Offset(
      wheel.center.dx.clamp(button.left, button.right),
      wheel.center.dy.clamp(button.top, button.bottom),
    );
    expect((nearest - wheel.center).distance, greaterThanOrEqualTo(wheel.shortestSide / 2));
    if (find.byType(WheelLogoStrip).evaluate().isNotEmpty) {
      expect(button.overlaps(tester.getRect(find.byType(WheelLogoStrip))), isFalse);
    }
  }

  for (final (width, logoCount, demo) in [(812.0, 8, false), (812.0, 0, false), (812.0, 8, true), (620.0, 8, false)]) {
    testScreen('${width.toInt()}x331, $logoCount logos, demo $demo: the sound button is off the wheel', (tester) async {
      size(tester, Size(width, 331));
      await tester.pumpWidget(
        app(SpinTheWheelScreen(prizes: longNames, wheelLogoUrls: logos(logoCount), isDemo: demo)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
      expect(find.byType(GameDemoBanner), demo ? findsOneWidget : findsNothing);
      expectButtonOffWheel(tester);
    });
  }

  testScreen('sideways without the header, the notch covers nothing', (tester) async {
    size(tester, const Size(812, 331));
    tester.view.padding = const FakeViewPadding(left: 40, right: 40, top: 10);
    addTearDown(tester.view.resetPadding);
    await tester.pumpWidget(app(SpinTheWheelScreen(prizes: longNames, wheelLogoUrls: logos(8))));
    await tester.pump(const Duration(milliseconds: 100));
    final button = tester.getRect(find.byType(GameSoundToggleButton));
    expect(button.right, lessThanOrEqualTo(812 - 40));
    expect(button.top, greaterThanOrEqualTo(10));
    for (final tile in tileRects(tester)) {
      expect(tile.left, greaterThanOrEqualTo(40));
    }
  });

  testScreen('sideways without logos leaves no gap under the button', (tester) async {
    size(tester, const Size(1280, 720));
    await tester.pumpWidget(app(SpinTheWheelScreen(prizes: _names)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(WheelLogoStrip), findsNothing);
  });

  testScreen('the button tooltip opens above it, off the logos', (tester) async {
    size(tester, const Size(1280, 720));
    await tester.pumpWidget(app(SpinTheWheelScreen(prizes: _names, wheelLogoUrls: logos(8))));
    await tester.pump(const Duration(milliseconds: 100));
    const message = 'اضغط هنا لتدوير العجلة الفائزة';
    tester.state<TooltipState>(find.ancestor(of: find.byType(M3ActionButton), matching: find.byType(Tooltip))).ensureTooltipVisible();
    await tester.pump(const Duration(seconds: 1));
    final tip = tester.getRect(find.text(message));
    expect(tip.bottom, lessThanOrEqualTo(tester.getRect(find.byType(M3ActionButton)).top + 1));
    expect(tip.overlaps(tester.getRect(find.byType(WheelLogoStrip))), isFalse);
  });

  test('a name too long for the smallest text gets all the width of three lines', () {
    const long = ['طقم أدوات مطبخ ستانلس ستيل فاخر مكون من اثنتي عشرة قطعة مع حامل خشبي وغطاء زجاجي'];
    final labels = WheelLabels.fit([...long, ..._names.sublist(0, 7)], 127);
    expect(labels.fontSize, WheelLabels.minFont);
    // Three 12.5px lines fit from 45.3 of 127; the old fallback was 50.8.
    expect(labels.innerPadding + 12.7, closeTo(45.3, 0.2));
  });
}
