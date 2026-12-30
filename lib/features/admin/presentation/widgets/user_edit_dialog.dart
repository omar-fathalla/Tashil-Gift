import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/partner_portal_auth_service.dart';
import '../../data/portal_people_service.dart';
import 'user_parts.dart';

/// The companies of one person: campaign and view/edit for each. Returns the
/// full new list, or null.
class UserEditDialog extends StatefulWidget {
  const UserEditDialog({
    super.key,
    required this.strings,
    required this.person,
    required this.role,
    required this.companies,
    required this.campaigns,
  });

  final AppStrings strings;
  final PortalPerson person;

  /// Of a company added here.
  final PartnerPortalRole role;
  final List<NamedId> companies;
  final Future<List<NamedId>> Function(String companySlug) campaigns;

  @override
  State<UserEditDialog> createState() => _UserEditDialogState();
}

class _UserEditDialogState extends State<UserEditDialog> {
  late final Map<String, PortalGrant> _grants = {...widget.person.companies};
  final Map<String, List<NamedId>> _campaigns = {};
  final Set<String> _failed = {};

  AppStrings get _strings => widget.strings;

  @override
  void initState() {
    super.initState();
    _grants.keys.forEach(_loadCampaigns);
  }

  Future<void> _loadCampaigns(String slug) async {
    if (_grants[slug]!.role != PartnerPortalRole.agencyOps) return;
    try {
      final all = await widget.campaigns(slug);
      if (mounted) setState(() => _campaigns[slug] = all);
    } catch (_) {
      if (mounted) setState(() => _failed.add(slug));
    }
  }

  void _set(String slug, {bool? canEdit, String? eventId, bool allCampaigns = false}) {
    final g = _grants[slug]!;
    setState(
      () => _grants[slug] = PortalGrant(
        role: g.role,
        canEdit: canEdit ?? g.canEdit,
        eventId: allCampaigns ? null : eventId ?? g.eventId,
      ),
    );
  }

  void _add(String slug) {
    setState(
      () => _grants[slug] = PortalGrant(
        role: widget.role,
        canEdit: widget.role == PartnerPortalRole.agencyOps,
      ),
    );
    _loadCampaigns(slug);
  }

  @override
  Widget build(BuildContext context) {
    final free = [for (final c in widget.companies) if (!_grants.containsKey(c.id)) (c.id, c.name)];
    return AlertDialog(
      title: Text(widget.person.name),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final slug in _grants.keys) ...[_company(slug), const SizedBox(height: 8)],
              if (_grants.isEmpty) ...[Text(_strings.usersNeedCompany), const SizedBox(height: 8)],
              if (free.isNotEmpty) ...[
                const SizedBox(height: 8),
                UsersMenu<String?>(
                  key: ValueKey(_grants.length),
                  label: _strings.usersAddCompany,
                  value: null,
                  items: free,
                  onChanged: (slug) => _add(slug!),
                ),
              ],
              const SizedBox(height: 16),
              Text(_strings.usersEditNote),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(_strings.usersCancel)),
        FilledButton(
          // Saving ends the person's open sessions, so not without a change.
          onPressed: _grants.isEmpty || mapEquals(_grants, widget.person.companies)
              ? null
              : () => Navigator.pop(context, _grants),
          child: Text(_strings.usersSave),
        ),
      ],
    );
  }

  Widget _company(String slug) {
    final g = _grants[slug]!;
    final agency = g.role == PartnerPortalRole.agencyOps;
    final campaigns = _campaigns[slug];
    return UsersCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  nameOf(widget.companies, slug),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (!agency) UserPill.access(_strings, false),
              IconButton(
                tooltip: _strings.usersRemoveCompany,
                onPressed: () => setState(() => _grants.remove(slug)),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          if (agency) ...[
            const SizedBox(height: 8),
            if (campaigns != null)
              UsersMenu<String?>(
                label: _strings.usersCampaign,
                value: g.eventId,
                items: [
                  (null, _strings.usersAllCampaigns),
                  for (final c in campaigns) (c.id, c.name),
                  // A campaign that is gone still shows as what it is.
                  if (g.eventId != null && !campaigns.any((c) => c.id == g.eventId)) (g.eventId, g.eventId!),
                ],
                onChanged: (id) => _set(slug, eventId: id, allCampaigns: id == null),
              )
            else if (_failed.contains(slug))
              UsersLoadError(
                text: _strings.usersLoadFailed,
                button: _strings.usersRetry,
                onRetry: () {
                  setState(() => _failed.remove(slug));
                  _loadCampaigns(slug);
                },
              )
            else
              const LinearProgressIndicator(),
            const SizedBox(height: 16),
            SegmentedButton<bool>(
              segments: [
                ButtonSegment(value: true, label: Text(_strings.usersCanEdit)),
                ButtonSegment(value: false, label: Text(_strings.usersViewOnly)),
              ],
              selected: {g.canEdit},
              onSelectionChanged: (v) => _set(slug, canEdit: v.single),
            ),
          ],
        ],
      ),
    );
  }
}
