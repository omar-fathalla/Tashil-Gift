import 'dart:convert';

import 'package:al_mraay/core/utils/rep_customer_draft.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('RepCustomerDraftStore.keyFor (TAG-120)', () {
    test('uses the slug when there is one', () {
      expect(
        RepCustomerDraftStore.keyFor(companySlug: ' DevCo-Choco ', eventId: 'e1'),
        'rep_customer_draft_v1:slug:devco-choco',
      );
    });
    test('falls back to the event id for /e/<eventId> links', () {
      expect(
        RepCustomerDraftStore.keyFor(companySlug: '', eventId: 'evt_42'),
        'rep_customer_draft_v1:event:evt_42',
      );
    });
    test('null when neither is known', () {
      expect(RepCustomerDraftStore.keyFor(), isNull);
    });
  });

  group('RepCustomerDraftStore load/save/clear (TAG-120)', () {
    late DateTime now;
    late RepCustomerDraftStore store;
    const key = 'rep_customer_draft_v1:slug:devco';
    const otherKey = 'rep_customer_draft_v1:slug:other';

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      now = DateTime.utc(2026, 12, 2, 8);
      store = RepCustomerDraftStore(now: () => now);
    });

    test('round trip within 15 minutes', () async {
      await store.save(key, name: 'أحمد', phone: '01012345678');
      now = now.add(const Duration(minutes: 14));
      final d = await store.load(key);
      expect(d, isNotNull);
      expect(d!.name, 'أحمد');
      expect(d.phone, '01012345678');
    });

    test('only the matching key is read', () async {
      await store.save(key, name: 'أحمد', phone: '010');
      expect(await store.load(otherKey), isNull);
    });

    test('older than 15 minutes is ignored and removed', () async {
      await store.save(key, name: 'أحمد', phone: '010');
      now = now.add(const Duration(minutes: 16));
      expect(await store.load(key), isNull);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(key), isNull);
    });

    test('a savedAt in the future or missing is dropped', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(key, jsonEncode({'name': 'x', 'phone': '1'}));
      expect(await store.load(key), isNull);
      expect(prefs.getString(key), isNull);
      await prefs.setString(
        key,
        jsonEncode({
          'name': 'x',
          'phone': '1',
          'savedAt': now.add(const Duration(hours: 1)).toIso8601String(),
        }),
      );
      expect(await store.load(key), isNull);
    });

    test('empty name and phone removes the draft', () async {
      await store.save(key, name: 'أحمد', phone: '010');
      await store.save(key, name: ' ', phone: '');
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(key), isNull);
    });

    test('clear removes it', () async {
      await store.save(key, name: 'أحمد', phone: '010');
      await store.clear(key);
      expect(await store.load(key), isNull);
    });
  });
}
