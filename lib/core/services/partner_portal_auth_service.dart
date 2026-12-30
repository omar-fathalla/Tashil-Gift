import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'firebase_service.dart';

/// Role types for Partner Portals with strict role isolation.
/// - [brandManager]: Accesses Brand Executive Portal (`/portal/:slug`) — Read-Only on Stock Balances.
/// - [agencyOps]: Accesses Agency Operations Portal (`/ops/:slug`, `/ep/:id`) — Full Read/Write on Stock Balances.
enum PartnerPortalRole {
  brandManager('brand_manager'),
  agencyOps('agency_ops');

  final String value;
  const PartnerPortalRole(this.value);

  static PartnerPortalRole fromString(String? val) {
    if (val == 'brand_manager') return PartnerPortalRole.brandManager;
    return PartnerPortalRole.agencyOps;
  }
}

/// Represents an authenticated Partner Portal session.
class PartnerPortalSession {
  final String companySlug;
  final PartnerPortalRole role;
  final String username;
  final int credentialVersion;
  final String? lockedEventId;
  final bool isCampaignTier;
  final DateTime authenticatedAt;

  /// TAG-321: set when one person signed in with their own phone. Their state
  /// and version then decide, not the company's shared user.
  final String? personId;

  const PartnerPortalSession({
    required this.companySlug,
    required this.role,
    required this.username,
    required this.credentialVersion,
    this.lockedEventId,
    this.isCampaignTier = false,
    required this.authenticatedAt,
    this.personId,
  });

  bool get isPerson => (personId ?? '').isNotEmpty;

  /// The one campaign the portal shows, or null for all of them. A person who
  /// may see every campaign still gets only the one in a campaign link; the
  /// permission itself ([lockedEventId]) never comes from the link.
  String? shownEventId(String? linkEventId) {
    final locked = (lockedEventId ?? '').trim();
    if (locked.isNotEmpty) return locked;
    final link = (linkEventId ?? '').trim();
    return isPerson && role == PartnerPortalRole.agencyOps && link.isNotEmpty ? link : null;
  }

  Map<String, dynamic> toJson() => {
        'companySlug': companySlug,
        'role': role.value,
        'username': username,
        'credentialVersion': credentialVersion,
        'lockedEventId': lockedEventId,
        'isCampaignTier': isCampaignTier,
        'authenticatedAt': authenticatedAt.toIso8601String(),
        if (isPerson) 'personId': personId,
      };

  factory PartnerPortalSession.fromJson(Map<String, dynamic> json) {
    return PartnerPortalSession(
      companySlug: (json['companySlug'] ?? '').toString().trim().toLowerCase(),
      role: PartnerPortalRole.fromString(json['role']?.toString()),
      username: (json['username'] ?? '').toString(),
      credentialVersion: (json['credentialVersion'] as num?)?.toInt() ?? 1,
      lockedEventId: json['lockedEventId']?.toString(),
      isCampaignTier: json['isCampaignTier'] == true,
      authenticatedAt: DateTime.tryParse(json['authenticatedAt']?.toString() ?? '') ?? DateTime.now(),
      personId: json['personId']?.toString(),
    );
  }
}


/// Usernames and credential versions for a company (and optionally one
/// campaign). TAG-70: passwords are never readable from the app; they exist
/// only as server-side hashes (`portal_secrets`), and a new one is shown once
/// by [PartnerPortalAuthService.setPortalPassword].
class ResolvedPortalCredentials {
  final String companySlug;
  final String companyName;
  final String brandManagerUsername;
  final int brandCredentialVersion;
  final String agencyOpsUsername;
  final int agencyCredentialVersion;

  // Tier 2 Campaign Override (Optional)
  final String? eventId;
  final String? eventName;
  final bool hasCustomAgencyCredentials;
  final String customAgencyUsername;
  final int customAgencyCredentialVersion;

  /// Public company logo (https) for portal branding; may be empty.
  final String companyLogoUrl;

  /// True when resolved through the partnerPortalInfo callable (non-admin
  /// visitor). Usernames are then empty.
  final bool serverResolved;

  const ResolvedPortalCredentials({
    required this.companySlug,
    required this.companyName,
    required this.brandManagerUsername,
    required this.brandCredentialVersion,
    required this.agencyOpsUsername,
    required this.agencyCredentialVersion,
    this.eventId,
    this.eventName,
    this.hasCustomAgencyCredentials = false,
    this.customAgencyUsername = '',
    this.customAgencyCredentialVersion = 1,
    this.companyLogoUrl = '',
    this.serverResolved = false,
  });

  String get effectiveAgencyUsername =>
      (hasCustomAgencyCredentials && customAgencyUsername.trim().isNotEmpty)
          ? customAgencyUsername.trim()
          : agencyOpsUsername.trim();

  int get effectiveAgencyVersion =>
      hasCustomAgencyCredentials ? customAgencyCredentialVersion : agencyCredentialVersion;
}

/// Which portal login `setPortalCredentials` changes.
enum PortalCredentialTarget {
  brand('brand'),
  agency('agency'),
  campaign('campaign');

  final String value;
  const PortalCredentialTarget(this.value);
}

/// One login's state as the server reports it (no secrets).
class PortalLoginStatus {
  final String username;
  final int credentialVersion;

