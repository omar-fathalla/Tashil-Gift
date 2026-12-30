import 'package:flutter/material.dart';

import '../../../../core/localization/app_strings.dart';
import '../../data/portal_people_service.dart';
import 'user_parts.dart';

/// One person: companies or branches, the four actions, and what happened last. Beside
/// the list on a wide screen, in a sheet on a phone.
class UserPanel extends StatefulWidget {
  const UserPanel({
    super.key,
    required this.strings,
    required this.person,
    required this.kind,
    required this.companies,
    required this.service,
    required this.busy,
    required this.onEdit,
    required this.onPassword,
    required this.onStop,
    required this.onDelete,
  });

  final AppStrings strings;
  final PortalPerson person;

  /// «مدير تسويق الفرع», «شركة الدعاية»…
  final String kind;
  final List<NamedId> companies;
  final PortalPeopleService service;
  final bool busy;
  final VoidCallback onEdit;
  final VoidCallback onPassword;
  final VoidCallback onStop;
  final VoidCallback onDelete;

  @override
  State<UserPanel> createState() => _UserPanelState();
}

class _UserPanelState extends State<UserPanel> {
  static const _recent = 5;

  List<PeopleLogLine>? _log;
  bool _failed = false;
  final Map<String, String> _campaignNames = {};

  AppStrings get _strings => widget.strings;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(UserPanel old) {
    super.didUpdateWidget(old);
    // A reload of the page brings a new object: the log may have a new line.
    if (!identical(old.person, widget.person)) {
      if (old.person.id != widget.person.id) _log = null;
      _load();
    }
  }

  Future<void> _load() async {
    final person = widget.person;
    _failed = false;
    try {
      final log = (await widget.service.log(personId: person.id)).lines;
      if (mounted && person == widget.person) setState(() => _log = log.take(_recent).toList());
    } catch (_) {
      if (mounted && person == widget.person) setState(() => _failed = _log == null);
    }
    for (final e in person.companies.entries) {
      final id = e.value.eventId;
      if (id == null || _campaignNames.containsKey(id)) continue;
      try {
        final name = nameOf(await widget.service.campaigns(e.key), id);
        if (mounted) setState(() => _campaignNames[id] = name);
      } catch (_) {
        // «حملة واحدة» stays.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final person = widget.person;
    final cs = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    // A removal that stopped halfway can only be finished.
    final leaving = person.phone.isEmpty;
    final free = !widget.busy && !leaving;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            UserAvatar(person.name),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(person.name, style: text.titleLarge),
                  Text(widget.kind, style: text.bodySmall),
                  UserPhone(person.phone),
                ],
              ),
            ),
            UserPill.status(_strings, person.active),
          ],
        ),
        const SizedBox(height: 16),
        Text(switch (person.branches.length) {
          0 => _strings.usersCompanies,
          1 => _strings.usersBranch,
          _ => _strings.usersBranches,
        }, style: text.titleSmall),
        const SizedBox(height: 8),
        for (final b in person.branches) ...[UserBranch(b), const SizedBox(height: 8)],
        if (person.manager) Text(_strings.usersMarketingSees(true), style: text.bodySmall),
        for (final e in person.companies.entries) ...[
          UsersCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(nameOf(widget.companies, e.key), style: text.titleSmall),
                      Text(
                        e.value.eventId == null
                            ? _strings.usersAllCampaigns
                            : _campaignNames[e.value.eventId] ?? _strings.usersOneCampaign,
                        style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                UserPill.access(_strings, e.value.canEdit),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.icon(
              onPressed: free ? widget.onEdit : null,
              icon: const Icon(Icons.edit_outlined),
              label: Text(_strings.usersEdit),
            ),
            OutlinedButton.icon(
              onPressed: free ? widget.onPassword : null,
              icon: const Icon(Icons.key_outlined),
              label: Text(_strings.usersPassword),
            ),
            OutlinedButton.icon(
              onPressed: free ? widget.onStop : null,
              icon: Icon(person.active ? Icons.block_rounded : Icons.undo_rounded),
              label: Text(person.active ? _strings.usersStop : _strings.usersBack),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(foregroundColor: cs.error),
              onPressed: widget.busy ? null : widget.onDelete,
              icon: const Icon(Icons.delete_outline_rounded),
              label: Text(_strings.usersDelete),
            ),
          ],
        ),
        const SizedBox(height: 24),
        Text(_strings.usersRecent, style: text.titleSmall),
        const SizedBox(height: 8),
        if (_failed)
          UsersLoadError(
            text: _strings.usersLoadFailed,
            button: _strings.usersRetry,
            onRetry: () => setState(_load),
          )
        else if (_log == null)
          const LinearProgressIndicator()
        else if (_log!.isEmpty)
          Text(_strings.usersNothingYet)
        else
          for (final line in _log!)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  Expanded(child: Text(_strings.usersLogTitle(line.action, line.name))),
                  if (line.at != null)
                    Text(
                      usersWhen(_strings, line.at!),
                      style: text.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                ],
              ),
            ),
      ],
    );
  }
}
