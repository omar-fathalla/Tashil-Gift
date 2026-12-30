import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/partner_portal_auth_service.dart';
import '../../data/portal_people_service.dart';
import 'user_parts.dart';

/// The invitation window: from the users page (choose the company) or from a
/// company's own card. The link exists only here, right after it is made.
class PortalInviteDialog extends ConsumerStatefulWidget {
  const PortalInviteDialog({super.key, required this.companies, this.company, this.role, this.made});

  final List<NamedId> companies;
  final String? company;
  final PartnerPortalRole? role;

  /// An invitation just made elsewhere («لينك جديد»).
  final NewInvite? made;

  static Future<void> show(
    BuildContext context, {
    required List<NamedId> companies,
    String? company,
    PartnerPortalRole? role,
    NewInvite? made,
  }) => showDialog<void>(
    context: context,
    builder: (_) => PortalInviteDialog(companies: companies, company: company, role: role, made: made),
  );

  @override
  ConsumerState<PortalInviteDialog> createState() => _PortalInviteDialogState();
}

class _PortalInviteDialogState extends ConsumerState<PortalInviteDialog> {
  late String? _company = widget.company;
  late PartnerPortalRole _role = widget.role ?? PartnerPortalRole.brandManager;
  late NewInvite? _made = widget.made;
  List<InviteUser> _users = const [];
  bool _busy = false;

  /// Shown in the window: a snack bar would be under it.
  String? _message;

  AppStrings get _strings => AppStrings.of(ref);
  PortalPeopleService get _service => ref.read(portalPeopleServiceProvider);

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  /// Who used this company's invitations. Only a help here: no error for it.
  Future<void> _loadUsers() async {
    final company = _company;
    if (company == null) return;
    try {
      final all = await _service.invites(companySlug: company);
      if (mounted && company == _company) {
        setState(() => _users = [for (final i in all) if (i.role == _role) ...i.people]);
      }
    } catch (_) {}
  }

  void _pick({String? company, PartnerPortalRole? role}) {
    setState(() {
      _company = company ?? _company;
      _role = role ?? _role;
      _users = const [];
    });
    _loadUsers();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await action();
    } catch (e) {
      if (mounted) _message = usersErrorText(_strings, e);
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: _made!.url));
    if (mounted) setState(() => _message = _strings.usersCopied);
  }

  Future<void> _whatsApp() => _run(() async {
    final text = _strings.usersInviteText(nameOf(widget.companies, _company!), _made!.url);
    final opened = await launchUrl(
      Uri.parse('https://wa.me/?text=${Uri.encodeComponent(text)}'),
      mode: LaunchMode.externalApplication,
    );
    if (!opened) _message = _strings.usersFailed;
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final made = _made;
    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(_company == null ? _strings.usersInviteTitle : nameOf(widget.companies, _company!)),
          if (_company != null)
            Text(
              made == null ? _strings.usersInviteTitle : usersRoleName(_strings, _role),
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
        ],
      ),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (made == null) ..._choose() else ..._link(made),
              if (_message != null) ...[
                const SizedBox(height: 16),
                Semantics(liveRegion: true, child: Text(_message!)),
              ],
              if (_users.isNotEmpty) ...[
                const SizedBox(height: 24),
                Text(_strings.usersWhoUsed, style: Theme.of(context).textTheme.titleSmall),
                const SizedBox(height: 8),
                InviteUsers(strings: _strings, users: _users),
              ],
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(_strings.usersClose)),
        if (made == null)
          FilledButton(
            onPressed: _company == null || _busy
                ? null
                : () => _run(() async {
                    final link = await _service.createInvite(_company!, _role);
                    if (mounted) _made = link;
                  }),
            child: Text(_strings.usersMakeLink),
          ),
      ],
    );
  }

  List<Widget> _choose() => [
    if (widget.company == null) ...[
      const SizedBox(height: 8),
      UsersMenu<String?>(
        label: _strings.usersCompany,
        value: _company,
        items: [for (final c in widget.companies) (c.id, c.name)],
        onChanged: _busy ? null : (slug) => _pick(company: slug),
      ),
      const SizedBox(height: 16),
    ],
    Text(_strings.usersInviteWho, style: Theme.of(context).textTheme.titleSmall),
    const SizedBox(height: 8),
    SegmentedButton<PartnerPortalRole>(
      segments: [
        for (final r in PartnerPortalRole.values)
          ButtonSegment(value: r, label: Text(usersRoleName(_strings, r))),
      ],
      selected: {_role},
      onSelectionChanged: _busy ? null : (v) => _pick(role: v.single),
    ),
  ];

  List<Widget> _link(NewInvite made) => [
    UsersCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_strings.usersInviteLink, style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          SelectableText(made.url, textDirection: TextDirection.ltr),
          if (made.expiresAt != null) ...[
            const SizedBox(height: 8),
            Text(_strings.usersUntil(usersDate(made.expiresAt!))),
          ],
        ],
      ),
    ),
    const SizedBox(height: 8),
    Text(_strings.usersInviteOnce, style: Theme.of(context).textTheme.bodySmall),
    const SizedBox(height: 16),
    Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        FilledButton.icon(
          onPressed: _busy ? null : _whatsApp,
          icon: const Icon(Icons.chat_outlined),
          label: Text(_strings.usersWhatsApp),
        ),
        OutlinedButton.icon(
          onPressed: _busy ? null : _copy,
          icon: const Icon(Icons.copy_rounded),
          label: Text(_strings.usersCopy),
        ),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
          onPressed: _busy
              ? null
              : () => _run(() async {
                  await _service.stopInvite(made.id);
                  _made = null;
                  _message = _strings.usersInviteStopped;
                }),
          child: Text(_strings.usersStopInvite),
        ),
      ],
    ),
  ];
}

class InviteUsers extends StatelessWidget {
  const InviteUsers({super.key, required this.strings, required this.users});

  final AppStrings strings;
  final List<InviteUser> users;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      for (final u in users)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(child: Text(u.name)),
              const SizedBox(width: 8),
              UserPill(
                switch (u.status) {
                  'approved' => strings.usersAccepted,
                  'rejected' => strings.usersRefused,
                  _ => strings.usersWaiting,
                },
                tone: switch (u.status) {
                  'approved' => PillTone.good,
                  'rejected' => PillTone.bad,
                  _ => PillTone.plain,
                },
              ),
            ],
          ),
        ),
    ],
  );
}
