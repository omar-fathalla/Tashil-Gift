import 'package:al_mraay/core/services/partner_portal_auth_service.dart';

/// TAG-70: an in-memory stand-in for the portal callables
/// (partnerPortalInfo, partnerPortalLogin, setPortalCredentials), with the
/// server's role answers. Passwords live here only, like the server's hashes.
class FakePortalServer {
  final Map<String, _Company> _companies = {};
  final Map<String, _Campaign> _events = {};
  int _seq = 0;

  void addCompany(String slug, {String? brandUser, String? brandPass, String? agencyUser, String? agencyPass}) {
    _companies[slug] = _Company(
      brandUser: brandUser ?? PartnerPortalAuthService.defaultBrandUsername(slug),
      brandPass: brandPass ?? 'Brand#$slug-secret',
      agencyUser: agencyUser ?? PartnerPortalAuthService.defaultAgencyUsername(slug),
      agencyPass: agencyPass ?? 'Ops#$slug-secret',
    );
  }

  String brandPassword(String slug) => _companies[slug]!.brandPass;
  String agencyPassword(String slug) => _companies[slug]!.agencyPass;

  PortalCallable get callable => (name, data) async {
        switch (name) {
          case 'partnerPortalInfo':
            return _info(data);
          case 'partnerPortalLogin':
            return _login(data);
          case 'setPortalCredentials':
            return _set(data);
        }
        throw StateError('unknown callable $name');
      };

  String _slugOf(Map<String, dynamic> data) {
    final slug = (data['companySlug'] ?? '').toString();
    if (slug.isNotEmpty) return slug;
    final ev = _events[(data['eventId'] ?? '').toString()];
    return ev?.slug ?? '';
  }

  Map<String, dynamic> _info(Map<String, dynamic> data) {
    final slug = _slugOf(data);
    final c = _companies[slug]!;
    final eventId = data['eventId']?.toString();
    final ev = eventId == null ? null : _events[eventId];
    return {
      'companySlug': slug,
      'companyName': slug.toUpperCase(),
      'logoUrl': '',
      'eventId': eventId,
      'eventName': ev == null ? null : 'Campaign $eventId',
      'brandCredentialVersion': c.brandVer,
      'agencyCredentialVersion': c.agencyVer,
      'hasCustomAgencyCredentials': ev?.enabled == true,
      'customAgencyCredentialVersion': ev?.ver ?? 1,
    };
  }

  Map<String, dynamic> _ok(String slug, String role, String user, int ver, {String? locked}) => {
        'ok': true,
        'customToken': 'token-${_seq++}',
        'info': const {},
        'session': {
          'companySlug': slug,
          'role': role,
          'username': user,
          'credentialVersion': ver,
          'isCampaignTier': locked != null,
          'lockedEventId': locked,
        },
      };

  Map<String, dynamic> _login(Map<String, dynamic> data) {
    final slug = _slugOf(data);
    final c = _companies[slug]!;
    final role = data['role'];
    final user = (data['username'] ?? '').toString().trim().toLowerCase();
    final pass = (data['password'] ?? '').toString();
    final eventId = data['eventId']?.toString();
    bool brandOk() => user == c.brandUser.toLowerCase() && pass == c.brandPass;
    bool agencyOk() => user == c.agencyUser.toLowerCase() && pass == c.agencyPass;
    MapEntry<String, _Campaign>? campaignHit() {
      for (final e in _events.entries) {
        final ev = e.value;
        if (ev.slug == slug && ev.enabled && user == ev.user.toLowerCase() && pass == ev.pass) return e;
      }
      return null;
    }

    if (role == 'brand_manager') {
      if (brandOk()) return _ok(slug, 'brand_manager', c.brandUser, c.brandVer);
      if (agencyOk() || campaignHit() != null) return {'ok': false, 'reason': 'agency_creds_on_brand'};
      return {'ok': false, 'reason': 'invalid_brand'};
    }
    final ev = eventId == null ? null : _events[eventId];
    if (ev != null && ev.enabled) {
      if (user == ev.user.toLowerCase() && pass == ev.pass) {
        return _ok(slug, 'agency_ops', ev.user, ev.ver, locked: eventId);
      }
      if (brandOk()) return {'ok': false, 'reason': 'brand_creds_on_agency'};
      return {'ok': false, 'reason': 'campaign_requires_custom'};
    }
    final hit = campaignHit();
    if (hit != null && (eventId == null || eventId == hit.key)) {
      return _ok(slug, 'agency_ops', hit.value.user, hit.value.ver, locked: hit.key);
    }
    if (agencyOk()) return _ok(slug, 'agency_ops', c.agencyUser, c.agencyVer);
    if (brandOk()) return {'ok': false, 'reason': 'brand_creds_on_agency'};
    return {'ok': false, 'reason': 'invalid_agency'};
  }

  Map<String, dynamic> _set(Map<String, dynamic> data) {
    final action = data['action'];
    final target = data['target'];
    final newPass = (data['password'] ?? 'Gen#${_seq++}-abcdefgh').toString();
    if (action == 'status') {
      final slug = _slugOf(data);
      final c = _companies[slug]!;
      final ev = _events[(data['eventId'] ?? '').toString()];
      return {
        'brand': {'username': c.brandUser, 'credentialVersion': c.brandVer, 'hasHash': true},
        'agency': {'username': c.agencyUser, 'credentialVersion': c.agencyVer, 'hasHash': true},
        if (data['eventId'] != null)
          'campaign': {
            'username': ev?.user ?? '',
            'credentialVersion': ev?.ver ?? 1,
            'hasHash': ev?.enabled == true,
            'enabled': ev?.enabled == true,
          },
      };
    }
    if (target == 'campaign') {
      final id = data['eventId'].toString();
      final ev = _events.putIfAbsent(id, () => _Campaign(slug: (data['companySlug'] ?? '').toString()));
      if (action == 'disable') {
        ev.enabled = false;
        ev.ver++;
        return {'ok': true, 'credentialVersion': ev.ver};
      }
      ev.enabled = true;
      ev.user = (data['username'] ?? (ev.user.isEmpty ? 'ops_${ev.slug}_camp' : ev.user)).toString();
      ev.pass = newPass;
      ev.ver++;
      return {'ok': true, 'username': ev.user, 'password': newPass, 'credentialVersion': ev.ver, 'revoked': true};
    }
    final c = _companies[data['companySlug'].toString()]!;
    if (target == 'brand') {
      c.brandUser = (data['username'] ?? c.brandUser).toString();
      c.brandPass = newPass;
      c.brandVer++;
      return {'ok': true, 'username': c.brandUser, 'password': newPass, 'credentialVersion': c.brandVer, 'revoked': true};
    }
    c.agencyUser = (data['username'] ?? c.agencyUser).toString();
    c.agencyPass = newPass;
    c.agencyVer++;
    return {'ok': true, 'username': c.agencyUser, 'password': newPass, 'credentialVersion': c.agencyVer, 'revoked': true};
  }

  /// Registers a campaign (its company slug) without its own login.
  void addCampaign(String eventId, String slug) => _events[eventId] = _Campaign(slug: slug);
}

class _Company {
  String brandUser;
  String brandPass;
  int brandVer = 1;
  String agencyUser;
  String agencyPass;
  int agencyVer = 1;
  _Company({required this.brandUser, required this.brandPass, required this.agencyUser, required this.agencyPass});
}

class _Campaign {
  final String slug;
  bool enabled = false;
  String user = '';
  String pass = '';
  int ver = 1;
  _Campaign({required this.slug});
}
