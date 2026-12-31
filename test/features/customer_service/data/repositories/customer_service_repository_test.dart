import 'dart:convert';
import 'dart:io';
import 'package:hive/hive.dart';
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

  test(
    'history loads one page per request and rejects a changed owner',
    () async {
      final temp = await Directory.systemTemp.createTemp('feedback-pages');
      Hive.init(temp.path);
      final user = await Hive.openBox('auth_user_box');
      addTearDown(() async {
        await Hive.close();
        await temp.delete(recursive: true);
      });
      await user.put('current_user', {'id': 42});
      final pages = <int>[];
      final repository = CustomerServiceRepository(
        client: MockClient((request) async {
          final spec = jsonDecode(request.url.queryParameters['spec']!);
          expect(spec['filters'], [
            ['owner', '=', 42],
          ]);
          expect(spec['limit'], 20);
          final page = spec['page'] as int;
          pages.add(page);
          return http.Response(
            jsonEncode({
              'meta': {'last_page': 2},
              'data': [
                {'id': page, 'owner': 42, 'created_at': '2026-12-01'},
              ],
            }),
            200,
          );
        }),
      );
      addTearDown(repository.close);
      final first = await repository.getSubmissionsPage(1);
      expect(first.hasMore, isTrue);
      expect(pages, [1]);
      final second = await repository.getSubmissionsPage(
        2,
        expectedOwner: first.owner,
      );
      expect(second.hasMore, isFalse);
      expect(second.items.single.resourceId, 2);
      await user.put('current_user', {'id': 43});
      await expectLater(
        repository.getSubmissionsPage(2, expectedOwner: first.owner),
        throwsStateError,
      );
      expect(pages, [1, 2]);
    },
  );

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
