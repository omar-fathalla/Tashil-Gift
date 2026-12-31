import 'dart:math' as math;

import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/admin_look.dart';

/// TAG-384: nothing is cut in the detailed receipt search on a phone, and the
/// wide window keeps its texts.
void main() {
  setUpAll(loadCairo);
  setUp(() => SharedPreferences.setMockInitialValues({}));

  for (final width in [360.0, 390.0, 1440.0]) {
    testWidgets('the number search at ${width.toInt()}', (tester) async {
      final problems = await layoutProblems((part) async {
        await pumpAdminPage(tester, const InvoicesLogScreen(), width: width, dark: false, db: FakeFirebaseFirestore(), height: 900);
        part('page');
        tester.widget<InkWell>(find.ancestor(of: find.text('بحث مفصل بالفاتورة'), matching: find.byType(InkWell)).first).onTap!();
        await settleAdmin(tester);
        part('window');
      });
      expect(problems.where((p) => p.startsWith('window')), isEmpty);

      final window = find.byType(Dialog);
      Finder inWindow(Finder f) => find.descendant(of: window, matching: f);
      for (final e in inWindow(find.byType(RichText)).evaluate()) {
        final text = e.renderObject! as RenderParagraph;
        expect(text.didExceedMaxLines, isFalse, reason: text.text.toPlainText());
      }

      final phone = width < 600;
      final question = tester.getRect(inWindow(find.textContaining('أين تجد')));
      final name = tester.getRect(inWindow(find.text('Fathalla / Retail POS')));
      final sameLine = (name.center.dy - question.center.dy).abs() < 4;
      expect(sameLine, !phone, reason: '$question $name');
      expect(inWindow(find.text(phone ? 'الكاشير' : 'الكاشير (PoS #)')), findsOneWidget);
      expect(inWindow(find.text(phone ? 'رقم الحركة' : 'رقم الحركة (Trans #)')), findsOneWidget);

      // The sample keeps the lines it was written in. A test has no monospace
      // font, so its width is counted: 0.6 of the size, plus the spacing.
      final sample = inWindow(find.textContaining('Barcode: ['));
      final text = tester.widget<Text>(sample);
      final longest = text.data!.split('\n').map((l) => l.length).reduce(math.max);
      final needed = longest * (text.style!.fontSize! * 0.6 + text.style!.letterSpacing!);
      final room = tester.renderObject<RenderParagraph>(find.descendant(of: sample, matching: find.byType(RichText))).constraints.maxWidth;
      expect(needed, lessThanOrEqualTo(room));
    });
  }
}
