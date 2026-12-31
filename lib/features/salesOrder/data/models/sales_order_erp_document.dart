import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_detail_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_item_detail_model.dart';

enum SalesOrderDocumentKind {
  deliveryNote(
    'Delivery Note',
    'against_sales_order',
    'posting_date desc, posting_time desc, name asc',
  ),
  invoice('Sales Invoice', 'sales_order', 'posting_date desc, name asc');

  const SalesOrderDocumentKind(this.doctype, this.orderField, this.orderBy);
  final String doctype, orderField, orderBy;

  List<String> get fields => switch (this) {
    deliveryNote => const [
      'name',
      'docstatus',
      'customer',
      'customer_name',
      'posting_date',
      'posting_time',
      'status',
      'is_return',
      'return_against',
      'total_qty',
      'shipping_address',
      'customer_address',
      'address_display',
      'transporter_name',
      'driver_name',
      'vehicle_no',
      'lr_no',
      'lr_date',
    ],
    invoice => const [
      'name',
      'docstatus',
      'customer',
      'customer_name',
      'posting_date',
      'due_date',
      'status',
      'currency',
      'grand_total',
      'outstanding_amount',
      'is_return',
      'return_against',
      'update_stock',
      'payment_terms_template',
    ],
  };
}

Map<String, dynamic> erpDocumentHeader(
  SalesOrderDocumentKind kind,
  Map<String, dynamic> data,
) {
  final name = data['name'];
  if (name is! String || name.trim().isEmpty || data['docstatus'] != 1) {
    throw const FormatException('Identitas atau status dokumen tidak valid.');
  }
  return {
    'erpDocument': true,
    'document': name,
    'customerName': _text(data['customer_name']) ?? _text(data['customer']),
    'postingDate': _text(data['posting_date']),
    'postingTime': _text(data['posting_time']),
    'status': _text(data['status']),
    'isReturn': data['is_return'] == 1 || data['is_return'] == true,
    'returnAgainst': _text(data['return_against']),
    if (kind == SalesOrderDocumentKind.invoice) ...{
      'dueDate': _text(data['due_date']),
      'currency': _text(data['currency']) ?? 'IDR',
      'grandTotal': _number(data['grand_total']),
      'outstandingAmount': _number(data['outstanding_amount']),
      'paymentTermsTemplate': _text(data['payment_terms_template']),
      'updateStock': data['update_stock'] == 1 || data['update_stock'] == true,
    },
  };
}

Map<String, dynamic> erpDocumentDetail(
  SalesOrderDocumentKind kind,
  Map<String, dynamic> data,
  String? orderName,
) {
  final header = erpDocumentHeader(kind, data);
  final rawItems = data['items'];
  if (rawItems is! List) {
    throw const FormatException('Daftar barang dokumen tidak valid.');
  }
  final invoice = kind == SalesOrderDocumentKind.invoice;
  final items = <Map<String, dynamic>>[];
  final rowIds = <String>{};
  final quantities = <String, double>{};
  var subtotal = 0.0;
  for (final row in rawItems) {
    if (row is! Map<String, dynamic>) {
      throw const FormatException('Baris barang dokumen tidak valid.');
    }
    if (orderName != null && row[kind.orderField] != orderName) continue;
    final rowId = _text(row['name']);
    if (rowId == null || !rowIds.add(rowId)) {
      throw const FormatException('Identitas barang dokumen tidak valid.');
    }
    final uom = _text(row['uom']);
    if (uom == null) {
      throw const FormatException('Satuan barang dokumen tidak tersedia.');
    }
    final qty = _number(row['qty']);
    final amount = invoice ? _number(row['amount']) : 0.0;
    if (invoice) subtotal += amount;
    if (!invoice) {
      quantities.update(uom, (total) => total + qty, ifAbsent: () => qty);
    }
    items.add({
      'rowId': rowId,
      'idx': _optionalNumber(row['idx'])?.toInt(),
      'itemCode': _text(row['item_code']),
      'itemName': _text(row['item_name']),
      'description': sanitizeErpText(row['description']),
      'qty': qty,
      'uom': uom,
      'salesOrder': orderName ?? _text(row[kind.orderField]),
      'soDetail': _text(row['so_detail']),
      if (invoice) ...{
        'rate': _optionalNumber(row['rate']),
        'amount': amount,
        'netAmount': _optionalNumber(row['net_amount']),
        'deliveryNote': _text(row['delivery_note']),
        'deliveryNoteItem': _text(row['dn_detail']),
      } else ...{
        'orderedQty': _optionalNumber(row['qty_ordered']),
        'returnedQty': _optionalNumber(row['returned_qty']),
      },
    });
  }
  return {
    ...header,
    if (orderName == null) 'fullDelivery': true,
    'items': List<Map<String, dynamic>>.unmodifiable(items),
    'customerAddress': sanitizeErpText(
      data['address_display'] ?? data['customer_address'],
    ),
    if (invoice) ...{
      'orderSubtotal': subtotal,
      'invoiceTotal': _optionalNumber(data['total']),
      'netTotal': _optionalNumber(data['net_total']),
      'discountAmount': _optionalNumber(data['discount_amount']),
      'taxAmount': _optionalNumber(data['total_taxes_and_charges']),
      'roundedTotal': _optionalNumber(data['rounded_total']),
      'roundingAdjustment': _optionalNumber(data['rounding_adjustment']),
    } else ...{
      'quantitiesByUom': Map.unmodifiable(quantities),
      'destination': sanitizeErpText(data['shipping_address']),
      'courier': _text(data['transporter_name']),
      'driverName': _text(data['driver_name']),
      'vehicleNumber': _text(data['vehicle_no']),
      'lrNumber': _text(data['lr_no']),
      'lrDate': _text(data['lr_date']),
    },
  };
}

Iterable<SalesOrderItemHistory> erpItemHistory(
  Map<String, dynamic> document,
  String orderName,
  String rowId,
) sync* {
  final items = document['items'] as List<Map<String, dynamic>>;
  for (final row in items) {
    if (row['salesOrder'] != orderName || row['soDetail'] != rowId) continue;
    yield SalesOrderItemHistory(
      document: document['document'] as String,
      postingDate: document['postingDate'] as String? ?? '-',
      status: document['status'] as String? ?? '-',
      qty: row['qty'] as double,
      uom: row['uom'] as String,
      amount: row['amount'] as double? ?? 0,
      currency: document['currency'] as String? ?? 'IDR',
      isReturn: document['isReturn'] == true,
      updateStock: document['updateStock'] == true,
      deliveryNote: row['deliveryNote'] as String?,
      deliveryNoteItem: row['deliveryNoteItem'] as String?,
    );
  }
}

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;

double _number(Object? value) {
  if (value is num && value.isFinite) return value.toDouble();
  throw const FormatException('Nilai numerik dokumen tidak valid.');
}

double? _optionalNumber(Object? value) => value == null ? null : _number(value);
