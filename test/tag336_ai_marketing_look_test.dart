import 'dart:async';

import 'package:al_mraay/core/localization/app_strings.dart';
import 'package:al_mraay/core/services/ai_directives_service.dart';
import 'package:al_mraay/core/services/ai_model_config_service.dart';
import 'package:al_mraay/core/services/ai_product_discovery_service.dart';
import 'package:al_mraay/core/theme/admin_look.dart';
import 'package:al_mraay/features/admin/domain/ai_directives_seed_data.dart';
import 'package:al_mraay/features/admin/presentation/ai_brain_rules_screen.dart';
import 'package:al_mraay/features/admin/presentation/ai_product_discovery_screen.dart';
import 'package:al_mraay/features/admin/presentation/ai_speed_benchmark_screen.dart';
import 'package:al_mraay/features/admin/presentation/widgets/ai_model_switcher_dialog.dart';
import 'package:al_mraay/features/company_portal/domain/whatsapp_gateway_config_model.dart';
import 'package:al_mraay/features/company_portal/domain/whatsapp_webhook_admin_models.dart';
import 'package:al_mraay/features/company_portal/presentation/company_customers_marketing_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/company_supervisor_import_dialog.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/company_supervisors_audience_table.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/customer_import_dialog.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/whatsapp_campaign_dispatcher_dialog.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/whatsapp_gateway_settings_dialog.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/whatsapp_qr_pairing_dialog.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/whatsapp_screenshot_dialog.dart';
import 'package:al_mraay/features/company_portal/presentation/widgets/whatsapp_webhook_inbox_view.dart';
import 'package:al_mraay/features/games/presentation/game_types_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/admin_look.dart';

/// TAG-336: the games, marketing and reading pages in the admin look, at phone
/// and desktop widths, with nothing cut. Nothing here sends a message: a test
/// has no network, and no send button is pressed.

class _Directives implements AiDirectivesService {
  @override
  Future<void> seedDirectivesIfEmpty() async {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final _strings = AppStrings('ar');
const _gateway = WhatsAppGatewayConfigModel();

CustomerCampaignContact _contact(int i) => CustomerCampaignContact(
      id: '0100000000$i',
      name: 'عميل تجريبي باسم طويل شوية رقم $i',
      rawPhone: '0100000000$i',
      cleanPhone: '20100000000$i',
      totalSpend: 1250.5,
      totalInvoices: 3,
      prizesWon: const ['فاوتشر 50 جنيه'],
      branches: const ['سموحة'],
      lastBranch: 'سموحة',
      lastVisitDate: DateTime(2026, 12, 20),
      alternateNames: const ['اسم تاني'],
    );

Future<FakeFirebaseFirestore> _world() async {
  final db = FakeFirebaseFirestore();
  await db.collection('companies').doc('demo').set({'name': 'شركة تجريبية', 'slug': 'demo'});
  await db.collection('events').doc('e1').set({
    'eventName': 'عرض تجريبي باسم طويل شوية',
    'targetCompany': 'شركة تجريبية',
    'companySlug': 'demo',
    'isActive': true,
    'branchNames': ['سموحة', 'سيدي بشر (الإسكندرية)'],
    'startDate': Timestamp.fromDate(DateTime(2026, 12, 1)),
    'endDate': Timestamp.fromDate(DateTime(2027, 1, 30)),
  });
  for (var i = 0; i < 4; i++) {
    await db.collection('receipts_transactions').doc('r$i').set({
      'campaignId': 'e1',
      'companySlug': 'demo',
      'targetCompany': 'شركة تجريبية',
      'status': 'accepted',
      'is_valid': true,
      'receipt_number': '10$i/2/211',
      'customerName': 'عميل تجريبي باسم طويل شوية',
      'customerPhone': '0100000000$i',
      'total_value': 1250.5,
      'branch_name': 'سيدي بشر (الإسكندرية)',
      'prize_won': 'فاوتشر 50 جنيه',
      'timestamp': Timestamp.fromDate(DateTime(2026, 12, 20 + i)),
      'extracted_products': [
        {'name': 'شوكولاتة تجريبية بالبندق حجم عائلي 150 جم', 'quantity': 2, 'price': 60.0},
      ],
    });
    await db.collection('discovered_products_inbox').doc('d$i').set({
      'rawProductName': 'شوكولاتة تجريبية بالبندق حجم عائلي 15$i جم',
      'canonicalName': 'شوكولاتة تجريبية بالبندق حجم عائلي 15$i جم',
      'barcode': '622000000000$i',
      'companySlug': 'demo',
      'companyName': 'شركة تجريبية',
      'brand': 'تجريبي',
      'averagePrice': 60.0,
      'invoiceFrequency': 3,
      'status': 'pending',
      'retailChains': ['أسواق فتح الله', 'جملة ماركت'],
      'createdAt': Timestamp.fromDate(DateTime(2026, 12, 20)),
    });
  }
  return db;
}

void main() {
  setUpAll(loadCairo);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    // The voice notes player starts as soon as the chat opens.
    for (final name in ['xyz.luan/audioplayers.global', 'xyz.luan/audioplayers']) {
      TestWidgetsFlutterBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(MethodChannel(name), (_) async => null);
    }
  });

