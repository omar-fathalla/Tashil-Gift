// TAG-307: the words of a refusal, shared by the app and the server's scan.
import 'package:al_mraay/core/localization/rep_label.dart';
import 'package:al_mraay/core/scan/refusal.dart';
import 'package:al_mraay/features/client_portal/domain/server_issue.dart';
import 'package:al_mraay/features/client_portal/offline/rep_queue_item.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/receipt_issue_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every refusal has its words in the three languages', () {
    for (final MapEntry(:key, :value) in refusalTexts.entries) {
      for (final texts in [value.title, value.hint]) {
        expect(texts.keys, ['ar', 'en', 'hi'], reason: key.name);
        expect(texts['hi'], matches(RegExp(r'^[\u0900-\u097F ,.()\u200C\u200D-]+$')), reason: key.name);
        expect(texts['en'], isNot(matches(RegExp('[\u0600-\u06FF]'))), reason: key.name);
        // A button is named by the app's own word.
        for (final webWord in ['حاول مرة أخرى', 'إعادة التصوير', 'Retake photo', 'Play the remaining chance']) {
          expect(texts.values.join(' '), isNot(contains(webWord)), reason: key.name);
        }
      }
      expect(ServerIssue.parse(value.toJson(key.name))!.action, value.action, reason: key.name);
      final spec = receiptIssueSpecs[key]!;
      expect([spec.titleAr, spec.titleEn, spec.hintAr, spec.hintEn, spec.action],
          [value.title['ar'], value.title['en'], value.hint['ar'], value.hint['en'], value.action]);
    }
  });

  test('odd answers', () {
    expect(ServerIssue.parse(null), isNull);
    expect(ServerIssue.parse('x'), isNull);
    expect(ServerIssue.parse({'title': {'ar': 'س'}}), isNull);
    for (final action in [null, 'reloadPage', 'resume', 'playRemaining', 'dance', 3]) {
      expect(ServerIssue.parse({'code': 'x', 'action': action})!.action, ReceiptIssueAction.close, reason: '$action');
    }
    final i = ServerIssue.parse({
      'code': 'wrongBranch',
      'title': {'ar': 'أ', 'en': 'A', 'hi': ' '},
      'hint': {'hi': 'ह'},
    })!;
    expect(i.kind, ReceiptIssueKind.wrongBranch);
    expect(i.titles, {'ar': 'أ', 'en': 'A'});
    expect(i.messageLang('hi'), 'en', reason: 'half a Hindi message is shown in English');
    expect(ServerIssue.parse({'code': 'appCheck'})!.kind, ReceiptIssueKind.generic, reason: 'not a refusal');
  });

  test('a kept receipt shows the reason in the language of the phone', () {
    final item = RepQueueItem.fromJson({
      ...RepQueueItem(
        id: 'c', uid: 'u', slug: 's', campaignId: 'e', campaignName: 'n', auto: false, cutoffMs: 1,
        capturedAtMs: 1, sha256: const [], name: '', phone: '',
      ).toJson(),
      'reason': 'مرتجع', 'reasonCode': 'returnSlip', 'reasonTitles': {'ar': 'مرتجع', 'en': 'Return', 'hi': 'वापसी'},
    });
    expect(item.reasonIn('hi'), 'वापसी');
    final again = RepQueueItem.fromJson(item.toJson());
    expect([again.reason, again.reasonCode, again.reasonIn('en')], ['مرتجع', 'returnSlip', 'Return']);
    again.reasonTitles = null;
    expect(again.reasonIn('hi'), 'مرتجع');
  });

  testWidgets('a long Hindi message on a small phone: the button is in view', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ReceiptIssueDialog(
          kind: ReceiptIssueKind.generic, isArabic: false, lang: 'hi', action: ReceiptIssueAction.retake,
          titleOverride: 'रसीद की तारीख ऑफ़र की अवधि से बाहर है ' * 3,
          subtitleOverride: 'केवल अभियान की अवधि की रसीदें स्वीकार होती हैं। ' * 20,
        ),
      ),
    ));
    expect(t.takeException(), isNull);
    expect(t.getRect(find.byType(FilledButton)).bottom, lessThan(640));
    expect(RepLabel.retake.hi, isNotEmpty);
  });
}
