import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/firebase_scope.dart';
import 'confirmed_write.dart';

/// AppErrorHandler provides centralized, user-friendly Arabic error messaging
/// tailored for an Online-Only (أونلاين فقط) system architecture.
class AppErrorHandler {
  /// Converts any error/exception into a clear, actionable Arabic message.
  static String getFriendlyMessage(dynamic error, {String? defaultMessage}) {
    if (error == null) return defaultMessage ?? 'حدث خطأ أثناء معالجة البيانات، يرجى المحاولة ثانية';

    // TAG-35 (N-01b): a write the server has not confirmed yet.
    if (error is WriteNotConfirmedException) return WriteNotConfirmedException.message;

    final str = error.toString().toLowerCase();

    // Firebase Auth exceptions
    if (error is FirebaseAuthException) {
      switch (error.code) {
        case 'user-not-found':
          return 'اسم المستخدم أو البريد الإلكتروني غير مسجل.';
        case 'wrong-password':
        case 'invalid-credential':
          return 'كلمة المرور غير صحيحة، يرجى التأكد والمحاولة مجدداً.';
        case 'user-disabled':
          return 'تم تعطيل هذا الحساب. يرجى التواصل مع إدارة النظام.';
        case 'invalid-email':
          return 'صيغة البريد الإلكتروني غير صالحة.';
        case 'network-request-failed':
          return 'تعذر الاتصال بالخادم. يرجى التحقق من اتصال الإنترنت (النظام يعمل أونلاين فقط).';
        case 'too-many-requests':
          return 'تم حظر المحاولات مؤقتاً لكثرة الطلبات. يرجى الانتظار قليلاً والمحاولة مجدداً.';
        case 'unauthorized-domain':
          return 'الدومين ده مش مسموح له يسجّل دخول (Authorized domains في إعدادات Firebase Auth). (${error.code})';
        default:
          break;
      }
      // TAG-68: a referer/app-check block (or any unknown code) used to show
      // only «Error», because firebase_auth_web strips the prefix and code.
      final code = error.code;
      if (code.startsWith('requests-from-referer-') || code.contains('referer')) {
        return 'الدومين ده مش مسموح له يسجّل دخول (إعدادات مفتاح الـ API). ($code)';
      }
      if (code.startsWith('app-check')) {
        return 'فحص الأمان (App Check) رفض الطلب. حدّث الصفحة وحاول تاني. ($code)';
      }
      final msg = (error.message ?? '').trim();
      if (msg.isEmpty || msg.toLowerCase() == 'error') {
        return 'فشل تسجيل الدخول ($code).';
      }
      return msg;
    }

    // Cloud Functions: the server already sends a specific Arabic message.
    if (error is FirebaseFunctionsException) {
      final msg = (error.message ?? '').trim();
      if (RegExp(r'[\u0600-\u06FF]').hasMatch(msg)) return msg;
    }

    // Firestore exceptions
    if (error is FirebaseException) {
      switch (error.code) {
        case 'unavailable':
          return 'تعذر الاتصال بقاعدة البيانات السحابية. يرجى التحقق من اتصال الإنترنت، حيث أن المنظومة تعمل بنظام الاتصال المباشر (Online Only).';
        case 'permission-denied':
          return 'عفواً، ليس لديك الصلاحيات الكافية لتنفيذ هذا الإجراء على قاعدة البيانات.';
        case 'not-found':
          return 'البيانات المطلوبة غير موجودة في قاعدة البيانات.';
        case 'already-exists':
          return 'هذا السجل مسجل مسبقاً في قاعدة البيانات.';
        case 'deadline-exceeded':
          return 'استغرقت العملية وقتاً أطول من المتوقع. يرجى التأكد من استقرار الإنترنت والمحاولة ثانية.';
        case 'unauthenticated':
          return 'انتهت جلسة تسجيل الدخول. يرجى إعادة تسجيل الدخول لمتابعة العمل.';
        default:
          break;
      }
      // TAG-50: codes a campaign save can hit (Firestore only; Cloud
      // Functions errors with these codes keep their own handling below).
      if (error.plugin == 'cloud_firestore') {
        switch (error.code) {
          case 'invalid-argument':
            return 'قاعدة البيانات رفضت البيانات المرسلة: غالباً حجم المستند أكبر من الحد المسموح (1 ميجابايت) أو فيه قيمة غير صالحة.';
          case 'aborted':
            return 'الحفظ اتلغى بسبب تعديل تاني على نفس البيانات في نفس الوقت. حاول تاني.';
          case 'failed-precondition':
            return 'العملية محتاجة شرط مش متوفر حالياً (البيانات اتغيرت أو فهرس ناقص). حدّث الصفحة وحاول تاني.';
          case 'resource-exhausted':
            return 'تم تجاوز حد الاستخدام أو حجم البيانات المسموح في قاعدة البيانات. استنى شوية أو قلّل حجم البيانات وحاول تاني.';
          default:
            break;
        }
      }
    }

    // JSON / Parsing / Format errors
    if (str.contains('formatsyntaxerror') ||
        str.contains('formatexception') ||
        str.contains('expected property name') ||
        str.contains('unexpected character') ||
        str.contains('position') && str.contains('json') ||
        str.contains('syntaxerror') ||
        str.contains('malformed json')) {
      return 'تعذر قراءة بيانات الفاتورة بالذكاء الاصطناعي بشكل دقيق. يرجى التأكد من وضوح تصوير الفاتورة وإضاءتها وإعادة المحاولة.';
    }

    // AI Billing & Prepayment Credits
    if (str.contains('prepayment') ||
        str.contains('credits are depleted') ||
        str.contains('billing') ||
        str.contains('depleted')) {
      return 'رصيد حساب Google AI Studio (Gemini API) قد نفد. يرجى تجديد أو شحن رصيد الـ API Key من لوحة تحكم Google AI Studio لمتابعة فحص الفواتير.';
    }

    // AI Quota / Rate limit errors
    if (str.contains('quota') ||
        str.contains('resource_exhausted') ||
        str.contains('rate limit') ||
        str.contains('429') ||
        str.contains('generativeaiexception') ||
        str.contains('gemini api error')) {
      return 'خدمة التحليل بالذكاء الاصطناعي مشغولة حالياً بكثرة الطلبات. يرجى الانتظار ثوانٍ معدودة والمحاولة مرة أخرى.';
    }

    // AI proxy (geminiGenerate) failures: client-side request errors or
    // server-side function errors. Show a clear AI-service message.
    if (str.contains('ai_service_error') ||
        str.contains('geminigenerate') ||
        (error is FirebaseException && error.plugin == 'firebase_functions')) {
      return 'تعذر الاتصال بخدمة التحليل بالذكاء الاصطناعي حالياً. يرجى المحاولة مرة أخرى بعد قليل، وإذا تكررت المشكلة تواصل مع الدعم الفني.';
    }

    // Timeout / Deadline
    if (str.contains('timeout') ||
        str.contains('timed out') ||
        str.contains('deadline exceeded')) {
      return 'استغرقت عملية فحص الفاتورة وقتاً أطول من المتوقع بسبب ضعف اتصال الإنترنت. يرجى المحاولة مجدداً.';
    }

    // Image / decoding issues
    if (str.contains('image') && (str.contains('decode') || str.contains('invalid') || str.contains('corrupt'))) {
      return 'صورة الفاتورة غير مقروءة أو تالفة. يرجى التقاط صورة واضحة ومستقيمة لكامل الفاتورة.';
    }

    // Network / Offline string matches
    if (str.contains('offline') ||
        str.contains('unavailable') ||
        str.contains('network') ||
        str.contains('socketexception') ||
        str.contains('failed host lookup') ||
        str.contains('connection refused') ||
        str.contains('connection closed') ||
        str.contains('client is offline')) {
      return 'تعذر الاتصال بالإنترنت أو الخادم السحابي. يرجى التأكد من اتصالك بالإنترنت، حيث تعمل المنظومة بنظام الاتصال المباشر (Online Only).';
    }

    // If the error message is already in Arabic without raw English code errors, return it cleanly
    if (error is Exception) {
      final msg = error.toString().replaceAll('Exception: ', '').replaceAll('FormatException: ', '').trim();
      final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(msg);
      final hasEnglishSyntaxError = RegExp(r'[a-zA-Z]{4,}:|NoSuchMethod|Null check|at position').hasMatch(msg);
      if (hasArabic && !hasEnglishSyntaxError && msg.isNotEmpty) {
        return msg;
      }
    }

    if (defaultMessage != null && defaultMessage.isNotEmpty) {
      return defaultMessage;
    }

    return 'حدث خطأ أثناء معالجة بيانات الفاتورة. يرجى التأكد من وضوح الصورة وإعادة المحاولة.';
  }