  /// A hash exists in `portal_secrets` (set from «باسورد جديد» or migrated).
  final bool hasHash;

  /// No hash and no stored password: the login still takes the computable
  /// default password. The admin should press «باسورد جديد».
  final bool onDefault;

  /// Campaign tier only: the campaign's own agency user is on.
  final bool enabled;

  const PortalLoginStatus({
    required this.username,
    required this.credentialVersion,
    required this.hasHash,
    this.onDefault = false,
    this.enabled = true,
  });

  factory PortalLoginStatus.fromMap(Map<String, dynamic> m) => PortalLoginStatus(
        username: (m['username'] ?? '').toString(),
        credentialVersion: (m['credentialVersion'] as num?)?.toInt() ?? 1,
        hasHash: m['hasHash'] == true,
        onDefault: m['onDefault'] == true,
        enabled: m['enabled'] != false,
      );
}

class PortalCredentialStatus {
  final PortalLoginStatus brand;
  final PortalLoginStatus agency;
  final PortalLoginStatus? campaign;

  const PortalCredentialStatus({required this.brand, required this.agency, this.campaign});
}

/// Result of «باسورد جديد»: the password is returned this one time only.
class PortalPasswordResult {
  final String username;
  final String password;
  final int credentialVersion;

  /// False when the server could not cut the old sessions' refresh tokens.
  final bool revoked;

  const PortalPasswordResult({
    required this.username,
    required this.password,
    required this.credentialVersion,
    required this.revoked,
  });
}

/// Calls a portal callable by name. Production uses Cloud Functions; tests
/// pass a fake server.
typedef PortalCallable = Future<Map<String, dynamic>> Function(String name, Map<String, dynamic> data);


/// Result of a login attempt.
class PortalAuthResult {
  final bool isSuccess;
  final PartnerPortalSession? session;
  final String? errorMessageAr;
  final String? errorMessageEn;

  const PortalAuthResult._({
    required this.isSuccess,
    this.session,
    this.errorMessageAr,
    this.errorMessageEn,
  });

  factory PortalAuthResult.success(PartnerPortalSession session) =>
      PortalAuthResult._(isSuccess: true, session: session);

  factory PortalAuthResult.failure({
    required String errorMessageAr,
    required String errorMessageEn,
  }) =>
      PortalAuthResult._(
        isSuccess: false,
        errorMessageAr: errorMessageAr,
        errorMessageEn: errorMessageEn,
      );
}

final partnerPortalAuthServiceProvider = Provider<PartnerPortalAuthService>((ref) {
  try {
    final firestore = ref.watch(firestoreProvider);
    return PartnerPortalAuthService(
      firestore: firestore,
      functions: ref.watch(firebaseFunctionsProvider),
      auth: ref.watch(firebaseAuthProvider),
    );
  } catch (_) {
    return PartnerPortalAuthService(firestore: null);
  }
});

/// Notifier tracking active in-memory portal sessions to trigger immediate UI updates on login/logout.
final partnerPortalSessionEpochProvider = StateProvider<int>((ref) => 0);

/// Tracks whether the System Admin preview bypass has been explicitly revoked via "تسجيل الخروج من البوابة".
/// When true, the portal login guard strictly enforces authentication even for logged-in Firebase admins.
final partnerPortalAdminBypassRevokedProvider = StateProvider<bool>((ref) => false);


class PartnerPortalAuthService {
  final FirebaseFirestore? _firestore;

  /// In-memory session cache for the active browser tab / app lifecycle.
  static final Map<String, PartnerPortalSession> _memorySessions = {};

  /// eventId -> companySlug learned from the server (for /ep/ links that
  /// carry no slug).
  static final Map<String, String> _eventSlugs = {};

  static void clearMemorySessions() {
    _memorySessions.clear();
    _eventSlugs.clear();
  }

  PartnerPortalAuthService({
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
    FirebaseAuth? auth,
    PortalCallable? callable,
  })  : _firestore = firestore,
        _functions = functions,
        _auth = auth,
        _callableOverride = callable;

  final FirebaseFunctions? _functions;
  final FirebaseAuth? _auth;
  final PortalCallable? _callableOverride;

  static const Set<String> _staffRoles = {'admin', 'super_admin'};

  bool get _hasServer => _callableOverride != null || _functions != null;

  Future<Map<String, dynamic>> _call(String name, Map<String, dynamic> data) async {
    final override = _callableOverride;
    if (override != null) return override(name, data);
    final res = await _functions!.httpsCallable(name).call<dynamic>(data).timeout(const Duration(seconds: 25));
    return Map<String, dynamic>.from(res.data as Map);
  }


