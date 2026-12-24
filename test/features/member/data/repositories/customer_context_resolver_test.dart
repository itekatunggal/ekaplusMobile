import 'dart:convert';

import 'package:ekaplus_ekatunggal/features/member/data/repositories/customer_context_repository_impl.dart';
import 'package:ekaplus_ekatunggal/features/member/data/repositories/customer_context_resolver.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final branch = {
    'level': 'bcid',
    'id': 39,
    'code': 'BGR00039',
    'name': 'ANUGERAH KARYA ASLINDO PT - BOGOR',
    'children': [],
  };
  final company = {
    'level': 'gcid',
    'id': 39,
    'code': 'GC000039',
    'name': 'ANUGERAH KARYA ASLINDO PT',
    'children': [branch],
  };
  final group = {
    'level': 'gpid',
    'id': 36,
    'code': 'GP00036',
    'name': 'ANUGERAH KARYA ASLINDO GROUP',
    'children': [company],
  };

  test('loads the signed-in user tree from the API', () async {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
    final client = MockClient((request) async {
      expect(request.method, 'POST');
      expect(
        request.url.path,
        '/api/resource/member_of/method/memberofusertreeme',
      );
      expect(request.headers['authorization'], 'Bearer test-token');
      expect(jsonDecode(request.body), isEmpty);

      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            'uid': 21,
            'highest_level': 'gpid',
            'items': [group],
          },
        }),
        200,
      );
    });
    addTearDown(client.close);

    final result = await CustomerContextRepositoryImpl(client: client).load();
    expect(result.contexts.map((item) => item.identity), [
      'gpid:36',
      'gcid:39',
      'bcid:39',
    ]);
    final groupContext = result.contexts.first;
    expect(groupContext.companyCount, 1);
    expect(groupContext.branchCount, 1);
    expect(groupContext.descendantBcids, {39});
    final branchContext = result.contexts.last;
    expect(branchContext.branchCustomerCode, 'BGR00039');
    expect(branchContext.displayName, branch['name']);
    expect(branchContext.parentGpid, 36);
    expect(branchContext.parentGcid, 39);
  });

  test('GC roots include their branches without a GP context', () {
    final result = CustomerContextResolver.resolve([company]);
    expect(result.map((item) => item.identity), ['gcid:39', 'bcid:39']);
    expect(result.first.descendantBcids, {39});
    expect(result.last.parentGpid, isNull);
  });

  test('BC roots include only those branches', () {
    final result = CustomerContextResolver.resolve([branch, branch]);
    expect(result.single.identity, 'bcid:39');
    expect(result.single.descendantBcids, {39});
    expect(result.single.parentGcid, isNull);
  });

  test('an empty tree yields an empty company picker', () {
    expect(CustomerContextResolver.resolve([]), isEmpty);
  });
}
