// TAG-222: in the delegate's balance dialog every branch shows its own stock.
// The rows a removed branch leaves behind used to be added to the first
// branch, or to the one with a similar name.
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/client_portal/domain/branch_spend.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/company_portal/domain/portal_branch_filter.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

AllocatedPrize _row(String id, String branch, int quantity) => AllocatedPrize(
      giftId: 'cup',
      name: 'كوب',
      allocatedQuantity: quantity,
      remainingQuantity: quantity,
      branchId: id,
      branchName: branch,
      giftType: 'product',
    );

final _event = EventModel(
  id: 'ev_tag222',
  eventName: 'حملة',
  targetCompany: 'شركة',
  companySlug: 'co',
  minimumSpend: 0,
  branchIds: const ['b1', 'b2', 'b3'],
  branchNames: const ['فرع سموحة', 'فرع سموحة ميني', 'فرع نيس2'],
  allocatedPrizes: [
    _row('b1', 'فرع سموحة', 5),
    _row('b2', 'فرع سموحة ميني', 7),
    _row('b3', 'فرع نيس2', 9),
    // Both were taken out of the campaign.
    _row('b4', 'فرع نيس', 100),
    _row('b5', 'فرع وصال', 1000),
  ],
);

Future<void> _open(WidgetTester tester, {PortalBranchOption? branch}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(400, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(ProviderScope(
    overrides: [
      firestoreProvider.overrideWithValue(FakeFirebaseFirestore()),
      branchSpendLoaderProvider.overrideWithValue((_) async => const BranchSpend(invoices: 0, gifts: [])),
    ],
    child: MaterialApp(home: Scaffold(body: CampaignGiftBalanceDialog(event: _event, isPortalPreview: true, portalBranch: branch))),
  ));
  await tester.pumpAndSettle();
}

void main() {
  for (final (id, name, units) in [('b1', 'فرع سموحة', 5), ('b2', 'فرع سموحة ميني', 7), ('b3', 'فرع نيس2', 9)]) {
    testWidgets('$name shows its own $units only', (tester) async {
      await _open(tester, branch: PortalBranchOption(id: id, name: name));
      expect(find.textContaining('$units من إجمالي $units'), findsOneWidget);
      expect(find.textContaining('من إجمالي'), findsOneWidget);
    });
  }
}
