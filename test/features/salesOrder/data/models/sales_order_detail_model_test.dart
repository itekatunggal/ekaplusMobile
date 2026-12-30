import 'dart:convert';
import 'dart:io';

import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_detail_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Map<String, dynamic> erpOrder;
  setUp(() {
    final payload = File(
      'test/features/salesOrder/erp_sales_order_fixture.json',
    ).readAsStringSync();
    erpOrder = jsonDecode(payload)['data'] as Map<String, dynamic>;
  });

  test('parses the ERP response with missing optional fields', () {
    final detail = SalesOrderDetail.fromErpJson(erpOrder);
    final item = detail.items.single;
    expect(detail.docStatus, 1);
    expect(detail.paymentTermsTemplate, '90 Hari');
    expect(detail.perDelivered, 100);
    expect(detail.perBilled, 100);
    expect(detail.grandTotal, 5966250);
    expect(detail.customerPoNo, '-');
    expect(detail.customerPoDate, '-');
    expect(detail.shippingAddress, '-');
    expect(detail.customerAddress, 'Jl. Contoh, Pekanbaru');
    expect(detail.addressDisplay, 'Jl. Contoh\nPekanbaru');
    expect(item.idx, 1);
    expect(item.rowId, '02tpedpjlm');
    expect(item.itemCode, '0060100900044');
    expect(item.itemName, 'HDP CT 7 MM HITAM 1.85X2.05 M');
    expect(item.qty, 150);
    expect(item.uom, 'LBR');
    expect(item.rate, 39775);
    expect(item.amount, 5966250);
    expect(item.deliveredQty, 150);
    expect(item.returnedQty, 0);
    expect(item.billedAmount, 5966250);
    expect(item.remainingQty, 0);
    expect(item.pendingDeliveryQty, 0);
    expect(item.toMap(), isNot(contains('image')));
    expect(detail.itemSummary.totalRows, 1);
    expect(detail.itemSummary.pendingRows, 0);
    expect(detail.deliveryNotes, isEmpty);
    expect(detail.salesInvoices, isEmpty);
  });

  test('derives quantities per row and stops pending for inactive orders', () {
    final original = (erpOrder['items'] as List).single as Map<String, dynamic>;
    final response = {
      ...erpOrder,
      'status': 'To Deliver',
      'items': [
        {...original, 'qty': 4.5, 'delivered_qty': 1, 'returned_qty': 1},
        {...original, 'name': 'second-row', 'qty': 3, 'delivered_qty': 3.25},
        {
          ...original,
          'name': 'third-row',
          'qty': 5,
          'delivered_qty': 0,
          'delivery_date': null,
        },
      ],
    };
    final today = DateTime(2027, 2, 8);
    final active = SalesOrderDetail.fromErpJson(response, now: today);
    expect(active.items.first.remainingQty, 3.5);
    expect(active.items.first.pendingDeliveryQty, 3.5);
    expect(active.items.first.isOverdue, isTrue);
    expect(active.items.first.overdueDays, 2);
    expect(active.items[1].overDeliveredQty, .25);
    expect(active.items.last.isOverdue, isTrue);
    expect(active.items.last.deliveryDate, '2027-02-06');
    expect(active.itemSummary.totalRows, 3);
    expect(active.itemSummary.pendingRows, 2);
    expect(active.itemSummary.overdueRows, 2);
    final noTarget = SalesOrderDetail.fromErpJson({
      ...response,
      'delivery_date': null,
    }, now: today);
    expect(noTarget.items.last.isOverdue, isFalse);
    for (final status in [
      'Closed',
      'Cancelled',
      'Completed',
      'On Hold',
      'Draft',
    ]) {
      final inactive = SalesOrderDetail.fromErpJson({
        ...response,
        'status': status,
      }, now: today);
      expect(inactive.items.first.remainingQty, 3.5);
      expect(inactive.items.first.pendingDeliveryQty, 0);
      expect(inactive.items.first.isOverdue, isFalse);
      expect(inactive.itemSummary.pendingRows, 0);
    }
  });

  test('distinguishes an empty item array from an invalid payload', () {
    expect(
      SalesOrderDetail.fromErpJson({...erpOrder, 'items': []}).items,
      isEmpty,
    );
    final row = (erpOrder['items'] as List).single as Map<String, dynamic>;
    for (final badItems in [
      null,
      {},
      [null],
      [row, row],
      [
        {...row, 'qty': 'invalid'},
      ],
    ]) {
      expect(
        () => SalesOrderDetail.fromErpJson({...erpOrder, 'items': badItems}),
        throwsFormatException,
      );
    }
  });

  test('maps only customer-facing sales order fields', () {
    final detail = SalesOrderDetail.fromJson({
      'name': 'SO-001',
      'customer': 'CUST-01',
      'customer_name': 'Customer Aman',
      'group_parent_name': 'Group Aman',
      'company_name': 'Perusahaan Aman',
      'branch': 'BOGOR',
      'customer_address': '<b>Jl. Customer 1</b><br>Kota Bogor',
      'customer_address_display': 'Jl. Customer 2',
      'customer_contact_name': 'Budi Customer',
      'customer_contact_phone': '08123456789',
      'sales_person_name': 'Sinta Sales',
      'transaction_date': '2026-09-17',
      'delivery_date': '2026-09-22',
      'status': 'Completed',
      'delivery_status': 'Fully Delivered',
      'billing_status': 'Fully Billed',
      'per_delivered': 125,
      'per_billed': -10,
      'grand_total': 135000000,
      'currency': 'IDR',
      'payment_term': 30,
      'payment_terms_template': '90 Hari',
      'opsi_pengiriman': 'Alamat Default',
      'lokasi': 'Kirim ke Kantor',
      'shipping_address_display': 'Jl. Aman 1',
      'sales': 'Internal Sales',
      'koordinator': 'Internal Coordinator',
      'catatan': 'Catatan internal',
      'company': 'Internal Company',
      'items': [
        {
          'item_code': 'ITEM-01',
          'item_name': 'Produk Customer',
          'qty': 4,
          'uom': 'KG',
          'rate': 33750,
          'amount': 135000,
          'warehouse': 'Internal Warehouse',
          'valuation_rate': 100,
        },
      ],
      'delivery_notes': [
        {
          'document': 'DN-001',
          'recipient_name': 'Customer Aman',
          'driver_private_note': 'Jangan bocor',
          'items': [
            {
              'item_code': 'ITEM-01',
              'item_name': 'Produk Customer',
              'qty': 4,
              'uom': 'KG',
              'warehouse': 'Internal Warehouse',
            },
          ],
        },
      ],
    });

    final map = detail.toDetailMap();

    expect(detail.perDelivered, 100);
    expect(detail.perBilled, 0);
    expect(detail.paymentTermsTemplate, '90 Hari');
    expect(map['shippingAddress'], 'Jl. Customer 1\nKota Bogor');
    expect(map['paymentTermsTemplate'], '90 Hari');
    expect(map, isNot(contains('customerAddress')));
    expect(map, isNot(contains('customerContactName')));
    expect(map, isNot(contains('groupParentName')));
    expect(map, isNot(contains('sales')));
    expect(map, isNot(contains('koordinator')));
    expect(map, isNot(contains('catatan')));
    expect(map, isNot(contains('company')));
    expect(map['items'].first, isNot(contains('warehouse')));
    expect(map['items'].first, isNot(contains('valuationRate')));
    expect(map['deliveryNotes'].first['recipientName'], 'Customer Aman');
    expect(map['deliveryNotes'].first, isNot(contains('driver_private_note')));
    expect(
      map['deliveryNotes'].first['items'].first,
      isNot(contains('warehouse')),
    );
  });

  test(
    'leaves shipping address unavailable when customer_address is blank',
    () {
      for (final address in [null, '', '<p>&nbsp;</p>']) {
        final detail = SalesOrderDetail.fromJson({
          'customer_address': address,
          'address_display': 'Alamat lain',
          'shipping_address_display': 'Alamat lama',
        });

        expect(detail.shippingAddress, '-');
      }
    },
  );
}
