/// TAG-271: the texts of the offline queue (Mohamed approved the Arabic ones
/// with the 8 drawings). Hindi shows the English ones.
library;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

import '../../../core/design/bidi.dart';

class RepQueueStrings {
  const RepQueueStrings(this.isAr);

  final bool isAr;

  String _(String ar, String en) => isAr ? ar : en;

  // Home.
  String get offlineBanner => _(
    'مفيش نت. صوّر عادي، والفاتورة تتحفظ على الموبايل.',
    'No internet. Take the photo as usual and the receipt is kept on the phone.',
  );
  String get ok => _('تمام', 'OK');

  /// "فاتورتين" and so on, with [one] / [two] / [many] after the count.
  String _count(int n, {required String one, required String two, required String many}) =>
      switch (n) {
        1 => 'فاتورة واحدة $one',
        2 => 'فاتورتين $two',
        >= 3 && <= 10 => '$n فواتير $many',
        _ => '$n فاتورة $many',
      };

  String waitingTitle(int n) => isAr
      ? _count(n, one: 'مستنية النت', two: 'مستنيين النت', many: 'مستنية النت')
      : (n == 1 ? '1 receipt waits for the internet' : '$n receipts wait for the internet');
  String waitingBody(int n) => _(
    '${n == 1 ? 'هتتبعت لوحدها' : 'هيتبعتوا لوحدهم'} أول ما النت يرجع',
    '${n == 1 ? 'It is' : 'They are'} sent on ${n == 1 ? 'its' : 'their'} own when the internet is back',
  );
  String sendingTitle(int n) => isAr
      ? _count(n, one: 'بتتبعت', two: 'بيتبعتوا', many: 'بتتبعت')
      : (n == 1 ? '1 receipt is being sent' : '$n receipts are being sent');
  String get sendingBody => _('تقدر تكمّل شغلك عادي', 'You can keep working');
  String pausedTitle(int n) => isAr
      ? _count(n, one: 'لسه ما اتقبلتش', two: 'لسه ما اتقبلوش', many: 'لسه ما اتقبلتش')
      : (n == 1 ? '1 receipt is not taken yet' : '$n receipts are not taken yet');
  String get pausedBody => _('هنجرّب تاني لوحدنا', 'We will try again on our own');
  String readyTitle(int n) => isAr
      ? _count(n, one: 'وصلت ومستنياك', two: 'وصلوا ومستنيينك', many: 'وصلت ومستنياك')
      : (n == 1 ? '1 receipt arrived and waits for you' : '$n receipts arrived and wait for you');
  String get readyBody =>
      _('دوس وافحصها أو خلّي العميل يلعب', 'Tap to check it or let the customer play');
  String resultTitle(int n) => isAr
      ? _count(n, one: 'محتاجة تشوفها', two: 'محتاج تشوفهم', many: 'محتاج تشوفها')
      : (n == 1 ? '1 receipt needs a look' : '$n receipts need a look');
  String get resultBody => _('دوس واعرف حصل فيها إيه', 'Tap to see what happened');
  String get phoneNeeded => _(
    'مطلوب من غير نت، علشان نعرف نكلمه',
    'Required with no internet, so we can call the customer',
  );
  String get phoneMissing => _(
    'اكتب رقم الموبايل الأول. من غير نت لازم نعرف نكلم العميل.',
    'Enter the phone number first. With no internet we must be able to call the customer.',
  );

  // Check the photo.
  String get checkTitle => _('راجع الصورة', 'Check the photo');
  String get checkQuestion => _('الكلام باين كله؟', 'Is all the text clear?');
  String get checkNumber => _('رقم الفاتورة والتاريخ', 'The receipt number and date');
  String get checkItems => _('كل الأصناف والأسعار', 'Every item and price');
  String get checkNote =>
      _('من غير نت مش هنقدر نقراها دلوقتي.', 'With no internet we cannot read it now.');
  String get checkYes => _('أيوه، احفظها', 'Keep');
  String get photographAgain => _('صوّر تاني', 'Retake');

