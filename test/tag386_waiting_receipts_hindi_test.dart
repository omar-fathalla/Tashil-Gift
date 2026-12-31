import 'dart:io';

import 'package:al_mraay/features/client_portal/offline/rep_queue_strings.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// TAG-386: with the app in Hindi, the waiting receipts were in English.
/// Every text of [RepQueueStrings], by its name. Two counts where a text counts.
Map<String, List<String>> _all(RepQueueStrings q) {
  List<String> counted(String Function(int) f) => [f(1), f(2), f(5), f(12)];
  return {
    'offlineBanner': [q.offlineBanner],
    'ok': [q.ok],
    'waitingTitle': counted(q.waitingTitle),
    'waitingBody': counted(q.waitingBody),
    'sendingTitle': counted(q.sendingTitle),
    'sendingBody': [q.sendingBody],
    'pausedTitle': counted(q.pausedTitle),
    'pausedBody': [q.pausedBody],
    'readyTitle': counted(q.readyTitle),
    'readyBody': [q.readyBody],
    'resultTitle': counted(q.resultTitle),
    'menu': [q.menu(0), q.menu(3)],
    'tellBefore': [q.tellBefore(''), q.tellBefore('31/12')],
    'unreadable': counted(q.unreadable),
    'tail': [q.tail('123')],
    'receiptOf': [q.receiptOf('1')],
    'otherCompany': [q.otherCompany('1')],
    'purged': counted(q.purged),
    'changeCompany': counted(q.changeCompany),
    'resultBody': [q.resultBody],
    'phoneNeeded': [q.phoneNeeded],
    'phoneMissing': [q.phoneMissing],
    'checkTitle': [q.checkTitle],
    'checkQuestion': [q.checkQuestion],
    'checkNumber': [q.checkNumber],
    'checkItems': [q.checkItems],
    'checkNote': [q.checkNote],
    'checkYes': [q.checkYes],
    'photographAgain': [q.photographAgain],
    'keptTitle': [q.keptTitle],
    'notAcceptedYet': [q.notAcceptedYet],
    'tellCustomer': [q.tellCustomer],
    'tellNotSure': [q.tellNotSure],
    'tellStock': [q.tellStock],
    'tellCall': [q.tellCall],
    'tellPaper': [q.tellPaper],
    'told': [q.told],
    'listTitle': [q.listTitle],
    'listEmpty': [q.listEmpty],
    'listOffline': [q.listOffline],
    'listSending': [q.listSending],
    'listPaused': [q.listPaused],
    'unreadableOk': [q.unreadableOk],
    'customer': [q.customer],
    'receipt': [q.receipt],
    'lineWaiting': [q.lineWaiting],
    'lineWaitingNet': [q.lineWaitingNet],
    'lineSending': [q.lineSending],
    'linePaused': [q.linePaused],
    'lineArrived': [q.lineArrived],
    'lineAccepted': [q.lineAccepted],
    'lineStock': [q.lineStock],
    'lineDuplicate': [q.lineDuplicate],
    'lineEnded': [q.lineEnded],
    'lineRefused': [q.lineRefused],
    'lineWrongRep': [q.lineWrongRep],
    'actionOpen': [q.actionOpen],
    'actionCheck': [q.actionCheck],
    'chances': [q.chances],
    'lastPlayDay': [q.lastPlayDay],
    'callToReturn': [q.callToReturn],
    'gameNeedsTap': [q.gameNeedsTap],
    'noGiftWithout': [q.noGiftWithout],
    'customerHere': [q.customerHere],
    'call': [q.call],
    'counted': [q.counted],
    'needed': [q.needed],
    'refusedTitle': [q.refusedTitle],
    'retakeHint': [q.retakeHint],
    'closeHint': [q.closeHint],
    'close': [q.close],
    'photographed': [q.photographed],
    'arrivedAt': [q.arrivedAt],
    'endedTitle': [q.endedTitle],
    'endedNoGift': [q.endedNoGift],
    'endedClock': [q.endedClock],
    'branch': [q.branch],
    'branchGifts': [q.branchGifts],
    'stockTitle': [q.stockTitle],
    'stockKept': [q.stockKept],
    'stockRetry': [q.stockRetry],
    'stockNoOther': [q.stockNoOther],
    'tryAgain': [q.tryAgain],
    'wrongRepTitle': [q.wrongRepTitle],
    'wrongRepBody': [q.wrongRepBody],
    'wrongRepKept': [q.wrongRepKept],
    'closeHintPhoto': [q.closeHintPhoto],
    'photoLostTitle': [q.photoLostTitle],
    'photoLostBody': [q.photoLostBody],
    'otherCompanyLine': [q.otherCompanyLine],
    'needsNet': [q.needsNet],
    'openFailed': [q.openFailed],
    'noPhone': [q.noPhone],
    'full': [q.full],
    'noSpace': [q.noSpace],
    'samePhoto': [q.samePhoto],
    'notKept': [q.notKept],
    'replaceTitle': [q.replaceTitle],
    'replaceBody': [q.replaceBody],
    'goOn': [q.goOn],
    'cancel': [q.cancel],
    'openTitle': [q.openTitle],
    'endsSoon': [q.endsSoon],
    'unreadableTitle': [q.unreadableTitle],
    'changeTitle': [q.changeTitle],
  };
}

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('the list above has every text of the file', () {
    final source = File(
      'lib/features/client_portal/offline/rep_queue_strings.dart',
    ).readAsStringSync();
    final names = {
      for (final m in RegExp(r'^  String (?:get )?([a-zA-Z]\w*)', multiLine: true).allMatches(source))
        m.group(1)!,
    };
    expect(names, _all(const RepQueueStrings('en')).keys.toSet());
  });

  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    test('every text is Hindi in the Hindi app (${platform.name})', () {
      debugDefaultTargetPlatformOverride = platform;
      final hi = _all(const RepQueueStrings('hi'));
      for (final MapEntry(key: name, value: texts) in hi.entries) {
        for (final text in texts) {
          expect(text, matches(RegExp(r'[\u0900-\u097F]')), reason: name);
          expect(text, isNot(matches(RegExp(r'[A-Za-z\u0600-\u06FF]'))), reason: name);
        }
      }
    });
  }

  test('a count, a day and a name stay in the Hindi text', () {
    const q = RepQueueStrings('hi');
    for (final f in [
      q.waitingTitle, q.sendingTitle, q.pausedTitle, q.readyTitle, q.resultTitle,
      q.menu, q.unreadable, q.purged, q.changeCompany,
    ]) {
      expect(f(12), contains('12'));
    }
    expect(q.tellBefore('31/12'), contains('31/12'));
    expect(q.tail('123'), contains('123'));
    expect(q.receiptOf('Omar'), contains('Omar'));
    expect(q.otherCompany('Acme'), contains('Acme'));
  });
}
