// Seeding and server checks for the admin campaign journey (TAG-24).
// Local emulators only (demo-tashil-branch on 127.0.0.1, see emulator.dart).
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'emulator.dart';

/// Own slug and names, so this journey never collides with the others.
const lifecycleSlug = 'patrol-lifecycle';
const lifecycleCompany = 'شركة رحلة الأدمن';
const lifecycleEventName = 'حملة رحلة الأدمن (Patrol)';

String get _documents =>
    'http://$host:8080/v1/projects/$projectId/databases/(default)/documents';

const _owner = {
  'content-type': 'application/json',
  'authorization': 'Bearer owner',
};

/// The documents of [collection] whose [field] equals [value].
Future<List<Map<String, dynamic>>> _where(
  String collection,
  String field,
  String value,
) async {
  final res = await http.post(
    Uri.parse('$_documents:runQuery'),
    headers: _owner,
    body: jsonEncode({
      'structuredQuery': {
        'from': [
          {'collectionId': collection},
        ],
        'where': {
          'fieldFilter': {
            'field': {'fieldPath': field},
            'op': 'EQUAL',
            'value': {'stringValue': value},
          },
        },
      },
    }),
  );
  if (res.statusCode >= 300) {
    throw StateError('${res.statusCode} $collection\n${res.body}');
  }
  return [
    for (final row in jsonDecode(res.body) as List)
      if ((row as Map<String, dynamic>)['document'] case final doc?)
        doc as Map<String, dynamic>,
  ];
}

/// Removes what an earlier run on the same emulators left behind.
Future<void> clearLifecycleCampaign() async {
  for (final doc in [
    ...await _where('events', 'companySlug', lifecycleSlug),
    ...await lifecycleDrafts(),
  ]) {
    await http.delete(
      Uri.parse('http://$host:8080/v1/${doc['name']}'),
      headers: _owner,
    );
  }
}

/// The saved drafts of the journey's campaign.
Future<List<Map<String, dynamic>>> lifecycleDrafts() =>
    _where('event_drafts', 'eventName', lifecycleEventName);

/// The campaign as the server stored it, or null before it is activated.
/// Throws when the journey created it more than once.
Future<({bool isActive, bool pausedManually, num minimumSpend})?>
lifecycleCampaign() async {
  final docs = await _where('events', 'companySlug', lifecycleSlug);
  if (docs.isEmpty) return null;
  if (docs.length > 1) {
    throw StateError('${docs.length} campaigns saved, expected one');
  }
  final f = docs.single['fields'] as Map<String, dynamic>;
  Map<String, dynamic>? value(String key) => f[key] as Map<String, dynamic>?;
  final spend = value('minimumSpend');
  return (
    isActive: value('isActive')?['booleanValue'] == true,
    pausedManually: value('pausedManually')?['booleanValue'] == true,
    minimumSpend: num.parse(
      '${spend?['doubleValue'] ?? spend?['integerValue'] ?? 0}',
    ),
  );
}

/// Receipts saved for the journey's company (the dry run must save none).
Future<int> lifecycleReceipts() async =>
    (await _where('receipts_transactions', 'companySlug', lifecycleSlug))
        .length;
