import 'dart:convert';

import 'package:app/core/api_client.dart';
import 'package:app/features/login/dummy_account_store.dart';
import 'package:app/features/signup/signup_service.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/signup_request.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

const individual = IndividualSignupRequest(
  name: '새회원',
  interestRegion: '경기도',
  interestCategory: '목재',
  email: 'new@ecoex.com',
  password: 'abc12345',
);

const company = CompanySignupRequest(
  companyName: '(주)새전시',
  businessNumber: '9876543210',
  managerName: '박대표',
  industry: '기타',
  email: 'newcompany@ecoex.com',
  password: 'abc12345',
);

http.Response jsonResponse(Object? body, int status) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), status);

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    DummyAccountStore.reset();
  });

  group('더미 모드', () {
    var requests = 0;
    SignupService dummy() => SignupService(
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

    test('개인 가입: 서버에 요청하지 않고 더미 계정에 더해진다', () async {
      await dummy().signup(individual);

      final added = DummyAccountStore.find(
        email: 'new@ecoex.com',
        memberType: MemberType.individual,
      );
      expect(added?.name, '새회원');
      expect(added?.memberId, 2);
      expect(requests, 0);
    });

    test('기업 가입: 이름은 상호명, 사업자등록번호도 기억한다', () async {
      await dummy().signup(company);

      final added = DummyAccountStore.find(
        email: 'newcompany@ecoex.com',
        memberType: MemberType.company,
      );
      expect(added?.name, '(주)새전시');
      expect(DummyAccountStore.hasBusinessNumber('9876543210'), isTrue);
    });

    test('같은 종류의 이메일이 있으면 400 + email 칸 오류 (v1 모양)', () async {
      const duplicated = IndividualSignupRequest(
        name: '김',
        interestRegion: '경기도',
        interestCategory: '목재',
        email: 'Personal@EcoEx.com', // 대소문자 달라도 같은 이메일
        password: 'abc12345',
      );

      await expectLater(
        dummy().signup(duplicated),
        throwsA(
          isA<ApiException>()
              .having((e) => e.statusCode, 'statusCode', 400)
              .having(
                (e) => e.fieldErrors['email']?.single,
                'email',
                contains('이미 존재'),
              ),
        ),
      );
    });

    test('다른 종류의 같은 이메일은 가입된다 (v1: 개인·기업은 다른 표)', () async {
      const otherType = CompanySignupRequest(
        companyName: '(주)A',
        businessNumber: '1112223333',
        managerName: '박',
        industry: '기타',
        email: 'personal@ecoex.com', // 개인 더미 계정의 이메일
        password: 'abc12345',
      );

      await dummy().signup(otherType);
      expect(
        DummyAccountStore.find(
          email: 'personal@ecoex.com',
          memberType: MemberType.company,
        ),
        isNotNull,
      );
    });

    test('사업자등록번호가 이미 있으면 business_number 칸 오류', () async {
      const duplicated = CompanySignupRequest(
        companyName: '(주)A',
        businessNumber: '1234567890', // 기업 더미 계정의 번호
        managerName: '박',
        industry: '기타',
        email: 'other@ecoex.com',
        password: 'abc12345',
      );

      await expectLater(
        dummy().signup(duplicated),
        throwsA(
          isA<ApiException>().having((e) => e.fieldErrors.keys, 'fields', [
            'business_number',
          ]),
        ),
      );
    });
  });

  group('서버 모드', () {
    test('개인·기업은 다른 주소로, v1 칸 이름으로 보낸다', () async {
      final seen = <String, Map<String, dynamic>>{};
      final service = SignupService(
        useDummy: false,
        client: ApiClient(
          readToken: () async => null,
          client: MockClient((request) async {
            if (request.method != 'POST') return http.Response('', 405);
            seen[request.url.path] =
                jsonDecode(request.body) as Map<String, dynamic>;
            return jsonResponse({'email': 'x'}, 201);
          }),
        ),
      );

      await service.signup(individual);
      await service.signup(company);

      expect(seen.keys, [
        '/api/v1/auth/individual/signup/',
        '/api/v1/auth/company/signup/',
      ]);
      expect(seen['/api/v1/auth/individual/signup/'], individual.toJson());
      expect(seen['/api/v1/auth/company/signup/']!['manager_name'], '박대표');
    });

    test('400 칸별 오류는 fieldErrors로 그대로 올라온다', () async {
      final service = SignupService(
        useDummy: false,
        client: ApiClient(
          readToken: () async => null,
          client: MockClient(
            (_) async => jsonResponse({
              'email': ['이메일을(를) 가진 individual member이(가) 이미 존재합니다.'],
            }, 400),
          ),
        ),
      );

      await expectLater(
        service.signup(individual),
        throwsA(
          isA<ApiException>().having(
            (e) => e.fieldErrors['email']?.single,
            'email',
            contains('이미 존재'),
          ),
        ),
      );
    });
  });
}