  /// Signs this browser into Firebase as the portal partner (custom token with
  /// role/companySlug claims) so Firestore rules grant company-scoped reads.
  /// Never replaces a signed-in admin session.
  Future<bool> _adoptPortalIdentity(String? customToken) async {
    final auth = _auth;
    if (auth == null) return true;
    final current = auth.currentUser;
    if (current != null && !current.isAnonymous) {
      try {
        final claims = (await current.getIdTokenResult()).claims ?? const {};
        if (_staffRoles.contains(claims['role'])) return true;
      } catch (_) {}
    }
    if (customToken == null || customToken.isEmpty) return false;
    try {
      await auth.signInWithCustomToken(customToken);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// True when the Firebase user can read this portal's data: a staff admin,
  /// or a partner token for the same company, portal role and credential version.
  Future<bool> _firebaseIdentityMatches(PartnerPortalSession session) async {
    final auth = _auth;
    if (auth == null || _functions == null) return true;
    final user = auth.currentUser;
    if (user == null || user.isAnonymous) return false;
    try {
      final claims = (await user.getIdTokenResult()).claims ?? const {};
      final role = claims['role'];
      if (_staffRoles.contains(role)) return true;
      return role == 'partner' &&
          (claims['companySlug'] ?? '').toString().toLowerCase() == session.companySlug.toLowerCase() &&
          claims['portalRole'] == session.role.value &&
          _asInt(claims['credVersion'], -1) == session.credentialVersion &&
          (claims['personId'] ?? '').toString() == (session.personId ?? '');
    } catch (_) {
      return false;
    }
  }

  /// Signs the partner identity out and returns the browser to an anonymous
  /// session (needed by public routes). Admin sessions are handled elsewhere.
  Future<void> signOutPortalIdentity({bool restoreAnonymous = true}) async {
    final auth = _auth;
    if (auth == null) return;
    try {
      final user = auth.currentUser;
      if (user != null && !user.isAnonymous) {
        final claims = (await user.getIdTokenResult()).claims ?? const {};
        if (claims['role'] == 'partner') await auth.signOut();
      }
      if (restoreAnonymous && auth.currentUser == null) await auth.signInAnonymously();
    } catch (_) {}
  }


  static int _asInt(dynamic v, [int fallback = 1]) => v is num ? v.toInt() : (int.tryParse('${v ?? ''}') ?? fallback);

  /// Branding + credential versions from the server (no secrets). Used when the
  /// caller cannot read `companies/*` (everyone except admins).
  Future<ResolvedPortalCredentials> _resolveViaServer({
    required String companySlug,
    String? eventId,
    String companyNameHint = '',
  }) async {
    final m = await _call('partnerPortalInfo', {
      'companySlug': companySlug,
      if (eventId != null && eventId.trim().isNotEmpty) 'eventId': eventId.trim(),
    });
    final resolved = _fromServerInfo(m, companySlug: companySlug, companyNameHint: companyNameHint);
    final ev = resolved.eventId;
    if (ev != null && ev.isNotEmpty && resolved.companySlug.isNotEmpty) _eventSlugs[ev] = resolved.companySlug;
    return resolved;
  }

  static ResolvedPortalCredentials _fromServerInfo(
    Map<String, dynamic> m, {
    String companySlug = '',
    String companyNameHint = '',
  }) {
    final slug = (m['companySlug'] ?? companySlug).toString().trim().toLowerCase();
    final name = (m['companyName'] ?? '').toString().trim();
    final hint = companyNameHint.trim();
    return ResolvedPortalCredentials(
      companySlug: slug,
      companyName: name.isNotEmpty ? name : (hint.isNotEmpty ? hint : slug.toUpperCase()),
      companyLogoUrl: (m['logoUrl'] ?? '').toString().trim(),
      brandManagerUsername: '',
      brandCredentialVersion: _asInt(m['brandCredentialVersion']),
      agencyOpsUsername: '',
      agencyCredentialVersion: _asInt(m['agencyCredentialVersion']),
      eventId: m['eventId']?.toString(),
      eventName: m['eventName']?.toString(),
      hasCustomAgencyCredentials: m['hasCustomAgencyCredentials'] == true,
      customAgencyCredentialVersion: _asInt(m['customAgencyCredentialVersion']),
      serverResolved: true,
    );
  }

  static const Map<String, List<String>> _serverReasonMessages = {
    'agency_creds_on_brand': [
      'بيانات الدخول هذه مخصصة لبوابة شركة الدعاية والعمليات (/ops) ولا تملك صلاحية فتح البوابة التنفيذية للمدير العام.',
      'These credentials belong to Agency Operations (/ops) and cannot access the Brand Executive Portal.',
    ],
    'invalid_brand': [
      'اسم المستخدم أو كلمة المرور غير صحيحة للبوابة التنفيذية',
      'Invalid username or password for Brand Executive Portal',
    ],
    'brand_creds_on_agency': [
      'بيانات الدخول هذه خاصة بالبوابة التنفيذية (/portal). يرجى استخدام بيانات دخول بوابة العمليات (/ops).',
      'These are Brand Executive credentials (/portal). Please use Agency Operations (/ops) credentials.',
    ],
    'campaign_requires_custom': [
      'هذه الحملة محمية ببيانات دخول مخصصة لشركة الدعاية المسؤولة عنها.',
      'This campaign requires its dedicated campaign agency credentials.',
    ],
    'invalid_agency': [
      'اسم المستخدم أو كلمة المرور غير صحيحة لبوابة العمليات',
      'Invalid username or password for Agency Operations Portal',
    ],
  };


  /// Server answers (`partnerPortalLogin.reason`) shown to the partner.
  static const Map<String, List<String>> _extraReasonMessages = {
    'campaign_credentials_missing': [
      'يوزر الحملة لسه ما اتعملّوش باسورد. كلّم الأدمن يعمل «باسورد جديد» للحملة.',
      'This campaign\'s login has no password yet. Ask the admin to set a new password for it.',
    ],
    'person_pending': [
      'طلبك وصل ولسه مستني الموافقة.',
      'Your request arrived and is waiting for approval.',
    ],
    'person_stopped': [
      'حسابك موقوف. كلّم الإدارة.',
      'Your account is stopped. Please contact the administrator.',
    ],
    'person_other_campaign': [
      'حسابك مش على الحملة دي. افتح لينك الشركة أو لينك حملتك.',
      'Your account is not on this campaign. Open the company link or your own campaign link.',
    ],
  };

  Future<PortalAuthResult> _authenticateViaServer({
    required String companySlug,
    required PartnerPortalRole requiredRole,
    required String username,
    required String password,
    required bool rememberMe,
    String? eventId,
  }) async {
    try {
      final m = await _call('partnerPortalLogin', {
        'companySlug': companySlug,
        if (eventId != null && eventId.trim().isNotEmpty) 'eventId': eventId.trim(),
        'role': requiredRole.value,
        'username': username,
        'password': password,
        'personSessions': true, // this version keeps a person's session
      });
      if (m['ok'] == true && m['session'] is Map) {
        final sm = Map<String, dynamic>.from(m['session'] as Map);
        final locked = sm['lockedEventId']?.toString();
        final session = PartnerPortalSession(
          companySlug: (sm['companySlug'] ?? companySlug).toString(),
          role: PartnerPortalRole.fromString(sm['role']?.toString()),
          username: (sm['username'] ?? '').toString(),
          credentialVersion: _asInt(sm['credentialVersion']),
          lockedEventId: (locked != null && locked.isNotEmpty) ? locked : null,
          isCampaignTier: sm['isCampaignTier'] == true,
          authenticatedAt: DateTime.now(),
          personId: sm['personId']?.toString(),
        );
        if (eventId != null && eventId.trim().isNotEmpty && session.companySlug.isNotEmpty) {
          _eventSlugs[eventId.trim()] = session.companySlug;
        }
        final adopted = await _adoptPortalIdentity(m['customToken']?.toString());
        if (!adopted) {
          return PortalAuthResult.failure(
            errorMessageAr: 'تم التحقق من البيانات لكن تعذر فتح جلسة البوابة. حاول مرة أخرى.',
            errorMessageEn: 'Credentials verified, but the portal session could not be opened. Please try again.',
          );
        }
        await _persistSession(session, rememberMe: rememberMe, eventId: eventId);
        return PortalAuthResult.success(session);
      }
      final reason = m['reason']?.toString();
      final msg = _serverReasonMessages[reason] ??
          _extraReasonMessages[reason] ??
          (requiredRole == PartnerPortalRole.brandManager
              ? _serverReasonMessages['invalid_brand']!
              : _serverReasonMessages['invalid_agency']!);
      return PortalAuthResult.failure(errorMessageAr: msg[0], errorMessageEn: msg[1]);
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'resource-exhausted') {
        return PortalAuthResult.failure(
          errorMessageAr: 'محاولات كثيرة. يرجى الانتظار قليلاً ثم المحاولة مرة أخرى.',
          errorMessageEn: 'Too many attempts. Please wait and try again.',
        );
      }
      return PortalAuthResult.failure(
        errorMessageAr: 'تعذر الاتصال بخادم التحقق. حاول مرة أخرى.',
        errorMessageEn: 'Could not reach the verification server. Please try again.',
      );
    } catch (_) {
      return PortalAuthResult.failure(
        errorMessageAr: 'تعذر الاتصال بخادم التحقق. حاول مرة أخرى.',
        errorMessageEn: 'Could not reach the verification server. Please try again.',
      );
    }
  }

  static const String _prefsKeyPrefix = 'tashil_portal_auth_v2_';

  /// Default Tier-1 Brand Manager username for a company code/slug (not a secret).
  static String defaultBrandUsername(String slug) => 'brand_${_sanitizeSlug(slug)}';

  /// Default Tier-1 Agency Operations username for a company code/slug.
  static String defaultAgencyUsername(String slug) => 'ops_${_sanitizeSlug(slug)}';

  /// Default Tier-2 campaign agency username (same as the server's).
  static String defaultCampaignAgencyUsername(String slug, String eventId) {
    final cleanSlug = _sanitizeSlug(slug);
    final shortEvent = eventId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toLowerCase();
    final suffix = shortEvent.length >= 4 ? shortEvent.substring(0, 4) : (shortEvent.isEmpty ? 'camp' : shortEvent);
    return 'ops_${cleanSlug}_$suffix';
  }

  static String _sanitizeSlug(String raw) {
    final cleaned = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_-]'), '');
    return cleaned.isEmpty ? 'partner' : cleaned;
  }

