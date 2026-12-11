class BillingInvoice {
  const BillingInvoice({
    required this.raw,
    required this.id,
    required this.invoiceNumber,
    required this.gpid,
    required this.companyId,
    required this.companyName,
    required this.bcid,
    required this.branchCode,
    required this.branchName,
    required this.branchCity,
    required this.postingDate,
    required this.dueDate,
    required this.status,
    required this.currency,
    required this.grandTotal,
    required this.paidAmount,
    required this.outstandingAmount,
  });

  final Map<String, dynamic> raw;
  final String id;
  final String invoiceNumber;
  final int gpid;
  final int companyId;
  final String companyName;
  final int bcid;
  final String branchCode;
  final String branchName;
  final String branchCity;
  final DateTime? postingDate;
  final DateTime? dueDate;
  final String status;
  final String currency;
  final double grandTotal;
  final double paidAmount;
  final double outstandingAmount;

  bool get isOutstanding => outstandingAmount > 0;

  factory BillingInvoice.fromJson(Map<String, dynamic> json) {
    return BillingInvoice(
      raw: Map<String, dynamic>.unmodifiable(json),
      id: _string(json['id']),
      invoiceNumber: _string(json['invoice_number']),
      gpid: _integer(json['gpid']),
      companyId: _integer(json['company_id']),
      companyName: _string(json['company_name']),
      bcid: _integer(json['bcid']),
      branchCode: _string(json['branch_code']),
      branchName: _string(json['branch_name']),
      branchCity: _string(json['branch_city']),
      postingDate: DateTime.tryParse(_string(json['posting_date'])),
      dueDate: DateTime.tryParse(_string(json['due_date'])),
      status: _string(json['status']),
      currency: _string(json['currency'], fallback: 'IDR'),
      grandTotal: _number(json['grand_total']),
      paidAmount: _number(json['paid_amount']),
      outstandingAmount: _number(json['outstanding_amount']),
    );
  }
}

class BillingOverviewData {
  const BillingOverviewData({
    required this.asOfDate,
    required this.currency,
    required this.invoices,
  });

  final DateTime asOfDate;
  final String currency;
  final List<BillingInvoice> invoices;
}

String _string(Object? value, {String fallback = ''}) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? fallback : text;
}

int _integer(Object? value) {
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? 0;
}

double _number(Object? value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}