  /// TAG-215: a failed save on the balances screen. The server's own Arabic
  /// reason is shown as it is; anything else never talks about a receipt or a
  /// photo, and never says nothing was saved, because a lost answer looks the same.
  static String stockSaveMessage(Object error, {bool isAr = true}) {
    final raw = error.toString().replaceFirst('Exception: ', '').trim();
    if (error is Exception && error is! FirebaseException && RegExp(r'^[^a-zA-Z]*[\u0600-\u06FF]').hasMatch(raw)) {
      return raw;
    }
    final lower = raw.toLowerCase();
    if (lower.contains('rate limit') || lower.contains('resource-exhausted')) {
      return isAr
          ? 'حاولت تحفظ كذا مرة ورا بعض. استنى دقيقة وحاول تاني.'
          : 'Too many saves in a row. Wait a minute and try again.';
    }
    return isAr
        ? 'السيرفر ما أكّدش حفظ الأرصدة. صوّر الأرقام اللي كتبتها، وحدّث الصفحة وراجع الأرصدة قبل ما تحفظ تاني.'
        : 'The server did not confirm the save. Note your numbers, then reload and check the balances before saving again.';
  }

  /// TAG-50: the friendly message plus the raw Firebase code and message, so
  /// the real cause of a failed save is visible (and can be reported).
  static String getMessageWithCode(dynamic error, {String? defaultMessage}) {
    final friendly = getFriendlyMessage(error, defaultMessage: defaultMessage);
    if (error is FirebaseException) {
      final raw = (error.message ?? '').trim();
      final shortRaw = raw.length > 300 ? '${raw.substring(0, 300)}…' : raw;
      return '$friendly\nالكود: ${error.code}${shortRaw.isEmpty ? '' : ' — $shortRaw'}';
    }
    return friendly;
  }

