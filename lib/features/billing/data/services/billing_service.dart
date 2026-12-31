import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice_detail.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_erp_document.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/branch_credential_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_erp_session.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_service.dart';
import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';

class BillingService {
  const BillingService({this.transactions = const CustomerTransactions()});

  final CustomerTransactions transactions;

  Future<BillingInvoiceDetail> loadDetail(
    BillingInvoice source,
    String name,
    bool Function() isCurrent,
  ) async {
    final (data, city) = await _document(
      source,
      'Sales Invoice',
      name,
      isCurrent,
    );
    return BillingInvoiceDetail.fromErp(data, source, city: city);
  }

  Future<Map<String, dynamic>> loadDelivery(
    BillingInvoice source,
    String name,
    bool Function() isCurrent,
  ) async {
    final (data, _) = await _document(source, 'Delivery Note', name, isCurrent);
    return erpDocumentDetail(SalesOrderDocumentKind.deliveryNote, data, null);
  }

  Future<(Map<String, dynamic>, String)> _document(
    BillingInvoice source,
    String doctype,
    String name,
    bool Function() isCurrent,
  ) async {
    if (!isCurrent()) throw StateError('Perusahaan berubah.');
    if (source.branchId <= 0 ||
        source.companyName.isEmpty ||
        source.companyName == '-' ||
        name.trim().isEmpty ||
        name == '-') {
      throw const FormatException('Identitas tagihan tidak lengkap.');
    }
    final client = transactions.client ?? http.Client();
    try {
      final credential = await BranchCredentialService().fetchCredentialById(
        source.branchId,
        client: client,
      );
      final data = await fetchErpResource(
        client: client,
        credential: credential,
        doctype: doctype,
        name: name,
        isCurrent: isCurrent,
      );
      if (data is! Map<String, dynamic> || data['name'] != name) {
        throw const FormatException('Dokumen tidak sesuai.');
      }
      if (data['customer'] != source.companyName) {
        throw const SalesOrderApiException(
          'Customer tidak sesuai.',
          statusCode: 403,
        );
      }
      return (data, credential.branchName);
    } finally {
      if (transactions.client == null) client.close();
    }
  }

  Future<BillingPaymentHistory> loadPayments(
    BillingInvoiceDetail invoice,
    bool Function() isCurrent,
  ) async {
    const pageSize = 100;
    const batchSize = 4;
    final names = <String>{};
    final entries = <BillingPaymentEntry>[];
    var complete = true;
    if (!isCurrent()) throw StateError('Perusahaan berubah.');
    final client = transactions.client ?? http.Client();
    try {
      final credential = await BranchCredentialService().fetchCredentialById(
        invoice.source.branchId,
        client: client,
      );
      Future<Object?> get({String? name, Map<String, String>? query}) =>
          fetchErpResource(
            client: client,
            credential: credential,
            doctype: 'Payment Entry',
            name: name,
            query: query,
            isCurrent: isCurrent,
          );
      final filters = jsonEncode([
        ['Payment Entry Reference', 'reference_doctype', '=', 'Sales Invoice'],
        [
          'Payment Entry Reference',
          'reference_name',
          '=',
          invoice.invoiceNumber,
        ],
        ['docstatus', '=', 1],
        ['party_type', '=', 'Customer'],
        ['payment_type', '=', 'Receive'],
        ['party', '=', invoice.customer],
      ]);
      // Advance by raw row count even when joins duplicate a whole page.
      var repeatedPages = 0;
      for (var offset = 0; ; offset += pageSize) {
        if (!isCurrent()) throw StateError('Perusahaan berubah.');
        try {
          final page = await get(
            query: {
              'filters': filters,
              'fields': jsonEncode(['name']),
              'order_by': 'posting_date desc, name desc',
              'limit_page_length': '$pageSize',
              'limit_start': '$offset',
            },
          );
          if (page is! List || page.length > pageSize) {
            throw const FormatException('Daftar Payment Entry tidak valid.');
          }
          final previous = names.length;
          for (final row in page) {
            final name = row is Map ? row['name'] : null;
            if (name is! String || name.trim().isEmpty) {
              complete = false;
              continue;
            }
            names.add(name.trim());
          }
          if (page.length < pageSize) break;
          repeatedPages = names.length == previous ? repeatedPages + 1 : 0;
          if (repeatedPages >= 10) {
            complete = false;
            break;
          }
        } on Exception {
          if (names.isEmpty) rethrow;
          complete = false;
          break;
        }
      }
      Future<BillingPaymentEntry?> load(String name) async {
        try {
          final data = await get(name: name);
          if (data is! Map<String, dynamic>) {
            throw const FormatException('Detail Payment Entry tidak valid.');
          }
          return BillingPaymentEntry.fromErp(data, name, invoice);
        } on Exception {
          return null;
        }
      }

      final ordered = names.toList();
      for (var i = 0; i < ordered.length; i += batchSize) {
        if (!isCurrent()) throw StateError('Perusahaan berubah.');
        final batch = await Future.wait(
          ordered.skip(i).take(batchSize).map(load),
        );
        if (batch.contains(null)) complete = false;
        entries.addAll(batch.whereType<BillingPaymentEntry>());
      }
      if (!isCurrent()) throw StateError('Perusahaan berubah.');
      return BillingPaymentHistory(entries, complete: complete);
    } finally {
      if (transactions.client == null) client.close();
    }
  }

  Future<BillingOverviewData> loadOverview(
    CustomerContext scope, {
    Set<int> branches = const {},
    bool Function()? cancelled,
  }) async {
    final today = DateTime.now();
    final result = await transactions.fetch(
      scope,
      type: CustomerTransactionType.salesInvoice,
      branches: branches,
      cancelled: cancelled,
      today: today,
    );
    return BillingOverviewData(
      asOfDate: DateTime(today.year, today.month, today.day),
      invoices: result.rows
          .map(BillingInvoice.fromJson)
          .toList(growable: false),
      branches: result.branches,
      partial: result.partial,
      totalOutstanding: result.totalOutstanding,
      totalOverdue: result.totalOverdue,
      totalUpcomingOverdue: result.totalUpcomingOverdue,
    );
  }

  Future<BillingOverviewData> loadPage(
    CustomerContext scope, {
    required DateTime today,
    required int page,
    bool activeOnly = true,
    String? status,
    Set<int> branches = const {},
    bool Function()? cancelled,
  }) async {
    final result = await transactions.fetchPage(
      scope,
      today: today,
      type: activeOnly && status == null
          ? CustomerTransactionType.activeSalesInvoice
          : CustomerTransactionType.salesInvoice,
      orderStatus: status,
      page: page,
      branches: branches,
      cancelled: cancelled,
    );
    if (page == 1 && result.partial && result.rows.isEmpty && !result.hasNext) {
      throw const FormatException(
        'Cabang belum berhasil mengirim data tagihan.',
      );
    }
    return BillingOverviewData(
      asOfDate: DateTime(today.year, today.month, today.day),
      invoices: result.rows
          .map(BillingInvoice.fromJson)
          .toList(growable: false),
      branches: result.branches,
      partial: result.partial,
      totalOutstanding: result.totalOutstanding,
      totalOverdue: result.totalOverdue,
      totalUpcomingOverdue: result.totalUpcomingOverdue,
      hasNext: result.hasNext,
    );
  }
}
