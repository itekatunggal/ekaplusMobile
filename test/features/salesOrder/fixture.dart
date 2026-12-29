import 'dart:convert';
import 'dart:io';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const fixtureScope = CustomerContext(
  refType: CustomerScopeType.gpid,
  refId: 1001,
  displayName: 'Test',
  descendantBcids: {},
);
CustomerTransactions fixtureService({
  List<Map>? calls,
  Future<void>? delayFirst,
  Map<int, String> branchLabels = const {},
}) {
  FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
  return CustomerTransactions(
    client: MockClient((request) async {
      final body = jsonDecode(request.body);
      calls?.add(body);
      if (calls?.length == 1) {
        await delayFirst;
      }
      final response = jsonDecode(
        File('data_dummy/sales_order.json').readAsStringSync(),
      );
      final orders = response['data']['orders'] as List;
      if (body['level'] == 'gcid') {
        orders.removeWhere((row) => row['company_id'] != body['id']);
      }
      for (final row in orders) {
        row['branch_id'] = row['bcid'] + 100;
        row['transaction_no'] = row['name'];
      }
      if (body['filters'] != null) {
        orders.removeWhere(
          (row) => !body['filters']['branch'].contains(row['branch_id']),
        );
      }
      return http.Response(
        jsonEncode({
          'status': 'success',
          'data': {
            ...body,
            'transactions': orders,
            'grand_total': orders.fold<num>(
              0,
              (sum, row) => sum + (row['grand_total'] as num),
            ),
            'branches': [
              for (final row in orders)
                {
                  'branch_id': row['branch_id'],
                  'city': branchLabels[row['branch_id']] ?? row['branch'],
                },
            ],
            'pagination': {'page': 1, 'has_next': false},
          },
        }),
        200,
      );
    }),
  );
}
