import 'dart:convert';
import 'dart:typed_data';

import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/core/network/http_request_handler.dart';
import 'package:ekaplus_ekatunggal/core/utils/session_manager.dart';
import 'package:ekaplus_ekatunggal/features/customer_service/domain/entities/customer_service_submission.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class FeedbackCategory {
  const FeedbackCategory({
    required this.id,
    required this.label,
    required this.type,
  });
  final int id;
  final String label;
  final String type;
}

class CustomerServiceRepository {
  CustomerServiceRepository({http.Client? client})
    : _client = client ?? http.Client();
  final http.Client _client;

  void close() => _client.close();

  Uri _uri(
    String resource, [
    String? id,
    Map<String, String>? query,
  ]) => Uri.parse(
    '${ApiConfig.baseUrl}/api/resource/$resource${id == null ? '' : '/$id'}',
  ).replace(queryParameters: query);

  Future<Map<String, String>> _headers() async {
    final token = await SessionManager.getToken();
    if (token == null || token.isEmpty) {
      throw StateError('Silakan masuk untuk menggunakan layanan pelanggan.');
    }
    return {...ApiConfig.headers, 'Authorization': 'Bearer $token'};
  }

  Future<Uint8List> getAttachmentImage(String reference) async {
    final baseUri = Uri.parse(ApiConfig.baseUrl);
    final fileUri = Uri.parse(reference.trim());
    final uri =
        fileUri.hasScheme ||
            fileUri.hasAuthority ||
            fileUri.path.startsWith('/files/') ||
            fileUri.path.startsWith('files/')
        ? baseUri.resolveUri(fileUri)
        : baseUri.resolve('files/${fileUri.toString()}');
    if (uri.scheme != baseUri.scheme ||
        uri.host != baseUri.host ||
        uri.port != baseUri.port ||
        uri.userInfo.isNotEmpty ||
        !uri.path.startsWith('/files/') ||
        uri.path == '/files/') {
      throw const FormatException('Referensi lampiran tidak valid.');
    }

    Future<http.Response> send() async {
      final headers = await _headers();
      final request = http.Request('GET', uri)
        ..followRedirects = false
        ..headers['Authorization'] = headers['Authorization']!
        ..headers['Accept'] = 'image/*, application/octet-stream';
      return http.Response.fromStream(await _client.send(request));
    }

    final response = await HttpRequestHandler.send(
      send,
      retryOnUnauthorized: () async {
        if (!await SessionManager.refreshToken()) {
          throw StateError('Sesi berakhir. Silakan masuk kembali.');
        }
        return send();
      },
    );
    return response.bodyBytes;
  }

