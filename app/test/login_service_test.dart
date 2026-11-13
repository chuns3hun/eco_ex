import 'dart:convert';

import 'package:app/core/api_client.dart';
import 'package:app/features/login/dummy_account_store.dart';
import 'package:app/features/login/login_service.dart';
import 'package:app/models/login_texts.dart';
import 'package:app/models/member_type.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Matcher throwsApiMessage(String message) =>
    throwsA(isA<ApiException>().having((e) => e.message, 'message', message));

http.Response jsonResponse(Object? body, int status) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    DummyAccountStore.reset(); // 테스트마다 처음 2개 계정으로
  });

  group('더미 모드', () {
    var requests = 0;
    LoginService dummyService() => LoginService(
      useDummy: true,
      dummyDelay: Duration.zero,
      client: ApiClient(
        client: MockClient((_) async {
          requests++;
          return http.Response('', 500);
        }),
      ),
    );

    setUp(() => requests = 0);

    test('더미 계정은 개인 1개, 기업 1개', () {
      final types = DummyAccountStore.accounts.map((a) => a.memberType);
      expect(types, [MemberType.individual, MemberType.company]);
    });

    test('이메일은 대소문자·앞뒤 공백을 구분하지 않는다 (회원가입 PRD 10-18)', () async {
      final result = await dummyService().login(
        email: 'Company@EcoEx.com',
        password: 'test1234',
        memberType: MemberType.company,
      );
      expect(result.name, '(주)그린전시');
    });

    test('저장소에 새로 더한 계정으로 로그인할 수 있다 (회원가입 → 로그인)', () async {
      DummyAccountStore.add(
        email: 'new@ecoex.com',
        password: 'abc12345',
        memberType: MemberType.individual,
        name: '새회원',
      );

      final result = await dummyService().login(
        email: 'new@ecoex.com',
        password: 'abc12345',
        memberType: MemberType.individual,
      );
      expect(result.name, '새회원');
      expect(result.memberId, 2);
    });

    test('개인 계정 + 개인 탭: 성공, 서버에 요청하지 않는다', () async {
      final result = await dummyService().login(
        email: 'personal@ecoex.com',
        password: 'test1234',
        memberType: MemberType.individual,
      );

      expect(result.memberType, MemberType.individual);
      expect(result.name, '김에코');
      expect(result.accessToken, isNotEmpty);
      expect(result.refreshToken, isNotEmpty);
      expect(requests, 0);
    });

    test('기업 계정 + 기업 탭: 성공', () async {
      final result = await dummyService().login(
        email: 'company@ecoex.com',
        password: 'test1234',
        memberType: MemberType.company,
      );

      expect(result.memberType, MemberType.company);
      expect(result.name, '(주)그린전시');
      expect(result.memberId, 1);
    });

    test('비밀번호가 틀리면 로그인 문구', () {
      expect(
        dummyService().login(
          email: 'company@ecoex.com',
          password: 'wrong',
          memberType: MemberType.company,
        ),
        throwsApiMessage(LoginTexts.wrongCredentials),
      );
    });

    test('없는 이메일이면 로그인 문구', () {
      expect(
        dummyService().login(
          email: 'nobody@ecoex.com',
          password: 'test1234',
          memberType: MemberType.individual,
        ),
        throwsApiMessage(LoginTexts.wrongCredentials),
      );
    });

    test('기업 계정으로 개인 탭에서 로그인하면 같은 로그인 문구 (PRD 10-4)', () {
      expect(
        dummyService().login(
          email: 'company@ecoex.com',
          password: 'test1234',
          memberType: MemberType.individual,
        ),
        throwsApiMessage(LoginTexts.wrongCredentials),
      );
    });
  });

  group('서버 모드', () {
    LoginService serverService(MockClientHandler handler) => LoginService(
      useDummy: false,
      client: ApiClient(client: MockClient(handler)),
    );

    // archive/v1 서버 로그인 응답 모양
    final okJson = {
      'access': 'a',
      'refresh': 'r',
      'member_type': 'company',
      'member_id': 3,
      'name': '(주)그린전시',
    };

    test('POST /auth/login/ 에 이메일·비밀번호·회원 종류를 보낸다', () async {
      final service = serverService((request) async {
        if (request.method != 'POST' ||
            !request.url.path.endsWith('/auth/login/')) {
          return http.Response('', 404);
        }
        expect(jsonDecode(request.body), {
          'email': 'company@ecoex.com',
          'password': 'pw',
          'member_type': 'company',
        });
        return jsonResponse(okJson, 200);
      });

      final result = await service.login(
        email: 'company@ecoex.com',
        password: 'pw',
        memberType: MemberType.company,
      );
      expect(result.name, '(주)그린전시');
      expect(result.memberId, 3);
    });

    test('401이면 "로그인이 필요합니다." 대신 로그인 문구', () {
      final service = serverService((_) async => jsonResponse({}, 401));
      expect(
        service.login(
          email: 'a@b.com',
          password: 'pw',
          memberType: MemberType.company,
        ),
        throwsApiMessage(LoginTexts.wrongCredentials),
      );
    });

    test('서버 오류·연결 실패는 공통 ApiClient 문구 그대로', () async {
      final down = serverService((_) async => jsonResponse({}, 500));
      await expectLater(
        down.login(email: 'a', password: 'b', memberType: MemberType.company),
        throwsApiMessage(ApiClient.serverError),
      );

      final offline = serverService(
        (_) async => throw http.ClientException('refused'),
      );
      await expectLater(
        offline.login(
          email: 'a',
          password: 'b',
          memberType: MemberType.company,
        ),
        throwsApiMessage(ApiClient.connectionError),
      );
    });

    test('응답 모양이 다르거나 모르는 회원 종류면 "서버 응답을 읽을 수 없습니다." (PRD 10-18)', () async {
      final noMember = serverService(
        (_) async => jsonResponse({'access': 'a'}, 200),
      );
      await expectLater(
        noMember.login(
          email: 'a',
          password: 'b',
          memberType: MemberType.company,
        ),
        throwsApiMessage(ApiClient.formatError),
      );

      final unknownType = serverService(
        (_) async => jsonResponse({...okJson, 'member_type': 'admin'}, 200),
      );
      await expectLater(
        unknownType.login(
          email: 'a',
          password: 'b',
          memberType: MemberType.company,
        ),
        throwsApiMessage(ApiClient.formatError),
      );
    });

    test('서버가 다른 회원 종류를 돌려주면 로그인 문구', () {
      final service = serverService((_) async => jsonResponse(okJson, 200));
      expect(
        service.login(
          email: 'a',
          password: 'b',
          memberType: MemberType.individual,
        ),
        throwsApiMessage(LoginTexts.wrongCredentials),
      );
    });
  });
}
