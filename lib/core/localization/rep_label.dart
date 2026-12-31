import 'package:flutter/widgets.dart';

import '../widgets/rep_app_scope.dart';

/// TAG-281: every button in the rep app is one word, two at most. The screens
/// are shared with the web link, which keeps its own longer texts:
/// `RepLabel.retry.or(context, 'the web text')`.
enum RepLabel {
  accepted('المقبولة', 'Accepted', 'स्वीकृत'),
  allBranches('كل الفروع', 'All branches', 'सभी शाखाएँ'),
  back('رجوع', 'Back', 'वापस'),
  camera('الكاميرا', 'Camera', 'कैमरा'),
  cancel('إلغاء', 'Cancel', 'रद्द करें'),
  changeMyBranch('غيّر فرعي', 'Change branch', 'शाखा बदलें'),
  check('افحص', 'Check', 'जाँचें'),
  close('إغلاق', 'Close', 'बंद करें'),
  confirmGift('تأكيد الهدية', 'Confirm gift', 'पुष्टि करें'),
  confirming('بنأكد…', 'Confirming…', 'पुष्टि जारी…'),
  done('تم', 'Done', 'हो गया'),
  enough('كفاية', 'Stop here', 'बस करें'),
  gallery('المعرض', 'Gallery', 'गैलरी'),
  given('المنصرف', 'Given', 'दिए गए'),
  giveAll('سلّم الكل', 'Give all', 'सब दें'),
  giving('بنسلّم…', 'Giving…', 'दे रहे…'),
  goOn('كمّل', 'Continue', 'जारी रखें'),
  handOver('سلّم الهدية', 'Hand over', 'उपहार दें'),
  handedOver('تم التسليم', 'Handed over', 'दे दिया'),
  keep('احفظها', 'Keep', 'सहेजें'),
  leave('خروج', 'Leave', 'बाहर जाएँ'),
  newReceipt('فاتورة تانية', 'New receipt', 'नई रसीद'),
  nextChance('الفرصة التالية', 'Next chance', 'अगला मौका'),
  photo('الصورة', 'Photo', 'फोटो'),
  pick('اختار', 'Pick', 'चुनें'),
  pickGift('ارجع اختار', 'Pick gift', 'उपहार चुनें'),
  playOn('كمّل اللعب', 'Keep playing', 'खेलते रहें'),
  reload('حدّث الصفحة', 'Refresh page', 'रीफ़्रेश करें'),
  retake('صوّر تاني', 'Retake', 'फिर खींचें'),
  retry('حاول تاني', 'Try again', 'पुनः प्रयास'),
  scratch('اكشط', 'Scratch', 'खुरचें'),
  spin('لف العجلة', 'Spin', 'घुमाएँ'),
  spinning('بتلف…', 'Spinning…', 'घूम रहा…'),
  stock('الرصيد', 'Stock', 'स्टॉक'),
  today('النهارده', 'Today', 'आज'),
  understood('فهمت', 'Got it', 'समझ गया');

  const RepLabel(this.ar, this.en, this.hi);

  final String ar;
  final String en;
  final String hi;

  /// The short text in the rep app, [webText] anywhere else. A window whose
  /// own text is not in the app's language passes its [lang].
  String or(BuildContext context, String webText, {String? lang}) {
    if (!RepAppScope.of(context)) return webText;
    return switch (lang ?? Localizations.localeOf(context).languageCode) {
      'ar' => ar,
      'hi' => hi,
      _ => en,
    };
  }
}

/// TAG-292: page titles of the rep app, short enough for a phone. Same use as
/// [RepLabel]; these are not buttons.
enum RepTitle {
  prizes('الجوائز', 'Prizes', 'पुरस्कार'),
  chooseGift('اختار هديتك', 'Choose gift', 'उपहार चुनें');

  const RepTitle(this.ar, this.en, this.hi);

  final String ar;
  final String en;
  final String hi;

  String or(BuildContext context, String webText) {
    if (!RepAppScope.of(context)) return webText;
    return switch (Localizations.localeOf(context).languageCode) {
      'ar' => ar,
      'hi' => hi,
      _ => en,
    };
  }
}
