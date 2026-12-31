// Synthetic child references based on README v2, section 5.
const invoiceName = 'SJPKN-2026-11-ET-00035';
const customer = 'BINTANG SINAR RIAU PT';
const seller = 'PT EKATUNGGAL TUNAS MANDIRI - PEKANBARU';
const pr = 'PR-2026-12-00083';
const allocation = <String, dynamic>{
  'name': 'fixture-1',
  'reference_doctype': 'Sales Invoice',
  'reference_name': invoiceName,
  'allocated_amount': 5750000,
};
final payment = <String, dynamic>{
  'name': pr,
  'docstatus': 1,
  'status': 'Submitted',
  'party_type': 'Customer',
  'party': customer,
  'payment_type': 'Receive',
  'company': seller,
  'posting_date': '2026-12-29',
  'mode_of_payment': 'Kontra',
  'paid_from_account_currency': 'IDR',
  'reference_no': null,
  'paid_amount': 15740000,
  'remarks': 'ignore',
  'references': [
    allocation,
    {
      ...allocation,
      'name': 'fixture-2',
      'reference_name': 'SJPKN-2026-11-ET-00008',
    },
  ],
};
const document = <String, dynamic>{
  'name': invoiceName,
  'customer': customer,
  'company': seller,
  'currency': 'IDR',
  'grand_total': 7000000,
  'outstanding_amount': 1250000,
  'docstatus': 1,
  'items': [],
  'transaction_no': 'display-PKN',
  'branch_id': 59,
};
