/// TAG-271: the texts of the offline queue (Mohamed approved the Arabic ones
/// with the 8 drawings). TAG-386: every text needs its Hindi too, or it does not
/// compile.
library;

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;

import '../../../core/design/bidi.dart';

class RepQueueStrings {
  /// [lang] is the app's language: ar, en or hi.
  const RepQueueStrings(this.lang);

  final String lang;

  String _(String ar, String en, String hi) => switch (lang) {
    'ar' => ar,
    'hi' => hi,
    _ => en,
  };

  // Home.
  String get offlineBanner => _(
    'مفيش نت. صوّر عادي، والفاتورة تتحفظ على الموبايل.',
    'No internet. Take the photo as usual and the receipt is kept on the phone.',
    'इंटरनेट नहीं है। फोटो हमेशा की तरह लें, रसीद फ़ोन में सहेजी जाएगी।',
  );
  String get ok => _('تمام', 'OK', 'ठीक है');

  /// "فاتورتين" and so on, with [one] / [two] / [many] after the count.
  String _count(int n, {required String one, required String two, required String many}) =>
      switch (n) {
        1 => 'فاتورة واحدة $one',
        2 => 'فاتورتين $two',
        >= 3 && <= 10 => '$n فواتير $many',
        _ => '$n فاتورة $many',
      };

  String waitingTitle(int n) => _(
    _count(n, one: 'مستنية النت', two: 'مستنيين النت', many: 'مستنية النت'),
    n == 1 ? '1 receipt waits for the internet' : '$n receipts wait for the internet',
    '$n रसीद इंटरनेट के इंतज़ार में',
  );
  String waitingBody(int n) => _(
    '${n == 1 ? 'هتتبعت لوحدها' : 'هيتبعتوا لوحدهم'} أول ما النت يرجع',
    '${n == 1 ? 'It is' : 'They are'} sent on ${n == 1 ? 'its' : 'their'} own when the internet is back',
    'इंटरनेट लौटते ही अपने आप भेजी जाएगी',
  );
  String sendingTitle(int n) => _(
    _count(n, one: 'بتتبعت', two: 'بيتبعتوا', many: 'بتتبعت'),
    n == 1 ? '1 receipt is being sent' : '$n receipts are being sent',
    '$n रसीद भेजी जा रही है',
  );
  String get sendingBody => _('تقدر تكمّل شغلك عادي', 'You can keep working', 'आप काम जारी रख सकते हैं');
  String pausedTitle(int n) => _(
    _count(n, one: 'لسه ما اتقبلتش', two: 'لسه ما اتقبلوش', many: 'لسه ما اتقبلتش'),
    n == 1 ? '1 receipt is not taken yet' : '$n receipts are not taken yet',
    '$n रसीद अभी नहीं ली गई',
  );
  String get pausedBody => _('هنجرّب تاني لوحدنا', 'We will try again on our own', 'हम अपने आप फिर कोशिश करेंगे');
  String readyTitle(int n) => _(
    _count(n, one: 'وصلت ومستنياك', two: 'وصلوا ومستنيينك', many: 'وصلت ومستنياك'),
    n == 1 ? '1 receipt arrived and waits for you' : '$n receipts arrived and wait for you',
    '$n रसीद पहुँची, आपका इंतज़ार है',
  );
  String get readyBody =>
      _('دوس وافحصها أو خلّي العميل يلعب', 'Tap to check it or let the customer play', 'दबाकर जाँचें या ग्राहक को खेलने दें');
  String resultTitle(int n) => _(
    _count(n, one: 'محتاجة تشوفها', two: 'محتاج تشوفهم', many: 'محتاج تشوفها'),
    n == 1 ? '1 receipt needs a look' : '$n receipts need a look',
    '$n रसीद देखनी है',
  );
  String get resultBody => _('دوس واعرف حصل فيها إيه', 'Tap to see what happened', 'क्या हुआ, देखने के लिए दबाएँ');
  String get phoneNeeded => _(
    'مطلوب من غير نت، علشان نعرف نكلمه',
    'Required with no internet, so we can call the customer',
    'इंटरनेट न होने पर ज़रूरी है, ताकि ग्राहक को कॉल कर सकें',
  );
  String get phoneMissing => _(
    'اكتب رقم الموبايل الأول. من غير نت لازم نعرف نكلم العميل.',
    'Enter the phone number first. With no internet we must be able to call the customer.',
    'पहले मोबाइल नंबर लिखें। इंटरनेट न होने पर ग्राहक को कॉल कर पाना ज़रूरी है।',
  );