  /// True when the claim callable says the receipt's gift was already
  /// dispensed (safe to treat a retried auto-claim as done).
  static bool isAlreadyClaimedError(dynamic error) {
    if (error is FirebaseFunctionsException) {
      if (error.code != 'failed-precondition') return false;
      if (claimStateMessages.containsKey(claimRejectionReason(error))) return true;
      return (error.message ?? '').toLowerCase().contains('already claimed');
    }
    return error.toString().toLowerCase().contains('already claimed');
  }

  /// Reason codes the server sends in `details.reason` when it refuses a gift
  /// claim because the campaign conditions are not met. Each one rejects the
  /// claim before any stock or receipt write.
  static const Map<String, String> claimEligibilityMessages = {
    'campaign_inactive': 'الحملة غير نشطة حالياً، لا يمكن صرف هدية هذه الفاتورة.',
    'campaign_not_started': 'الحملة لم تبدأ بعد، لا يمكن صرف هدية هذه الفاتورة.',
    'campaign_ended': 'انتهت الحملة، لا يمكن صرف هدية هذه الفاتورة.',
    'receipt_date_outside_campaign':
        'تاريخ الشراء في الفاتورة خارج فترة الحملة، ولم يُصرف أي مخزون.',
    'receipt_lines_missing':
        'تعذر التحقق من شروط الحملة لأن أصناف الفاتورة غير محفوظة. يرجى إعادة رفع الفاتورة من المندوب، ولم يُصرف أي مخزون.',
    'required_products_missing':
        'الفاتورة لا تحتوي على أي من منتجات الحملة المطلوبة، ولم يُصرف أي مخزون.',
    'min_spend_not_met':
        'قيمة مشتريات منتجات الحملة في الفاتورة أقل من الحد الأدنى المطلوب، ولم يُصرف أي مخزون.',
    'no_eligible_gift':
        'الفاتورة لا تستوفي شروط أي عرض في الحملة، لذلك لا تُصرف هدية.',
    // TAG-165: same paper, already paid under its other number. Not in
    // [claimStateMessages]: a retry treats those as this receipt's own gift.
    'duplicate_receipt':
        'الفاتورة دي اتصرفت قبل كده برقم تاني لنفس البون، ومفيش هدية تانية عليها.',
  };

  /// Reason codes for a receipt whose gift the server already dispensed.
  /// The claim is refused before any stock or receipt write.
  static const Map<String, String> claimStateMessages = {
    'already_claimed': 'تم صرف هدية هذه الفاتورة من قبل، ولا يمكن صرفها مرة أخرى.',
    'unit_cap_exhausted': 'تم صرف كل الهدايا المستحقة لهذه الفاتورة من قبل.',
  };

  /// Stock-row problems reported by the claim transaction (no stock written).
  static const Map<String, String> claimStockMessages = {
    'campaign_misconfigured':
        'إعداد الحملة غير صحيح: الهدية المختارة مربوطة برصيد هدية أخرى. يرجى تصحيح ربط الهدية في قواعد الحملة، ولم يُصرف أي مخزون.',
    'insufficient_stock': 'رصيد الهدايا في هذا الفرع لا يكفي. يرجى تغذية الرصيد ثم إعادة المحاولة.',
  };

