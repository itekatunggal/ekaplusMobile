import 'dart:convert';
import 'package:ekaplus_ekatunggal/features/billing/data/services/billing_service.dart';
import 'package:ekaplus_ekatunggal/features/member/data/repositories/customer_context_resolver.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final scope = CustomerContextResolver.resolve([
    {'level': 'nbid', 'id': 1, 'name': 'Test', 'children': []},
  ]).single;
  setUp(
    () =>
        FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'}),
  );

  test('status pesanan menggantikan or_filters dan mempertahankan cabang', () {
    for (final status in CustomerTransactionType.salesOrder.statuses) {
      final query = CustomerTransactions.body(scope, DateTime(2026, 12, 31), {
        56,
        59,
      }, orderStatus: status);
      expect(query['filters'], {
        'branch': [56, 59],
      });
      expect(query['erp_query'], {
        'filters': [
          ['status', '=', status],
        ],
      });
    }
  });

  test(
    'scope aktif, semua cabang, dan tanggal inklusif termasuk tahun kabisat',
    () {
      for (final type in CustomerScopeType.values) {
        final customer = CustomerContext(
          refType: type,
          refId: 89,
          displayName: 'Test',
          descendantBcids: {},
        );
        final query = CustomerTransactions.body(
          customer,
          DateTime(2026, 12, 28),
          {},
        );
        expect(query['level'], type.name);
        expect(query['id'], 89);
        expect(query.containsKey('filters'), isFalse);
        expect(query.containsKey('limit'), isFalse);
        expect(query['page'], 1);
        expect(query['transaction_type'], 'sales_order');
        expect(query['order_by'], 'transaction_date desc');
        expect(query['erp_query']['or_filters'], [
          ['transaction_date', '>=', '2026-09-28'],
          [
            'status',
            'in',
            [
              'To Deliver and Bill',
              'To Deliver',
              'To Bill',
              'Closed',
              'Completed',
            ],
          ],
        ]);
      }
      for (final year in [2024, 2026]) {
        final query = CustomerTransactions.body(scope, DateTime(year, 5, 31), {
          56,
        });
        expect(
          query['erp_query']['or_filters'][0][2],
          year == 2024 ? '2024-02-29' : '2026-02-28',
        );
        expect(query['filters'], {
          'branch': [56],
        });
      }
    },
  );

  test(
    'pagination mempertahankan filter, total API, urutan dan nomor lintas cabang',
    () async {
      final calls = <Map>[];
      final service = CustomerTransactions(
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer test-token');
          expect(request.method, 'POST');
          expect(
            request.url.path,
            endsWith('/get_customer_transactions_by_scope'),
          );
          final body = jsonDecode(request.body);
          calls.add(body);
          final page = body['page'];
          final row = {
            'name': 'SO-1',
            'branch_id': 59,
            'transaction_no': 'SO-1-PKN',
            'city': 'Pekanbaru',
            'bcid': 'PKN00003',
            'customer': 'PT ABC',
            'grand_total': 9000000.0,
            'per_delivered': 98.926895,
            'status': 'To Deliver and Bill',
            'transaction_date': '2026-12-28',
          };
          return http.Response(
            jsonEncode({
              'status': 'success',
              'data': {
                'level': 'nbid',
                'id': page == 1 ? '1' : 1,
                'transaction_type': 'sales_order',
                'grand_total': 1386227450,
                'branches': [
                  {'branch_id': 56, 'city': 'Bogor'},
                  {'branch_id': 59, 'city': 'Pekanbaru'},
                ],
                'pagination': {
                  'page': page,
                  'has_next': page == 1,
                  'total_pages': 2,
                },
                'is_partial': page == 2,
                'transactions': [
                  row,
                  if (page == 2)
                    {
                      ...row,
                      'branch_id': 56,
                      'city': 'Bogor',
                      'transaction_no': 'SO-1-BGR',
                    },
                ],
              },
            }),
            200,
          );
        }),
      );
      final result = await service.loadOverview(scope, branches: {56, 59});
      expect(calls.first['filters'], {
        'branch': [56, 59],
      });
      expect(calls.last, {...calls.first, 'page': 2});
      expect(result.grandTotal, 1386227450);
      expect(result.partial, isTrue);
      expect(result.branches, {56: 'Bogor', 59: 'Pekanbaru'});
      expect(result.orders.map((order) => order.branch), [
        'Pekanbaru',
        'Bogor',
      ]);
      final detail = result.orders.first.toDetailMap();
      expect(detail['bcid'], 'PKN00003');
      expect(detail['customerName'], 'PT ABC');
      expect(detail['summaryOnly'], true);
      expect(detail['perDelivered'], 98.926895);
    },
  );

  test(
    'tagihan memakai posting date dan mengambil total jatuh tempo dari API',
    () async {
      final query = CustomerTransactions.body(scope, DateTime(2026, 12, 28), {
        56,
        59,
      }, type: CustomerTransactionType.salesInvoice);
      expect(query['erp_query']['or_filters'], [
        ['posting_date', '>=', '2026-09-28'],
        [
          'status',
          'in',
          [
            'Overdue',
            'Paid',
            'Unpaid',
            'Partly Paid',
            'Return',
            'Credit Note Issued',
          ],
        ],
      ]);
      expect(query['order_by'], 'posting_date desc');

      final calls = <Map<String, dynamic>>[];
      final service = BillingService(
        transactions: CustomerTransactions(
          client: MockClient((request) async {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            calls.add(body);
            final page = body['page'];
            return http.Response(
              jsonEncode({
                'status': 'success',
                'data': {
                  'level': 'nbid',
                  'id': '1',
                  'transaction_type': 'sales_invoice',
                  'total_overdue': page == 1 ? 12500 : 9000,
                  'total_upcoming_overdue': page == 1 ? '3400.75' : '1000',
                  'branches': [
                    {'branch_id': 56, 'city': 'Bogor'},
                    {'branch_id': 59, 'city': 'Pekanbaru'},
                  ],
                  'pagination': {
                    'page': page,
                    'has_next': page == 1,
                    'total_pages': 2,
                  },
                  'transactions': [
                    {
                      'name': 'INV-1',
                      'transaction_no': 'INV-1-$page',
                      'branch_id': page == 1 ? 59 : 56,
                      'city': page == 1 ? 'Pekanbaru' : 'Bogor',
                      'customer': 'PT Contoh',
                      'posting_date': '2026-12-0${3 - (page as int)}',
                      'due_date': '2026-12-31',
                      'status': page == 1 ? 'Unpaid' : 'Paid',
                      'grand_total': 10000,
                      'outstanding_amount': page == 1 ? 5000 : 0,
                    },
                  ],
                },
              }),
              200,
            );
          }),
        ),
      );
      final result = await service.loadOverview(scope, branches: {56, 59});
      expect(result.totalOverdue, 12500);
      expect(result.totalUpcomingOverdue, 3400.75);
      expect(calls.first['transaction_type'], 'sales_invoice');
      expect(calls.first['filters'], {
        'branch': [56, 59],
      });
      expect(calls.last, {...calls.first, 'page': 2});
      expect(result.branches, {56: 'Bogor', 59: 'Pekanbaru'});
      expect(result.invoices.map((invoice) => invoice.branchId), [59, 56]);
      expect(result.invoices.first.statusLabel, 'Belum Bayar');
      expect(result.invoices.first.companyName, 'PT Contoh');
      expect(result.invoices.first.outstandingAmount, 5000);
      expect(result.invoices.last.isPaid, isTrue);

      final firstPage = await service.loadPage(
        scope,
        today: DateTime(2026, 12, 28),
        page: 1,
        branches: {56, 59},
      );
      expect(firstPage.totalOverdue, 12500);
      expect(firstPage.totalUpcomingOverdue, 3400.75);
      expect(firstPage.hasNext, isTrue);
    },
  );

  test('respons gagal atau rusak tidak dianggap daftar kosong', () async {
    for (final body in [
      '{"status":"error"}',
      '{"status":"success","data":{}}',
    ]) {
      final service = CustomerTransactions(
        client: MockClient((_) async => http.Response(body, 200)),
      );
      await expectLater(service.loadOverview(scope), throwsFormatException);
    }
  });
}