  static String _sessionStorageKey({
    required String companySlug,
    required PartnerPortalRole role,
    String? eventId,
  }) {
    final cleanSlug = _sanitizeSlug(companySlug);
    if (role == PartnerPortalRole.agencyOps && eventId != null && eventId.trim().isNotEmpty) {
      return '$_prefsKeyPrefix${role.value}_${cleanSlug}_${eventId.trim()}';
    }
    return '$_prefsKeyPrefix${role.value}_$cleanSlug';
  }

  /// Usernames and credential versions. Admins read `companies/*` and the
  /// campaign directly; everyone else asks `partnerPortalInfo`. Never a password.
  Future<ResolvedPortalCredentials> resolveCredentials({
    required String companySlug,
    String? companyNameHint,
    String? eventId,
  }) async {
    String resolvedSlug = companySlug.trim().toLowerCase();
    String resolvedCompanyName = companyNameHint?.trim() ?? '';
    final String? resolvedEventId = (eventId != null && eventId.trim().isNotEmpty) ? eventId.trim() : null;

    final firestore = _firestore;
    if (firestore == null) {
      if (_hasServer) {
        return _resolveViaServer(
          companySlug: resolvedSlug.isEmpty ? (_eventSlugs[resolvedEventId] ?? '') : resolvedSlug,
          eventId: resolvedEventId,
          companyNameHint: companyNameHint ?? '',
        );
      }
      return ResolvedPortalCredentials(
        companySlug: resolvedSlug,
        companyName: resolvedCompanyName.isNotEmpty ? resolvedCompanyName : resolvedSlug.toUpperCase(),
        brandManagerUsername: defaultBrandUsername(resolvedSlug),
        brandCredentialVersion: 1,
        agencyOpsUsername: defaultAgencyUsername(resolvedSlug),
        agencyCredentialVersion: 1,
        eventId: resolvedEventId,
      );
    }

    Map<String, dynamic>? eventData;
    String? resolvedEventName;
    if (resolvedEventId != null) {
      try {
        final eventDoc = await firestore.collection('events').doc(resolvedEventId).get();
        if (eventDoc.exists) {
          eventData = eventDoc.data();
          resolvedEventName = eventData?['eventName']?.toString();
          if (resolvedSlug.isEmpty) {
            resolvedSlug = (eventData?['companySlug'] ?? '').toString().trim().toLowerCase();
          }
          if (resolvedCompanyName.isEmpty) {
            resolvedCompanyName = (eventData?['targetCompany'] ?? '').toString().trim();
          }
        }
      } catch (_) {}
    }

    Map<String, dynamic>? companyData;
    bool companyReadFailed = false;
    if (resolvedSlug.isNotEmpty) {
      try {
        final companyDoc = await firestore.collection('companies').doc(resolvedSlug).get();
        if (companyDoc.exists) {
          companyData = companyDoc.data();
          if (resolvedCompanyName.isEmpty) {
            resolvedCompanyName = (companyData?['name'] ?? '').toString().trim();
          }
        }
      } catch (_) {
        companyReadFailed = true;
      }
    }

    // Non-admin visitors cannot read companies/*: ask the server for
    // branding + versions instead. Errors propagate to the caller.
    if (_hasServer && (companyReadFailed || (resolvedSlug.isEmpty && resolvedEventId != null))) {
      return _resolveViaServer(
        companySlug: resolvedSlug,
        eventId: resolvedEventId,
        companyNameHint: companyNameHint ?? '',
      );
    }

    if (resolvedCompanyName.isEmpty && resolvedSlug.isNotEmpty) {
      try {
        final q = await firestore.collection('events').where('companySlug', isEqualTo: resolvedSlug).limit(1).get();
        if (q.docs.isNotEmpty) {
          resolvedCompanyName = (q.docs.first.data()['targetCompany'] ?? '').toString().trim();
        }
      } catch (_) {}
    }

    final brandUser = (companyData?['brandManagerUsername'] ?? '').toString().trim();
    final agencyUser = (companyData?['agencyOpsUsername'] ?? '').toString().trim();
    final customAgencyUser = (eventData?['customAgencyUsername'] ?? '').toString().trim();
    if (resolvedEventId != null && resolvedSlug.isNotEmpty) _eventSlugs[resolvedEventId] = resolvedSlug;

    return ResolvedPortalCredentials(
      companySlug: resolvedSlug,
      companyName: resolvedCompanyName.isNotEmpty ? resolvedCompanyName : resolvedSlug.toUpperCase(),
      brandManagerUsername: brandUser.isNotEmpty ? brandUser : defaultBrandUsername(resolvedSlug),
      brandCredentialVersion: (companyData?['brandCredentialVersion'] as num?)?.toInt() ?? 1,
      agencyOpsUsername: agencyUser.isNotEmpty ? agencyUser : defaultAgencyUsername(resolvedSlug),
      agencyCredentialVersion: (companyData?['agencyCredentialVersion'] as num?)?.toInt() ?? 1,
      eventId: resolvedEventId,
      eventName: resolvedEventName,
      hasCustomAgencyCredentials: eventData?['hasCustomAgencyCredentials'] == true,
      // TAG-70: the server keeps this username in portal_secrets; the
      // campaign doc may not have it. [fetchCredentialStatus] is the source.
      customAgencyUsername: customAgencyUser.isNotEmpty
          ? customAgencyUser
          : (resolvedEventId != null ? defaultCampaignAgencyUsername(resolvedSlug, resolvedEventId) : ''),
      customAgencyCredentialVersion: (eventData?['customAgencyCredentialVersion'] as num?)?.toInt() ?? 1,
      companyLogoUrl: () {
        final l = (companyData?['logoUrl'] ?? '').toString().trim();
        return l.startsWith('https://') ? l : '';
      }(),
    );
  }

