import 'dart:async';
import 'dart:convert';

import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:http/http.dart' as http;

import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_detail_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_erp_document.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_item_detail_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/models/sales_order_model.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/branch_credential_service.dart';
import 'package:ekaplus_ekatunggal/features/salesOrder/data/services/sales_order_service.dart';

/// One order in one active company session. Only scoped projections are cached.
class SalesOrderErpSession {
  SalesOrderErpSession({
    required this.order,
    this.strictCustomer = false,
    required bool Function() isCurrent,
    http.Client? client,
  }) : _isCurrent = isCurrent,
       _client = client;

  static const _pageSize = 100;
  static const _historyBatchSize = 4;
  final SalesOrder order;
  final bool strictCustomer;
  final bool Function() _isCurrent;
  final http.Client? _client;
  bool _closed = false;
  final _closedEvents = StreamController<void>.broadcast();
  Future<BranchCredential>? _credential;
  final _lists = <SalesOrderDocumentKind, Future<List<Map<String, dynamic>>>>{};
  final _details =
      <(SalesOrderDocumentKind, String), Future<Map<String, dynamic>>>{};
  final _versions = {for (final kind in SalesOrderDocumentKind.values) kind: 0};

  int revision(SalesOrderDocumentKind kind) => _versions[kind]!;
  bool get isActive => !_closed && _isCurrent();
  Stream<void> get closed => _closedEvents.stream;

  void invalidate(SalesOrderDocumentKind kind) {
    _versions.update(kind, (version) => version + 1);
    _lists.remove(kind);
    _details.removeWhere((key, _) => key.$1 == kind);
  }

  void clear() {
    _credential = null;
    for (final kind in SalesOrderDocumentKind.values) {
      invalidate(kind);
    }
  }

  void close() {
    if (_closed) return;
    _closed = true;
    clear();
    _closedEvents.close();
  }

  Future<SalesOrderDetail> loadOrder() async {
    final data = _object(await _get('Sales Order', name: order.name));
    if (data['name'] != order.name) {
      throw const FormatException('Identitas pesanan tidak sesuai.');
    }
    _validateCustomer(data);
    return SalesOrderDetail.fromErpJson(data);
  }

  Future<List<Map<String, dynamic>>> list(SalesOrderDocumentKind kind) =>
      _cached(_lists, kind, () => _list(kind, _versions[kind]!));

  Future<List<Map<String, dynamic>>> _list(
    SalesOrderDocumentKind kind,
    int version,
  ) async {
    final documents = <String, Map<String, dynamic>>{};
    final fullPages = <String>{};
    var offset = 0;
    while (true) {
      final data = await _get(
        kind.doctype,
        query: {
          'filters': jsonEncode([
            ['${kind.doctype} Item', kind.orderField, '=', order.name],
            ['docstatus', '=', 1],
          ]),
          'fields': jsonEncode(kind.fields),
          'order_by': kind.orderBy,
          'limit_page_length': '$_pageSize',
          'limit_start': '$offset',
        },
      );
      _checkVersion(kind, version);
      if (data is! List) {
        throw const FormatException('Daftar dokumen tidak valid.');
      }
      final pageNames = <String>[];
      for (final raw in data) {
        final row = _object(raw);
        _validateCustomer(row);
        final document = erpDocumentHeader(kind, row);
        final name = document['document'] as String;
        pageNames.add(name);
        documents.putIfAbsent(name, () => Map.unmodifiable(document));
      }
      if (data.length < _pageSize) return List.unmodifiable(documents.values);
      if (!fullPages.add(jsonEncode(pageNames))) {
        throw const FormatException('Halaman dokumen ERP terulang.');
      }
      offset += data.length;
    }
  }

  Future<Map<String, dynamic>> document(
    SalesOrderDocumentKind kind,
    String name, {
    bool refresh = false,
  }) async {
    final version = _versions[kind]!;
    final related = await list(kind);
    _checkVersion(kind, version);
    if (!related.any((row) => row['document'] == name)) {
      throw const SalesOrderApiException(
        'Dokumen tidak terkait dengan pesanan ini.',
      );
    }
    final key = (kind, name);
    if (refresh) _details.remove(key);
    return _cached(_details, key, () async {
      final data = _object(await _get(kind.doctype, name: name));
      _checkVersion(kind, version);
      _validateCustomer(data);
      if (data['name'] != name) {
        throw const FormatException('Identitas dokumen tidak sesuai.');
      }
      return Map.unmodifiable(erpDocumentDetail(kind, data, order.name));
    });
  }

