import 'package:al_mraay/core/localization/app_strings.dart';
// TAG-262: the by-branch view builds only the cards on screen, and the rest
// still appear when scrolled to.
import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/live_data_freshness.dart';
import 'package:al_mraay/core/widgets/m3_button_groups.dart';
import 'package:al_mraay/features/company_portal/presentation/company_prizes_stock_report_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _Source extends LiveQuerySource {
  @override
  Stream<QuerySnapshot> watch(Query query) => query.get().asStream();
  @override
  Future<QuerySnapshot> fetchFromServer(Query query) => query.get();
}

void _ignoreOldRowOverflows() {
  final original = FlutterError.onError;
  FlutterError.onError = (details) {
    if (!details.toString().contains('A RenderFlex overflowed by')) original?.call(details);
  };
  addTearDown(() => FlutterError.onError = original);
}

void main() {
  for (final (name, size) in [('desktop', const Size(1280, 900)), ('phone', const Size(400, 860))]) {
    testWidgets('by-branch cards on $name: lazy, and the last one is right', (tester) async {
      _ignoreOldRowOverflows();
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final slug = 'tag262$name';
      final db = FakeFirebaseFirestore();
      await db.collection('company_gifts').doc('g').set({'companySlug': slug, 'giftName': 'مج هدية', 'giftType': 'product'});
      await db.collection('events').doc(slug).set({
        'eventName': 'حملة',
        'companySlug': slug,
        'targetCompany': slug,
        'isActive': true,
        'branchNames': [for (var b = 0; b < 40; b++) 'محل $b'],
        'branchIds': [for (var b = 0; b < 40; b++) 'f_$b'],
        'allocatedPrizes': [
          for (var b = 0; b < 40; b++)
            {
              'giftId': 'g',
              'giftName': 'مج هدية',
              'branchId': 'f_$b',
              'branchName': 'محل $b',
              'allocatedQuantity': 1000 + b,
              'remainingQuantity': 1000 + b,
            },
        ],
      });
      for (var i = 0; i < 3; i++) {
        await db.collection('receipts_transactions').add({
          'companySlug': slug,
          'campaignId': slug,
          'branch_id': 'f_39',
          'status': 'accepted',
          'claimed_gifts': [
            {'giftId': 'g', 'quantity': 1},
          ],
        });
      }
      await tester.pumpWidget(ProviderScope(
        overrides: [
          firestoreProvider.overrideWithValue(db),
          liveQuerySourceProvider.overrideWithValue(_Source()),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: CompanyPrizesStockReportScreen(
                lockedCompanySlug: slug, lockedCompanyName: slug, isEmbedded: true),
          ),
        ),
      ));
      Future<void> settle() async {
        for (var i = 0; i < 6; i++) {
          await tester.pump(const Duration(milliseconds: 100));
        }
      }

      await settle();
      final tabName = AppStrings.fromLocale('ar').giftStockBranchesShortTab;
      final tab = find.descendant(
          of: find.byWidgetPredicate((w) => w is M3ConnectedButtonGroup<int>),
          // On a phone the tabs have short names and no icons (TAG-389).
          matching: name == 'phone' ? find.text(tabName) : find.byIcon(Icons.storefront_rounded));
      await tester.ensureVisible(tab.first);
      await tester.pump();
      await tester.tap(tab.first);
      await settle();

      // The allocated number is on the branch's card only.
      expect(find.text('1000', skipOffstage: false), findsWidgets);
      expect(find.text('1039', skipOffstage: false), findsNothing);

      final page = find
          .descendant(of: find.byType(CustomScrollView), matching: find.byType(Scrollable))
          .first;
      await tester.scrollUntilVisible(find.text('1039'), 600, scrollable: page, maxScrolls: 200);
      await settle();
      expect(find.text('1039'), findsWidgets, reason: 'allocated');
      expect(find.text('1036'), findsWidgets, reason: 'left after the 3 receipts');
      expect(tester.takeException(), isNull);
    });
  }
}