  final overrides = [
    aiDirectivesServiceProvider.overrideWithValue(_Directives()),
    aiDirectivesStreamProvider.overrideWith((ref) => Stream.value(AiDirectivesSeedData.initialDirectives.take(6).toList())),
    aiModelConfigStreamProvider.overrideWith((ref) => Stream.value(const AiModelConfig())),
  ];

  for (final (:width, :dark) in adminLooks) {
    final look = '${width.toInt()} ${dark ? 'dark' : 'light'}';

    Future<void> open(WidgetTester tester, Widget page, {FakeFirebaseFirestore? db}) async {
      final data = db ?? await _world();
      await pumpAdminPage(tester, page, width: width, dark: dark, db: data, overrides: [
        ...overrides,
        aiProductDiscoveryServiceProvider.overrideWithValue(AiProductDiscoveryService(firestore: data)),
      ]);
    }

    testWidgets('games: $look', (tester) async {
      final problems = await layoutProblems((part) async {
        await open(tester, const GameTypesScreen());
        part('games');
        final sheets = find.byIcon(Icons.play_circle_fill_rounded);
        if (sheets.evaluate().isNotEmpty) {
          await tester.ensureVisible(sheets.first);
          await settleAdmin(tester);
          await tester.tap(sheets.first, warnIfMissed: false);
          await settleAdmin(tester);
          part('scenarios');
          await closeAdminWindows(tester);
        }
      });
      expect(problems, isEmpty);
    });

    testWidgets('reading rules: $look', (tester) async {
      final problems = await layoutProblems((part) async {
        await open(tester, const AiBrainRulesScreen());
        part('rules');
        await tester.tap(find.textContaining('AIR-01').first, warnIfMissed: false);
        await settleAdmin(tester);
        part('rule details');
        await closeAdminWindows(tester);
        await open(tester, const AiBrainRulesScreen(initialTabIndex: 1));
        part('copilot');
        final context = tester.element(find.byType(AiBrainRulesScreen));
        unawaited(AiModelSwitcherDialog.show(context));
        await settleAdmin(tester);
        expect(find.byType(AiModelSwitcherDialog), findsOneWidget);
        part('model');
        await closeAdminWindows(tester);
      });
      expect(problems, isEmpty);
    });

    testWidgets('speed and discovery: $look', (tester) async {
      final problems = await layoutProblems((part) async {
        await open(tester, const AiSpeedBenchmarkScreen());
        part('speed');
        await open(tester, const AiProductDiscoveryScreen());
        expect(find.textContaining('شوكولاتة تجريبية'), findsWidgets);
        part('discovery');
        await tester.tap(find.byIcon(Icons.edit_outlined).first, warnIfMissed: false);
        await settleAdmin(tester);
        part('edit product');
        await closeAdminWindows(tester);
      });
      expect(problems, isEmpty);
    });

    testWidgets('marketing: $look', (tester) async {
      final problems = await layoutProblems((part) async {
        await open(tester, const CompanyCustomersMarketingScreen(isEmbedded: true));
        expect(find.textContaining('عميل تجريبي'), findsWidgets);
        part('marketing');
        final context = tester.element(find.byType(CompanyCustomersMarketingScreen));
        final windows = <String, Widget>{
          'customer import': CustomerImportDialog(
            companySlug: 'demo',
            companyName: 'شركة تجريبية',
            availableBranches: const ['سموحة'],
            strings: _strings,
            isAr: true,
          ),
          'supervisor import': CompanySupervisorImportDialog(strings: _strings),
          'dispatcher': WhatsappCampaignDispatcherDialog(
            contacts: [for (var i = 0; i < 3; i++) _contact(i)],
            messageTemplate: 'أهلًا {name}، رسالة تجريبية',
            companyName: 'شركة تجريبية',
            campaignName: 'عرض تجريبي باسم طويل شوية',
            strings: _strings,
            isAr: true,
          ),
          'gateway': WhatsAppGatewaySettingsDialog(
            currentConfig: _gateway,
            strings: _strings,
            isAr: true,
            onSaved: (_) {},
          ),
          'qr': WhatsAppQrPairingDialog(config: _gateway, strings: _strings, isAr: true, onLinked: (_) {}),
          'screenshot': WhatsAppScreenshotDialog(config: _gateway, strings: _strings, isAr: true),
        };
        for (final MapEntry(key: name, value: window) in windows.entries) {
          unawaited(showDialog<void>(context: context, builder: (_) => window));
          await settleAdmin(tester);
          expect(find.byType(window.runtimeType), findsOneWidget, reason: name);
          part(name);
          await closeAdminWindows(tester);
        }
      });
      expect(problems, isEmpty);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(minutes: 2));
    });

