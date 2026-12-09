import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:al_mraay/core/services/firebase_service.dart';
import 'package:al_mraay/core/services/partner_portal_auth_service.dart';
import 'package:al_mraay/core/theme/app_theme.dart';
import 'package:al_mraay/features/admin/domain/company_model.dart';
import 'package:al_mraay/features/admin/domain/event_model.dart';
import 'package:al_mraay/features/auth/presentation/partner_portal_login_screen.dart';
import 'package:al_mraay/features/client_portal/presentation/widgets/campaign_gift_balance_dialog.dart';
import 'package:al_mraay/features/company_portal/presentation/branch_stock_balances_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_vouchers_report_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/daily_branch_sales_screen.dart';
import 'package:al_mraay/features/validation/presentation/invoices_log_screen.dart';

import 'support/fake_portal_server.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    PartnerPortalAuthService.clearMemorySessions();
  });

  group('Two-Tier Partner Portal Authentication & Role Isolation Tests', () {
    test('TAG-70: login goes to the server; usernames resolve without any password', () async {
      final server = FakePortalServer()..addCompany('512');
      final service = PartnerPortalAuthService(callable: server.callable);

      final creds = await service.resolveCredentials(companySlug: '512', companyNameHint: 'يونيليفر المشرق');
      expect(creds.brandCredentialVersion, 1);
      expect(creds.serverResolved, isTrue);

      final brandLogin = await service.authenticate(
        companySlug: '512',
        requiredRole: PartnerPortalRole.brandManager,
        username: 'brand_512',
        password: server.brandPassword('512'),
        rememberMe: true,
      );
      expect(brandLogin.isSuccess, isTrue);
      expect(brandLogin.session?.role, PartnerPortalRole.brandManager);

      final wrong = await service.authenticate(
        companySlug: '512',
        requiredRole: PartnerPortalRole.brandManager,
        username: 'brand_512',
        password: 'nope-nope-nope',
        rememberMe: false,
      );
      expect(wrong.isSuccess, isFalse);
    });

    test('TAG-70: with no server the app never checks a password itself', () async {
      final service = PartnerPortalAuthService();
      final r = await service.authenticate(
        companySlug: '512',
        requiredRole: PartnerPortalRole.brandManager,
        username: 'brand_512',
        password: 'anything-at-all',
        rememberMe: false,
      );
      expect(r.isSuccess, isFalse);
      expect(r.errorMessageEn, contains('verification server'));
    });

    test('Strict Role Isolation prevents Brand credentials on Ops portal and Ops credentials on Brand portal', () async {
      final server = FakePortalServer()..addCompany('512');
      final service = PartnerPortalAuthService(callable: server.callable);

      final brandOnOps = await service.authenticate(
        companySlug: '512',
        requiredRole: PartnerPortalRole.agencyOps,
        username: 'brand_512',
        password: server.brandPassword('512'),
        rememberMe: false,
      );
      expect(brandOnOps.isSuccess, isFalse);
      expect(brandOnOps.errorMessageEn, contains('Brand Executive credentials'));

      final opsOnBrand = await service.authenticate(
        companySlug: '512',
        requiredRole: PartnerPortalRole.brandManager,
        username: 'ops_512',
        password: server.agencyPassword('512'),
        rememberMe: false,
      );
      expect(opsOnBrand.isSuccess, isFalse);
      expect(opsOnBrand.errorMessageEn, contains('Agency Operations'));
    });

    test('Tier 2: campaign agency login (turned on by the server) locks to its campaign', () async {
      final server = FakePortalServer()..addCompany('512');
      server.addCampaign('ev_ramadan', '512');
      final service = PartnerPortalAuthService(callable: server.callable);

      final made = await service.setPortalPassword(
        target: PortalCredentialTarget.campaign,
        companySlug: '512',
        eventId: 'ev_ramadan',
        username: 'agency_ramadan',
      );
      expect(made.password.length, greaterThanOrEqualTo(12));
      expect(made.credentialVersion, 2);

      final overrideCreds = await service.resolveCredentials(companySlug: '512', eventId: 'ev_ramadan');
      expect(overrideCreds.hasCustomAgencyCredentials, isTrue);
      expect(overrideCreds.effectiveAgencyVersion, 2);

      final tier1Attempt = await service.authenticate(
        companySlug: '512',
        eventId: 'ev_ramadan',
        requiredRole: PartnerPortalRole.agencyOps,
        username: 'ops_512',
        password: server.agencyPassword('512'),
        rememberMe: false,
      );
      expect(tier1Attempt.isSuccess, isFalse);

      final tier2Attempt = await service.authenticate(
        companySlug: '512',
        eventId: 'ev_ramadan',
        requiredRole: PartnerPortalRole.agencyOps,
        username: 'agency_ramadan',
        password: made.password,
        rememberMe: true,
      );
      expect(tier2Attempt.isSuccess, isTrue);
      expect(tier2Attempt.session?.credentialVersion, 2);
      expect(tier2Attempt.session?.lockedEventId, 'ev_ramadan');

      // Cross-campaign isolation.
      expect(
        await service.getValidSession(companySlug: '512', eventId: 'ev_summer', requiredRole: PartnerPortalRole.agencyOps),
        isNull,
      );
      expect(
        (await service.getValidSession(companySlug: '512', eventId: 'ev_ramadan', requiredRole: PartnerPortalRole.agencyOps))
            ?.lockedEventId,
        'ev_ramadan',
      );

      // «باسورد جديد» bumps the version: the old session is dropped.
      final again = await service.setPortalPassword(
        target: PortalCredentialTarget.campaign,
        companySlug: '512',
        eventId: 'ev_ramadan',
      );
      expect(again.credentialVersion, 3);
      expect(
        await service.getValidSession(companySlug: '512', eventId: 'ev_ramadan', requiredRole: PartnerPortalRole.agencyOps),
        isNull,
      );
    });

    test('New password increments credentialVersion and revokes existing remembered sessions', () async {
      final server = FakePortalServer()..addCompany('512');
      final service = PartnerPortalAuthService(callable: server.callable);
      final loginRes = await service.authenticate(
        companySlug: '512',
        requiredRole: PartnerPortalRole.brandManager,
        username: 'brand_512',
        password: server.brandPassword('512'),
        rememberMe: true,
      );
      expect(loginRes.isSuccess, isTrue);
      expect(await service.getValidSession(companySlug: '512', requiredRole: PartnerPortalRole.brandManager), isNotNull);

      final updated = await service.setPortalPassword(target: PortalCredentialTarget.brand, companySlug: '512');
      expect(updated.credentialVersion, 2);
      expect(await service.getValidSession(companySlug: '512', requiredRole: PartnerPortalRole.brandManager), isNull);
    });

    test('1-Click WhatsApp Login Card contains URL, Username, Password, and Remember Me tip', () {
      final cardAr = PartnerPortalAuthService.buildWhatsAppLoginCard(
        role: PartnerPortalRole.brandManager,
        companyName: 'يونيليفر المشرق',
        portalUrl: 'https://tashil-gift.web.app/portal/512',
        username: 'brand_512',
        password: 'Tashil@512',
        isAr: true,
      );

      expect(cardAr, contains('/portal/512'));
      expect(cardAr, contains('brand_512'));
      expect(cardAr, contains('Tashil@512'));
      expect(cardAr, contains('تذكرني على هذا الجهاز'));

      final cardEn = PartnerPortalAuthService.buildWhatsAppLoginCard(
        role: PartnerPortalRole.agencyOps,
        companyName: 'Unilever',
        portalUrl: 'https://tashil-gift.web.app/ops/512',
        username: 'ops_512',
        password: 'Ops@512',
        isAr: false,
      );

      expect(cardEn, contains('/ops/512'));
      expect(cardEn, contains('ops_512'));
      expect(cardEn, contains('Ops@512'));
    });

    test('TAG-70: a card without a password says it comes separately', () {
      final card = PartnerPortalAuthService.buildWhatsAppLoginCard(
        role: PartnerPortalRole.agencyOps,
        companyName: 'Unilever',
        portalUrl: 'https://tashil-gift.web.app/ops/512',
        username: 'ops_512',
        isAr: true,
      );
      expect(card, contains('ops_512'));
      expect(card, contains('هتوصلك في رسالة لوحدها'));
    });

    testWidgets('PortalAuthGuard blocks unauthenticated users and unlocks protected child after valid login', (tester) async {
      final server = FakePortalServer()..addCompany('512');
      final defaultBrandUser = PartnerPortalAuthService.defaultBrandUsername('512');
      final defaultBrandPass = server.brandPassword('512');

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isAdminProvider.overrideWithValue(false),
            partnerPortalAuthServiceProvider.overrideWithValue(PartnerPortalAuthService(callable: server.callable)),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const PortalAuthGuard(
              companySlug: '512',
              requiredRole: PartnerPortalRole.brandManager,
              child: Scaffold(
                body: Center(child: Text('PROTECTED_BRAND_DASHBOARD')),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Protected child is hidden; login screen is displayed
      expect(find.text('PROTECTED_BRAND_DASHBOARD'), findsNothing);
      expect(find.byType(PartnerPortalLoginScreen), findsOneWidget);

      // Enter valid Brand Manager credentials
      final textFields = find.byType(TextFormField);
      expect(textFields, findsNWidgets(2));
      await tester.enterText(textFields.at(0), defaultBrandUser);
      await tester.enterText(textFields.at(1), defaultBrandPass);
      await tester.pump();

      // Tap login button
      await tester.tap(find.byIcon(Icons.login_rounded));
      await tester.pumpAndSettle();

      // Protected child is now unlocked and rendered
      expect(find.text('PROTECTED_BRAND_DASHBOARD'), findsOneWidget);
    });

    testWidgets('System Admin (isAdminProvider == true) automatically bypasses PortalAuthGuard without password', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isAdminProvider.overrideWithValue(true),
            partnerPortalAuthServiceProvider.overrideWithValue(PartnerPortalAuthService()),
          ],
          child: MaterialApp(
            theme: AppTheme.lightTheme,
            home: const PortalAuthGuard(
              companySlug: '512',
              requiredRole: PartnerPortalRole.agencyOps,
              child: Scaffold(
                body: Center(child: Text('ADMIN_BYPASS_AGENCY_DASHBOARD')),
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Admin bypasses login screen immediately
      expect(find.byType(PartnerPortalLoginScreen), findsNothing);
      expect(find.text('ADMIN_BYPASS_AGENCY_DASHBOARD'), findsOneWidget);
    });

    testWidgets('BranchStockBalancesScreen accepts isReadOnly true for Brand Manager and false for Agency Ops', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('ar'),
            home: Scaffold(
              body: BranchStockBalancesScreen(
                lockedCompanySlug: '512',
                lockedCompanyName: 'يونيليفر',
                initialEventId: 'ev_stock_1',
                lockedEventId: 'ev_stock_1',
                isEmbedded: true,
                isReadOnly: true,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final readOnlyWidget = tester.widget<BranchStockBalancesScreen>(find.byType(BranchStockBalancesScreen));
      expect(readOnlyWidget.isReadOnly, isTrue);
      expect(readOnlyWidget.lockedEventId, 'ev_stock_1');

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('ar'),
            home: Scaffold(
              body: BranchStockBalancesScreen(
                lockedCompanySlug: '512',
                lockedCompanyName: 'يونيليفر',
                initialEventId: 'ev_stock_1',
                lockedEventId: 'ev_stock_1',
                isEmbedded: true,
                isReadOnly: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
      final editableWidget = tester.widget<BranchStockBalancesScreen>(find.byType(BranchStockBalancesScreen));
      expect(editableWidget.isReadOnly, isFalse);
      expect(editableWidget.lockedEventId, 'ev_stock_1');
    });

    testWidgets('Tier-2 lockedEventId propagates to InvoicesLogScreen, CompanyVouchersReportScreen, and DailyBranchSalesScreen', (tester) async {
      tester.view.physicalSize = const Size(1400, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            locale: Locale('ar'),
            home: Scaffold(
              body: Column(
                children: [
                  Expanded(
                    child: InvoicesLogScreen(
                      lockedCompanySlug: '512',
                      lockedCompanyName: 'يونيليفر',
                      initialEventId: 'ev_locked_99',
                      lockedEventId: 'ev_locked_99',
                      isEmbedded: true,
                    ),
                  ),
                  Expanded(
                    child: CompanyVouchersReportScreen(
                      lockedCompanySlug: '512',
                      lockedCompanyName: 'يونيليفر',
                      initialEventId: 'ev_locked_99',
                      lockedEventId: 'ev_locked_99',
                      isEmbedded: true,
                    ),
                  ),
                  Expanded(
                    child: DailyBranchSalesScreen(
                      lockedCompanySlug: '512',
                      initialEventId: 'ev_locked_99',
                      lockedEventId: 'ev_locked_99',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      final invoicesWidget = tester.widget<InvoicesLogScreen>(find.byType(InvoicesLogScreen));
      expect(invoicesWidget.lockedEventId, 'ev_locked_99');

      final vouchersWidget = tester.widget<CompanyVouchersReportScreen>(find.byType(CompanyVouchersReportScreen));
      expect(vouchersWidget.lockedEventId, 'ev_locked_99');

      final dailySalesWidget = tester.widget<DailyBranchSalesScreen>(find.byType(DailyBranchSalesScreen));
      expect(dailySalesWidget.lockedEventId, 'ev_locked_99');
    });

    testWidgets('Field Promoter CampaignGiftBalanceDialog renders strictly read-only stock view', (tester) async {
      tester.view.physicalSize = const Size(1024, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final event = EventModel(
        id: 'ev_promoter_test',
        eventName: 'حملة تريزيمي',
        targetCompany: 'يونيليفر',
        companySlug: '512',
        minimumSpend: 100.0,
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 12, 31),
        branchNames: const ['سموحة', 'سان ستيفانو'],
        allocatedPrizes: [
          AllocatedPrize(
            giftId: 'g1',
            name: 'كارت فواتشر مشتريات 50 ج.م',
            allocatedQuantity: 40,
            remainingQuantity: 25,
            branchName: 'سموحة',
            unitValue: 50.0,
            giftType: 'voucher',
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('ar'),
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: CampaignGiftBalanceDialog(event: event),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      // Promoter dialog displays stock and daily handover tabs without any editable TextFormField inputs
      expect(find.byType(CampaignGiftBalanceDialog), findsOneWidget);
      expect(find.byType(TextFormField), findsNothing);
    });
  });

  group('CompanyModel & EventModel Credential Serialization Tests', () {
    test('TAG-70: CompanyModel keeps usernames and versions, never a password', () {
      final restored = CompanyModel.fromFirestoreMap('512', {
        'name': 'يونيليفر',
        'slug': '512',
        'brandManagerUsername': 'brand_512',
        'brandManagerPassword': 'Tashil@512',
        'brandCredentialVersion': 3,
        'agencyOpsUsername': 'ops_512',
        'agencyOpsPassword': 'Ops@512',
        'agencyCredentialVersion': 4,
      });
      expect(restored.effectiveBrandUsername, 'brand_512');
      expect(restored.brandCredentialVersion, 3);
      expect(restored.effectiveAgencyUsername, 'ops_512');
      expect(restored.agencyCredentialVersion, 4);
      final map = restored.toFirestore();
      expect(map.containsKey('brandManagerPassword'), isFalse);
      expect(map.containsKey('agencyOpsPassword'), isFalse);
    });

    test('TAG-70: EventModel create and edit payloads carry no campaign agency login fields', () {
      final event = EventModel(
        id: 'ev_1',
        eventName: 'حملة العيد',
        targetCompany: 'يونيليفر',
        companySlug: '512',
        minimumSpend: 100.0,
        startDate: DateTime(2026, 1, 1),
        endDate: DateTime(2026, 12, 31),
        hasCustomAgencyCredentials: true,
        customAgencyUsername: 'eid_ops',
        customAgencyPassword: 'Eid@2026',
        customAgencyCredentialVersion: 5,
      );
      final create = event.toFirestore();
      final edit = event.toEditFirestore(existing: event, updatedBy: 'admin-1');
      for (final key in EventModel.portalCredentialFields) {
        expect(create.containsKey(key), isFalse, reason: 'create $key');
        expect(edit.containsKey(key), isFalse, reason: 'edit $key');
        expect(EventModel.campaignEditorOwnedFields.contains(key), isFalse, reason: 'editor $key');
      }
      // Still read for display.
      final restored = EventModel.fromFirestoreMap('ev_1', {
        ...create,
        'hasCustomAgencyCredentials': true,
        'customAgencyUsername': 'eid_ops',
        'customAgencyCredentialVersion': 5,
      });
      expect(restored.hasCustomAgencyCredentials, isTrue);
      expect(restored.customAgencyUsername, 'eid_ops');
      expect(restored.customAgencyCredentialVersion, 5);
    });

    test(
      'Tier-2 /ep/:id route with empty companySlug resolves companySlug and signs out cleanly',
      () async {
        final server = FakePortalServer()..addCompany('512');
        server.addCampaign('ev_1', '512');
        final service = PartnerPortalAuthService(callable: server.callable);
        final made = await service.setPortalPassword(
          target: PortalCredentialTarget.campaign,
          companySlug: '512',
          eventId: 'ev_1',
          username: 'ramadan_ops',
        );

        // Visiting /ep/ev_1 passes companySlug: '' and eventId: 'ev_1'
        final creds = await service.resolveCredentials(
          companySlug: '',
          eventId: 'ev_1',
        );
        expect(creds.companySlug, '512');
        expect(creds.hasCustomAgencyCredentials, isTrue);

        final loginRes = await service.authenticate(
          companySlug: '',
          eventId: 'ev_1',
          requiredRole: PartnerPortalRole.agencyOps,
          username: 'ramadan_ops',
          password: made.password,
          rememberMe: true,
        );
        expect(loginRes.isSuccess, isTrue);

        final session = await service.getValidSession(
          companySlug: '',
          eventId: 'ev_1',
          requiredRole: PartnerPortalRole.agencyOps,
        );
        expect(session, isNotNull);
        expect(session!.companySlug, '512');
        expect(session.lockedEventId, 'ev_1');

        // Signing out from /ep/ev_1 with empty companySlug must clear the session
        await service.signOut(
          companySlug: '',
          eventId: 'ev_1',
          role: PartnerPortalRole.agencyOps,
        );

        final afterSignOut = await service.getValidSession(
          companySlug: '',
          eventId: 'ev_1',
          requiredRole: PartnerPortalRole.agencyOps,
        );
        expect(afterSignOut, isNull);
      },
    );

    test(
      'Tier-2 login on /ops/:slug clears campaign-locked session upon signOut even without explicit eventId',
      () async {
        final server = FakePortalServer()..addCompany('512');
        server.addCampaign('ev_1', '512');
        final service = PartnerPortalAuthService(callable: server.callable);
        final made = await service.setPortalPassword(
          target: PortalCredentialTarget.campaign,
          companySlug: '512',
          eventId: 'ev_1',
          username: 'ramadan_ops',
        );

        // User logs in at /ops/512 (eventId is null on route) using Tier-2 credentials
        final loginRes = await service.authenticate(
          companySlug: '512',
          requiredRole: PartnerPortalRole.agencyOps,
          username: 'ramadan_ops',
          password: made.password,
          rememberMe: true,
        );
        expect(loginRes.isSuccess, isTrue);

        final activeSession = await service.getValidSession(
          companySlug: '512',
          requiredRole: PartnerPortalRole.agencyOps,
        );
        expect(activeSession, isNotNull);
        expect(activeSession!.lockedEventId, 'ev_1');

        // Signing out at company level (/ops/512) must also purge locked campaign sessions
        await service.signOut(
          companySlug: '512',
          role: PartnerPortalRole.agencyOps,
        );

        expect(
          await service.getValidSession(
            companySlug: '512',
            requiredRole: PartnerPortalRole.agencyOps,
          ),
          isNull,
        );
        expect(
          await service.getValidSession(
            companySlug: '512',
            eventId: 'ev_1',
            requiredRole: PartnerPortalRole.agencyOps,
          ),
          isNull,
        );
      },
    );

    test('signOutAllRoles exhaustively clears both Brand and Ops sessions across event and company scopes', () async {
      final server = FakePortalServer()..addCompany('1440');
      server.addCampaign('FCpIla3IiddvKrGZvLKD', '1440');
      final service = PartnerPortalAuthService(callable: server.callable);

      // Authenticate Brand Manager
      final brandLogin = await service.authenticate(
        companySlug: '1440',
        requiredRole: PartnerPortalRole.brandManager,
        username: 'brand_1440',
        password: server.brandPassword('1440'),
        rememberMe: true,
      );
      expect(brandLogin.isSuccess, isTrue);

      // Authenticate Ops
      final opsLogin = await service.authenticate(
        companySlug: '1440',
        eventId: 'FCpIla3IiddvKrGZvLKD',
        requiredRole: PartnerPortalRole.agencyOps,
        username: 'ops_1440',
        password: server.agencyPassword('1440'),
        rememberMe: true,
      );
      expect(opsLogin.isSuccess, isTrue);

      // Verify sessions are valid
      expect(await service.getValidSession(companySlug: '1440', requiredRole: PartnerPortalRole.brandManager), isNotNull);
      expect(await service.getValidSession(companySlug: '1440', eventId: 'FCpIla3IiddvKrGZvLKD', requiredRole: PartnerPortalRole.agencyOps), isNotNull);

      // Call signOutAllRoles
      await service.signOutAllRoles(
        companySlug: '1440',
        eventId: 'FCpIla3IiddvKrGZvLKD',
      );

      // Verify both sessions are purged
      expect(await service.getValidSession(companySlug: '1440', requiredRole: PartnerPortalRole.brandManager), isNull);
      expect(await service.getValidSession(companySlug: '1440', eventId: 'FCpIla3IiddvKrGZvLKD', requiredRole: PartnerPortalRole.agencyOps), isNull);
      expect(await service.getValidSession(companySlug: '1440', requiredRole: PartnerPortalRole.agencyOps), isNull);
    });

    testWidgets('PortalAuthGuard respects partnerPortalAdminBypassRevokedProvider when admin is true', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isAdminProvider.overrideWith((ref) => true),
            partnerPortalAdminBypassRevokedProvider.overrideWith((ref) => true),
          ],
          child: const MaterialApp(
            home: PortalAuthGuard(
              companySlug: '1440',
              requiredRole: PartnerPortalRole.brandManager,
              child: Text('PROTECTED_PORTAL_CONTENT'),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Protected content should NOT be displayed because bypass is revoked
      expect(find.text('PROTECTED_PORTAL_CONTENT'), findsNothing);
      // Login screen should be rendered
      expect(find.byType(PartnerPortalLoginScreen), findsOneWidget);
    });
  });
}


