import 'dart:convert';

import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/core/network/http_request_handler.dart';
import 'package:ekaplus_ekatunggal/core/network/network_exceptions.dart';
import 'package:ekaplus_ekatunggal/core/utils/session_manager.dart';
import 'package:ekaplus_ekatunggal/features/member/data/repositories/customer_context_resolver.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/repositories/customer_context_repository.dart';
import 'package:http/http.dart' as http;

class CustomerContextRepositoryImpl implements CustomerContextRepository {
  CustomerContextRepositoryImpl({required this.client});

  final http.Client client;

  @override
  bool get isDemo => false;

  @override
  String get dataMode => 'customer-context:api';

  @override
  Future<CustomerContextResult> load() async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/resource/member_of/method/memberofusertreeme',
    );

    Future<http.Response> request() async {
      final token = await SessionManager.getToken();
      if (token == null || token.isEmpty) throw const UnauthorizedException();
      return client.post(
        uri,
        headers: {...ApiConfig.headers, 'Authorization': 'Bearer $token'},
        body: '{}',
      );
    }

    final response = await HttpRequestHandler.send(
      request,
      retryOnUnauthorized: () async {
        if (!await SessionManager.refreshToken()) {
          throw const UnauthorizedException();
        }
        return request();
      },
      defaultServerMessage: 'Gagal memuat perusahaan aktif',
    );
    final envelope = jsonDecode(utf8.decode(response.bodyBytes));
    if (envelope is! Map<String, dynamic>) {
      throw const FormatException('Respons perusahaan aktif tidak valid');
    }
    if (envelope['status'] != 'success') {
      throw ServerException(
        message:
            envelope['message']?.toString() ?? 'Gagal memuat perusahaan aktif',
        code: envelope['code']?.toString(),
      );
    }
    final data = envelope['data'];
    if (data is! Map<String, dynamic> || data['items'] is! List) {
      throw const FormatException('Daftar perusahaan aktif tidak valid');
    }

    return CustomerContextResult(
      contexts: CustomerContextResolver.resolve(data['items'] as List),
      companies: const [],
    );
  }
}
