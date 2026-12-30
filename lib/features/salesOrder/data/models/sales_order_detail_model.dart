import 'dart:math' as math;

class SalesOrderDetailItem {
  const SalesOrderDetailItem({
    required this.rowId,
    required this.itemCode,
    required this.itemName,
    required this.description,
    required this.qty,
    required this.uom,
    required this.deliveryDate,
    required this.deliveredQty,
    required this.remainingQty,
    required this.pendingDeliveryQty,
    required this.overDeliveredQty,
    required this.isOverdue,
    required this.overdueDays,
    required this.rate,
    required this.amount,
    this.image,
    this.idx,
    this.returnedQty,
    this.billedAmount,
  });
  final String rowId, itemCode, itemName, description, uom, deliveryDate;
  final String? image;
  final int? idx;
  final double? returnedQty, billedAmount;
  final double qty,
      deliveredQty,
      remainingQty,
      pendingDeliveryQty,
      overDeliveredQty,
      rate,
      amount;
  final bool isOverdue;
  final int overdueDays;
  factory SalesOrderDetailItem.fromJson(Map<String, dynamic> json) =>
      SalesOrderDetailItem(
        rowId: _text(json['name']),
        itemCode: _text(json['item_code']),
        itemName: _text(json['item_name']),
        description: sanitizeErpText(json['description']),
        qty: _number(json['qty']),
        uom: _text(json['uom']),
        deliveryDate: _text(json['delivery_date']),
        deliveredQty: _number(json['delivered_qty']),
        remainingQty: _number(json['remaining_qty']),
        pendingDeliveryQty: _number(json['pending_delivery_qty']),
        overDeliveredQty: _number(json['over_delivered_qty']),
        isOverdue: _bool(json['is_overdue']),
        overdueDays: _number(json['overdue_days']).toInt(),
        rate: _number(json['rate']),
        amount: _number(json['amount']),
        image: _text(json['image'] ?? json['item_image']),
      );

  factory SalesOrderDetailItem.fromErpJson(
    Map<String, dynamic> json, {
    required bool deliveryActive,
    required DateTime today,
    required String orderDeliveryDate,
  }) {
    final rowId = json['name'];
    final itemCode = json['item_code'];
    if (rowId is! String ||
        rowId.trim().isEmpty ||
        itemCode is! String ||
        itemCode.trim().isEmpty) {
      throw const FormatException('Identitas baris barang tidak valid.');
    }
    final qty = _erpNumber(json, 'qty');
    final deliveredQty = _erpNumber(json, 'delivered_qty');
    final difference = qty - deliveredQty;
    final remainingQty = difference > 1e-9 ? difference : 0.0;
    final pendingQty = deliveryActive ? remainingQty : 0.0;
    final itemTarget = _calendarDate(_text(json['delivery_date']));
    final target = itemTarget ?? _calendarDate(orderDeliveryDate);
    final deliveryDate = itemTarget == null
        ? orderDeliveryDate
        : _text(json['delivery_date']);
    final overdueDays = pendingQty > 0 && target != null
        ? math.max(
            0,
            today
                .difference(DateTime.utc(target.year, target.month, target.day))
                .inDays,
          )
        : 0;
    return SalesOrderDetailItem(
      rowId: rowId,
      idx: _optionalErpNumber(json, 'idx')?.toInt(),
      itemCode: itemCode,
      itemName: _text(json['item_name']),
      description: sanitizeErpText(json['description']),
      qty: qty,
      uom: _text(json['uom']),
      deliveryDate: deliveryDate,
      deliveredQty: deliveredQty,
      returnedQty: _optionalErpNumber(json, 'returned_qty'),
      billedAmount: _optionalErpNumber(json, 'billed_amt'),
      remainingQty: remainingQty,
      pendingDeliveryQty: pendingQty,
      overDeliveredQty: difference < -1e-9 ? -difference : 0,
      isOverdue: overdueDays > 0,
      overdueDays: overdueDays,
      rate: _erpNumber(json, 'rate'),
      amount: _erpNumber(json, 'amount'),
    );
  }

  Map<String, dynamic> toMap() => {
    'rowId': rowId,
    if (idx != null) 'idx': idx,
    'itemCode': itemCode,
    'itemName': itemName,
    'description': description,
    'qty': qty,
    'uom': uom,
    'date': deliveryDate,
    'deliveredQty': deliveredQty,
    if (returnedQty != null) 'returnedQty': returnedQty,
    if (billedAmount != null) 'billedAmount': billedAmount,
    'remainingQty': remainingQty,
    'pendingDeliveryQty': pendingDeliveryQty,
    'overDeliveredQty': overDeliveredQty,
    'isOverdue': isOverdue,
    'overdueDays': overdueDays,
    'rate': rate,
    'amount': amount,
    if (image != null) 'image': image,
  };
}

