import 'package:al_mraay/core/services/company_catalog_cache.dart';
import 'package:al_mraay/core/services/company_products_service.dart';
import 'package:al_mraay/core/services/retail_chains_service.dart';
import 'package:al_mraay/core/utils/store_code_branch_resolver.dart';
import 'package:al_mraay/features/admin/domain/retail_chain_model.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

// TAG-71: anonymous read scope. The catalog read is retried once after a
// permission-denied (company marked public right after activation), and the
// listCampaignBranches callable response becomes BranchModels with the
// fields the scan uses.

CompanyProductItem _p(String name, String barcode) =>
    CompanyProductItem(id: barcode, companySlug: 'acme', productName: name, barcode: barcode);

void main() {
  group('CompanyCatalogCache permission-denied retry', () {
    setUp(CompanyCatalogCache.clearForTest);

    test('one permission-denied, then ok: status ok after one retry', () async {
      var fetches = 0;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => 1,
        permissionRetryDelay: Duration.zero,
        fetch: (_) async {
          fetches++;
          if (fetches == 1) {
            throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
          }
          return [_p('شامبو', '622')];
        },
      );
      final r = await cache.load('acme');
      expect(fetches, 2);
      expect(r.status, 'ok');
    });

    test('permission-denied twice: status error, only one retry', () async {
      var fetches = 0;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => 1,
        permissionRetryDelay: Duration.zero,
        fetch: (_) async {
          fetches++;
          throw FirebaseException(plugin: 'cloud_firestore', code: 'permission-denied');
        },
      );
      final r = await cache.load('acme');
      expect(fetches, 2);
      expect(r.status, 'error');
    });

    test('other errors are not retried', () async {
      var fetches = 0;
      final cache = CompanyCatalogCache(
        readVersion: (_) async => 1,
        permissionRetryDelay: Duration.zero,
        fetch: (_) async {
          fetches++;
          throw FirebaseException(plugin: 'cloud_firestore', code: 'unavailable');
        },
      );
      final r = await cache.load('acme');
      expect(fetches, 1);
      expect(r.status, 'error');
    });
  });

  group('RetailChainsService.parseCampaignBranches', () {
    test('maps the callable response (branchCode, retailChainName, signature)', () {
      final list = RetailChainsService.parseCampaignBranches({
        'branches': [
          {
            'id': 'b1',
            'branchName': 'فرع طنطا',
            'branchCode': '231',
            'retailChainId': 'fathalla',
            'retailChainName': 'فتح الله',
            'city': 'طنطا',
            'address': 'ش البحر',
            'receiptSignature': {
              'storeId': '231',
              'receiptPattern': 'r',
              'posNumberPattern': 'p',
              'taxNumber': 't',
              'hotline': 'h',
              'headerKeywords': ['FATHALLA'],
            },
          },
          {'id': 'b2', 'branchName': 'سبينس', 'retailChainId': 'spinneys'},
          {'branchName': 'no id'},
          'junk',
        ],
      });
      expect(list.map((b) => b.id), ['b1', 'b2']);
      final b1 = list.first;
      expect(b1.branchCode, '231');
      expect(b1.retailChainName, 'فتح الله');
      expect(b1.receiptSignature?.storeId, '231');
      expect(b1.receiptSignature?.headerKeywords, ['FATHALLA']);
      expect(b1.receiptSignature?.commercialReg, '');
      expect(list[1].receiptSignature, isNull);
    });

    test('StoreCodeBranchResolver picks the same branch from the callable result and the full doc', () {
      // Full branch docs as the admin reads them (incl. fields the callable drops).
      final full = [
        BranchModel.fromMap({
          'retailChainId': 'gomla', 'retailChainName': 'جملة ماركت', 'branchName': 'جملة 418',
          'branchCode': 'GML-418', 'city': 'القاهرة', 'address': 'a',
          'receiptSignature': {'storeId': '418', 'receiptPattern': '0001/418/20261201',
            'commercialReg': 'CR', 'footerKeywords': ['x']},
        }, 'g418'),
        BranchModel.fromMap({
          'retailChainId': 'gomla', 'branchName': 'جملة 77', 'branchCode': '77',
        }, 'g77'),
      ];
      // The same branches as listCampaignBranches returns them (projectBranch).
      final viaServer = RetailChainsService.parseCampaignBranches({
        'branches': [
          {'id': 'g418', 'branchName': 'جملة 418', 'branchCode': 'GML-418', 'retailChainId': 'gomla',
            'retailChainName': 'جملة ماركت', 'city': 'القاهرة', 'address': 'a',
            'receiptSignature': {'storeId': '418', 'receiptPattern': '0001/418/20261201', 'posNumberPattern': '',
              'taxNumber': '', 'hotline': '', 'headerKeywords': []}},
          {'id': 'g77', 'branchName': 'جملة 77', 'branchCode': '77', 'retailChainId': 'gomla',
            'retailChainName': '', 'city': '', 'address': ''},
        ],
      });
      for (final receipt in ['0093/418/20261205', '12/77/20261205', '5/999/20261205']) {
        expect(StoreCodeBranchResolver.resolve(receipt, viaServer)?.id,
            StoreCodeBranchResolver.resolve(receipt, full)?.id, reason: receipt);
      }
      expect(StoreCodeBranchResolver.resolve('0093/418/20261205', viaServer)?.id, 'g418');
      expect(StoreCodeBranchResolver.resolve('12/77/20261205', viaServer)?.id, 'g77');
    });

    test('bad payloads give an empty list', () {
      expect(RetailChainsService.parseCampaignBranches(null), isEmpty);
      expect(RetailChainsService.parseCampaignBranches({'branches': 'x'}), isEmpty);
    });
  });
}
