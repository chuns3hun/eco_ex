import 'dart:convert';

import 'package:app/core/api_client.dart';
import 'package:app/core/api_config.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// 한글이 든 JSON을 UTF-8 바이트로 돌려주는 응답
http.Response jsonResponse(Object? body, int status) => http.Response.bytes(
  utf8.encode(jsonEncode(body)),
  status,
  headers: {'content-type': 'application/json'},
);

void main() {
  // 저장된 토큰이 없는 상태로 시작한다.
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('서버 주소, 테스트에서는 더미 모드(flutter_test_config)', () {
    expect(ApiConfig.baseUrl, 'http://34.64.156.240:8000/api/v1');
    expect(ApiConfig.useDummy, isTrue);
    expect(ApiConfig.timeout, const Duration(seconds: 15));
  });

  group('ApiClient 성공', () {
    test('GET: 주소를 붙이고 한글 JSON을 깨지지 않게 읽는다', () async {
      final client = ApiClient(
        client: MockClient((request) async {
          if (request.method != 'GET') return http.Response('', 405);
          expect(
            request.url.toString(),
            'http://34.64.156.240:8000/api/v1/health/',
          );
          expect(request.headers.containsKey('Authorization'), isFalse);
          return jsonResponse({'status': 'ok', 'name': '에코엑스'}, 200);
        }),
      );

      final json = await client.get('/health/');

      expect(json, {'status': 'ok', 'name': '에코엑스'});
    });

    test('POST: 본문을 JSON으로 보낸다', () async {
      final client = ApiClient(
        client: MockClient((request) async {
          if (request.method != 'POST') return http.Response('', 405);
          expect(request.headers['Content-Type'], contains('application/json'));
          expect(jsonDecode(request.body), {'title': '철제 선반'});
          return jsonResponse({'id': 1}, 201);
        }),
      );

      expect(await client.post('/items/', body: {'title': '철제 선반'}), {'id': 1});
    });

    test('postMultipart: 글자 칸과 파일을 multipart로, 토큰도 붙인다', () async {
      final client = ApiClient(
        readToken: () async => 'abc123',
        client: MockClient((request) async {
          if (request.method != 'POST') return http.Response('', 405);
          expect(request.url.path, '/api/v1/materials/');
          expect(
            request.headers['Content-Type'],
            startsWith('multipart/form-data; boundary='),
          );
          expect(request.headers['Authorization'], 'Bearer abc123');
          final body = utf8.decode(request.bodyBytes, allowMalformed: true);
          expect(body, contains('name="name"'));
          expect(body, contains('화이트 체어'));
          expect(body, contains('name="photo"; filename="pubspec.yaml"'));
          return jsonResponse({'material_id': 1}, 201);
        }),
      );

      // 폰 안의 사진 대신 프로젝트의 파일 하나를 보낸다 (파일을 새로 만들지 않음)
      final json = await client.postMultipart(
        '/materials/',
        fields: {'name': '화이트 체어'},
        files: {'photo': 'pubspec.yaml'},
      );
      expect(json, {'material_id': 1});
    });

    test('postMultipart: 파일을 읽을 수 없으면 보내지 않고 안내', () async {
      var sent = false;
      final client = ApiClient(
        readToken: () async => null,
        client: MockClient((_) async {
          sent = true;
          return jsonResponse({}, 201);
        }),
      );

      await expectLater(
        client.postMultipart('/materials/', files: {'photo': 'no_such.jpg'}),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            ApiClient.fileError,
          ),
        ),
      );
      expect(sent, isFalse);
    });

    test('토큰이 있으면 Bearer 헤더를 붙인다', () async {
      final client = ApiClient(
        readToken: () async => 'abc123',
        client: MockClient((request) async {
          expect(request.headers['Authorization'], 'Bearer abc123');
          return jsonResponse({}, 200);
        }),
      );

      await client.get('/me/');
    });

    test('본문이 없으면 null을 돌려준다', () async {
      final client = ApiClient(
        client: MockClient((_) async => http.Response('', 204)),
      );

      expect(await client.get('/empty/'), isNull);
    });
  });

  group('ApiClient 실패 메시지', () {
    Future<ApiException> failWith(http.Response response) async {
      final client = ApiClient(client: MockClient((_) async => response));
      try {
        await client.get('/x/');
      } on ApiException catch (e) {
        return e;
      }
      fail('ApiException이 나와야 한다');
    }

    test('401 / 403 / 404 / 500', () async {
      expect(
        (await failWith(jsonResponse({}, 401))).message,
        ApiClient.unauthorizedError,
      );
      expect(
        (await failWith(jsonResponse({}, 403))).message,
        ApiClient.forbiddenError,
      );
      // 403에 서버 안내가 있으면 그대로 보여 준다
      expect(
        (await failWith(jsonResponse({'detail': '내 주문만 완료할 수 있습니다.'}, 403)))
            .message,
        '내 주문만 완료할 수 있습니다.',
      );
      expect(
        (await failWith(jsonResponse({}, 404))).message,
        ApiClient.notFoundError,
      );
      final e500 = await failWith(
        http.Response.bytes(utf8.encode('<html>오류</html>'), 500),
      );
      expect(e500.message, ApiClient.serverError);
      expect(e500.statusCode, 500);
    });

    test('400: 서버가 보낸 detail을 그대로 보여 준다', () async {
      final e = await failWith(jsonResponse({'detail': '가격을 입력해 주세요.'}, 400));
      expect(e.message, '가격을 입력해 주세요.');
      expect(e.statusCode, 400);
    });

    test('400: 안내가 없으면 기본 메시지', () async {
      final e = await failWith(
        jsonResponse({
          'price': ['필수'],
        }, 400),
      );
      expect(e.message, ApiClient.badRequestError);
    });

    test('400 칸별 오류는 fieldErrors에 담긴다 (v1 중복 가입 응답)', () async {
      final e = await failWith(
        jsonResponse({
          'email': ['이메일을(를) 가진 company member이(가) 이미 존재합니다.'],
          'business_number': ['사업자등록번호는 - 없이 숫자 10자리로 입력해 주세요.'],
        }, 400),
      );
      expect(e.statusCode, 400);
      expect(e.message, ApiClient.badRequestError); // 기존 동작 그대로
      expect(e.fieldErrors['email'], [
        '이메일을(를) 가진 company member이(가) 이미 존재합니다.',
      ]);
      expect(e.fieldErrors['business_number'], hasLength(1));
    });

    test('detail만 있는 400과 그 밖의 실패는 fieldErrors가 비어 있다', () async {
      final detail = await failWith(jsonResponse({'detail': '안내'}, 400));
      expect(detail.message, '안내');
      expect(detail.fieldErrors, isEmpty);

      final server = await failWith(
        jsonResponse({
          'email': ['x'],
        }, 500),
      );
      expect(server.fieldErrors, isEmpty);
    });

    test('성공 응답이 JSON이 아니면 읽을 수 없다고 알린다', () async {
      final e = await failWith(http.Response('not json', 200));
      expect(e.message, ApiClient.formatError);
    });

    test('서버에 연결하지 못하면 연결 메시지', () async {
      final client = ApiClient(
        client: MockClient((_) async => throw http.ClientException('refused')),
      );
      await expectLater(
        client.get('/x/'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            ApiClient.connectionError,
          ),
        ),
      );
    });

    test('대기 시간을 넘으면 시간 초과 메시지', () async {
      final client = ApiClient(
        timeout: const Duration(milliseconds: 50),
        client: MockClient((_) async {
          await Future<void>.delayed(const Duration(milliseconds: 300));
          return jsonResponse({}, 200);
        }),
      );
      await expectLater(
        client.get('/slow/'),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            ApiClient.timeoutError,
          ),
        ),
      );
    });
  });

  test('로그인 만료: 토큰을 붙인 요청의 401만 알린다 (로그인 요청·토큰 없음은 제외)', () async {
    var calls = 0;
    ApiClient.onSessionExpired = () => calls++;
    addTearDown(() => ApiClient.onSessionExpired = null);

    Future<void> send(String path, {String? token}) async {
      final client = ApiClient(
        readToken: () async => token,
        client: MockClient((_) async => jsonResponse({}, 401)),
      );
      try {
        await client.post(path);
      } on ApiException {
        // 401은 그대로 ApiException으로도 나온다
      }
    }

    await send('/orders/', token: 'expired'); // 만료된 토큰 → 알림
    expect(calls, 1);
    await send('/auth/login/', token: 'old'); // 로그인 요청의 401(비밀번호 틀림) → 알리지 않음
    await send('/orders/'); // 토큰 없이 401 → 알리지 않음
    expect(calls, 1);
  });
}
