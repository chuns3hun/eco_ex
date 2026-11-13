import 'dart:async';

import 'package:app/core/api_client.dart';
import 'package:app/core/token_storage.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/login/dummy_account_store.dart';
import 'package:app/features/login/login_provider.dart';
import 'package:app/features/login/login_service.dart';
import 'package:app/models/login_result.dart';
import 'package:app/models/login_texts.dart';
import 'package:app/models/member_type.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

/// 결과를 직접 정하는 가짜 서비스
class FakeLoginService extends LoginService {
  FakeLoginService(this.handler) : super(useDummy: true);

  final Future<LoginResult> Function(String email, MemberType type) handler;
  int calls = 0;

  @override
  Future<LoginResult> login({
    required String email,
    required String password,
    required MemberType memberType,
  }) {
    calls++;
    return handler(email, memberType);
  }
}

void main() {
  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
    DummyAccountStore.reset();
  });

  test('처음 탭을 받을 수 있다 (회원가입을 마치고 올 때)', () {
    final provider = LoginProvider(
      auth: AuthProvider(),
      initialMemberType: MemberType.company,
    );
    expect(provider.memberType, MemberType.company);
  });

  LoginProvider dummyProvider(AuthProvider auth) => LoginProvider(
    auth: auth,
    service: LoginService(useDummy: true, dummyDelay: Duration.zero),
  );

  test('처음: 개인 회원 탭, 로딩 아님, 오류 없음', () {
    final provider = dummyProvider(AuthProvider());
    expect(provider.memberType, MemberType.individual);
    expect(provider.isLoading, isFalse);
    expect(provider.errorMessage, isNull);
  });

  test('빈 칸이면 서버에 요청하지 않고 빈 칸 문구', () async {
    final service = FakeLoginService((_, _) => throw StateError('호출되면 안 됨'));
    final provider = LoginProvider(auth: AuthProvider(), service: service);

    expect(await provider.login(email: '', password: 'pw'), isFalse);
    expect(provider.errorMessage, LoginTexts.emptyFields);
    expect(await provider.login(email: '   ', password: 'pw'), isFalse);
    expect(await provider.login(email: 'a@b.com', password: ''), isFalse);
    expect(provider.errorMessage, LoginTexts.emptyFields);
    expect(service.calls, 0);
  });

  test('성공: AuthProvider에 회원 정보가 들어가고 토큰이 저장된다', () async {
    final storage = TokenStorage();
    final auth = AuthProvider(tokenStorage: storage);
    final provider = dummyProvider(auth)..selectMemberType(MemberType.company);

    final ok = await provider.login(
      email: '  company@ecoex.com ', // 이메일 앞뒤 공백은 지운다
      password: 'test1234',
    );

    expect(ok, isTrue);
    expect(provider.errorMessage, isNull);
    expect(provider.isLoading, isFalse);
    expect(auth.isCompany, isTrue);
    expect(auth.name, '(주)그린전시');
    expect(auth.memberId, 1); // 기업 더미 계정의 company_id
    expect(await storage.readAccessToken(), isNotNull);
    expect(await storage.readRefreshToken(), isNotNull);
  });

  test('실패: 서비스 문구를 보여 주고 로그인되지 않는다', () async {
    final auth = AuthProvider();
    final provider = dummyProvider(auth);

    final ok = await provider.login(
      email: 'personal@ecoex.com',
      password: 'wrong',
    );

    expect(ok, isFalse);
    expect(provider.errorMessage, LoginTexts.wrongCredentials);
    expect(auth.isLoggedIn, isFalse);
  });

  test('서버 연결 실패: 공통 ApiClient 문구', () async {
    final provider = LoginProvider(
      auth: AuthProvider(),
      service: FakeLoginService(
        (_, _) => throw const ApiException(ApiClient.connectionError),
      ),
    );

    await provider.login(email: 'a@b.com', password: 'pw');
    expect(provider.errorMessage, ApiClient.connectionError);
  });

  test('예상하지 못한 오류: 다시 시도 문구', () async {
    final provider = LoginProvider(
      auth: AuthProvider(),
      service: FakeLoginService((_, _) => throw StateError('boom')),
    );

    await provider.login(email: 'a@b.com', password: 'pw');
    expect(provider.errorMessage, LoginTexts.unknownError);
    expect(provider.isLoading, isFalse);
  });

  test('로딩 중: isLoading이 켜지고, 다시 눌러도 요청하지 않고, 탭도 바뀌지 않는다', () async {
    final pending = Completer<LoginResult>();
    final service = FakeLoginService((_, _) => pending.future);
    final provider = LoginProvider(auth: AuthProvider(), service: service);

    final first = provider.login(email: 'a@b.com', password: 'pw');
    expect(provider.isLoading, isTrue);

    expect(await provider.login(email: 'a@b.com', password: 'pw'), isFalse);
    provider.selectMemberType(MemberType.company);
    expect(provider.memberType, MemberType.individual);
    expect(service.calls, 1);

    pending.complete(
      const LoginResult(
        accessToken: 'a',
        refreshToken: 'r',
        memberType: MemberType.individual,
        memberId: 1,
        name: '김에코',
      ),
    );
    expect(await first, isTrue);
    expect(provider.isLoading, isFalse);
  });

  test('탭을 바꾸면 오류 문구가 지워진다', () async {
    final provider = dummyProvider(AuthProvider());
    await provider.login(email: '', password: '');
    expect(provider.errorMessage, isNotNull);

    provider.selectMemberType(MemberType.company);

    expect(provider.memberType, MemberType.company);
    expect(provider.errorMessage, isNull);
  });
}