  // Kept.
  String get keptTitle => _('محفوظة على الموبايل', 'Kept on the phone');
  String get notAcceptedYet => _('لسه ما اتقبلتش', 'Not accepted yet');
  String get tellCustomer => _('قول للعميل قبل ما يمشي', 'Tell the customer before they leave');
  String get tellNotSure => _('لسه مش أكيد إنها كسبانة', 'It is not sure to win yet');
  String tellBefore(String day) => day.isEmpty
      ? _(
          'لازم توصل ويرجع يلعب قبل ما الحملة تخلص',
          'It must arrive, and they must come back to play, before the campaign ends',
        )
      : _(
          'لازم توصل ويرجع يلعب قبل ما الحملة تخلص يوم ${Bidi.ltr(day)}',
          'It must arrive, and they must come back to play, before the campaign ends on $day',
        );
  String get tellStock =>
      _('الهدية حسب الرصيد وقت اللعب', 'The gift depends on the stock when they play');
  String get tellCall =>
      _('لو اتقبلت هنكلمك ترجع الفرع', 'If it is accepted we will call you to come back');
  String get tellPaper => _('خلّي ورقة الفاتورة معاك', 'Keep the paper receipt');
  String get told => _('قلت للعميل', 'Told');

  // List.
  String get listTitle => _('الفواتير المستنية', 'Waiting receipts');
  String menu(int n) => n == 0 ? listTitle : '$listTitle (${Bidi.ltr('$n')})';
  String get listEmpty => _('مفيش فواتير مستنية', 'No receipts are waiting');
  /// TAG-350: the iPhone sends only while the app is open.
  static bool get _openOnly => defaultTargetPlatform == TargetPlatform.iOS;

  String get listOffline => _openOnly
      ? _(
          'مفيش نت دلوقتي. افتح الأبلكيشن لما النت يرجع علشان تتبعت.',
          'No internet now. Open the app when it is back and they are sent.',
        )
      : _(
          'مفيش نت دلوقتي. اللي مستني هيتبعت لوحده أول ما يرجع.',
          'No internet now. They are sent on their own when it is back.',
        );
  String get listSending => _openOnly
      ? _(
          'النت رجع. بنبعتهم واحدة واحدة، سيب الأبلكيشن مفتوح.',
          'The internet is back. We send them one by one, so keep the app open.',
        )
      : _(
          'النت رجع. بنبعتهم واحدة واحدة، وتقدر تقفل الأبلكيشن.',
          'The internet is back. We send them one by one, and you can close the app.',
        );
  // Any refusal before the campaign's end comes here, not only a pause.
  String get listPaused => _(
    'النت شغال، بس الفواتير دي لسه ما اتقبلتش. هنجرّب تاني لوحدنا.',
    'The internet works, but these receipts are not taken yet. We will try again on our own.',
  );
  String unreadable(int n) => _(
    'فيه ${_count(n, one: 'محفوظة مش بتفتح', two: 'محفوظين مش بيفتحوا', many: 'محفوظة مش بتفتح')}. صوّرها تاني من الورقة لو العميل معاه.',
    '$n kept receipt(s) can no longer be opened. Take them again from the paper if the customer has it.',
  );
  String get unreadableOk => _('تمام، شيلها', 'Remove');
  String get customer => _('عميل', 'Customer');
  String get receipt => _('فاتورة', 'Receipt');
  String tail(String digits) => _('آخر 3 أرقام ${Bidi.ltr(digits)}', 'Phone ends with $digits');

