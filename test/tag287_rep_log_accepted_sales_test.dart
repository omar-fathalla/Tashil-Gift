// TAG-287: «المبيعات» in the receipts log adds accepted receipts only.
import 'package:al_mraay/core/localization/locale_provider.dart';
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/promoter_invoices_dialog.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _branch = 'فرع سموحة';

final _event = EventModel(
  id: 'ev',
  eventName: 'حملة الشتاء',
  targetCompany: 'يونيليفر',
  companySlug: 'unilever',
  minimumSpend: 100,
  branchIds: const ['b1'],
  branchNames: const [_branch],
);

Future<void> _open(WidgetTester t, {required bool portalPreview}) async {
  SharedPreferences.setMockInitialValues({});
  t.view.physicalSize = const Size(412, 915);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final db = FakeFirebaseFirestore();
  Future<void> add(String id, double total, Map<String, dynamic> state) =>
      db.collection('receipts_transactions').doc(id).set({
        'campaignId': 'ev',
        'companySlug': 'unilever',
        'timestamp': Timestamp.fromDate(DateTime.now()),
        'receipt_number': id,
        'total_value': total,
        'branch_id': 'b1',
        'branch_detected': _branch,
        ...state,
      });
  await add('accepted', 220, {'is_valid': true, 'status': 'accepted'});
  await add('old', 30, {}); // An old receipt with no state counts as accepted.
  await add('refused', 500, {'is_valid': false, 'status': 'rejected'});
  await add('review', 1000, {'status': 'pending_review'});
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        firestoreProvider.overrideWithValue(db),
        firebaseAuthProvider.overrideWithValue(MockFirebaseAuth()),
        isAdminProvider.overrideWithValue(false),
        localeProvider.overrideWith((ref) => const Locale('ar')),
      ],
      child: legacy.MaterialApp(
        home: legacy.Scaffold(
          body: PromoterInvoicesDialog(event: _event, isPortalPreview: portalPreview),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
}

Future<void> _filter(WidgetTester t, String label) async {
  final chip = find.textContaining('$label (');
  await t.ensureVisible(chip);
  await t.pumpAndSettle();
  await t.tap(chip);
  await t.pumpAndSettle();
}

void main() {
  for (final preview in [false, true]) {
    testWidgets('accepted receipts only (portal preview: $preview)', (t) async {
      await _open(t, portalPreview: preview);
      expect(find.text('4 فاتورة'), findsOneWidget);
      expect(find.text('250 ج.م'), findsOneWidget);

      await _filter(t, 'المعتمدة');
      expect(find.text('2 فاتورة'), findsOneWidget);
      expect(find.text('250 ج.م'), findsOneWidget);

      await _filter(t, 'المرفوضة');
      expect(find.text('1 فاتورة'), findsOneWidget);
      expect(find.text('المبيعات'), findsNothing);
    });
  }
}
