import 'package:cloud_firestore/cloud_firestore.dart';

import 'portal_branch_filter.dart';

/// The branches of the chains of campaigns that run in the whole chain; such a
/// campaign holds no branch list itself. Keyed by the campaign's
/// `retailChainId`, each read once.
class PortalChainBranches {
  PortalChainBranches({required this.onChanged});

  final void Function() onChanged;
  final Map<String, List<PortalBranchOption>> byChain = {};
  final Set<String> _asked = {};

  void load(FirebaseFirestore Function() db, String key) {
    if (key.isEmpty || byChain.containsKey(key) || !_asked.add(key)) return;
    final ids = key.split(RegExp(r'[,،]')).map((s) => s.trim()).where((s) => s.isNotEmpty).take(30).toList();
    if (ids.isEmpty) return;
    () async {
      try {
        final snap = await db().collection('branches').where('retailChainId', whereIn: ids).get();
        final out = <PortalBranchOption>[];
        for (final d in snap.docs) {
          final name = (d.data()['branchName'] ?? '').toString().trim();
          final city = (d.data()['city'] ?? '').toString().trim();
          if (name.isEmpty) continue;
          // Same display name the campaign editor saves in branchNames.
          final display = city.isNotEmpty && !name.contains(city) && !name.contains('(') ? '$name ($city)' : name;
          out.add(PortalBranchOption(id: d.id, name: display));
        }
        byChain[key] = out;
        onChanged();
      } catch (_) {
        // The key stays asked: a rebuild must not retry in a loop. The campaign
        // counts every branch as its own meanwhile.
      }
    }();
  }
}