  // Check the photo.
  String get checkTitle => _('راجع الصورة', 'Check the photo', 'फोटो जाँचें');
  String get checkQuestion => _('الكلام باين كله؟', 'Is all the text clear?', 'क्या सब कुछ साफ़ पढ़ा जा रहा है?');
  String get checkNumber => _('رقم الفاتورة والتاريخ', 'The receipt number and date', 'रसीद नंबर और तारीख');
  String get checkItems => _('كل الأصناف والأسعار', 'Every item and price', 'हर सामान और कीमत');
  String get checkNote =>
      _('من غير نت مش هنقدر نقراها دلوقتي.', 'With no internet we cannot read it now.', 'इंटरनेट के बिना हम इसे अभी नहीं पढ़ सकते।');
  String get checkYes => _('أيوه، احفظها', 'Keep', 'सहेजें');
  String get photographAgain => _('صوّر تاني', 'Retake', 'फिर खींचें');

  // Kept.
  String get keptTitle => _('محفوظة على الموبايل', 'Kept on the phone', 'फ़ोन में सहेजी गई');
  String get notAcceptedYet => _('لسه ما اتقبلتش', 'Not accepted yet', 'अभी स्वीकृत नहीं हुई');
  String get tellCustomer => _('قول للعميل قبل ما يمشي', 'Tell the customer before they leave', 'ग्राहक के जाने से पहले उन्हें बताएँ');
  String get tellNotSure => _('لسه مش أكيد إنها كسبانة', 'It is not sure to win yet', 'जीत अभी पक्की नहीं है');
  String tellBefore(String day) => day.isEmpty
      ? _(
          'لازم توصل ويرجع يلعب قبل ما الحملة تخلص',
          'It must arrive, and they must come back to play, before the campaign ends',
          'अभियान खत्म होने से पहले रसीद पहुँचनी चाहिए और ग्राहक को खेलने वापस आना होगा',
        )
      : _(
          'لازم توصل ويرجع يلعب قبل ما الحملة تخلص يوم ${Bidi.ltr(day)}',
          'It must arrive, and they must come back to play, before the campaign ends on $day',
          '$day को अभियान खत्म होने से पहले रसीद पहुँचनी चाहिए और ग्राहक को खेलने वापस आना होगा',
        );
  String get tellStock =>
      _('الهدية حسب الرصيد وقت اللعب', 'The gift depends on the stock when they play', 'उपहार खेलते समय के स्टॉक पर निर्भर है');
  String get tellCall =>
      _('لو اتقبلت هنكلمك ترجع الفرع', 'If it is accepted we will call you to come back', 'स्वीकृत होने पर हम आपको वापस आने के लिए कॉल करेंगे');
  String get tellPaper => _('خلّي ورقة الفاتورة معاك', 'Keep the paper receipt', 'कागज़ की रसीद अपने पास रखें');
  String get told => _('قلت للعميل', 'Told', 'बता दिया');

  // List.
  String get listTitle => _('الفواتير المستنية', 'Waiting receipts', 'इंतज़ार में रसीदें');
  String menu(int n) => n == 0 ? listTitle : '$listTitle (${Bidi.ltr('$n')})';
  String get listEmpty => _('مفيش فواتير مستنية', 'No receipts are waiting', 'कोई रसीद इंतज़ार में नहीं है');
  /// TAG-350: the iPhone sends only while the app is open.
  static bool get _openOnly => defaultTargetPlatform == TargetPlatform.iOS;

