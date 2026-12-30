import 'dart:async';

import 'package:cloud_functions/cloud_functions.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../../../../core/localization/app_strings.dart';
import '../../../../core/services/partner_portal_auth_service.dart';
import '../../data/portal_people_service.dart';

/// Small pieces the users page and the invitation window share (TAG-321).

String usersRoleName(AppStrings strings, PartnerPortalRole role) => switch (role) {
  PartnerPortalRole.brandManager => strings.usersBrand,
  PartnerPortalRole.agencyOps => strings.usersAgency,
};

String usersDate(DateTime at) => DateFormat('d/M/yyyy', 'en').format(at);

String usersWhen(AppStrings strings, DateTime at, {DateTime? now}) {
  now ??= DateTime.now();
  final minutes = now.difference(at).inMinutes;
  if (minutes < 60) return strings.usersMinutesAgo(minutes);
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(at.year, at.month, at.day))
      .inDays;
  if (days < 1) {
    final time = DateFormat('h:mm', 'en').format(at);
    return strings.usersToday('$time ${at.hour < 12 ? strings.usersAm : strings.usersPm}');
  }
  if (days == 1) return strings.usersYesterday;
  return days < 30 ? strings.usersDaysAgo(days) : usersDate(at);
}

/// A lost answer may have been saved: say so instead of "failed". A refusal
/// the server explains is shown as it is.
String usersErrorText(AppStrings strings, Object e) {
  if (e is TimeoutException) return strings.usersUnsure;
  if (e is! FirebaseFunctionsException) return strings.usersFailed;
  return switch (e.code) {
    'deadline-exceeded' || 'unavailable' || 'internal' || 'unknown' => strings.usersUnsure,
    'not-found' ||
    'failed-precondition' ||
    'aborted' ||
    'resource-exhausted' => e.message ?? strings.usersFailed,
    _ => strings.usersFailed,
  };
}

enum PillTone { strong, plain, good, bad }

class UserPill extends StatelessWidget {
  const UserPill(this.label, {super.key, this.tone = PillTone.plain});

  UserPill.access(AppStrings strings, bool canEdit, {super.key})
    : label = canEdit ? strings.usersCanEdit : strings.usersViewOnly,
      tone = canEdit ? PillTone.strong : PillTone.plain;

  UserPill.status(AppStrings strings, bool active, {super.key})
    : label = active ? strings.usersActive : strings.usersStopped,
      tone = active ? PillTone.good : PillTone.bad;

  final String label;
  final PillTone tone;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final (fill, ink) = switch (tone) {
      PillTone.strong => (cs.primaryContainer, cs.onPrimaryContainer),
      PillTone.good => (cs.secondaryContainer, cs.onSecondaryContainer),
      PillTone.bad => (cs.errorContainer, cs.onErrorContainer),
      PillTone.plain => (null, cs.onSurfaceVariant),
    };
    return DecoratedBox(
      decoration: ShapeDecoration(
        color: fill,
        shape: StadiumBorder(
          side: fill == null ? BorderSide(color: cs.outlineVariant) : BorderSide.none,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(color: ink),
        ),
      ),
    );
  }
}

class UsersCard extends StatelessWidget {
  const UsersCard({super.key, required this.child, this.onTap, this.selected = false});

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: selected ? BorderSide(color: cs.primary, width: 2) : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(16), child: child),
      ),
    );
  }
}

class UserBranch extends StatelessWidget {
  const UserBranch(this.branch, {super.key, this.action});

  final PortalBranch branch;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return UsersCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(branch.name, style: text.titleSmall),
                if (branch.chain.isNotEmpty)
                  Text(
                    branch.chain,
                    style: text.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          ?action,
        ],
      ),
    );
  }
}

class UserAvatar extends StatelessWidget {
  const UserAvatar(this.name, {super.key});

  final String name;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ExcludeSemantics(
      child: CircleAvatar(
        backgroundColor: cs.primaryContainer,
        foregroundColor: cs.onPrimaryContainer,
        child: Text(name.isEmpty ? '' : name.characters.first),
      ),
    );
  }
}

/// A phone keeps its left-to-right order inside Arabic text.
class UserPhone extends StatelessWidget {
  const UserPhone(this.phone, {super.key});

  final String phone;

  @override
  Widget build(BuildContext context) => Text(
    phone,
    textDirection: TextDirection.ltr,
    style: Theme.of(context).textTheme.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    ),
  );
}

class UsersMenu<T> extends StatelessWidget {
  const UsersMenu({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });

  final String label;
  final T value;
  final List<(T, String)> items;
  final ValueChanged<T>? onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<T>(
    // A new list or value builds the field again.
    key: ValueKey((label, value, items.length)),
    initialValue: value,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final (v, name) in items)
        DropdownMenuItem(value: v, child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis)),
    ],
    onChanged: onChanged == null ? null : (v) => onChanged!(v as T),
  );
}

/// The data did not load, with a way to ask again.
class UsersLoadError extends StatelessWidget {
  const UsersLoadError({super.key, required this.text, required this.button, required this.onRetry});

  final String text;
  final String button;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(text, textAlign: TextAlign.center),
      const SizedBox(height: 8),
      OutlinedButton(onPressed: onRetry, child: Text(button)),
    ],
  );
}

String nameOf(List<NamedId> all, String id) {
  for (final x in all) {
    if (x.id == id) return x.name;
  }
  return id;
}