  // One short line under each customer: what happens next, or what is wrong.
  String get lineWaiting => _('مستنية دورها، هتتبعت لوحدها', 'Waiting its turn, sent on its own');
  String get lineWaitingNet =>
      _('مفيش نت، هتتبعت لوحدها', 'No internet, sent on its own when it is back');
  String get lineSending => _('بتتبعت دلوقتي', 'Being sent now');
  String get linePaused => _('لسه ما اتقبلتش، هنجرّب تاني', 'Not taken yet, we will try again');
  String get lineArrived => _('وصلت، ولسه ما اتفحصتش', 'Arrived, not checked yet');
  String get lineAccepted =>
      _('اتقبلت، مستنية العميل ييجي يلعب', 'Accepted, waits for the customer to play');
  String get lineStock =>
      _('الفرع مفيهوش رصيد هدايا دلوقتي', 'The branch has no gifts right now');
  String get lineDuplicate => _('اترفعت قبل كده', 'Already uploaded');
  String get lineEnded =>
      _('وصلت بعد ما الحملة خلصت', 'Arrived after the campaign ended');
  String get lineRefused => _('اترفضت', 'Refused');
  String get lineWrongRep => _('مش هينفع تتبعت', 'Cannot be sent');
  String get actionOpen => _('افتح', 'Open');
  String get actionCheck => _('افحصها', 'Check it');

  // One receipt.
  String receiptOf(String name) => _('فاتورة ${Bidi.auto(name)}', 'Receipt of ${Bidi.auto(name)}');
  String get chances => _('فرص اللعب', 'Chances');
  String get lastPlayDay => _('آخر يوم للعب', 'Last day to play');
  String get callToReturn => _('كلّم العميل يرجع الفرع', 'Call the customer to come back');
  String get gameNeedsTap =>
      _('اللعبة ما بتفتحش غير لما تدوس الزرار', 'The game opens only when you tap the button');
  String get noGiftWithout =>
      _('مفيش هدية بتتصرف والعميل مش موجود', 'No gift is given while the customer is away');
  String get customerHere => _('يلعب دلوقتي', 'Play now');
  String get call => _('اتصل بالعميل', 'Call');
  String get counted => _('المحسوب', 'Counted');
  String get needed => _('المطلوب', 'Needed');
  String get refusedTitle => _('الفاتورة ما اتقبلتش', 'The receipt was not accepted');
  String get retakeHint => _(
    'لو العميل لسه معاه الورقة، صوّرها تاني',
    'If the customer still has the paper, take it again',
  );
  String get closeHint => _(
    'لما تقفلها، بيانات العميل تتمسح من الموبايل',
    'Closing it removes the customer\'s data from the phone',
  );
  String get close => _('اقفل الفاتورة', 'Close');
  String get photographed => _('اتصورت', 'Taken');
  String get arrivedAt => _('وصلت', 'Arrived');
  String get endedTitle => _('الحملة خلصت قبل ما توصل', 'The campaign ended before it arrived');
  String get endedNoGift =>
      _('ما اتقبلتش، ومفيش هدية', 'It was not accepted, and there is no gift');
  String get endedClock =>
      _('اللي بيتحسب وقت وصولها، مش وقت التصوير', 'The arrival time counts, not the photo time');
  String get branch => _('الفرع', 'Branch');
  String get branchGifts => _('هدايا الفرع', 'Branch gifts');
  String get stockTitle => _('رصيد هدايا الفرع خلص', 'The branch has no gifts left');
  String get stockKept => _('فرصة العميل محفوظة وما ضاعتش', 'The customer\'s chance is kept');
  String get stockRetry => _(
    'لو الفرع جاله رصيد قبل آخر الحملة، جرّب تاني',
    'If the branch gets stock before the campaign ends, try again',
  );
  String get stockNoOther =>
      _('مفيش هدية بديلة، ولا من فرع تاني', 'There is no other gift, and none from another branch');
  String get tryAgain => _('جرّب تاني', 'Try again');
  String get wrongRepTitle => _('اتصورت من تسجيل دخول قديم', 'Taken with an older sign-in');
  String get wrongRepBody => _('مش هتتبعت من الموبايل ده', 'It will not be sent from this phone');
  String get wrongRepKept => _(
    'الصورة محفوظة هنا لحد ما تقفل الفاتورة، أو لحد أسبوع بعد الحملة',
    'The photo is kept here until you close the receipt, or a week after the campaign',
  );
  String get closeHintPhoto => _(
    'لما تقفلها، الصورة وبيانات العميل يتمسحوا من الموبايل',
    'Closing it removes the photo and the customer\'s data from the phone',
  );
  String get photoLostTitle =>
      _('صورة الفاتورة ضاعت من الموبايل', 'The receipt photo is gone from the phone');
  String get photoLostBody =>
      _('ما اتبعتتش، ومش هتتبعت لوحدها', 'It was not sent, and will not be sent on its own');

