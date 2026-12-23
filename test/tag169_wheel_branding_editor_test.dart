// TAG-169: choosing the wheel's brand colour and logos in the campaign editor.
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:al_mraay/features/admin/presentation/widgets/campaign_wheel_branding_editor.dart';

final _png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);
final _svg = Uint8List.fromList('<svg xmlns="x"></svg>'.codeUnits);

class _Host extends StatefulWidget {
  const _Host({required this.pick, required this.upload, this.logos = const []});
  final Future<List<PickedLogo>> Function() pick;
  final Future<String> Function(Uint8List, WheelLogoType) upload;
  final List<String> logos;
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  String color = '';
  late List<String> logos = widget.logos;
  bool busy = false;
  @override
  Widget build(BuildContext context) => MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: CampaignWheelBrandingEditor(
              brandColor: color,
              logoUrls: logos,
              onColorChanged: (c) => setState(() => color = c),
              onLogosChanged: (l) => setState(() => logos = l),
              onBusyChanged: (b) => setState(() => busy = b),
              upload: widget.upload,
              pick: widget.pick,
            ),
          ),
        ),
      );
}

void main() {
  Future<_HostState> open(WidgetTester tester, _Host host) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 1200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host);
    return tester.state<_HostState>(find.byType(_Host));
  }

  Future<List<PickedLogo>> nothing() async => const [];
  Future<String> noUpload(Uint8List b, WheelLogoType t) => throw StateError('no upload expected');

  testWidgets('colour: preset, typed, half typed, and back to the app colour', (tester) async {
    final host = await open(tester, _Host(pick: nothing, upload: noUpload));
    await tester.tap(find.byKey(const ValueKey('wheel_brand_#EF6C00')));
    await tester.pump();
    expect(host.color, '#EF6C00');

    final field = find.byKey(const ValueKey('wheel_brand_hex'));
    await tester.enterText(field, '#12');
    await tester.pump();
    expect(host.color, '#EF6C00');
    expect(find.text('اكتبه بالشكل #RRGGBB'), findsOneWidget);
    await tester.enterText(field, '#ffaa00');
    await tester.pump();
    expect(host.color, '#FFAA00');
    expect(find.text('اكتبه بالشكل #RRGGBB'), findsNothing);

    await tester.tap(find.text('لون التطبيق'));
    await tester.pump();
    expect(host.color, '');
  });

  testWidgets('good files are added in order; SVG and a failed upload are named', (tester) async {
    var n = 0;
    final host = await open(
      tester,
      _Host(
        pick: () async => [
          (name: 'a.png', bytes: _png),
          (name: 'fake.png', bytes: _svg),
          (name: 'net.png', bytes: _png),
          (name: 'c.png', bytes: _png),
        ],
        upload: (bytes, type) async {
          expect(type, WheelLogoType.png);
          if (++n == 2) throw TimeoutException('net');
          return 'https://l.test/$n.png';
        },
      ),
    );
    await tester.tap(find.text('إضافة لوجوهات'));
    await tester.pumpAndSettle();
    expect(host.logos, ['https://l.test/1.png', 'https://l.test/3.png']);
    expect(host.busy, isFalse);
    expect(find.textContaining('fake.png'), findsOneWidget);
    expect(find.textContaining('net.png'), findsOneWidget);
  });

  testWidgets('saving is held while a logo is uploading', (tester) async {
    final done = Completer<String>();
    final host = await open(
      tester,
      _Host(pick: () async => [(name: 'a.png', bytes: _png)], upload: (_, _) => done.future),
    );
    await tester.tap(find.text('إضافة لوجوهات'));
    await tester.pump();
    await tester.pump();
    expect(host.busy, isTrue);
    done.complete('https://l.test/1.png');
    await tester.pumpAndSettle();
    expect(host.busy, isFalse);
    expect(host.logos, hasLength(1));
  });

  testWidgets('never more than 8, and logos can be moved and removed', (tester) async {
    final host = await open(
      tester,
      _Host(
        logos: [for (var i = 0; i < 7; i++) 'https://l.test/$i.png'],
        pick: () async => [(name: 'x.png', bytes: _png), (name: 'y.png', bytes: _png)],
        upload: (_, _) async => 'https://l.test/new.png',
      ),
    );
    await tester.tap(find.text('إضافة لوجوهات'));
    await tester.pumpAndSettle();
    expect(host.logos, hasLength(8));
    expect(find.textContaining('أقصى عدد 8'), findsOneWidget);

    await tester.tap(find.byTooltip('قدّم اللوجو').at(1));
    await tester.pump();
    expect(host.logos.take(2), ['https://l.test/1.png', 'https://l.test/0.png']);
    await tester.tap(find.byTooltip('شيل اللوجو').first);
    await tester.pump();
    expect(host.logos, hasLength(7));
    expect(host.logos.first, 'https://l.test/0.png');
  });

  testWidgets('TAG-174: GIF is named, and a half typed colour stops the form', (tester) async {
    final form = GlobalKey<FormState>();
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(900, 1200);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(Directionality(
      textDirection: TextDirection.rtl,
      child: Form(key: form, child: _Host(pick: nothing, upload: noUpload)),
    ));
    expect(find.textContaining('GIF'), findsOneWidget);
    expect(form.currentState!.validate(), isTrue);

    final field = find.byKey(const ValueKey('wheel_brand_hex'));
    for (final bad in ['#12', 'orange']) {
      await tester.enterText(field, bad);
      await tester.pump();
      expect(form.currentState!.validate(), isFalse, reason: bad);
    }
    await tester.tap(find.byKey(const ValueKey('wheel_brand_#EF6C00')));
    await tester.pump();
    expect(form.currentState!.validate(), isTrue);
    expect(find.text('اكتبه بالشكل #RRGGBB'), findsNothing);
    await tester.enterText(field, '');
    await tester.pump();
    expect(form.currentState!.validate(), isTrue);
  });

  testWidgets('TAG-174: closing the editor during an upload releases the save', (tester) async {
    final done = Completer<String>();
    final busy = <bool>[];
    Widget editor() => MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: CampaignWheelBrandingEditor(
                brandColor: '',
                logoUrls: const [],
                onColorChanged: (_) {},
                onLogosChanged: (_) => fail('the editor is closed'),
                onBusyChanged: busy.add,
                upload: (_, _) => done.future,
                pick: () async => [(name: 'a.png', bytes: _png)],
              ),
            ),
          ),
        );
    await tester.pumpWidget(editor());
    await tester.tap(find.text('إضافة لوجوهات'));
    await tester.pump();
    await tester.pumpWidget(const SizedBox());
    done.complete('https://l.test/1.png');
    await tester.pump();
    expect(busy, [true, false]);
    expect(tester.takeException(), isNull);
  });
}
