import 'dart:io';

import 'package:al_mraay/features/admin/domain/campaign_wizard.dart';
import 'package:al_mraay/features/admin/presentation/widgets/campaign_wizard_header.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// TAG-36: the campaign page is split into 5 steps. Every step stays mounted
// (Offstage), so going back loses nothing and Save still validates all fields.

void main() {
  test('five steps in the agreed order', () {
    expect(CampaignWizard.steps.map((s) => s.title), [
      'بيانات الحملة',
      'الفروع',
      'الهدايا والمخزون',
      'القواعد',
      'المراجعة والحفظ',
    ]);
    expect(CampaignWizard.clamp(-1), 0);
    expect(CampaignWizard.clamp(9), CampaignWizard.last);
    expect(CampaignWizard.isLast(4), isTrue);
    expect(CampaignWizard.isLast(3), isFalse);
  });

  testWidgets('header shows every step and reports taps', (tester) async {
    int? tapped;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: CampaignWizardHeader(step: 1, onStep: (i) => tapped = i)),
      ),
    );
    for (final s in CampaignWizard.steps) {
      expect(find.text(s.title), findsOneWidget);
    }
    expect(find.textContaining('خطوة 2 من 5'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('campaign-step-3')));
    expect(tapped, 3);
  });

  group('create_event_screen layout', () {
    final src = File('lib/features/admin/presentation/create_event_screen.dart').readAsStringSync();
    final body = src.substring(src.indexOf('Widget _buildFormBody('));
    int at(String needle) {
      final i = body.indexOf(needle);
      expect(i, greaterThanOrEqualTo(0), reason: 'missing: $needle');
      return i;
    }

    test('each section sits in its step, in order', () {
      final steps = [for (var i = 0; i < 5; i++) at('_wizardStepBody(\n                  $i,')];
      for (var i = 1; i < steps.length; i++) {
        expect(steps[i], greaterThan(steps[i - 1]));
      }
      bool inStep(int step, String needle) {
        final i = at(needle);
        final end = step + 1 < steps.length ? steps[step + 1] : body.length;
        return i > steps[step] && i < end;
      }

      expect(inStep(0, "labelText: 'اسم الحملة"), isTrue);
      expect(inStep(0, '// Section 2: Date range selectors'), isTrue);
      expect(inStep(1, '_buildRetailChainSection('), isTrue);
      expect(inStep(2, '_buildPrizeAllocationSection('), isTrue);
      expect(inStep(3, '_buildUnifiedAiAndRulesStudio('), isTrue);
      expect(inStep(4, 'onPressed: _isLoading ? null : _saveDraft,'), isTrue);
      expect(inStep(4, 'onPressed: _isLoading ? null : _saveEvent,'), isTrue);
      expect(inStep(4, 'CampaignSavePendingBanner('), isTrue, reason: 'N-01 confirmation stays on the save step');
    });

    test('hidden steps stay mounted and Save jumps to the step with an error', () {
      expect(src, contains('Offstage('));
      expect(src, isNot(contains('if (_wizardStep ==')), reason: 'a removed step would drop its fields from the form');
      expect(src, contains('final step = _firstWizardStepWithError();'));
    });

    test('moving forward saves a draft quietly (C-05 phase 1)', () {
      expect(src, contains('if (forward) _saveDraft(quiet: true);'));
    });
  });
}