    testWidgets('supervisors and incoming messages: $look', (tester) async {
      final problems = await layoutProblems((part) async {
        await open(
          tester,
          Builder(
            builder: (context) => CustomScrollView(slivers: [
              CompanySupervisorsAudienceTable(
                contacts: [for (var i = 0; i < 4; i++) _contact(i)],
                selectedIds: const {'01000000001'},
                currentPage: 0,
                rowsPerPage: 25,
                isMobile: width < 600,
                isAr: true,
                strings: _strings,
                colorScheme: adminColors(context),
                onToggle: (_) {},
                onPageChanged: (_) {},
                onSend: (_) {},
              ),
            ]),
          ),
        );
        part('supervisors');
        await open(
          tester,
          WhatsAppWebhookInboxBody(
            strings: _strings,
            config: const WhatsappWebhookConfig(
              enabled: true,
              autoRepliesEnabled: true,
              businessNumber: '201012345678',
              businessDisplayName: 'Tashil',
              lastEventName: 'message',
              lastSessionStatus: 'WORKING',
            ),
            messages: const [
              WhatsappInboundMessage(
                id: 'img-1',
                phone: '201012345678',
                status: 'awarded',
                prize: 'Gift A',
                receiptNumber: 'R-77',
                campaignId: 'e1',
                replyText: 'Prize Gift A receipt R-77',
              ),
            ],
            links: const [
              WhatsappSenderLink(
                  phone: '201012345678', campaignId: 'e1', campaignName: 'عرض تجريبي باسم طويل شوية', active: true),
            ],
            registrations: const [],
            ackCounts: const {'READ': 2, 'SERVER': 1},
            campaigns: const [WhatsappCampaignOption(id: 'e1', name: 'عرض تجريبي باسم طويل شوية')],
            companySlug: 'demo',
            sessionPhone: '201055500000',
            sessionStatus: 'WORKING',
            onUpdateConfig: (_) async {},
            onUpsertLink: (_) async {},
            onDeleteLink: (_) async {},
          ),
        );
        for (final tab in [
          _strings.webhookTabControl,
          _strings.webhookTabInbox,
          _strings.webhookTabReplies,
          _strings.webhookTabNumbers,
          _strings.webhookTabInvites,
        ]) {
          final t = find.widgetWithText(Tab, tab);
          await tester.ensureVisible(t);
          await settleAdmin(tester);
          await tester.tap(t);
          await settleAdmin(tester);
          part(tab);
        }
      });
      expect(problems, isEmpty);
    });
  }
}
