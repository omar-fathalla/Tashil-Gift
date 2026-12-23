import 'package:al_mraay/core/utils/app_url_paths.dart';
import 'package:al_mraay/features/client_portal/presentation/client_receipt_upload_screen.dart';
import 'package:al_mraay/features/company_portal/presentation/company_manager_portal_screen.dart';
import 'package:al_mraay/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('an empty history URL keeps the opened link', () {
    expect(historyUrlFor('', currentPath: '/c/2027'), '/c/2027');
    expect(
      historyUrlFor('', currentPath: '/c/2027?event=x1'),
      '/c/2027?event=x1',
    );
    expect(historyUrlFor('', currentPath: '/'), '/');
  });

  test('a given history URL is not changed', () {
    expect(historyUrlFor('/ops/40', currentPath: '/c/2027'), '/ops/40');
    expect(historyUrlFor('/', currentPath: '/c/2027'), '/');
  });

  test('only the first path segment is lower-cased', () {
    String f(String u) => withLowercaseRouteRoot(Uri.parse(u)).toString();
    expect(f('/C/DevCo-Choco?event=AbC'), '/c/DevCo-Choco?event=AbC');
    expect(f('/C?company=AbC'), '/c?company=AbC');
    expect(f('/OPS/40/'), '/ops/40/');
    expect(f('/'), '/');
    expect(f('/c/2027'), '/c/2027');
  });

  testWidgets('capital-letter links open the right page', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: MyApp()));
    final context = tester.element(find.byType(MyApp));
    final app = tester.widget<MaterialApp>(find.byType(MaterialApp));
    Widget open(String url) =>
        (app.onGenerateInitialRoutes!(url).single as MaterialPageRoute)
            .builder(context);

    final rep = open('/C/AbC') as ClientReceiptUploadScreen;
    expect(rep.companySlug, 'AbC');
    expect(
      (open('/C?company=AbC') as ClientReceiptUploadScreen).companySlug,
      'AbC',
    );
    expect(
      (open('/OPS/40') as CompanyManagerPortalScreen).isAgencyOpsMode,
      isTrue,
    );
    expect(open('/Admin'), isA<AdminAuthGuard>());
    expect(open('/'), isA<AdminAuthGuard>());
  });
}
