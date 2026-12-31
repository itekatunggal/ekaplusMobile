import 'dart:convert';
import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/core/network/http_request_handler.dart';
import 'package:ekaplus_ekatunggal/core/network/network_exceptions.dart';
import 'package:ekaplus_ekatunggal/core/utils/session_manager.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:http/http.dart' as http;

import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_model.dart';

enum CustomerTransactionType {
  salesOrder('sales_order', 'transaction_date', [
    'To Deliver and Bill',
    'To Deliver',
    'To Bill',
    'Closed',
    'Completed',
  ]),
  activeSalesInvoice('sales_invoice', 'posting_date', [
    'Overdue',
    'Unpaid',
    'Partly Paid',
  ]),
  salesInvoice('sales_invoice', 'posting_date', [
    'Overdue',
    'Paid',
    'Unpaid',
    'Partly Paid',
    'Return',
    'Credit Note Issued',
  ]);

  const CustomerTransactionType(this.apiValue, this.dateField, this.statuses);
  final String apiValue;
  final String dateField;
  final List<String> statuses;
}

class CustomerTransactions {
  const CustomerTransactions({this.client});
  final http.Client? client;

  static Map<String, dynamic> body(
    CustomerContext scope,
    DateTime today,
    Set<int> branches, {
    CustomerTransactionType type = CustomerTransactionType.salesOrder,
    String? orderStatus,
  }) {
    if (scope.refId <= 0 || branches.any((id) => id <= 0)) {
      throw ArgumentError('ID pelanggan atau cabang tidak valid');
    }
    final last = DateTime(today.year, today.month - 2, 0);
    final cutoff = DateTime(
      last.year,
      last.month,
      today.day.clamp(1, last.day),
    );

    return {
      'level': scope.refType.name,
      'id': scope.refId,
      if (branches.isNotEmpty) 'filters': {'branch': branches.toList()},
      'transaction_type': type.apiValue,
      'erp_query': {
        if (orderStatus != null)
          'filters': [
            ['status', '=', orderStatus],
          ]
        else if (type == CustomerTransactionType.activeSalesInvoice)
          'filters': [
            ['status', 'in', type.statuses],
          ]
        else
          'or_filters': [
            [type.dateField, '>=', cutoff.toIso8601String().split('T').first],
            ['status', 'in', type.statuses],
          ],
      },
      'order_by': '${type.dateField} desc',
      'page': 1,
    };
  }

  Future<SalesOrderOverviewData> loadOverview(
    CustomerContext scope, {
    Set<int> branches = const {},
    bool Function()? cancelled,
  }) async {
    final result = await fetch(
      scope,
      type: CustomerTransactionType.salesOrder,
      branches: branches,
      cancelled: cancelled,
    );
    return SalesOrderOverviewData(
      orders: result.rows.map(SalesOrder.fromJson).toList(growable: false),
      grandTotal: result.grandTotal!,
      partial: result.partial,
      branches: result.branches,
    );
  }

  Future<
    ({
      List<Map<String, dynamic>> rows,
      Map<int, String> branches,
      bool partial,
      double? grandTotal,
      double? totalOutstanding,
      double? totalOverdue,
      double? totalUpcomingOverdue,
    })
  >
  fetch(
    CustomerContext scope, {
    required CustomerTransactionType type,
    Set<int> branches = const {},
    bool Function()? cancelled,
    DateTime? today,
  }) async {
    final date = today ?? DateTime.now();
    final transactions = <(int, String), Map<String, dynamic>>{};
    final cities = <int, String>{};
    var partial = false;
    double? total;
    double? totalOutstanding;
    double? totalOverdue;
    double? totalUpcomingOverdue;
    for (var page = 1; ; page++) {
      final result = await fetchPage(
        scope,
        today: date,
        branches: branches,
        type: type,
        page: page,
        cancelled: cancelled,
      );
      final before = transactions.length;
      for (final row in result.rows) {
        transactions.putIfAbsent((
          row['branch_id'] as int,
          row['transaction_no'] as String,
        ), () => row);
      }
      cities.addAll(result.branches);
      partial = partial || result.partial;
      total ??= result.grandTotal;
      totalOutstanding ??= result.totalOutstanding;
      totalOverdue ??= result.totalOverdue;
      totalUpcomingOverdue ??= result.totalUpcomingOverdue;
      if (!result.hasNext) break;
      if (transactions.length == before) {
        throw const FormatException(
          'Halaman transaksi tidak berisi data baru.',
        );
      }
    }
    if (partial && transactions.isEmpty) {
      throw const FormatException(
        'Cabang belum berhasil mengirim data transaksi.',
      );
    }
    return (
      rows: transactions.values.toList(growable: false),
      grandTotal: total,
      totalOutstanding: totalOutstanding,
      totalOverdue: totalOverdue,
      totalUpcomingOverdue: totalUpcomingOverdue,
      partial: partial,
      branches: cities,
    );
  }

