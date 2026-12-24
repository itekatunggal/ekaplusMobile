import 'dart:convert';

import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/core/network/http_request_handler.dart';
import 'package:ekaplus_ekatunggal/core/network/network_exceptions.dart';
import 'package:ekaplus_ekatunggal/core/utils/session_manager.dart';
import 'package:ekaplus_ekatunggal/features/member/domain/entities/customer_context.dart';
import 'package:ekaplus_ekatunggal/features/promotion/data/models/promotion_model.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/entities/promotion.dart';
import 'package:ekaplus_ekatunggal/features/promotion/domain/repositories/promotion_repository.dart';
import 'package:http/http.dart' as http;

class PromotionRepositoryImpl implements PromotionRepository {
  PromotionRepositoryImpl(this._client);

  final http.Client _client;

  @override
  Future<List<Promotion>> getPromotions({
    required CustomerContext scope,
  }) async {
    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/resource/promo/method/get_promos_by_scope',
    );
    final body = jsonEncode({'level': scope.refType.name, 'id': scope.refId});

    Future<http.Response> request() async {
      final token = await SessionManager.getToken();
      if (token == null || token.isEmpty) throw const UnauthorizedException();
      return _client.post(
        uri,
        headers: {...ApiConfig.headers, 'Authorization': 'Bearer $token'},
        body: body,
      );
    }

    const failureMessage = 'Gagal memuat promo';
    final response = await HttpRequestHandler.send(
      request,
      retryOnUnauthorized: () async {
        if (!await SessionManager.refreshToken()) {
          throw const UnauthorizedException();
        }
        return request();
      },
      defaultServerMessage: failureMessage,
    );
    final envelope = jsonDecode(utf8.decode(response.bodyBytes));
    if (envelope is! Map<String, dynamic>) {
      throw const FormatException('Respons promo tidak valid');
    }
    if (envelope['status'] != 'success') {
      throw ServerException(
        message: envelope['message']?.toString() ?? failureMessage,
        code: envelope['code']?.toString(),
      );
    }
    final data = envelope['data'];
    if (data is! Map<String, dynamic> || data['data'] is! List) {
      throw const FormatException('Daftar promo tidak valid');
    }
    return (data['data'] as List)
        .cast<Map<String, dynamic>>()
        .map(PromotionModel.fromApiJson)
        .toList(growable: false);
  }
}