  String get listOffline => _openOnly
      ? _(
          'مفيش نت دلوقتي. افتح الأبلكيشن لما النت يرجع علشان تتبعت.',
          'No internet now. Open the app when it is back and they are sent.',
          'अभी इंटरनेट नहीं है। इंटरनेट लौटने पर ऐप खोलें, तब रसीदें भेजी जाएँगी।',
        )
      : _(
          'مفيش نت دلوقتي. اللي مستني هيتبعت لوحده أول ما يرجع.',
          'No internet now. They are sent on their own when it is back.',
          'अभी इंटरनेट नहीं है। लौटते ही रसीदें अपने आप भेजी जाएँगी।',
        );
  String get listSending => _openOnly
      ? _(
          'النت رجع. بنبعتهم واحدة واحدة، سيب الأبلكيشن مفتوح.',
          'The internet is back. We send them one by one, so keep the app open.',
          'इंटरनेट लौट आया है। रसीदें एक-एक करके भेजी जा रही हैं, ऐप खुला रखें।',
        )
      : _(
          'النت رجع. بنبعتهم واحدة واحدة، وتقدر تقفل الأبلكيشن.',
          'The internet is back. We send them one by one, and you can close the app.',
          'इंटरनेट लौट आया है। रसीदें एक-एक करके भेजी जा रही हैं, आप ऐप बंद कर सकते हैं।',
        );
  // Any refusal before the campaign's end comes here, not only a pause.
  String get listPaused => _(
    'النت شغال، بس الفواتير دي لسه ما اتقبلتش. هنجرّب تاني لوحدنا.',
    'The internet works, but these receipts are not taken yet. We will try again on our own.',
    'इंटरनेट चल रहा है, पर ये रसीदें अभी नहीं ली गईं। हम अपने आप फिर कोशिश करेंगे।',
  );
  String unreadable(int n) => _(
    'فيه ${_count(n, one: 'محفوظة مش بتفتح', two: 'محفوظين مش بيفتحوا', many: 'محفوظة مش بتفتح')}. صوّرها تاني من الورقة لو العميل معاه.',
    '$n kept receipt(s) can no longer be opened. Take them again from the paper if the customer has it.',
    'सहेजी गई $n रसीद अब नहीं खुल रही। ग्राहक के पास कागज़ हो तो फोटो फिर लें।',
  );
  String get unreadableOk => _('تمام، شيلها', 'Remove', 'हटाएँ');
  String get customer => _('عميل', 'Customer', 'ग्राहक');
  String get receipt => _('فاتورة', 'Receipt', 'रसीद');
  String tail(String digits) => _('آخر 3 أرقام ${Bidi.ltr(digits)}', 'Phone ends with $digits', 'नंबर के आखिरी अंक $digits');

  // One short line under each customer: what happens next, or what is wrong.
  String get lineWaiting => _('مستنية دورها، هتتبعت لوحدها', 'Waiting its turn, sent on its own', 'अपनी बारी के इंतज़ार में, अपने आप भेजी जाएगी');
  String get lineWaitingNet =>
      _('مفيش نت، هتتبعت لوحدها', 'No internet, sent on its own when it is back', 'इंटरनेट नहीं है, लौटते ही अपने आप भेजी जाएगी');
  String get lineSending => _('بتتبعت دلوقتي', 'Being sent now', 'अभी भेजी जा रही है');
  String get linePaused => _('لسه ما اتقبلتش، هنجرّب تاني', 'Not taken yet, we will try again', 'अभी नहीं ली गई, हम फिर कोशिश करेंगे');
  String get lineArrived => _('وصلت، ولسه ما اتفحصتش', 'Arrived, not checked yet', 'पहुँच गई, अभी जाँची नहीं गई');
  String get lineAccepted =>
      _('اتقبلت، مستنية العميل ييجي يلعب', 'Accepted, waits for the customer to play', 'स्वीकृत, ग्राहक के खेलने का इंतज़ार है');
  String get lineStock =>
      _('الفرع مفيهوش رصيد هدايا دلوقتي', 'The branch has no gifts right now', 'शाखा में अभी उपहार नहीं हैं');
  String get lineDuplicate => _('اترفعت قبل كده', 'Already uploaded', 'पहले ही अपलोड हो चुकी है');
  String get lineEnded =>
      _('وصلت بعد ما الحملة خلصت', 'Arrived after the campaign ended', 'अभियान खत्म होने के बाद पहुँची');
  String get lineRefused => _('اترفضت', 'Refused', 'अस्वीकृत');
  String get lineWrongRep => _('مش هينفع تتبعت', 'Cannot be sent', 'भेजी नहीं जा सकती');
  String get actionOpen => _('افتح', 'Open', 'खोलें');
  String get actionCheck => _('افحصها', 'Check it', 'जाँचें');

