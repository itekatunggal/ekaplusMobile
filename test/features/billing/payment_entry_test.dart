import 'dart:convert';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice_detail.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/services/billing_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'payment_fixture.dart';

void main() {
  final invoice = BillingInvoiceDetail.fromErp(
    document,
    BillingInvoice.fromJson(document),
  );
  BillingPaymentEntry parse(Map<String, dynamic> overrides) =>
      BillingPaymentEntry.fromErp({...payment, ...overrides}, pr, invoice);
  setUp(
    () => FlutterSecureStorage.setMockInitialValues({'auth_token': 'test'}),
  );
  test('00035 uses only matching references, preserves Kontra', () {
    final entry = parse({});
    expect(entry.amount, 5750000);
    expect(entry.method, 'Kontra');
    expect(entry.postingDate, DateTime(2026, 12, 29));
    expect(entry.referenceNo, isNull);
    expect(
      parse({
        'references': [
          allocation,
          allocation,
          {...allocation, 'name': 'b', 'allocated_amount': 12.35},
          {...allocation, 'name': 'c', 'reference_doctype': 'Sales Order'},
        ],
      }).amount,
      5750012.35,
    );
  });
  test('invalid, unrelated and negative entries never count as receipts', () {
    for (final change in <Map<String, dynamic>>[
      {'docstatus': 0},
      {'docstatus': 2},
      {'status': 'Cancelled'},
      {'payment_type': 'Pay'},
      {'party_type': 'Supplier'},
      {'party': 'other'},
      {'company': 'other'},
      {'paid_from_account_currency': 'USD'},
      {'name': 'other'},
      {'references': null},
      {
        'references': [
          {...allocation, 'reference_doctype': 'Sales Order'},
          {...allocation, 'reference_name': 'other'},
        ],
      },
      for (final amount in [null, -50, '100'])
        {
          'references': [
            {...allocation, 'allocated_amount': amount},
          ],
        },
    ]) {
      expect(() => parse(change), throwsFormatException);
    }
  });
  test(
    'pagination, deduplication, branch, partial detail and partial list',
    () async {
      var failDetail = false;
      var failPage = false;
      final offsets = <int>[];
      final details = <String>[];
      final service = BillingService(
        transactions: CustomerTransactions(
          client: MockClient((request) async {
            final path = request.url.pathSegments;
            if (path[2] == 'branch') {
              expect(path.last, '59');
              return http.Response(
                '{"status":"success","data":{"id":59,"city":"Pekanbaru","url":"https://pkn.example.com","token":"test"}}',
                200,
              );
            }
            expect(request.url.host, 'pkn.example.com');
            expect(request.headers['Authorization'], 'token test');
            expect(path[2], 'Payment Entry');
            if (path.length == 3) {
              final query = request.url.queryParameters;
              expect(jsonDecode(query['filters']!), [
                [
                  'Payment Entry Reference',
                  'reference_doctype',
                  '=',
                  'Sales Invoice',
                ],
                ['Payment Entry Reference', 'reference_name', '=', invoiceName],
                ['docstatus', '=', 1],
                ['party_type', '=', 'Customer'],
                ['payment_type', '=', 'Receive'],
                ['party', '=', customer],
              ]);
              expect(query['fields'], '["name"]');
              expect(query['order_by'], 'posting_date desc, name desc');
              expect(query['limit_page_length'], '100');
              final offset = int.parse(query['limit_start']!);
              offsets.add(offset);
              if (failPage && offset > 0) return http.Response('', 503);
              return http.Response(
                jsonEncode({
                  'data': offset < 200
                      ? List.filled(100, {'name': pr})
                      : [
                          {'name': 'PR / 2'},
                        ],
                }),
                200,
              );
            }
            details.add(path.last);
            if (path.last != pr && failDetail) return http.Response('', 403);
            return http.Response(
              jsonEncode({
                'data': {
                  ...payment,
                  'name': path.last,
                  if (path.last != pr)
                    'references': [
                      {...allocation, 'allocated_amount': 100.5},
                    ],
                },
              }),
              200,
            );
          }),
        ),
      );
      Future<BillingPaymentHistory> load() =>
          service.loadPayments(invoice, () => true);
      final result = await load();
      expect(offsets, [0, 100, 200]);
      expect(details, [pr, 'PR / 2']);
      expect(result.total, 5750100.5);
      expect(result.entries, hasLength(2));
      expect(invoice.outstandingAmount, 1250000);
      failDetail = true;
      final partial = await load();
      expect(partial.total, isNull);
      expect(partial.entries.single.name, pr);
      failPage = true;
      expect((await load()).total, isNull);
      await expectLater(
        service.loadPayments(invoice, () => false),
        throwsStateError,
      );
    },
  );
}