  /// Arabic insufficient-stock message naming the gift, branch and stored remaining.
  static String insufficientStockMessage(Map details) {
    final gift = (details['giftName'] ?? '').toString().trim();
    final branch = (details['branch'] ?? '').toString().trim();
    final remaining = details['remaining'];
    final parts = <String>[
      'رصيد الهدايا لا يكفي',
      if (gift.isNotEmpty) 'للهدية "$gift"',
      if (branch.isNotEmpty) 'في فرع "$branch"',
    ];
    final left = remaining is num ? ' (الرصيد المحفوظ: ${remaining.toInt()})' : '';
    return '${parts.join(' ')}$left. يرجى تغذية الرصيد ثم إعادة المحاولة.';
  }

  /// The server's machine-readable rejection reason, or null.
  static String? claimRejectionReason(dynamic error) {
    if (error is FirebaseFunctionsException) {
      final details = error.details;
      if (details is Map) {
        final reason = details['reason'];
        if (reason is String && reason.isNotEmpty) return reason;
      }
    }
    return null;
  }

  static const String repDeviceCheckReloadMessage =
      'التحقق من الجهاز ما تمش. حدّث الصفحة وصوّر نفس الفاتورة تاني علشان تكمّل.';
  static const String repDeviceCheckRetryMessage =
      'التحقق من الجهاز ما تمش. ما تقفلش الصفحة، واستنى شوية وأعد المحاولة.';

  static bool get _currentUserIsAnonymous {
    try {
      return scopedAuth().currentUser?.isAnonymous ?? false;
    } catch (_) {
      return false; // Firebase is not initialized (tests).
    }
  }

  /// Real Arabic reason for a failed gift claim (server English messages
  /// are translated; Arabic server messages are shown as-is).
  ///
  /// TAG-232: an `unauthenticated` refusal of a rep (anonymous session) is the
  /// device check, not a login. Pass [reloadHelps] false where a page reload
  /// would lose claims that can still be retried on the screen.
  static String claimFailureMessage(dynamic error, {bool reloadHelps = true, bool? isAnonymousRep}) {
    if (error is FirebaseFunctionsException) {
      final msg = (error.message ?? '').trim();
      // Checked first: the English stock message embeds Arabic gift/branch names.
      if (claimRejectionReason(error) == 'insufficient_stock' && error.details is Map) {
        return insufficientStockMessage(error.details as Map);
      }
      if (RegExp(r'[\u0600-\u06FF]').hasMatch(msg)) return msg;
      final reason = claimRejectionReason(error);
      final known = claimEligibilityMessages[reason] ?? claimStateMessages[reason] ?? claimStockMessages[reason];
      if (known != null) return known;
      final m = msg.toLowerCase();
      if (m.contains('already claimed')) return 'تم صرف هدية هذه الفاتورة من قبل.';
      if (m.contains('not enough prize stock')) return 'رصيد الهدايا في هذا الفرع لا يكفي. يرجى تغذية الرصيد ثم إعادة المحاولة.';
      if (m.contains('campaign is not active')) return 'الحملة غير نشطة حالياً، لا يمكن صرف الهدايا.';
      if (m.contains('campaign not found')) return 'الحملة غير موجودة.';
      if (m.contains('receipt not found')) return 'الفاتورة غير موجودة.';
      if (m.contains('your own receipt')) return 'لا يمكنك صرف هدية فاتورة سجلها مندوب آخر.';
      if (m.contains('different campaign')) return 'الفاتورة تابعة لحملة أخرى.';
      if (m.contains('cannot dispense')) return 'هذا الحساب غير مسموح له بصرف الهدايا.';
      if (m.contains('app check')) return 'فشل التحقق من التطبيق (App Check). أغلق التطبيق وافتحه ثم أعد المحاولة.';
      if (m.contains('nothing to claim')) return 'لا توجد هدية لصرفها لهذه الفاتورة.';
      if (error.code == 'unauthenticated' && (isAnonymousRep ?? _currentUserIsAnonymous)) {
        return reloadHelps ? repDeviceCheckReloadMessage : repDeviceCheckRetryMessage;
      }
      if (error.code == 'unauthenticated') return 'انتهت جلسة الدخول. سجّل الدخول مرة أخرى ثم أعد المحاولة.';
      if (error.code == 'unavailable' || error.code == 'deadline-exceeded') return 'تعذر الاتصال بالخادم. تأكد من الإنترنت ثم أعد المحاولة.';
      return 'تعذر صرف الهدية (${error.code})${msg.isNotEmpty ? ': $msg' : ''}';
    }
    return getFriendlyMessage(error, defaultMessage: 'حدث خطأ أثناء صرف الهدية');
  }
}