  /// Logs a partner in. The check runs on the server only (`partnerPortalLogin`).
  Future<PortalAuthResult> authenticate({
    required String companySlug,
    required PartnerPortalRole requiredRole,
    required String username,
    required String password,
    required bool rememberMe,
    String? eventId,
  }) async {
    final cleanUser = username.trim();
    final cleanPass = password.trim();
    if (cleanUser.isEmpty || cleanPass.isEmpty) {
      return PortalAuthResult.failure(
        errorMessageAr: 'يرجى إدخال اسم المستخدم وكلمة المرور',
        errorMessageEn: 'Please enter both username and password',
      );
    }
    if (!_hasServer) {
      return PortalAuthResult.failure(
        errorMessageAr: 'تعذر الاتصال بخادم التحقق. حاول مرة أخرى.',
        errorMessageEn: 'Could not reach the verification server. Please try again.',
      );
    }
    return _authenticateViaServer(
      companySlug: companySlug,
      requiredRole: requiredRole,
      username: cleanUser,
      password: cleanPass,
      rememberMe: rememberMe,
      eventId: eventId,
    );
  }


  Future<void> _persistSession(
    PartnerPortalSession session, {
    required bool rememberMe,
    String? eventId,
  }) async {
    final key = _sessionStorageKey(
      companySlug: session.companySlug,
      role: session.role,
      eventId: eventId,
    );
    _memorySessions[key] = session;

    final companyKey = _sessionStorageKey(
      companySlug: session.companySlug,
      role: session.role,
    );
    // Only store under company-wide key if not locked to a specific event route, or if Tier-1 company session
    if (!session.isCampaignTier || eventId == null || eventId.trim().isEmpty) {
      _memorySessions[companyKey] = session;
    }

    if (rememberMe) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final encoded = jsonEncode(session.toJson());
        await prefs.setString(key, encoded);
        if (!session.isCampaignTier || eventId == null || eventId.trim().isEmpty) {
          await prefs.setString(companyKey, encoded);
        }
      } catch (_) {}
    }
  }

  /// Validates an existing session (from memory or SharedPreferences) against Firestore's live `credentialVersion`.
  /// Returns `null` and clears storage if the password was rotated (`credentialVersion` mismatch) or role mismatches.
  Future<PartnerPortalSession?> getValidSession({
    required String companySlug,
    required PartnerPortalRole requiredRole,
    String? eventId,
  }) async {
    final session = await _getValidStoredSession(
      companySlug: companySlug,
      requiredRole: requiredRole,
      eventId: eventId,
    );
    if (session == null) return null;
    // Data access needs the matching Firebase identity; otherwise re-login.
    if (!await _firebaseIdentityMatches(session)) return null;
    return session;
  }

  /// True only when the server says so. Without an answer the session stays:
  /// the rules and the server functions are the real limit.
  Future<bool> _personSessionEnded(PartnerPortalSession session) async {
    if (!_hasServer) return false;
    try {
      final m = await _call('partnerPortalInfo', {'companySlug': session.companySlug});
      final person = m['person'];
      if (person is! Map) return false; // not asked as this person: the identity check decides
      return person['active'] != true || _asInt(person['credentialVersion'], -1) != session.credentialVersion;
    } catch (_) {
      return false;
    }
  }

  Future<PartnerPortalSession?> _getValidStoredSession({
    required String companySlug,
    required PartnerPortalRole requiredRole,
    String? eventId,
  }) async {
    final resolved = await resolveCredentials(
      companySlug: companySlug,
      eventId: eventId,
    );

    final key = _sessionStorageKey(
      companySlug: resolved.companySlug,
      role: requiredRole,
      eventId: eventId,
    );
    final fallbackCompanyKey = _sessionStorageKey(
      companySlug: resolved.companySlug,
      role: requiredRole,
    );

    PartnerPortalSession? candidate = _memorySessions[key] ?? _memorySessions[fallbackCompanyKey];

    if (candidate == null) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final raw = prefs.getString(key) ?? prefs.getString(fallbackCompanyKey);
        if (raw != null && raw.isNotEmpty) {
          final map = jsonDecode(raw) as Map<String, dynamic>;
          candidate = PartnerPortalSession.fromJson(map);
        }
      } catch (_) {}
    }

    if (candidate == null) return null;

    // Enforce strict role isolation
    if (candidate.role != requiredRole) {
      await signOut(companySlug: resolved.companySlug, role: requiredRole, eventId: eventId);
      return null;
    }

    // Enforce company slug match
    if (candidate.companySlug.toLowerCase() != resolved.companySlug.toLowerCase()) {
      return null;
    }

    // TAG-321: a person's session is never compared with the shared users.
    if (candidate.isPerson) {
      final link = (eventId ?? '').trim();
      final ops = requiredRole == PartnerPortalRole.agencyOps;
      // A campaign with its own user still needs that user, and a person with
      // one campaign opens no other. Their session stays for their own links.
      if (ops && link.isNotEmpty && resolved.hasCustomAgencyCredentials) return null;
      final locked = (candidate.lockedEventId ?? '').trim();
      if (locked.isNotEmpty && link.isNotEmpty && locked != link) return null;
      if (await _personSessionEnded(candidate)) {
        await signOut(companySlug: resolved.companySlug, role: requiredRole, eventId: eventId);
        return null;
      }
      _memorySessions[key] = candidate;
      return candidate;
    }

    // Verify credentialVersion for instant revocation on password change
    if (requiredRole == PartnerPortalRole.brandManager) {
      if (candidate.credentialVersion != resolved.brandCredentialVersion) {
        await signOut(companySlug: resolved.companySlug, role: requiredRole, eventId: eventId);
        return null;
      }
      _memorySessions[key] = candidate;
      return candidate;
    } else {
      // Agency Ops
      // A campaign-locked Tier-2 session must never unlock a different campaign's direct link
      if (candidate.isCampaignTier &&
          eventId != null &&
          eventId.trim().isNotEmpty &&
          candidate.lockedEventId != eventId.trim()) {
        return null;
      }

      if (eventId != null && eventId.trim().isNotEmpty && resolved.hasCustomAgencyCredentials) {
        // Must be authenticated for this specific campaign and match its custom version
        if (!candidate.isCampaignTier ||
            candidate.lockedEventId != eventId.trim() ||
            candidate.credentialVersion != resolved.customAgencyCredentialVersion) {
          await signOut(companySlug: resolved.companySlug, role: requiredRole, eventId: eventId);
          return null;
        }
        _memorySessions[key] = candidate;
        return candidate;
      }

      if (candidate.isCampaignTier && candidate.lockedEventId != null && candidate.lockedEventId!.isNotEmpty) {
        final campaignResolved = await resolveCredentials(
          companySlug: resolved.companySlug,
          eventId: candidate.lockedEventId,
        );
        if (!campaignResolved.hasCustomAgencyCredentials ||
            candidate.credentialVersion != campaignResolved.customAgencyCredentialVersion) {
          await signOut(
            companySlug: resolved.companySlug,
            role: requiredRole,
            eventId: candidate.lockedEventId,
          );
          return null;
        }
        _memorySessions[key] = candidate;
        return candidate;
      }

      // Standard Tier-1 company agency session
      if (candidate.credentialVersion != resolved.agencyCredentialVersion) {
        await signOut(companySlug: resolved.companySlug, role: requiredRole, eventId: eventId);
        return null;
      }
      _memorySessions[key] = candidate;
      return candidate;
    }
  }

  /// Signs out from the current Partner Portal session and clears persisted Remember Me token.
  Future<void> signOut({
    required String companySlug,
    required PartnerPortalRole role,
    String? eventId,
  }) async {
    String effectiveSlug = _sanitizeSlug(companySlug);
    final cleanEvent = (eventId ?? '').trim().toLowerCase();
    if (effectiveSlug.isEmpty && cleanEvent.isNotEmpty) {
      final known = _eventSlugs[eventId!.trim()];
      if (known != null && known.isNotEmpty) effectiveSlug = _sanitizeSlug(known);
    }

    final key = _sessionStorageKey(
      companySlug: effectiveSlug.isNotEmpty ? effectiveSlug : companySlug,
      role: role,
      eventId: eventId,
    );
    final companyKey = _sessionStorageKey(
      companySlug: effectiveSlug.isNotEmpty ? effectiveSlug : companySlug,
      role: role,
    );
    final rolePrefix = '$_prefsKeyPrefix${role.value}_';
    final targetSlug = effectiveSlug.isNotEmpty ? effectiveSlug : _sanitizeSlug(companySlug);
    final rawSlug = _sanitizeSlug(companySlug);
    final eventSuffix = cleanEvent.isNotEmpty ? '_$cleanEvent' : null;

    _memorySessions.remove(key);
    _memorySessions.remove(companyKey);
    _memorySessions.removeWhere((k, _) {
      if (!k.startsWith(_prefsKeyPrefix)) return false;
      if (k == key || k == companyKey) return true;
      if (k.startsWith(rolePrefix)) {
        if (targetSlug.isNotEmpty && (k.contains('_$targetSlug') || k.contains(targetSlug))) return true;
        if (rawSlug.isNotEmpty && (k.contains('_$rawSlug') || k.contains(rawSlug))) return true;
        if (eventSuffix != null && k.endsWith(eventSuffix)) return true;
      }
      return false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(key);
      await prefs.remove(companyKey);
      final keysToRemove = prefs.getKeys().where((k) {
        if (!k.startsWith(_prefsKeyPrefix)) return false;
        if (k == key || k == companyKey) return true;
        if (k.startsWith(rolePrefix)) {
          if (targetSlug.isNotEmpty && (k.contains('_$targetSlug') || k.contains(targetSlug))) return true;
          if (rawSlug.isNotEmpty && (k.contains('_$rawSlug') || k.contains(rawSlug))) return true;
          if (eventSuffix != null && k.endsWith(eventSuffix)) return true;
        }
        return false;
      }).toList();
      for (final k in keysToRemove) {
        await prefs.remove(k);
      }
    } catch (_) {}
  }

  /// Exhaustively clears all stored sessions for a company across all roles and events.
  Future<void> signOutAllRoles({
    required String companySlug,
    String? eventId,
  }) async {
    for (final role in PartnerPortalRole.values) {
      await signOut(companySlug: companySlug, role: role, eventId: eventId);
      await signOut(companySlug: companySlug, role: role, eventId: null);
    }
  }


  // ---------------------------------------------------------------- admin

  /// Usernames, versions and whether each login has a hash (admins only).
  Future<PortalCredentialStatus> fetchCredentialStatus({
    required String companySlug,
    String? eventId,
  }) async {
    final m = await _call('setPortalCredentials', {
      'action': 'status',
      'companySlug': companySlug.trim().toLowerCase(),
      if (eventId != null && eventId.trim().isNotEmpty) 'eventId': eventId.trim(),
    });
    Map<String, dynamic> part(dynamic v) => v is Map ? Map<String, dynamic>.from(v) : <String, dynamic>{};
    return PortalCredentialStatus(
      brand: PortalLoginStatus.fromMap(part(m['brand'])),
      agency: PortalLoginStatus.fromMap(part(m['agency'])),
      campaign: m['campaign'] is Map ? PortalLoginStatus.fromMap(part(m['campaign'])) : null,
    );
  }

  /// «باسورد جديد»: the server makes a random password (or takes the one the
  /// admin typed, 12+ characters), stores only its hash, bumps the version
  /// and cuts the old sessions. For [PortalCredentialTarget.campaign] this
  /// also turns the campaign's own agency user on. The password in the
  /// result is never available again.
  Future<PortalPasswordResult> setPortalPassword({
    required PortalCredentialTarget target,
    String? companySlug,
    String? eventId,
    String? username,
    String? password,
  }) async {
    final m = await _call('setPortalCredentials', {
      'action': 'set',
      'target': target.value,
      if (companySlug != null) 'companySlug': companySlug.trim().toLowerCase(),
      if (eventId != null && eventId.trim().isNotEmpty) 'eventId': eventId.trim(),
      if (username != null && username.trim().isNotEmpty) 'username': username.trim(),
      if (password != null && password.isNotEmpty) 'password': password,
    });
    return PortalPasswordResult(
      username: (m['username'] ?? '').toString(),
      password: (m['password'] ?? '').toString(),
      credentialVersion: _asInt(m['credentialVersion']),
      revoked: m['revoked'] != false,
    );
  }

  /// Turns a campaign's own agency user off (its hash is deleted, its
  /// sessions are cut). The campaign falls back to the company agency user.
  Future<int> disableCampaignAgencyLogin({required String eventId}) async {
    final m = await _call('setPortalCredentials', {
      'action': 'disable',
      'target': PortalCredentialTarget.campaign.value,
      'eventId': eventId.trim(),
    });
    return _asInt(m['credentialVersion']);
  }

  /// Formats a ready-to-share 1-Click WhatsApp Login Card.
  static String buildWhatsAppLoginCard({
    required PartnerPortalRole role,
    required String companyName,
    required String portalUrl,
    required String username,
    String? password,
    String? campaignName,
    bool isCustomCampaignTier = false,
    bool isAr = true,
  }) {
    // TAG-70: the password exists only right after «باسورد جديد» (shown once).
    final pass = (password ?? '').trim();
    if (isAr) {
      final roleTitle = role == PartnerPortalRole.brandManager
          ? '📊 البوابة التنفيذية لمدير العلامة التجارية (Brand Executive Portal)'
          : (isCustomCampaignTier && campaignName != null && campaignName.isNotEmpty
              ? '🏪 بوابة شركة الدعاية والعمليات الميدانية — حملة ($campaignName)'
              : '🏪 بوابة شركة الدعاية والعمليات الميدانية (Agency Operations Portal)');
      final permissionsNote = role == PartnerPortalRole.brandManager
          ? '• متابعة مؤشرات الأداء الفورية (ROI)، المبيعات، الفواتير، وأرصدة الهدايا بالفروع (للاطلاع والتصدير).'
          : '• إدارة وتوزيع أرصدة الهدايا بالفروع، التسويات، ومتابعة الفواتير الميدانية لحظياً.';

      return '''🔐 *بطاقة الدخول الذكية — $companyName*
$roleTitle

🌐 *رابط الدخول المباشر:*
$portalUrl

👤 *اسم المستخدم:* `$username`
${pass.isEmpty ? '🔑 *كلمة المرور:* هتوصلك في رسالة لوحدها من الإدارة' : '🔑 *كلمة المرور:* `$pass`'}

✨ *الصلاحيات المتاحة:*
$permissionsNote
💡 *ملاحظة:* يمكنك تفعيل خيار *"تذكرني على هذا الجهاز"* عند أول تسجيل دخول لفتح البوابة مستقبلاً بضغطة واحدة دون إعادة كتابة كلمة المرور.''';
    } else {
      final roleTitle = role == PartnerPortalRole.brandManager
          ? '📊 Brand Executive Portal'
          : (isCustomCampaignTier && campaignName != null && campaignName.isNotEmpty
              ? '🏪 Agency Operations Portal — Campaign ($campaignName)'
              : '🏪 Agency Operations Portal');
      final permissionsNote = role == PartnerPortalRole.brandManager
          ? '• Live ROI analytics, sales metrics, receipt logs, and read-only branch gift stock balances.'
          : '• Full branch gift stock management, settlements, and live field receipt operations.';

      return '''🔐 *Partner Access Card — $companyName*
$roleTitle

🌐 *Direct Portal Link:*
$portalUrl

👤 *Username:* `$username`
${pass.isEmpty ? '🔑 *Password:* sent to you separately by the admin' : '🔑 *Password:* `$pass`'}

✨ *Access Scope:*
$permissionsNote
💡 *Tip:* Check *"Remember me on this device"* on your first login for instant 1-click access next time.''';
    }
  }
}
