import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/config/app_env.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/services/partner_portal_auth_service.dart';
import '../../../../core/utils/error_handler.dart';
import '../../domain/event_model.dart';

/// Partner portal logins for a company (brand + agency) and, when opened from
/// a campaign, the campaign's own agency login.
///
/// TAG-70: passwords are never shown again after they are made. The dialog
/// shows usernames and whether each login is protected; «باسورد جديد» asks the
/// server for a new random password (stored as a hash only), shows it once
/// with a ready WhatsApp card, and cuts the old sessions.
class PortalCredentialsDialog extends ConsumerStatefulWidget {
  final String companySlug;
  final String companyName;
  final EventModel? event;

  const PortalCredentialsDialog({
    super.key,
    required this.companySlug,
    required this.companyName,
    this.event,
  });

  static Future<void> show(
    BuildContext context, {
    required String companySlug,
    required String companyName,
    EventModel? event,
  }) {
    return showDialog(
      context: context,
      builder: (_) => PortalCredentialsDialog(
        companySlug: companySlug,
        companyName: companyName,
        event: event,
      ),
    );
  }

  @override
  ConsumerState<PortalCredentialsDialog> createState() => _PortalCredentialsDialogState();
}

class _PortalCredentialsDialogState extends ConsumerState<PortalCredentialsDialog> {
  final _brandUserCtrl = TextEditingController();
  final _agencyUserCtrl = TextEditingController();
  final _campaignUserCtrl = TextEditingController();

  PortalCredentialStatus? _status;
  String? _loadError;
  PortalCredentialTarget? _busy;

