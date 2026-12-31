class BillingInvoice {
  BillingInvoice.fromJson(Map<String, dynamic> json)
    : transactionNo = json['transaction_no'] as String,
      invoiceNumber = json['name'] as String,
      branchId = json['branch_id'] as int,
      companyName = _text(json['customer']),
      branchCode = _text(json['branch_code']),
      branchName = _text(json['branch_name']),
      branchCity = _text(json['city']),
      postingDate = DateTime.tryParse(_text(json['posting_date'])),
      dueDate = DateTime.tryParse(_text(json['due_date'])),
      status = _text(json['status']),
      grandTotal = (json['grand_total'] as num).toDouble(),
      outstandingAmount = (json['outstanding_amount'] as num).toDouble();

  final String transactionNo;
  final String invoiceNumber;
  final int branchId;
  final String companyName;
  final String branchCode;
  final String branchName;
  final String branchCity;
  final DateTime? postingDate;
  final DateTime? dueDate;
  final String status;
  final double grandTotal;
  final double outstandingAmount;

  bool get isOutstanding => outstandingAmount > 0;
  bool get isPaid => status == 'Paid';
  String get statusLabel => labelForStatus(status);

  static String labelForStatus(String status, {bool detailed = false}) =>
      switch (status) {
        'Cancelled' => 'Dibatalkan',
        'Credit Note Issued' => 'Nota Kredit diterbitkan',
        'Paid' => 'Lunas',
        'Unpaid' => detailed ? 'Belum lunas' : 'Belum Bayar',
        'Partly Paid' ||
        'Partially Paid' => detailed ? 'Dibayar sebagian' : 'Bayar Sebagian',
        'Overdue' => detailed ? 'Lewat jatuh tempo' : 'Lewat Jatuh Tempo',
        'Return' || 'Credit Note' => 'Retur',
        '' || '-' => '-',
        _ => status,
      };
}

class BillingOverviewData {
  const BillingOverviewData({
    required this.asOfDate,
    required this.invoices,
    required this.branches,
    required this.partial,
    this.totalOutstanding,
    this.totalOverdue,
    this.totalUpcomingOverdue,
    this.hasNext = false,
  });

  final DateTime asOfDate;
  final List<BillingInvoice> invoices;
  final Map<int, String> branches;
  final bool partial;
  final double? totalOutstanding;
  final double? totalOverdue;
  final double? totalUpcomingOverdue;
  final bool hasNext;
}

String _text(Object? value) => value?.toString().trim() ?? '';
