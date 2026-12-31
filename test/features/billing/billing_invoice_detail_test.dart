import 'dart:convert';
import 'dart:io';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice_detail.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/services/billing_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final data =
      jsonDecode(
            File('test/features/billing/invoice_00044.json').readAsStringSync(),
          )['data']
          as Map<String, dynamic>;
  final related = jsonDecode(
    File(
      'test/features/salesOrder/erp_related_documents_fixture.json',
    ).readAsStringSync(),
  );
  BillingInvoice row(int branch) => BillingInvoice.fromJson({
    ...data,
    'branch_id': branch,
    'branch_code': 'PKN',
    'transaction_no': 'display-PKN',
  });
  BillingInvoiceDetail parse([Map<String, dynamic> changes = const {}]) =>
      BillingInvoiceDetail.fromErp(
        {...data, ...changes},
        row(59),
        city: 'Pekanbaru',
      );

  test('00044 maps invoice, item and payment term', () {
    final detail = parse();
    expect(detail.branchCity, 'Pekanbaru');
    expect(detail.source.branchCode, 'PKN');
    expect(detail.statusLabel, 'Belum lunas');
    expect(detail.subtotal, 11610000);
    expect(detail.remainingRatio, 1);
    expect(detail.taxAmount, 0);
    expect(detail.discountAmount, 0);
    expect(detail.items.single.rate, 38700);
    expect(detail.items.single.dnDetail, 'an0564na1i');
    expect(detail.schedule.single.amount, 11610000);
    expect(detail.schedule.single.outstanding, 11610000);
    expect(detail.schedule.single.portion, 100);
    expect(detail.paymentTerm, '90 Hari');
    expect(detail.dueDate, DateTime(2027, 3, 30));
  });

  test('00043-1 keeps both rows with same code and two orders', () {
    final detail = BillingInvoiceDetail.fromErp(
      related['invoice']['data'],
      row(59),
    );
    expect(detail.items, hasLength(2));
    expect(detail.orders, hasLength(2));
    expect(detail.deliveries, hasLength(1));
    expect(detail.grandTotal, 18737250);
    expect(detail.outstandingAmount, 18737250);
    expect(detail.schedule, isEmpty);
  });

  group('synthetic ERP cases', () {
    test('calendar, status precedence and obligation', () {
      final today = DateTime(2027, 3, 30, 23);
      expect(parse().daysUntilDue(today), 0);
      expect(
        parse({'status': 'Overdue'}).daysUntilDue(DateTime(2027, 4, 1)),
        -2,
      );
      expect(parse({'due_date': null}).daysUntilDue(today), isNull);
      expect(parse({'status': 'Paid', 'outstanding_amount': 0}).isPaid, isTrue);
      expect(parse({'status': 'unknown'}).isPaid, isFalse);
      for (final (change, label) in [
        ({'docstatus': 0}, 'Draft'),
        ({'docstatus': 2}, 'Dibatalkan'),
        ({'is_return': 1}, 'Retur'),
      ]) {
        final detail = parse({...change, 'status': 'Paid'});
        expect(detail.statusLabel, label);
        expect(detail.remainingRatio, isNull);
        expect(detail.daysUntilDue(today), isNull);
      }
      for (final change in [
        {'grand_total': 0},
        {'grand_total': -100},
        {'outstanding_amount': -1},
        {'party_account_currency': 'USD'},
        {'currency': 'EUR'},
      ]) {
        expect(parse(change).remainingRatio, isNull);
      }
      final values = {
        'grand_total': 99.6,
        'rounded_total': 100,
        'outstanding_amount': 50.0,
        'status': 'Partially Paid',
      };
      expect(parse(values).remainingRatio, 0.5);
      expect(parse(values).statusLabel, 'Dibayar sebagian');
      expect(parse({...values, 'disable_rounded_total': 1}).obligation, 99.6);
    });
    test(
      'multi UOM, duplicate links, multi term, optional values and stock',
      () {
        final item = data['items'][0] as Map<String, dynamic>;
        final detail = parse({
          'items': [
            {...item, 'idx': 2, 'name': 'second', 'uom': 'BOX'},
            item,
          ],
          'payment_schedule': [
            {'idx': 2, 'payment_amount': 10.5},
            {
              'idx': 1,
              'payment_amount': 20,
              'description': '',
              'payment_term': 'First',
            },
          ],
        });
        expect(detail.orders, hasLength(1));
        expect(detail.deliveries, hasLength(1));
        expect(detail.items.map((e) => e.uom), ['LBR', 'BOX']);
        expect(detail.schedule.first.description, 'First');
        expect(detail.schedule.last.outstanding, isNull);
        expect(detail.outstandingAmount, 11610000);
        expect(
          parse({
            'update_stock': 1,
            'items': [
              {...item, 'delivery_note': ' '},
            ],
          }).deliveries,
          isEmpty,
        );
        for (final field in ['grand_total', 'outstanding_amount', 'items']) {
          expect(() => parse({field: null}), throwsFormatException);
        }
      },
    );
    test(
      'branch, encoded name, scope, malformed data and customer mismatch',
      () async {
        FlutterSecureStorage.setMockInitialValues({'auth_token': 'test'});
        var active = true;
        var response = http.Response('', 403);
        final paths = <Uri>[];
        final service = BillingService(
          transactions: CustomerTransactions(
            client: MockClient((request) async {
              final path = request.url.pathSegments;
              if (path[2] == 'branch') {
                final id = int.parse(path.last);
                return http.Response(
                  jsonEncode({
                    'status': 'success',
                    'data': {
                      'id': id,
                      'url': 'https://branch$id.example.com',
                      'token': 'test',
                    },
                  }),
                  200,
                );
              }
              paths.add(request.url);
              return response;
            }),
          ),
        );
        const name = 'INV/A #1';
        Future<BillingInvoiceDetail> load(int branch) =>
            service.loadDetail(row(branch), name, () => active);
        for (final code in [401, 403, 404]) {
          response = http.Response('', code);
          await expectLater(
            load(59),
            throwsA(
              isA<SalesOrderApiException>().having(
                (e) => e.statusCode,
                'code',
                code,
              ),
            ),
          );
        }
        response = http.Response('{', 200);
        await expectLater(load(59), throwsFormatException);
        response = http.Response(
          jsonEncode({
            'data': {...data, 'name': name, 'customer': 'other'},
          }),
          200,
        );
        await expectLater(load(59), throwsA(isA<SalesOrderApiException>()));
        response = http.Response(
          jsonEncode({
            'data': {...data, 'name': name},
          }),
          200,
        );
        expect((await load(60)).source.branchId, 60);
        expect(paths.first.host, 'branch59.example.com');
        expect(paths.last.host, 'branch60.example.com');
        expect(paths.last.pathSegments.last, name);
        active = false;
        await expectLater(load(59), throwsStateError);
      },
    );
  });
}