  bool get _isAr => ref.read(localeProvider).languageCode == 'ar';
  String get _slug => widget.companySlug.trim().toLowerCase();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _brandUserCtrl.dispose();
    _agencyUserCtrl.dispose();
    _campaignUserCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loadError = null);
    try {
      final status = await ref.read(partnerPortalAuthServiceProvider).fetchCredentialStatus(
            companySlug: _slug,
            eventId: widget.event?.id,
          );
      if (!mounted) return;
      setState(() {
        _status = status;
        _brandUserCtrl.text = status.brand.username;
        _agencyUserCtrl.text = status.agency.username;
        _campaignUserCtrl.text = status.campaign?.username ?? '';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loadError = AppErrorHandler.getFriendlyMessage(e));
    }
  }

  String _origin() {
    final base = Uri.base.origin;
    if (base.isEmpty || base == 'null' || base.startsWith('file:')) return kDefaultHostingOrigin;
    return base;
  }

  String _portalUrl(PortalCredentialTarget target) {
    final origin = _origin();
    switch (target) {
      case PortalCredentialTarget.brand:
        return '$origin/portal/$_slug';
      case PortalCredentialTarget.agency:
        return '$origin/ops/$_slug';
      case PortalCredentialTarget.campaign:
        return '$origin/ep/${widget.event!.id}';
    }
  }

  String _card(PortalCredentialTarget target, String username, String? password) {
    return PartnerPortalAuthService.buildWhatsAppLoginCard(
      role: target == PortalCredentialTarget.brand ? PartnerPortalRole.brandManager : PartnerPortalRole.agencyOps,
      companyName: widget.companyName.isNotEmpty ? widget.companyName : _slug.toUpperCase(),
      portalUrl: _portalUrl(target),
      username: username,
      password: password,
      campaignName: widget.event?.eventName,
      isCustomCampaignTier: target == PortalCredentialTarget.campaign,
      isAr: _isAr,
    );
  }

  TextEditingController _userCtrl(PortalCredentialTarget target) {
    switch (target) {
      case PortalCredentialTarget.brand:
        return _brandUserCtrl;
      case PortalCredentialTarget.agency:
        return _agencyUserCtrl;
      case PortalCredentialTarget.campaign:
        return _campaignUserCtrl;
    }
  }

  void _snack(String text, {bool error = false}) {
    if (!mounted) return;
    final scheme = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        backgroundColor: error ? scheme.error : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.of(ctx).pop(false), child: Text(_isAr ? 'إلغاء' : 'Cancel')),
          FilledButton(onPressed: () => Navigator.of(ctx).pop(true), child: Text(action)),
        ],
      ),
    );
    return ok == true;
  }

  /// «باسورد جديد» (also turns the campaign login on).
  Future<void> _newPassword(PortalCredentialTarget target) async {
    final isAr = _isAr;
    final ok = await _confirm(
      isAr ? 'باسورد جديد؟' : 'New password?',
      isAr
          ? 'هتتعمل كلمة مرور جديدة، والقديمة هتبطل فورًا، وأي حد داخل بيها هيخرج (خلال ساعة بالكتير). الكلمة الجديدة هتظهر مرة واحدة بس.'
          : 'A new password is made, the old one stops working now, and anyone signed in with it is signed out (within an hour at most). The new password is shown once.',
      isAr ? 'اعمل باسورد جديد' : 'Make new password',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = target);
    try {
      final r = await ref.read(partnerPortalAuthServiceProvider).setPortalPassword(
            target: target,
            companySlug: _slug,
            eventId: target == PortalCredentialTarget.campaign ? widget.event?.id : null,
            username: _userCtrl(target).text.trim(),
          );
      if (!mounted) return;
      setState(() => _busy = null);
      await _showPasswordOnce(target, r);
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = null);
      _snack(AppErrorHandler.getFriendlyMessage(e), error: true);
    }
  }

  Future<void> _disableCampaign() async {
    final isAr = _isAr;
    final ok = await _confirm(
      isAr ? 'إلغاء يوزر الحملة؟' : 'Turn off the campaign login?',
      isAr
          ? 'يوزر الحملة هيتمسح وأي حد داخل بيه هيخرج، والحملة هترجع ليوزر العمليات بتاع الشركة.'
          : 'The campaign login is deleted and its sessions are signed out. The campaign goes back to the company agency login.',
      isAr ? 'إلغاء اليوزر' : 'Turn off',
    );
    if (!ok || !mounted) return;
    setState(() => _busy = PortalCredentialTarget.campaign);
    try {
      await ref.read(partnerPortalAuthServiceProvider).disableCampaignAgencyLogin(eventId: widget.event!.id);
      if (!mounted) return;
      setState(() => _busy = null);
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => _busy = null);
      _snack(AppErrorHandler.getFriendlyMessage(e), error: true);
    }
  }

  Future<void> _showPasswordOnce(PortalCredentialTarget target, PortalPasswordResult r) async {
    final isAr = _isAr;
    final card = _card(target, r.username, r.password);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) {
        final text = Theme.of(ctx).textTheme;
        final scheme = Theme.of(ctx).colorScheme;
        return AlertDialog(
          icon: const Icon(Icons.key_rounded),
          title: Text(isAr ? 'كلمة المرور الجديدة' : 'New password'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(isAr ? 'اسم المستخدم' : 'Username', style: text.labelMedium),
              SelectableText(r.username, style: text.titleMedium),
              const SizedBox(height: 16),
              Text(isAr ? 'كلمة المرور' : 'Password', style: text.labelMedium),
              SelectableText(r.password, style: text.titleLarge),
              const SizedBox(height: 16),
              Text(
                isAr
                    ? 'انسخها دلوقتي: مش هتظهر تاني. لو ضاعت اعمل باسورد جديد.'
                    : 'Copy it now: it will not be shown again. If it is lost, make a new one.',
                style: text.bodyMedium?.copyWith(color: scheme.error),
              ),
              if (!r.revoked) ...[
                const SizedBox(height: 8),
                Text(
                  isAr
                      ? 'الجلسات القديمة ما اتقفلتش على السيرفر. هتقفل لوحدها من التطبيق، ولو مستعجل جرّب «باسورد جديد» تاني.'
                      : 'Old sessions were not cut on the server. The app still signs them out; to be sure, make a new password again.',
                  style: text.bodySmall,
                ),
              ],
            ],
          ),
          actions: [
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: card));
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(content: Text(isAr ? 'اتنسخ كارت WhatsApp' : 'WhatsApp card copied')),
                  );
                }
              },
              icon: const Icon(Icons.share_rounded),
              label: Text(isAr ? 'نسخ كارت WhatsApp' : 'Copy WhatsApp card'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(isAr ? 'نسخته، اقفل' : 'Copied, close'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _copyCardWithoutPassword(PortalCredentialTarget target) async {
    await Clipboard.setData(ClipboardData(text: _card(target, _userCtrl(target).text.trim(), null)));
    _snack(_isAr
        ? 'اتنسخ الكارت (الرابط + اسم المستخدم). كلمة المرور مش متخزنة: ابعتها لوحدها أو اعمل باسورد جديد.'
        : 'Card copied (URL + username). The password is not stored: send it separately or make a new one.');
  }

  @override
  Widget build(BuildContext context) {
    final isAr = ref.watch(localeProvider).languageCode == 'ar';
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final status = _status;

    Widget body;
    if (_loadError != null) {
      body = Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_loadError!, style: text.bodyMedium?.copyWith(color: scheme.error)),
            const SizedBox(height: 16),
            FilledButton.tonal(onPressed: _load, child: Text(isAr ? 'حاول تاني' : 'Retry')),
          ],
        ),
      );
    } else if (status == null) {
      body = const Padding(padding: EdgeInsets.all(48), child: Center(child: CircularProgressIndicator()));
    } else {
      body = SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _section(
              target: PortalCredentialTarget.brand,
              title: isAr ? 'مدير البراند (/portal/$_slug)' : 'Brand manager (/portal/$_slug)',
              subtitle: isAr ? 'قراية التقارير والأرصدة بس.' : 'Reports and read-only stock.',
              login: status.brand,
            ),
            const SizedBox(height: 16),
            _section(
              target: PortalCredentialTarget.agency,
              title: isAr ? 'شركة الدعاية (/ops/$_slug)' : 'Agency operations (/ops/$_slug)',
              subtitle: isAr
                  ? 'تعديل الأرصدة والفواتير لكل حملات الشركة.'
                  : 'Edits stock and receipts for every company campaign.',
              login: status.agency,
            ),
            if (widget.event != null) ...[
              const SizedBox(height: 16),
              _campaignSection(status.campaign),
            ],
          ],
        ),
      );
    }

    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640, maxHeight: 760),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(24, 16, 8, 8),
              child: Row(
                children: [
                  Icon(Icons.vpn_key_rounded, color: scheme.primary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      isAr ? 'بيانات دخول البوابات (${widget.companyName})' : 'Portal logins (${widget.companyName})',
                      style: text.titleLarge,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
            ),
            const Divider(height: 1),
            Flexible(child: body),
          ],
        ),
      ),
    );
  }

  Widget _stateChip(PortalLoginStatus login) {
    final isAr = _isAr;
    final scheme = Theme.of(context).colorScheme;
    final String label;
    final Color bg;
    final Color fg;
    final IconData icon;
    if (login.hasHash) {
      label = isAr ? 'محمية' : 'Protected';
      bg = scheme.secondaryContainer;
      fg = scheme.onSecondaryContainer;
      icon = Icons.verified_user_rounded;
    } else if (login.onDefault) {
      label = isAr ? 'على الباسورد الافتراضي: اعمل باسورد جديد' : 'Default password: make a new one';
      bg = scheme.errorContainer;
      fg = scheme.onErrorContainer;
      icon = Icons.warning_amber_rounded;
    } else {
      label = isAr ? 'باسورد قديم: اعمل باسورد جديد' : 'Old stored password: make a new one';
      bg = scheme.tertiaryContainer;
      fg = scheme.onTertiaryContainer;
      icon = Icons.info_outline_rounded;
    }
    return Chip(
      avatar: Icon(icon, color: fg),
      label: Text(label),
      backgroundColor: bg,
      labelStyle: Theme.of(context).textTheme.labelMedium?.copyWith(color: fg),
      side: BorderSide.none,
    );
  }

  Widget _section({
    required PortalCredentialTarget target,
    required String title,
    required String subtitle,
    required PortalLoginStatus login,
  }) {
    final isAr = _isAr;
    final text = Theme.of(context).textTheme;
    final busy = _busy == target;
    return Card.outlined(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: text.titleMedium),
            Text(subtitle, style: text.bodySmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _stateChip(login),
                Text(isAr ? 'إصدار ${login.credentialVersion}' : 'Version ${login.credentialVersion}', style: text.labelSmall),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _userCtrl(target),
              decoration: InputDecoration(
                labelText: isAr ? 'اسم المستخدم' : 'Username',
                helperText: isAr
                    ? 'لو غيّرته، اضغط «باسورد جديد» عشان يتحفظ.'
                    : 'To change it, press «New password» to save it.',
                prefixIcon: const Icon(Icons.person_outline_rounded),
                border: const OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                FilledButton.tonalIcon(
                  onPressed: _busy != null ? null : () => _newPassword(target),
                  icon: busy
                      ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.autorenew_rounded),
                  label: Text(isAr ? 'باسورد جديد' : 'New password'),
                ),
                OutlinedButton.icon(
                  onPressed: () => _copyCardWithoutPassword(target),
                  icon: const Icon(Icons.share_rounded),
                  label: Text(isAr ? 'نسخ كارت WhatsApp (من غير باسورد)' : 'Copy WhatsApp card (no password)'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _campaignSection(PortalLoginStatus? campaign) {
    final isAr = _isAr;
    final text = Theme.of(context).textTheme;
    final enabled = campaign?.enabled == true;
    final busy = _busy == PortalCredentialTarget.campaign;
    final title = isAr
        ? 'يوزر شركة دعاية خاص بالحملة دي (/ep/${widget.event!.id})'
        : 'Own agency login for this campaign (/ep/${widget.event!.id})';
    if (!enabled || campaign == null) {
      return Card.outlined(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: text.titleMedium),
              Text(
                isAr
                    ? 'لو الحملة دي بتديرها شركة دعاية غير باقي حملات الشركة. التفعيل بيعمل كلمة مرور عشوائية وتظهر مرة واحدة.'
                    : 'Use when another agency runs this campaign. Turning it on makes a random password, shown once.',
                style: text.bodySmall,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _campaignUserCtrl,
                decoration: InputDecoration(
                  labelText: isAr ? 'اسم مستخدم الحملة' : 'Campaign username',
                  prefixIcon: const Icon(Icons.person_outline_rounded),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _busy != null ? null : () => _newPassword(PortalCredentialTarget.campaign),
                icon: busy
                    ? const SizedBox.square(dimension: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.lock_person_rounded),
                label: Text(isAr ? 'فعّل يوزر الحملة' : 'Turn on campaign login'),
              ),
            ],
          ),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _section(
          target: PortalCredentialTarget.campaign,
          title: title,
          subtitle: isAr
              ? 'بيدخل على الحملة دي بس، ويوزر العمليات بتاع الشركة مش بيفتحها.'
              : 'Opens this campaign only; the company agency login cannot open it.',
          login: campaign,
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(
            onPressed: _busy != null ? null : _disableCampaign,
            icon: const Icon(Icons.person_off_rounded),
            label: Text(isAr ? 'إلغاء يوزر الحملة' : 'Turn off campaign login'),
          ),
        ),
      ],
    );
  }
}