class SalesOrderItemSummary {
  const SalesOrderItemSummary({
    this.totalRows = 0,
    this.pendingRows = 0,
    this.remainingRows = 0,
    this.overdueRows = 0,
  });
  final int totalRows, pendingRows, remainingRows, overdueRows;
  factory SalesOrderItemSummary.fromJson(Map<String, dynamic> json) =>
      SalesOrderItemSummary(
        totalRows: _number(json['total_rows']).toInt(),
        pendingRows: _number(json['pending_rows']).toInt(),
        remainingRows: _number(json['remaining_rows']).toInt(),
        overdueRows: _number(json['overdue_rows']).toInt(),
      );
  Map<String, dynamic> toMap() => {
    'totalRows': totalRows,
    'pendingRows': pendingRows,
    'remainingRows': remainingRows,
    'overdueRows': overdueRows,
  };
}

class SalesOrderDetail {
  const SalesOrderDetail({
    required this.name,
    required this.customer,
    required this.customerName,
    required this.transactionDate,
    required this.deliveryDate,
    required this.status,
    required this.deliveryStatus,
    required this.billingStatus,
    required this.perDelivered,
    required this.perBilled,
    required this.grandTotal,
    required this.currency,
    required this.customerPoNo,
    required this.customerPoDate,
    required this.paymentTermsTemplate,
    required this.shippingAddress,
    required this.items,
    required this.itemSummary,
    this.deliveryNotes = const [],
    this.salesInvoices = const [],
    this.docStatus,
    this.addressDisplay = '-',
    this.customerAddress = '-',
    this.isErpDetail = false,
  });
  final String name,
      customer,
      customerName,
      transactionDate,
      deliveryDate,
      status,
      deliveryStatus,
      billingStatus,
      currency,
      customerPoNo,
      customerPoDate,
      paymentTermsTemplate,
      shippingAddress,
      customerAddress,
      addressDisplay;
  final int? docStatus;
  final bool isErpDetail;
  final double perDelivered, perBilled, grandTotal;
  final List<SalesOrderDetailItem> items;
  final SalesOrderItemSummary itemSummary;
  final List<Map<String, dynamic>> deliveryNotes, salesInvoices;
  factory SalesOrderDetail.fromJson(Map<String, dynamic> json) {
    final rows = (json['items'] as List? ?? const [])
        .whereType<Map>()
        .map(
          (row) =>
              SalesOrderDetailItem.fromJson(Map<String, dynamic>.from(row)),
        )
        .toList(growable: false);
    return SalesOrderDetail._fromJson(
      json,
      rows: rows,
      itemSummary: SalesOrderItemSummary.fromJson(_map(json['item_summary'])),
    );
  }

  factory SalesOrderDetail.fromErpJson(
    Map<String, dynamic> json, {
    DateTime? now,
  }) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Daftar barang Sales Order tidak valid.');
    }
    final docStatus = _erpNumber(json, 'docstatus');
    if (docStatus != 0 && docStatus != 1 && docStatus != 2) {
      throw const FormatException('Status dokumen Sales Order tidak valid.');
    }
    final status = _text(json['status']);
    final deliveryActive =
        docStatus == 1 &&
        !const {
          'Closed',
          'Cancelled',
          'Completed',
          'Draft',
          'On Hold',
        }.contains(status);
    final date = (now ?? DateTime.now()).toLocal();
    final today = DateTime.utc(date.year, date.month, date.day);
    final rowIds = <String>{};
    final rows = <SalesOrderDetailItem>[];
    for (final rawItem in rawItems) {
      if (rawItem is! Map<String, dynamic>) {
        throw const FormatException('Baris barang Sales Order tidak valid.');
      }
      final item = SalesOrderDetailItem.fromErpJson(
        rawItem,
        deliveryActive: deliveryActive,
        today: today,
        orderDeliveryDate: _text(json['delivery_date']),
      );
      if (!rowIds.add(item.rowId)) {
        throw const FormatException(
          'Identitas baris barang Sales Order duplikat.',
        );
      }
      rows.add(item);
    }
    return SalesOrderDetail._fromJson(
      json,
      rows: rows,
      docStatus: docStatus.toInt(),
      itemSummary: SalesOrderItemSummary(
        totalRows: rows.length,
        pendingRows: rows.where((item) => item.pendingDeliveryQty > 0).length,
        remainingRows: rows.where((item) => item.remainingQty > 0).length,
        overdueRows: rows.where((item) => item.isOverdue).length,
      ),
    );
  }

  factory SalesOrderDetail._fromJson(
    Map<String, dynamic> json, {
    required List<SalesOrderDetailItem> rows,
    required SalesOrderItemSummary itemSummary,
    int? docStatus,
  }) {
    final isErp = docStatus != null;
    final customer = _text(json['customer']);
    final customerAddress = _text(sanitizeErpText(json['customer_address']));
    final shippingAddress = _text(sanitizeErpText(json['shipping_address']));
    return SalesOrderDetail(
      name: _text(json['name']),
      customer: customer,
      customerName: _text(
        json['customer_name'],
        fallback: isErp ? customer : '-',
      ),
      transactionDate: _text(json['transaction_date']),
      deliveryDate: _text(json['delivery_date']),
      status: _text(json['status']),
      deliveryStatus: _text(json['delivery_status']),
      billingStatus: _text(json['billing_status']),
      perDelivered:
          (isErp
                  ? _erpNumber(json, 'per_delivered')
                  : _number(json['per_delivered']))
              .clamp(0, 100)
              .toDouble(),
      perBilled:
          (isErp ? _erpNumber(json, 'per_billed') : _number(json['per_billed']))
              .clamp(0, 100)
              .toDouble(),
      grandTotal: isErp
          ? _erpNumber(json, 'grand_total')
          : _number(json['grand_total']),
      currency: _text(json['currency'], fallback: 'IDR'),
      customerPoNo: _text(json['po_no'] ?? json['customer_po_no']),
      customerPoDate: _text(json['po_date'] ?? json['customer_po_date']),
      paymentTermsTemplate: _text(json['payment_terms_template']),
      shippingAddress: !isErp
          ? customerAddress
          : shippingAddress == _text(json['shipping_address_name'])
          ? '-'
          : shippingAddress,
      customerAddress: customerAddress,
      addressDisplay: isErp
          ? _text(sanitizeErpText(json['address_display']))
          : '-',
      docStatus: docStatus,
      isErpDetail: isErp,
      items: rows,
      itemSummary: itemSummary,
      deliveryNotes: isErp
          ? const []
          : _customerDocuments(json['delivery_notes']),
      salesInvoices: isErp
          ? const []
          : _customerDocuments(json['sales_invoices']),
    );
  }
  Map<String, dynamic> toDetailMap() => {
    'name': name,
    'customer': customer,
    'customerName': customerName,
    'transactionDate': transactionDate,
    'deliveryDate': deliveryDate,
    'status': status,
    'deliveryStatus': deliveryStatus,
    'billingStatus': billingStatus,
    'perDelivered': perDelivered,
    'perBilled': perBilled,
    'grandTotal': grandTotal,
    'currency': currency,
    'customerPoNo': customerPoNo,
    'customerPoDate': customerPoDate,
    'paymentTermsTemplate': paymentTermsTemplate,
    'shippingAddress': shippingAddress,
    if (isErpDetail) ...{
      'isErpDetail': true,
      'docStatus': docStatus,
      'addressDisplay': addressDisplay,
      'customerAddress': customerAddress,
    },
    'items': [
      for (final item in items)
        {...item.toMap(), if (isErpDetail) 'erpItem': item},
    ],
    'itemSummary': itemSummary.toMap(),
    'deliveryNotes': deliveryNotes,
    'salesInvoices': salesInvoices,
  };
}