  // One receipt.
  String receiptOf(String name) => _('فاتورة ${Bidi.auto(name)}', 'Receipt of ${Bidi.auto(name)}', '${Bidi.auto(name)} की रसीद');
  String get chances => _('فرص اللعب', 'Chances', 'मौके');
  String get lastPlayDay => _('آخر يوم للعب', 'Last day to play', 'खेलने का आखिरी दिन');
  String get callToReturn => _('كلّم العميل يرجع الفرع', 'Call the customer to come back', 'ग्राहक को कॉल करके वापस बुलाएँ');
  String get gameNeedsTap =>
      _('اللعبة ما بتفتحش غير لما تدوس الزرار', 'The game opens only when you tap the button', 'गेम केवल बटन दबाने पर खुलता है');
  String get noGiftWithout =>
      _('مفيش هدية بتتصرف والعميل مش موجود', 'No gift is given while the customer is away', 'ग्राहक मौजूद न हो तो उपहार नहीं दिया जाता');
  String get customerHere => _('يلعب دلوقتي', 'Play now', 'अभी खेलें');
  String get call => _('اتصل بالعميل', 'Call', 'कॉल करें');
  String get counted => _('المحسوب', 'Counted', 'गिनी गई राशि');
  String get needed => _('المطلوب', 'Needed', 'ज़रूरी राशि');
  String get refusedTitle => _('الفاتورة ما اتقبلتش', 'The receipt was not accepted', 'रसीद स्वीकृत नहीं हुई');
  String get retakeHint => _(
    'لو العميل لسه معاه الورقة، صوّرها تاني',
    'If the customer still has the paper, take it again',
    'ग्राहक के पास कागज़ अभी हो तो फोटो फिर लें',
  );
  String get closeHint => _(
    'لما تقفلها، بيانات العميل تتمسح من الموبايل',
    'Closing it removes the customer\'s data from the phone',
    'बंद करने पर ग्राहक की जानकारी फ़ोन से हट जाती है',
  );
  String get close => _('اقفل الفاتورة', 'Close', 'बंद करें');
  String get photographed => _('اتصورت', 'Taken', 'फोटो ली गई');
  String get arrivedAt => _('وصلت', 'Arrived', 'पहुँची');
  String get endedTitle => _('الحملة خلصت قبل ما توصل', 'The campaign ended before it arrived', 'रसीद पहुँचने से पहले अभियान खत्म हो गया');
  String get endedNoGift =>
      _('ما اتقبلتش، ومفيش هدية', 'It was not accepted, and there is no gift', 'रसीद स्वीकृत नहीं हुई और कोई उपहार नहीं है');
  String get endedClock =>
      _('اللي بيتحسب وقت وصولها، مش وقت التصوير', 'The arrival time counts, not the photo time', 'पहुँचने का समय गिना जाता है, फोटो का नहीं');
  String get branch => _('الفرع', 'Branch', 'शाखा');
  String get branchGifts => _('هدايا الفرع', 'Branch gifts', 'शाखा के उपहार');
  String get stockTitle => _('رصيد هدايا الفرع خلص', 'The branch has no gifts left', 'शाखा के उपहार खत्म हो गए');
  String get stockKept => _('فرصة العميل محفوظة وما ضاعتش', 'The customer\'s chance is kept', 'ग्राहक का मौका सुरक्षित है');
  String get stockRetry => _(
    'لو الفرع جاله رصيد قبل آخر الحملة، جرّب تاني',
    'If the branch gets stock before the campaign ends, try again',
    'अभियान खत्म होने से पहले शाखा में स्टॉक आए तो फिर कोशिश करें',
  );
  String get stockNoOther =>
      _('مفيش هدية بديلة، ولا من فرع تاني', 'There is no other gift, and none from another branch', 'कोई दूसरा उपहार नहीं है, न ही किसी और शाखा से');
  String get tryAgain => _('جرّب تاني', 'Try again', 'पुनः प्रयास');
  String get wrongRepTitle => _('اتصورت من تسجيل دخول قديم', 'Taken with an older sign-in', 'पुराने साइन-इन से ली गई');
  String get wrongRepBody => _('مش هتتبعت من الموبايل ده', 'It will not be sent from this phone', 'यह इस फ़ोन से नहीं भेजी जाएगी');
  String get wrongRepKept => _(
    'الصورة محفوظة هنا لحد ما تقفل الفاتورة، أو لحد أسبوع بعد الحملة',
    'The photo is kept here until you close the receipt, or a week after the campaign',
    'फोटो यहाँ रसीद बंद करने तक, या अभियान के एक हफ़्ते बाद तक रहेगी',
  );
  String get closeHintPhoto => _(
    'لما تقفلها، الصورة وبيانات العميل يتمسحوا من الموبايل',
    'Closing it removes the photo and the customer\'s data from the phone',
    'बंद करने पर फोटो और ग्राहक की जानकारी फ़ोन से हट जाती है',
  );
  String get photoLostTitle =>
      _('صورة الفاتورة ضاعت من الموبايل', 'The receipt photo is gone from the phone', 'रसीद की फोटो फ़ोन में नहीं रही');
  String get photoLostBody =>
      _('ما اتبعتتش، ومش هتتبعت لوحدها', 'It was not sent, and will not be sent on its own', 'यह भेजी नहीं गई, और अपने आप नहीं भेजी जाएगी');

  /// TAG-374: under a receipt of another company, instead of its customer.
  String get otherCompanyLine => _('فاتورة شركة تانية', 'Receipt of another company', 'दूसरी कंपनी की रसीद');

