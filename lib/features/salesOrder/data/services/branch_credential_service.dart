import 'package:ekaplus_ekatunggal/core/network/network_exceptions.dart'
    show ServerException, UnauthorizedException;
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/core/utils/session_manager.dart';

class BranchCredential {
  final String branchName;
  final String token;
  final String url;

  const BranchCredential({
    required this.branchName,
    required this.token,
    required this.url,
  });

  factory BranchCredential.fromJson(Map<String, dynamic> json) {
    return BranchCredential(
      branchName: json['branch_name'] ?? json['name'] ?? '',
      token: json['token'] ?? '',
      url: json['url'] ?? '',
    );
  }
}

class BranchCredentialService {
  Future<BranchCredential> fetchCredentialById(
    int branchId, {
    required http.Client client,
  }) async {
    final uri = Uri.parse('${ApiConfig.baseUrl}/api/resource/branch/$branchId')
        .replace(
          queryParameters: {
            'spec': jsonEncode({
              'fields': ['id', 'city', 'url', 'token'],
            }),
          },
        );

    Future<http.Response> request() async {
      final token = await SessionManager.getToken();
      if (token == null || token.isEmpty) {
        throw const UnauthorizedException();
      }
      final request = http.Request('GET', uri)
        ..followRedirects = false
        ..headers.addAll({
          ...ApiConfig.headers,
          'Authorization': 'Bearer $token',
        });
      return http.Response.fromStream(await client.send(request));
    }

    var response = await request().timeout(ApiConfig.connectionTimeout);
    if (response.statusCode == 401 &&
        await SessionManager.refreshToken().timeout(
          ApiConfig.connectionTimeout,
        )) {
      response = await request().timeout(ApiConfig.connectionTimeout);
    }
    if (response.statusCode != 200) {
      throw ServerException(statusCode: response.statusCode);
    }
    final envelope = jsonDecode(utf8.decode(response.bodyBytes));
    final data = envelope is Map ? envelope['data'] : null;
    if (data is! Map<String, dynamic> ||
        envelope['status'] != 'success' ||
        data['id'] != branchId) {
      throw const FormatException('Konfigurasi cabang tidak valid');
    }
    final url = data['url'];
    final token = data['token'];
    final host = url is String ? Uri.tryParse(url.trim()) : null;
    if (host == null ||
        host.scheme != 'https' ||
        host.host.isEmpty ||
        host.userInfo.isNotEmpty ||
        host.hasQuery ||
        host.hasFragment ||
        token is! String ||
        token.trim().isEmpty ||
        RegExp(r'[\r\n]').hasMatch(token)) {
      throw const FormatException('Koneksi cabang tidak valid');
    }
    return BranchCredential(
      branchName: data['city']?.toString() ?? '',
      token: token.trim(),
      url: host.toString(),
    );
  }

  Future<BranchCredential?> fetchCredential(String branchName) async {
    final spec = jsonEncode({
      "filters": [
        ["branch_name", "=", branchName],
      ],
      "fields": ["name", "branch_name", "token", "url"],
    });

    final uri = Uri.parse(
      '${ApiConfig.baseUrl}/api/resource/branch?spec=${Uri.encodeComponent(spec)}',
    );

    try {
      final response = await http.get(uri, headers: ApiConfig.headers);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final list = data['data'] as List?;
        if (list != null && list.isNotEmpty) {
          return BranchCredential.fromJson(list.first);
        } else {}
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
