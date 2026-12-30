import 'package:ekaplus_ekatunggal/features/billing/data/models/billing_invoice.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/customer_transactions.dart';

class BillingService {
  const BillingService({this.transactions = const CustomerTransactions()});

  final CustomerTransactions transactions;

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
    Set<int> branches = const {},
    bool Function()? cancelled,
  }) async {
    final result = await transactions.fetchPage(
      scope,
      today: today,
      type: CustomerTransactionType.salesInvoice,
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