  /// TAG-374: under a receipt of another company, instead of its customer.
  String get otherCompanyLine => _('فاتورة شركة تانية', 'Receipt of another company');

  // Messages.
  String get needsNet =>
      _('محتاجة نت. جرّب لما يرجع.', 'This needs internet. Try when it is back.');
  String get openFailed =>
      _('الفاتورة ما فتحتش. جرّب تاني.', 'The receipt did not open. Try again.');
  String otherCompany(String campaign) => _(
    'الفاتورة دي من «$campaign»، وهي لشركة تانية. الفاتورة محفوظة، وعلشان تفتحها ادخل بكود الشركة دي من «تغيير الفرع».',
    'This receipt is of "$campaign", another company. It is kept. To open it, sign in with that company\'s code from "Change branch".',
  );
  String get noPhone =>
      _('رقم العميل مش متاح من غير نت', 'The customer\'s number is not available with no internet');
  String get full => _(
    'الموبايل عليه 50 فاتورة مستنية. ابعتهم الأول لما النت يرجع.',
    'The phone already keeps 50 receipts. Send them first when the internet is back.',
  );
  String get noSpace => _(
    'مساحة الموبايل قليلة. فضّي مساحة وصوّر تاني.',
    'The phone is low on space. Free some space and try again.',
  );
  String get samePhoto => _('الصورة دي محفوظة قبل كده', 'This photo is already kept');
  String get notKept =>
      _('الفاتورة ما اتحفظتش. جرّب تاني.', 'The receipt was not kept. Try again.');
  String purged(int n) => _(
    '${_count(n, one: 'اتشالت', two: 'اتشالوا', many: 'اتشالت')} من الموبايل، حملتها خلصت من أكتر من أسبوع',
    '$n receipt(s) were removed from the phone: their campaign ended more than a week ago',
  );
  String get replaceTitle => _('فيه فاتورة لسه ما خلصتش', 'A receipt is not finished');
  String get replaceBody => _(
    'لو كمّلت، الصورة وبيانات العميل اللي في الصفحة هتتمسح.',
    'If you go on, the photo and customer data on the page are removed.',
  );
  String get goOn => _('كمّل', 'Go on');
  String get cancel => _('إلغاء', 'Cancel');
  String get openTitle => _('بنفتح الفاتورة', 'Opening the receipt');
  String get endsSoon => _(
    'الحملة قربت تخلص. لو النت ما رجعش قبلها، الفاتورة مش هتتحسب.',
    'The campaign ends soon. With no internet before then, the receipt will not count.',
  );
  String get unreadableTitle => _('فواتير ما بقتش تتفتح', 'Receipts that can no longer be opened');
  String get changeTitle => _('تغيّر الشركة؟', 'Change company?');
  String changeCompany(int n) => _(
    'فيه ${_count(n, one: 'لسه ما اتبعتتش', two: 'لسه ما اتبعتوش', many: 'لسه ما اتبعتتش')}. هتفضل محفوظة وتتبعت لوحدها.',
    '$n receipt(s) are not sent yet. They stay kept and are sent on their own.',
  );
}
