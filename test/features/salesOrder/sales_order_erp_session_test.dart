import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_erp_document.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_erp_session.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const orderName = 'SO-2026-12-0141PKN';
  const rowId = '02tpedpjlm';
  const customer = 'ANUGERAH KARYA ASLINDO PT';
  const delivery = SalesOrderDocumentKind.deliveryNote;
  const invoice = SalesOrderDocumentKind.invoice;
  late Map<String, dynamic> deliveryData;
  late Map<String, dynamic> invoiceData;
  late SalesOrder order;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'session-test'});
    final fixture = jsonDecode(
      File(
        'test/features/salesOrder/erp_related_documents_fixture.json',
      ).readAsStringSync(),
    );
    deliveryData = fixture['deliveryNote']['data'] as Map<String, dynamic>;
    invoiceData = fixture['invoice']['data'] as Map<String, dynamic>;
    order = SalesOrder.fromJson({
      'name': orderName,
      'customer': customer,
      'branch_id': 59,
    });
  });

  test(
    'scopes combined documents and keeps history links, units and returns',
    () {
      final deliveryRows = deliveryData['items'] as List;
      final matched = deliveryRows.last as Map<String, dynamic>;
      final scopedDelivery = erpDocumentDetail(delivery, {
        ...deliveryData,
        'items': [
          ...deliveryRows,
          {
            ...matched,
            'name': 'missing-link',
            'qty': 1.25,
            'uom': 'BOX',
            'so_detail': null,
          },
          {
            ...matched,
            'name': 'other-row',
            'qty': 2,
            'uom': 'BOX',
            'so_detail': 'second-so-row',
          },
        ],
      }, orderName);
      expect(scopedDelivery['quantitiesByUom'], {'LBR': 150.0, 'BOX': 3.25});
      expect(scopedDelivery['items'], hasLength(3));
      final history = erpItemHistory(scopedDelivery, orderName, rowId).single;
      expect(history.qty, 150);
      expect(
        erpItemHistory(scopedDelivery, orderName, 'second-so-row').single.qty,
        2,
      );

      final scopedInvoice = erpDocumentDetail(invoice, invoiceData, orderName);
      final billed = erpItemHistory(scopedInvoice, orderName, rowId).single;
      expect(scopedInvoice['orderSubtotal'], 5966250);
      expect(scopedInvoice['grandTotal'], 18737250);
      expect(scopedInvoice['outstandingAmount'], 18737250);
      expect(billed.deliveryNote, 'BBK-2026-12-ET-00043-1');
      expect(billed.deliveryNoteItem, '2u8mc3na2e');
      expect(billed.qty, 150);

      final invoiceRow =
          (invoiceData['items'] as List).last as Map<String, dynamic>;
      final returnDoc = erpDocumentDetail(invoice, {
        ...invoiceData,
        'name': 'SI-RETUR',
        'is_return': 1,
        'update_stock': 1,
        'return_against': invoiceData['name'],
        'items': [
          {
            ...invoiceRow,
            'qty': -1.25,
            'amount': -1200,
            'delivery_note': null,
            'dn_detail': null,
          },
        ],
      }, orderName);
      final returned = erpItemHistory(returnDoc, orderName, rowId).single;
      expect(returnDoc['orderSubtotal'], -1200);
      expect(returnDoc['returnAgainst'], invoiceData['name']);
      expect(returned.qty, -1.25);
      expect(returned.isReturn, isTrue);
      expect(returned.updateStock, isTrue);
      expect(returned.deliveryNote, isNull);
      final returnDelivery = erpDocumentDetail(delivery, {
        ...deliveryData,
        'is_return': 1,
        'return_against': deliveryData['name'],
        'items': [
          {...matched, 'qty': -0.375},
        ],
      }, orderName);
      expect(
        erpItemHistory(returnDelivery, orderName, rowId).single.qty,
        -0.375,
      );
      expect(
        () => erpDocumentDetail(invoice, {
          ...invoiceData,
          'items': {},
        }, orderName),
        throwsFormatException,
      );
    },
  );

  test(
    'uses raw-page offsets, deduplicates and rejects a repeated page',
    () async {
      final offsets = <String>[];
      var repeat = false;
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/branch/59')) return _branchResponse();
        final query = request.url.queryParameters;
        final offset = query['limit_start']!;
        offsets.add(offset);
        expect(query['fields'], jsonEncode(delivery.fields));
        expect(query['order_by'], delivery.orderBy);
        expect(query['limit_page_length'], '100');
        final header = {...deliveryData}..remove('items');
        if (offset == '0' || repeat) {
          return _json({
            'data': [
              for (var i = 0; i < 100; i++) {...header, 'name': 'DN-$i'},
            ],
          });
        }
        return _json({
          'data': [
            {...header, 'name': 'DN-99'},
            {...header, 'name': 'DN-100'},
          ],
        });
      });
      addTearDown(client.close);
      final session = SalesOrderErpSession(
        order: order,
        isCurrent: () => true,
        client: client,
      );
      final rows = await session.list(delivery);
      expect(rows, hasLength(101));
      expect(offsets, ['0', '100']);
      session.invalidate(delivery);
      repeat = true;
      await expectLater(session.list(delivery), throwsFormatException);
      expect(offsets, ['0', '100', '0', '100']);
    },
  );

  test(
    'keeps document kinds independent and discards stale requests',
    () async {
      final started = Completer<void>();
      final response = Completer<http.Response>();
      var current = true;
      final client = MockClient((request) async {
        if (request.url.path.endsWith('/branch/59')) return _branchResponse();
        if (request.url.pathSegments.last == 'Delivery Note') {
          started.complete();
          return response.future;
        }
        return _json({'data': {}});
      });
      addTearDown(client.close);
      final session = SalesOrderErpSession(
        order: order,
        isCurrent: () => current,
        client: client,
      );
      final pending = session.list(delivery);
      final stale = expectLater(pending, throwsStateError);
      await started.future;
      await expectLater(session.list(invoice), throwsFormatException);
      current = false;
      session.close();
      response.complete(
        _json({
          'data': [deliveryData],
        }),
      );
      await stale;
      await expectLater(session.list(delivery), throwsStateError);
    },
  );
}

http.Response _branchResponse() => _json({
  'status': 'success',
  'data': {'id': 59, 'url': 'https://erp.example.com', 'token': 'erp-test'},
});

http.Response _json(Object payload) => http.Response(jsonEncode(payload), 200);
