import 'package:app/core/api_client.dart';
import 'package:app/features/health/health_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  // 저장된 토큰이 없는 상태로 시작한다.
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('더미 모드: 서버에 요청하지 않고 더미 데이터로 확인한다', () async {
    var requests = 0;
    final service = HealthService(
      useDummy: true,
      client: ApiClient(
        client: MockClient((_) async {
          requests++;
          return http.Response('', 500);
        }),
      ),
    );

    expect(await service.checkServer(), isTrue);
    expect(requests, 0);
  });

  test('더미 모드 끔: GET /health/ 로 서버에 요청한다', () async {
    final service = HealthService(
      useDummy: false,
      client: ApiClient(
        client: MockClient((request) async {
          if (request.method != 'GET' ||
              !request.url.path.endsWith('/health/')) {
            return http.Response('', 404);
          }
          return http.Response('{"status":"ok"}', 200);
        }),
      ),
    );

    expect(await service.checkServer(), isTrue);
  });

  test('더미 모드 끔: 서버에 연결하지 못하면 한국어 메시지 오류', () async {
    final service = HealthService(
      useDummy: false,
      client: ApiClient(
        client: MockClient((_) async => throw http.ClientException('refused')),
      ),
    );

    await expectLater(
      service.checkServer(),
      throwsA(
        isA<ApiException>().having(
          (e) => e.message,
          'message',
          ApiClient.connectionError,
        ),
      ),
    );
  });
}