  Future<Map<String, dynamic>> _request(
    String method,
    Uri uri, {
    Map<String, dynamic>? body,
  }) async {
    Future<http.Response> send() async {
      final headers = await _headers();
      if (method == 'POST') {
        return _client.post(uri, headers: headers, body: jsonEncode(body));
      }
      if (method == 'PUT') {
        return _client.put(uri, headers: headers, body: jsonEncode(body));
      }
      return _client.get(uri, headers: headers);
    }

    final response = await HttpRequestHandler.send(
      send,
      successCodes: const {200, 201, 204},
      retryOnUnauthorized: () async {
        if (!await SessionManager.refreshToken()) {
          throw StateError('Sesi berakhir. Silakan masuk kembali.');
        }
        return send();
      },
    );
    if (response.statusCode == 204 || response.body.trim().isEmpty) {
      return const {'status': 'success'};
    }
    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic> || json['status'] == 'error') {
      throw const FormatException('Respons layanan pelanggan tidak valid.');
    }
    return json;
  }

  Future<({List<Map<String, dynamic>> rows, bool hasMore})> _page(
    String resource, {
    required int page,
    required int limit,
    required List<dynamic> filters,
    required List<String> fields,
    List<List<String>>? orderBy,
  }) async {
    final spec = {
      'fields': fields,
      'page': page,
      'limit': limit,
      'filters': filters,
      if (orderBy != null) 'order_by': orderBy,
    };
    final json = await _request(
      'GET',
      _uri(resource, null, {'spec': jsonEncode(spec)}),
    );
    final data = json['data'];
    if (data is! List) {
      throw const FormatException('Daftar layanan pelanggan tidak valid.');
    }
    final rows = data.cast<Map<String, dynamic>>();
    final meta = json['meta'];
    final perPage = meta is Map
        ? int.tryParse('${meta['per_page']}') ?? limit
        : limit;
    final lastPage = meta is Map ? int.tryParse('${meta['last_page']}') : null;
    final hasMore = lastPage != null ? page < lastPage : rows.length >= perPage;
    return (rows: rows, hasMore: rows.isNotEmpty && hasMore);
  }

  Future<List<Map<String, dynamic>>> _list(
    String resource, {
    required List<dynamic> filters,
    required List<String> fields,
  }) async {
    final result = <Map<String, dynamic>>[];
    for (var page = 1; page <= 20; page++) {
      final batch = await _page(
        resource,
        page: page,
        limit: 100,
        filters: filters,
        fields: fields,
      );
      result.addAll(batch.rows);
      if (!batch.hasMore) break;
    }
    return result;
  }

  Future<Map<String, dynamic>> _detail(String resource, Object id) async {
    final data = (await _request('GET', _uri(resource, '$id')))['data'];
    if (data is! Map) {
      throw const FormatException('Detail layanan pelanggan tidak valid.');
    }
    return Map<String, dynamic>.from(data);
  }

  Future<List<FeedbackCategory>> getCategories([
    CustomerServiceSubmissionType? type,
  ]) async {
    final filters = <List<dynamic>>[
      if (type != null)
        [
          'type',
          'in',
          [
            'All',
            type == CustomerServiceSubmissionType.feedback
                ? 'masukan'
                : 'kendala',
          ],
        ],
      ['disabled', '=', 0],
    ];
    final spec = {
      'fields': ['id', 'feedback_category_name', 'disabled', 'type'],
      'filters': filters,
    };
    final json = await _request(
      'GET',
      _uri('feedback_category', null, {'spec': jsonEncode(spec)}),
    );
    final rows = (json['data'] as List? ?? const []).whereType<Map>();
    return rows
        .map(
          (row) => FeedbackCategory(
            id: int.tryParse('${row['id']}') ?? 0,
            label: '${row['feedback_category_name'] ?? ''}',
            type: '${row['type'] ?? ''}',
          ),
        )
        .where((category) => category.id > 0 && category.label.isNotEmpty)
        .toList();
  }

  Future<void> createSubmission({
    required CustomerServiceSubmissionType type,
    required FeedbackCategory category,
    required String customerName,
    required String description,
    Uint8List? attachmentBytes,
    String? attachmentName,
  }) async {
    final payload = <String, dynamic>{
      'type': type == CustomerServiceSubmissionType.feedback
          ? 'Masukan'
          : 'Kendala',
      'category': category.id,
      'description': description,
      'customer_name': customerName,
    };
    if (attachmentBytes == null || attachmentName == null) {
      await _request('POST', _uri('feedback'), body: payload);
      return;
    }
    Future<http.Response> send() async {
      final headers = await _headers();
      final request = http.MultipartRequest('POST', _uri('feedback'));
      request.headers.addAll({
        'Accept': 'application/json',
        'Authorization': headers['Authorization']!,
      });
      request.fields.addAll(
        payload.map((key, value) => MapEntry(key, '$value')),
      );
      request.files.add(
        http.MultipartFile.fromBytes(
          'file_attachment',
          attachmentBytes,
          filename: attachmentName,
        ),
      );
      final streamed = await _client.send(request);
      return http.Response.fromStream(streamed);
    }

    await HttpRequestHandler.send(
      send,
      successCodes: const {200, 201},
      retryOnUnauthorized: () async {
        if (!await SessionManager.refreshToken()) {
          throw StateError('Sesi berakhir. Silakan masuk kembali.');
        }
        return send();
      },
    );
  }

  Future<({List<CustomerServiceSubmission> items, bool hasMore, String owner})>
  getSubmissionsPage(int page, {String? expectedOwner}) async {
    final user = await SessionManager.getCurrentUser();
    final userId = user?['id'];
    if (userId == null) {
      throw StateError('Silakan masuk untuk melihat riwayat.');
    }
    if (expectedOwner != null && expectedOwner != '$userId') {
      throw StateError('Sesi pelanggan berubah.');
    }
    final batch = await _page(
      'feedback',
      page: page,
      limit: 20,
      orderBy: const [
        ['created_at', 'desc'],
        ['id', 'desc'],
      ],
      fields: const [
        'id',
        'name',
        'description',
        'category',
        'category.feedback_category_name',
        'type',
        'status_feedback',
        'created_at',
        'owner',
      ],
      filters: [
        ['owner', '=', userId],
      ],
    );
    final items =
        batch.rows.map((row) => _parseSubmission(row, const {})).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return (items: items, hasMore: batch.hasMore, owner: '$userId');
  }

  Future<CustomerServiceSubmission?> getSubmissionById(String id) async {
    final feedbackId = int.tryParse(id);
    if (feedbackId == null || feedbackId <= 0) {
      throw const FormatException('Nomor pengajuan tidak valid.');
    }
    final user = await SessionManager.getCurrentUser();
    if (user?['id'] == null) {
      throw StateError('Silakan masuk untuk melihat riwayat.');
    }
    final row = await _detail('feedback', feedbackId);
    if ('${row['owner']}' != '${user!['id']}') return null;
    final categories = await getCategories();
    final categoryMap = {
      for (final item in categories) '${item.id}': item.label,
    };
    final messages = await _list(
      'feedback_message',
      fields: const [
        'id',
        'is_read',
        'message',
        'sender_type',
        'read_at',
        'feedback_message_attachment',
        'created_at',
      ],
      filters: [
        ['feedback', '=', feedbackId],
      ],
    );
    final parsed =
        messages
            .map(
              (item) => CustomerServiceMessage(
                id: int.tryParse('${item['id']}') ?? 0,
                message: '${item['message'] ?? item['content'] ?? ''}',
                senderType: '${item['sender_type'] ?? ''}',
                senderName: item['sender_name']?.toString(),
                sentAt: _date(item['created_at']),
                isRead: item['is_read'] == true || '${item['is_read']}' == '1',
              ),
            )
            .toList()
          ..sort((a, b) => a.sentAt.compareTo(b.sentAt));
    final fullName = '${user['full_name'] ?? ''}'.trim();
    final customerName = fullName.isNotEmpty
        ? fullName
        : '${user['first_name'] ?? ''} ${user['last_name'] ?? ''}'.trim();
    return _parseSubmission(row, categoryMap, parsed, customerName);
  }

  Future<void> markAdminMessagesRead(
    List<CustomerServiceMessage> messages,
  ) async {
    final unread = messages.where(
      (item) => item.id > 0 && !item.isCustomer && !item.isRead,
    );
    final readAt = DateFormat(
      'yyyy-MM-dd HH:mm:ss',
    ).format(DateTime.now().toUtc());
    await Future.wait(
      unread.map(
        (item) => _request(
          'PUT',
          _uri('feedback_message', '${item.id}'),
          body: {'is_read': 1, 'read_at': readAt},
        ),
      ),
    );
  }

  Future<void> sendReply(int feedbackId, String message) async {
    await _request(
      'POST',
      _uri('feedback_message'),
      body: {
        'feedback': feedbackId,
        'sender_type': 'Customer',
        'message': message,
      },
    );
  }

  CustomerServiceSubmission _parseSubmission(
    Map<String, dynamic> row,
    Map<String, String> categories, [
    List<CustomerServiceMessage> messages = const [],
    String customerName = '',
  ]) {
    final status = '${row['status_feedback'] ?? 'Menunggu'}';
    final type = '${row['type'] ?? ''}' == 'Kendala'
        ? CustomerServiceSubmissionType.complaint
        : CustomerServiceSubmissionType.feedback;
    final category = '${row['category'] ?? ''}';
    final joinedCategory =
        row['category.feedback_category_name'] ??
        (row['category'] is Map
            ? (row['category'] as Map)['feedback_category_name']
            : null);
    final attachment = row['file_attachment'];
    final attachmentReference = attachment is String ? attachment.trim() : '';
    return CustomerServiceSubmission(
      id: '${row['name'] ?? row['id'] ?? ''}',
      resourceId: int.tryParse('${row['id']}') ?? 0,
      type: type,
      status: status == 'Selesai'
          ? CustomerServiceSubmissionStatus.finished
          : status == 'Dibalas'
          ? CustomerServiceSubmissionStatus.replied
          : CustomerServiceSubmissionStatus.waiting,
      name: '${row['customer_name'] ?? customerName}',
      category: '${joinedCategory ?? categories[category] ?? category}',
      message: '${row['description'] ?? ''}',
      createdAt: _date(row['created_at']),
      attachmentReference: attachmentReference.isNotEmpty
          ? attachmentReference
          : null,
      repliedAt: row['last_reply_at'] == null
          ? null
          : _date(row['last_reply_at']),
      adminName: row['last_reply_by']?.toString(),
      messages: messages,
    );
  }

  DateTime _date(Object? value) =>
      DateTime.tryParse('${value ?? ''}')?.toLocal() ?? DateTime.now();
}