  // Messages.
  String get needsNet =>
      _('محتاجة نت. جرّب لما يرجع.', 'This needs internet. Try when it is back.', 'इसके लिए इंटरनेट चाहिए। लौटने पर कोशिश करें।');
  String get openFailed =>
      _('الفاتورة ما فتحتش. جرّب تاني.', 'The receipt did not open. Try again.', 'रसीद नहीं खुली। फिर कोशिश करें।');
  String otherCompany(String campaign) => _(
    'الفاتورة دي من «$campaign»، وهي لشركة تانية. الفاتورة محفوظة، وعلشان تفتحها ادخل بكود الشركة دي من «تغيير الفرع».',
    'This receipt is of "$campaign", another company. It is kept. To open it, sign in with that company\'s code from "Change branch".',
    'यह रसीद "$campaign" की है, जो दूसरी कंपनी है। रसीद सहेजी हुई है। इसे खोलने के लिए "शाखा बदलें" से उस कंपनी के कोड से साइन इन करें।',
  );
  String get noPhone =>
      _('رقم العميل مش متاح من غير نت', 'The customer\'s number is not available with no internet', 'इंटरनेट के बिना ग्राहक का नंबर उपलब्ध नहीं है');
  String get full => _(
    'الموبايل عليه 50 فاتورة مستنية. ابعتهم الأول لما النت يرجع.',
    'The phone already keeps 50 receipts. Send them first when the internet is back.',
    'फ़ोन में पहले से 50 रसीदें हैं। इंटरनेट लौटने पर पहले उन्हें भेजें।',
  );
  String get noSpace => _(
    'مساحة الموبايل قليلة. فضّي مساحة وصوّر تاني.',
    'The phone is low on space. Free some space and try again.',
    'फ़ोन में जगह कम है। जगह खाली करके फिर कोशिश करें।',
  );
  String get samePhoto => _('الصورة دي محفوظة قبل كده', 'This photo is already kept', 'यह फोटो पहले से सहेजी हुई है');
  String get notKept =>
      _('الفاتورة ما اتحفظتش. جرّب تاني.', 'The receipt was not kept. Try again.', 'रसीद सहेजी नहीं गई। फिर कोशिश करें।');
  String purged(int n) => _(
    '${_count(n, one: 'اتشالت', two: 'اتشالوا', many: 'اتشالت')} من الموبايل، حملتها خلصت من أكتر من أسبوع',
    '$n receipt(s) were removed from the phone: their campaign ended more than a week ago',
    'फ़ोन से $n रसीद हटाई गई: अभियान खत्म हुए एक हफ़्ते से ज़्यादा हो गया',
  );
  String get replaceTitle => _('فيه فاتورة لسه ما خلصتش', 'A receipt is not finished', 'एक रसीद अभी बाकी है');
  String get replaceBody => _(
    'لو كمّلت، الصورة وبيانات العميل اللي في الصفحة هتتمسح.',
    'If you go on, the photo and customer data on the page are removed.',
    'जारी रखने पर पेज की फोटो और ग्राहक की जानकारी हट जाएगी।',
  );
  String get goOn => _('كمّل', 'Go on', 'जारी रखें');
  String get cancel => _('إلغاء', 'Cancel', 'रद्द करें');
  String get openTitle => _('بنفتح الفاتورة', 'Opening the receipt', 'रसीद खुल रही है');
  String get endsSoon => _(
    'الحملة قربت تخلص. لو النت ما رجعش قبلها، الفاتورة مش هتتحسب.',
    'The campaign ends soon. With no internet before then, the receipt will not count.',
    'अभियान जल्द खत्म होगा। तब तक इंटरनेट न लौटा तो रसीद नहीं गिनी जाएगी।',
  );
  String get unreadableTitle => _('فواتير ما بقتش تتفتح', 'Receipts that can no longer be opened', 'रसीदें जो अब नहीं खुलतीं');
  String get changeTitle => _('تغيّر الشركة؟', 'Change company?', 'कंपनी बदलें?');
  String changeCompany(int n) => _(
    'فيه ${_count(n, one: 'لسه ما اتبعتتش', two: 'لسه ما اتبعتوش', many: 'لسه ما اتبعتتش')}. هتفضل محفوظة وتتبعت لوحدها.',
    '$n receipt(s) are not sent yet. They stay kept and are sent on their own.',
    '$n रसीद अभी नहीं भेजी गई। सहेजी रहेगी और अपने आप भेजी जाएगी।',
  );
}
