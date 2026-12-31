import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_detail_model.dart';
import 'package:intl/intl.dart';
import 'billing_invoice.dart';

part 'billing_payment_entry.dart';

class BillingInvoiceDetail {
  BillingInvoiceDetail.fromErp(
    Map<String, dynamic> data,
    this.source, {
    String city = '',
  }) : invoiceNumber = _requiredText(data['name']),
       customer = _requiredText(data['customer']),
       companyName =
           _text(data['customer_name']) ?? _requiredText(data['customer']),
       seller = _text(data['company']),
       branchCity = source.branchCity.isEmpty ? city : source.branchCity,
       postingDate = _date(data['posting_date']),
       dueDate = _date(data['due_date']),
       paymentTerm = _text(data['payment_terms_template']),
       docstatus = switch (data['docstatus']) {
         0 => 0,
         1 => 1,
         2 => 2,
         _ => throw const FormatException('Status dokumen tidak valid.'),
       },
       erpStatus = _text(data['status']) ?? '-',
       currency = _requiredText(data['currency']),
       partyCurrency = _text(data['party_account_currency']),
       conversionRate = _optional(data['conversion_rate']),
       subtotal = _optional(data['total']),
       netTotal = _optional(data['net_total']),
       discountAmount = _optional(data['discount_amount']),
       taxAmount = _optional(data['total_taxes_and_charges']),
       grandTotal = _number(data['grand_total']),
       roundedTotal = _optional(data['rounded_total']),
       roundingAdjustment = _optional(data['rounding_adjustment']),
       disableRoundedTotal = _flag(data['disable_rounded_total']),
       outstandingAmount = _number(data['outstanding_amount']),
       isReturn = _flag(data['is_return']),
       returnAgainst = _text(data['return_against']),
       updateStock = _flag(data['update_stock']),
       purchaseOrderNumber = _text(data['po_no']),
       purchaseOrderDate = _date(data['po_date']),
       items = _rows(data['items'], BillingItem.new),
       schedule = _rows(data['payment_schedule'] ?? [], BillingTerm.new);

  final BillingInvoice source;
  final String invoiceNumber,
      customer,
      companyName,
      branchCity,
      erpStatus,
      currency;
  final String? seller,
      paymentTerm,
      partyCurrency,
      returnAgainst,
      purchaseOrderNumber;
  final DateTime? postingDate, dueDate, purchaseOrderDate;
  final int docstatus;
  final double grandTotal, outstandingAmount;
  final double? subtotal,
      netTotal,
      discountAmount,
      taxAmount,
      roundedTotal,
      roundingAdjustment,
      conversionRate;
  final bool isReturn, updateStock, disableRoundedTotal;
  final List<BillingItem> items;
  final List<BillingTerm> schedule;
  Set<String> get orders =>
      items.map((item) => item.salesOrder).whereType<String>().toSet();
  Set<String> get deliveries =>
      items.map((item) => item.deliveryNote).whereType<String>().toSet();
  String get status => switch (docstatus) {
    0 => 'Draft',
    2 => 'Cancelled',
    _ => isReturn ? 'Return' : erpStatus,
  };
  String get statusLabel =>
      BillingInvoice.labelForStatus(status, detailed: true);
  bool get normal =>
      docstatus == 1 &&
      !isReturn &&
      !['Draft', 'Cancelled', 'Return', 'Credit Note'].contains(status) &&
      grandTotal > 0 &&
      outstandingAmount >= 0;
  bool get isPaid => normal && status == 'Paid' && outstandingAmount == 0;
  double get obligation =>
      !disableRoundedTotal &&
          roundedTotal != null &&
          roundedTotal! * grandTotal > 0
      ? roundedTotal!
      : grandTotal;
  double? get remainingRatio {
    if (!normal ||
        partyCurrency != null && partyCurrency != currency ||
        partyCurrency == null &&
            (currency != 'IDR' ||
                conversionRate != null && conversionRate != 1)) {
      return null;
    }
    return (outstandingAmount / obligation).clamp(0.0, 1.0);
  }

  int? daysUntilDue(DateTime today) {
    final due = dueDate;
    if (!normal || outstandingAmount <= 0 || status == 'Paid' || due == null) {
      return null;
    }
    return DateTime.utc(
      due.year,
      due.month,
      due.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  }
}

class BillingItem {
  BillingItem(Map<String, dynamic> row)
    : id = _requiredText(row['name']),
      idx = _optional(row['idx'])?.toInt(),
      code = _text(row['item_code']),
      name = _text(row['item_name']),
      description = sanitizeErpText(row['description']),
      qty = _number(row['qty']),
      uom = _requiredText(row['uom']),
      rate = _optional(row['rate']),
      amount = _number(row['amount']),
      discountPercentage = _optional(row['discount_percentage']),
      discountAmount = _optional(row['discount_amount']),
      netRate = _optional(row['net_rate']),
      netAmount = _optional(row['net_amount']),
      salesOrder = _text(row['sales_order']),
      soDetail = _text(row['so_detail']),
      deliveryNote = _text(row['delivery_note']),
      dnDetail = _text(row['dn_detail']);
  final String id, description, uom;
  final int? idx;
  final String? code, name, salesOrder, soDetail, deliveryNote, dnDetail;
  final double qty, amount;
  final double? rate, discountPercentage, discountAmount, netRate, netAmount;
}

class BillingTerm {
  BillingTerm(Map<String, dynamic> row)
    : id = _text(row['name']),
      idx = _optional(row['idx'])?.toInt(),
      description = sanitizeErpText(
        _text(row['description']) ?? _text(row['payment_term']),
      ),
      dueDate = _date(row['due_date']),
      portion = _optional(row['invoice_portion']),
      amount = _number(row['payment_amount']),
      outstanding = _optional(row['outstanding']),
      paidAmount = _optional(row['paid_amount']),
      discountedAmount = _optional(row['discounted_amount']);
  final String? id;
  final String description;
  final int? idx;
  final DateTime? dueDate;
  final double amount;
  final double? portion, outstanding, paidAmount, discountedAmount;
}

List<T> _rows<T>(Object? value, T Function(Map<String, dynamic>) parse) {
  if (value is! List) throw const FormatException('Daftar baris tidak valid.');
  final rows = <(num, int, T)>[];
  for (final (i, row) in value.indexed) {
    if (row is! Map<String, dynamic>) {
      throw const FormatException('Baris tidak valid.');
    }
    rows.add((_optional(row['idx']) ?? i + 1, i, parse(row)));
  }
  rows.sort(
    (a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1),
  );
  return List.unmodifiable(rows.map((row) => row.$3));
}

String? _text(Object? value) =>
    value is String && value.trim().isNotEmpty ? value.trim() : null;
String _requiredText(Object? value) =>
    _text(value) ?? (throw const FormatException('Identitas tidak lengkap.'));
double _number(Object? value) {
  if (value is num && value.isFinite) return value.toDouble();
  throw const FormatException('Angka tidak valid.');
}

double? _optional(Object? value) =>
    value == null || value is String && value.trim().isEmpty
    ? null
    : _number(value);
bool _flag(Object? value) => switch (value) {
  1 || true => true,
  0 || false || null || '' => false,
  _ => throw const FormatException('Flag ERP tidak valid.'),
};
DateTime? _date(Object? value) {
  final text = _text(value);
  if (text == null) return null;
  final date = DateTime.tryParse(text.split('T').first.split(' ').first);
  if (date == null ||
      !text.startsWith(date.toIso8601String().substring(0, 10))) {
    throw const FormatException('Tanggal tidak valid.');
  }
  return date;
}
