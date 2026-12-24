import 'dart:convert';

import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/promotion/data/repositories/promotion_repository_impl.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
  });

  const scopeIds = {
    CustomerScopeType.gpid: 5,
    CustomerScopeType.gcid: 25,
    CustomerScopeType.bcid: 617,
  };

  for (final entry in scopeIds.entries) {
    test('posts the selected ${entry.key.name} and parses promos', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.url.toString(),
          '${ApiConfig.baseUrl}/api/resource/promo/method/get_promos_by_scope',
        );
        expect(request.headers['authorization'], 'Bearer test-token');
        expect(jsonDecode(request.body), {
          'level': entry.key.name,
          'id': entry.value,
        });
        return http.Response(
          jsonEncode({
            'status': 'success',
            'data': {
              'data': [
                {
                  'id': 1,
                  'promo_name': 'Promo Spesial',
                  'description': 'Diskon 10%',
                  'banner': '/files/promo-banner.jpg',
                  'promo_image': '/files/promo-image.jpg',
                  'start_date': '2026-12-22T00:00:00Z',
                  'end_date': '2026-12-31T23:59:59Z',
                  'terms_and_conditions': 'Minimal pembelian Rp5.000.000.',
                },
              ],
            },
          }),
          200,
        );
      });
      addTearDown(client.close);

      final promotions = await PromotionRepositoryImpl(client).getPromotions(
        scope: CustomerContext(
          refType: entry.key,
          refId: entry.value,
          displayName: 'Perusahaan',
          branchId: 123,
          descendantBcids: const {617, 618},
        ),
      );

      final promo = promotions.single;
      expect(promo.id, '1');
      expect(promo.title, 'Promo Spesial');
      expect(promo.summary, 'Diskon 10%');
      expect(promo.content, 'Minimal pembelian Rp5.000.000.');
      expect(promo.bannerImage, '${ApiConfig.baseUrl}/files/promo-banner.jpg');
      expect(promo.coverImage, '${ApiConfig.baseUrl}/files/promo-image.jpg');
      expect(promo.startAt, DateTime.utc(2026, 12, 22));
      expect(promo.endAt, DateTime.utc(2026, 12, 31, 23, 59, 59));
    });
  }
}
