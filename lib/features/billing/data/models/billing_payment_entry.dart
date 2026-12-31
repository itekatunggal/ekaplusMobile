part of 'billing_invoice_detail.dart';

class BillingPaymentEntry {
  const BillingPaymentEntry._({
    required this.name,
    required this.postingDate,
    required this.method,
    required this.referenceNo,
    required this.referenceDate,
    required int minorUnits,
    required int scale,
  }) : _minorUnits = minorUnits,
       _scale = scale;

  final String name;
  final DateTime postingDate;
  final String? method, referenceNo;
  final DateTime? referenceDate;
  final int _minorUnits, _scale;
  double get amount => _minorUnits / _scale;

  factory BillingPaymentEntry.fromErp(
    Map<String, dynamic> data,
    String name,
    BillingInvoiceDetail invoice,
  ) {
    final currency = invoice.partyCurrency ?? invoice.currency;
    final status = _text(data['status']);
    if (data['name'] != name ||
        data['docstatus'] != 1 ||
        status != null && status != 'Submitted' ||
        data['party_type'] != 'Customer' ||
        data['payment_type'] != 'Receive' ||
        data['party'] != invoice.customer ||
        invoice.seller == null ||
        data['company'] != invoice.seller ||
        data['paid_from_account_currency'] != currency ||
        invoice.partyCurrency == null &&
            (currency != 'IDR' ||
                invoice.conversionRate != null &&
                    invoice.conversionRate != 1)) {
      throw const FormatException('Payment Entry tidak sesuai dengan tagihan.');
    }
    final date = _date(data['posting_date']);
    final rows = data['references'];
    if (date == null || rows is! List) {
      throw const FormatException('Detail Payment Entry tidak lengkap.');
    }

    // Accumulate integer minor units, including fractional rupiah recorded by ERP.
    final digits = currency == 'IDR'
        ? 2
        : NumberFormat.currency(name: currency).decimalDigits!;
    final scale = int.parse('1'.padRight(digits + 1, '0'));
    final allocations = <String, int>{};
    for (final row in rows) {
      if (row is! Map<String, dynamic>) {
        throw const FormatException('Referensi alokasi tidak valid.');
      }
      if (row['reference_doctype'] != 'Sales Invoice' ||
          row['reference_name'] != invoice.invoiceNumber) {
        continue;
      }
      final id = _requiredText(row['name']);
      final value = _number(row['allocated_amount']);
      if (value < 0) {
        throw const FormatException('Alokasi negatif memerlukan verifikasi.');
      }
      final units = (value * scale).round();
      if (allocations.containsKey(id) && allocations[id] != units) {
        throw const FormatException('Alokasi ganda tidak konsisten.');
      }
      allocations[id] = units;
    }
    if (allocations.isEmpty) {
      throw const FormatException('Referensi invoice tidak cocok.');
    }
    return BillingPaymentEntry._(
      name: name,
      postingDate: date,
      method: _text(data['mode_of_payment']),
      referenceNo: _text(data['reference_no']),
      referenceDate: _date(data['reference_date']),
      minorUnits: allocations.values.reduce((a, b) => a + b),
      scale: scale,
    );
  }
}

class BillingPaymentHistory {
  BillingPaymentHistory(
    List<BillingPaymentEntry> entries, {
    required this.complete,
  }) : entries = List.unmodifiable(entries);
  final List<BillingPaymentEntry> entries;
  final bool complete;
  double? get total {
    if (!complete) return null;
    if (entries.isEmpty) return 0;
    return entries.fold<int>(0, (sum, entry) => sum + entry._minorUnits) /
        entries.first._scale;
  }
}