  Future<SalesOrderOverviewData> loadOrderPage(
    CustomerContext scope, {
    required DateTime today,
    required int page,
    String? orderStatus,
    Set<int> branches = const {},
    bool Function()? cancelled,
  }) async {
    final result = await fetchPage(
      scope,
      today: today,
      branches: branches,
      type: CustomerTransactionType.salesOrder,
      orderStatus: orderStatus,
      page: page,
      cancelled: cancelled,
    );
    if (page == 1 && result.partial && result.rows.isEmpty && !result.hasNext) {
      throw const FormatException(
        'Cabang belum berhasil mengirim data transaksi.',
      );
    }
    return SalesOrderOverviewData(
      orders: result.rows.map(SalesOrder.fromJson).toList(growable: false),
      grandTotal: result.grandTotal!,
      partial: result.partial,
      branches: result.branches,
      hasNext: result.hasNext,
    );
  }

  Future<
    ({
      List<Map<String, dynamic>> rows,
      Map<int, String> branches,
      bool partial,
      double? grandTotal,
      double? totalOutstanding,
      double? totalOverdue,
      double? totalUpcomingOverdue,
      bool hasNext,
    })
  >
  fetchPage(
    CustomerContext scope, {
    required DateTime today,
    required CustomerTransactionType type,
    required int page,
    String? orderStatus,
    Set<int> branches = const {},
    bool Function()? cancelled,
  }) async {
    final cities = <int, String>{};
    final data = await _page({
      ...body(scope, today, branches, type: type, orderStatus: orderStatus),
      'page': page,
    });
    if (cancelled?.call() == true) {
      throw StateError('Permintaan sudah berubah');
    }
    final rows = data['transactions'];
    final sources = data['branches'];
    final pagination = data['pagination'];
    final responseId = int.tryParse('${data['id']}');
    final invalid = FormatException(
      'Format data transaksi dari server tidak sesuai (halaman $page).',
    );
    if (data['level'] != scope.refType.name ||
        responseId != scope.refId ||
        data['transaction_type'] != type.apiValue ||
        rows is! List ||
        sources is! List ||
        pagination is! Map ||
        pagination['page'] != page ||
        pagination['has_next'] is! bool ||
        ['failed', 'error'].contains(data['aggregation_status'])) {
      throw invalid;
    }
    final total = double.tryParse('${data['grand_total']}');
    if (type == CustomerTransactionType.salesOrder &&
        (total == null || !total.isFinite)) {
      throw invalid;
    }
    final partial =
        data['is_partial'] == true ||
        data['aggregation_status'] == 'partial' ||
        (data['failed_branches'] ?? 0) > 0 ||
        (data['missing_bcid_count'] ?? 0) > 0;
    for (final branch in sources) {
      if (branch is! Map) throw invalid;
      final id = branch['branch_id'];
      if (id is! int || id <= 0) throw invalid;
      cities[id] = (branch['city'] ?? branch['branch_name'] ?? 'Cabang $id')
          .toString();
    }
    final transactions = <(int, String), Map<String, dynamic>>{};
    for (final row in rows) {
      if (row is! Map<String, dynamic>) throw invalid;
      final id = row['branch_id'];
      final number = row['transaction_no'];
      if (id is! int ||
          id <= 0 ||
          number is! String ||
          number.isEmpty ||
          row['name'] is! String ||
          row['grand_total'] is! num ||
          (type != CustomerTransactionType.salesOrder &&
              row['outstanding_amount'] is! num) ||
          (branches.isNotEmpty && !branches.contains(id))) {
        throw invalid;
      }
      transactions.putIfAbsent((id, number), () => row);
    }

    final hasNext = pagination['has_next'] as bool;
    if (hasNext &&
        (transactions.isEmpty ||
            (pagination['total_pages'] is int &&
                page >= pagination['total_pages']))) {
      throw invalid;
    }
    return (
      rows: transactions.values.toList(growable: false),
      branches: cities,
      partial: partial,
      grandTotal: total,
      totalOutstanding: _readAmount(data['total_outstanding']),
      totalOverdue: _readAmount(data['total_overdue']),
      totalUpcomingOverdue: _readAmount(data['total_upcoming_overdue']),
      hasNext: hasNext,
    );
  }

  static double? _readAmount(Object? value) {
    final amount = double.tryParse('$value');
    return amount != null && amount.isFinite ? amount : null;
  }

  Future<Map<String, dynamic>> _page(Map<String, dynamic> query) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/resource/branch_customer/method/get_customer_transactions_by_scope',
    );
    final payload = jsonEncode(query);
    Future<http.Response> request() async {
      final token = await SessionManager.getToken();
      if (token == null || token.isEmpty) throw const UnauthorizedException();
      final post = client?.post ?? http.post;
      return post(
        uri,
        headers: {...ApiConfig.headers, 'Authorization': 'Bearer $token'},
        body: payload,
      );
    }

    final response = await HttpRequestHandler.send(
      request,
      timeout: ApiConfig.connectionTimeout,
      retryOnUnauthorized: () async {
        if (!await SessionManager.refreshToken()) {
          throw const UnauthorizedException();
        }
        return request();
      },
      defaultServerMessage: 'Gagal memuat transaksi',
    );
    final Object? envelope;
    try {
      envelope = jsonDecode(utf8.decode(response.bodyBytes));
    } on FormatException {
      throw const FormatException(
        'Server mengirim respons transaksi yang tidak valid.',
      );
    }
    if (envelope is! Map ||
        envelope['status'] != 'success' ||
        envelope['data'] is! Map<String, dynamic>) {
      throw const FormatException('Gagal memuat transaksi');
    }
    return envelope['data'];
  }
}
