import 'dart:convert';

import 'package:ekaplus_ekatunggal/features/loyalty/data/repositories/ekapoin_repository_impl.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/data/services/loyalty_service.dart';
import 'package:ekaplus_ekatunggal/features/loyalty/domain/entities/loyalty_models.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const branch = CustomerContext(
    refType: CustomerScopeType.bcid,
    refId: 39,
    displayName: 'ANUGERAH KARYA ASLINDO PT - BOGOR',
    bcid: 39,
    branchCustomerCode: 'BGR00039',
    descendantBcids: {39},
  );
  const group = CustomerContext(
    refType: CustomerScopeType.gpid,
    refId: 36,
    displayName: 'ANUGERAH KARYA ASLINDO GROUP',
    gpid: 36,
    descendantBcids: {39},
  );

  const balanceResponse = {
    'total_point': 8000,
    'redeemed_point': 2000,
    'reserved_point': 1000,
    'available_point': 5000,
    'buckets': [
      {'ready': true, 'expired': false, 'valid_from': '2026-01-01'},
    ],
  };

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
  });

  test('loads only the balance endpoint for the active branch', () async {
    var requests = 0;
    final client = MockClient((request) async {
      requests++;
      expect(request.method, 'POST');
      expect(
        request.url.path,
        '/api/resource/loyalty_redemption/method/get_balance',
      );
      expect(request.headers['authorization'], 'Bearer test-token');
      expect(jsonDecode(request.body), {'bcid': 'BGR00039'});
      return _response(balanceResponse);
    });
    addTearDown(client.close);
    final repository = EkapoinRepositoryImpl(LoyaltyService(client: client));

    final first = repository.getBalance(branch);
    final second = repository.getBalance(branch);
    expect((await first).availablePoint, 5000);
    expect((await second).availablePoint, 5000);
    expect(requests, 1);
    await repository.getBalance(branch, forceRefresh: true);
    expect(requests, 2);

    await expectLater(repository.getBalance(group), throwsFormatException);
    expect(requests, 2);
  });

  test('loads earnings and approved redemptions for the same branch', () async {
    final paths = <String>{};
    final client = MockClient((request) async {
      final path = request.url.pathSegments.last;
      paths.add(path);
      expect(jsonDecode(request.body)['bcid'], 'BGR00039');
      return switch (path) {
        'get_balance' => _response(balanceResponse),
        'get_customer_point_detail' => _response({
          'period_name': 'LOYALTY-2026',
          'total_point': 8000,
          'rows': [
            {
              'category': 'Penjualan Kain',
              'purchase_amount': 80000000,
              'awarded_point': 8000,
            },
          ],
        }),
        'get_history' => _response({
          'rows': [
            {
              'id': '1',
              'status': 'APPROVED',
              'point_used': 2000,
              'reward_name': 'Hadiah',
              'completed_at': '2026-02-01',
            },
            {'id': '2', 'status': 'PENDING', 'point_used': 1000},
          ],
        }),
        _ => throw StateError('Endpoint tidak terduga: $path'),
      };
    });
    addTearDown(client.close);
    final repository = EkapoinRepositoryImpl(LoyaltyService(client: client));

    final snapshot = await repository.getSnapshot(branch);
    expect(paths, {'get_balance', 'get_customer_point_detail', 'get_history'});
    expect(snapshot.balance.availablePoint, 5000);
    expect(snapshot.ledger.earnedPoint, 8000);
    expect(snapshot.categoryPoints, {'Kain': 8000});
    expect(snapshot.activities.map((activity) => activity.type), [
      LoyaltyPointActivityType.used,
      LoyaltyPointActivityType.earned,
    ]);
  });

  test('retries an invalid balance response and accepts a real zero', () async {
    var requests = 0;
    final client = MockClient((_) async {
      requests++;
      return requests == 1 ? _response({}) : _response({'available_point': 0});
    });
    addTearDown(client.close);
    final repository = EkapoinRepositoryImpl(LoyaltyService(client: client));

    await expectLater(repository.getBalance(branch), throwsFormatException);
    expect((await repository.getBalance(branch)).availablePoint, 0);
    expect(requests, 2);
  });
}

http.Response _response(Map<String, dynamic> data) =>
    http.Response(jsonEncode({'status': 'success', 'data': data}), 200);
