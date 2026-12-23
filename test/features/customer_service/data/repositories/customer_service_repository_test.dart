import 'package:ekaplus_ekatunggal/core/config/api_config.dart';
import 'package:ekaplus_ekatunggal/core/network/network_exceptions.dart';
import 'package:ekaplus_ekatunggal/features/customer_service/data/repositories/customer_service_repository.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const uuid = '1d89acd2-0b24-4b46-89ad-1e68a4bd6c3c';

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({'auth_token': 'test-token'});
  });

  test('downloads attachment bytes with the session token', () async {
    final imageBytes = [137, 80, 78, 71];
    final repository = CustomerServiceRepository(
      client: MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url, Uri.parse('${ApiConfig.baseUrl}/files/$uuid'));
        expect(request.headers['authorization'], 'Bearer test-token');
        expect(request.followRedirects, isFalse);
        return http.Response.bytes(imageBytes, 200);
      }),
    );
    addTearDown(repository.close);

    expect(await repository.getAttachmentImage(uuid), imageBytes);
  });

  test('reports denied access to a private attachment', () async {
    final repository = CustomerServiceRepository(
      client: MockClient((_) async => http.Response('Forbidden', 403)),
    );
    addTearDown(repository.close);

    await expectLater(
      repository.getAttachmentImage('/files/$uuid'),
      throwsA(
        isA<ServerException>().having((e) => e.statusCode, 'status', 403),
      ),
    );
  });

  test(
    'rejects attachment URLs on another host before sending a request',
    () async {
      final repository = CustomerServiceRepository(
        client: MockClient((_) async => fail('Unexpected attachment request')),
      );
      addTearDown(repository.close);

      await expectLater(
        repository.getAttachmentImage('https://example.com/files/$uuid'),
        throwsFormatException,
      );
    },
  );
}