DateTime? _calendarDate(String value) {
  final date = DateTime.tryParse(value);
  return date != null && date.toIso8601String().startsWith('${value}T')
      ? date
      : null;
}

double _erpNumber(Map<String, dynamic> json, String field) {
  final value = json[field];
  if (value is num && value.isFinite) return value.toDouble();
  throw FormatException('Field numerik Sales Order tidak valid: $field.');
}

double? _optionalErpNumber(Map<String, dynamic> json, String field) =>
    json[field] == null ? null : _erpNumber(json, field);

List<Map<String, dynamic>> _customerDocuments(Object? value) {
  return (value as List? ?? const [])
      .whereType<Map>()
      .map((row) {
        final source = Map<String, dynamic>.from(row);
        final items = (source['items'] as List? ?? const [])
            .whereType<Map>()
            .map((item) {
              final data = Map<String, dynamic>.from(item);
              return <String, dynamic>{
                'itemCode': _text(data['item_code']),
                'itemName': _text(data['item_name']),
                'qty': _number(data['qty']),
                'uom': _text(data['uom']),
                'amount': _number(data['amount']),
              };
            })
            .toList(growable: false);
        return <String, dynamic>{
          'document': _text(source['document'] ?? source['name']),
          'postingDate': _text(source['posting_date']),
          'scheduledDate': _text(source['scheduled_date']),
          'deliveredAt': _text(source['delivered_at']),
          'dueDate': _text(source['due_date']),
          'paymentDate': _text(source['payment_date']),
          'status': _text(source['status']),
          'recipientName': _text(source['recipient_name']),
          'destination': _text(source['destination']),
          'courier': _text(source['courier']),
          'vehicleNumber': _text(source['vehicle_number']),
          'trackingNumber': _text(source['tracking_number']),
          'totalQty': _number(source['total_qty']),
          'itemCount': _number(source['item_count']).toInt(),
          'grandTotal': _number(source['grand_total']),
          'outstandingAmount': _number(source['outstanding_amount']),
          'currency': _text(source['currency'], fallback: 'IDR'),
          'items': items,
        };
      })
      .toList(growable: false);
}

String sanitizeErpText(Object? value) {
  final input = value?.toString() ?? '';
  if (input.trim().isEmpty) return '-';
  return input
      .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
      .replaceAll(RegExp(r'<[^>]*>'), '')
      .replaceAll('&nbsp;', ' ')
      .replaceAll('&amp;', '&')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .trim();
}

String _text(Object? value, {String fallback = '-'}) {
  final result = value?.toString().trim() ?? '';
  return result.isEmpty ? fallback : result;
}

double _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

bool _bool(Object? value) =>
    value == true || value == 1 || value?.toString().toLowerCase() == 'true';
Map<String, dynamic> _map(Object? value) =>
    value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};