  Future<List<SalesOrderItemHistory>> history(
    SalesOrderDocumentKind kind,
    String rowId,
  ) async {
    final version = _versions[kind]!;
    final related = await list(kind);
    final rows = <SalesOrderItemHistory>[];
    for (var start = 0; start < related.length; start += _historyBatchSize) {
      _checkVersion(kind, version);
      final group = await Future.wait(
        related
            .skip(start)
            .take(_historyBatchSize)
            .map((row) => document(kind, row['document'] as String)),
      );
      _checkVersion(kind, version);
      for (final detail in group) {
        rows.addAll(erpItemHistory(detail, order.name, rowId));
      }
    }
    _checkVersion(kind, version);
    return List.unmodifiable(rows);
  }

  Future<T> _cached<K, T>(
    Map<K, Future<T>> cache,
    K key,
    Future<T> Function() load,
  ) async {
    _checkScope();
    final request = cache.putIfAbsent(key, load);
    try {
      final result = await request;
      _checkScope();
      return result;
    } catch (_) {
      if (identical(cache[key], request)) cache.remove(key);
      rethrow;
    }
  }

  Future<Object?> _get(
    String doctype, {
    String? name,
    Map<String, String>? query,
  }) async {
    _checkScope();
    final client = _client ?? http.Client();
    try {
      final lookup = _credential ??= BranchCredentialService()
          .fetchCredentialById(order.branchId, client: client);
      final BranchCredential credential;
      try {
        credential = await lookup;
      } catch (_) {
        if (identical(_credential, lookup)) _credential = null;
        rethrow;
      }
      _checkScope();
      try {
        return await fetchErpResource(
          client: client,
          credential: credential,
          doctype: doctype,
          name: name,
          query: query,
          isCurrent: () => isActive,
        );
      } on SalesOrderApiException catch (error) {
        if ((error.statusCode == 401 || error.statusCode == 403) &&
            identical(_credential, lookup)) {
          _credential = null;
        }
        rethrow;
      }
    } finally {
      if (_client == null) client.close();
    }
  }

  void _checkScope() {
    if (!isActive) {
      throw StateError('Sesi pesanan sudah berubah.');
    }
    if (order.branchId <= 0 ||
        order.name == '-' ||
        order.name.isEmpty ||
        order.customer.trim().isEmpty ||
        order.customer == '-') {
      throw const SalesOrderApiException('Identitas pesanan tidak lengkap.');
    }
  }

  void _checkVersion(SalesOrderDocumentKind kind, int version) {
    _checkScope();
    if (_versions[kind] != version) {
      throw StateError('Permintaan dokumen sudah berubah.');
    }
  }

  void _validateCustomer(Map<String, dynamic> row) {
    if (![row['customer'], if (!strictCustomer) row['customer_name']].any(
      (value) => value is String && value.trim() == order.customer.trim(),
    )) {
      throw const SalesOrderApiException(
        'Data ERP tidak sesuai dengan customer pesanan.',
        statusCode: 403,
      );
    }
  }

  static Map<String, dynamic> _object(Object? value) {
    if (value is Map<String, dynamic>) return value;
    throw const FormatException('Objek respons ERP tidak valid.');
  }
}

Future<Object?> fetchErpResource({
  required http.Client client,
  required BranchCredential credential,
  required String doctype,
  required bool Function() isCurrent,
  String? name,
  Map<String, String>? query,
}) async {
  if (!isCurrent()) throw StateError('Sesi ERP berubah.');
  if (name == '.' || name == '..' || name == '') {
    throw const FormatException('Nomor dokumen tidak valid.');
  }
  final root = Uri.parse(credential.url);
  final uri = root.replace(
    pathSegments: [
      ...root.pathSegments.where((segment) => segment.isNotEmpty),
      'api',
      'resource',
      doctype,
      if (name != null) name,
    ],
    queryParameters: query,
  );
  final request = http.Request('GET', uri)
    ..followRedirects = false
    ..headers.addAll({
      'Accept': 'application/json',
      'Authorization': 'token ${credential.token}',
    });
  final response = await client
      .send(request)
      .then(http.Response.fromStream)
      .timeout(ApiConfig.connectionTimeout);
  if (!isCurrent()) throw StateError("Sesi ERP berubah.");
  if (response.statusCode != 200) {
    throw SalesOrderApiException(
      'Data ERP gagal dimuat (HTTP ${response.statusCode}).',
      statusCode: response.statusCode,
    );
  }
  final Object? decoded;
  try {
    decoded = jsonDecode(utf8.decode(response.bodyBytes));
  } on FormatException {
    throw const FormatException('ERP mengirim respons JSON yang tidak valid.');
  }
  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Respons ERP tidak valid.');
  }
  return decoded['data'];
}
