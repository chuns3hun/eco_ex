import 'dart:async';

import 'package:app/core/api_client.dart';
import 'package:app/features/login/dummy_account_store.dart';
import 'package:app/features/signup/signup_provider.dart';
import 'package:app/features/signup/signup_service.dart';
import 'package:app/features/signup/signup_validator.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/signup_request.dart';
import 'package:app/models/signup_texts.dart';
import 'package:flutter_test/flutter_test.dart';

/// 결과를 직접 정하는 가짜 서비스
class FakeSignupService extends SignupService {
  FakeSignupService(this.handler) : super(useDummy: true);

  final Future<void> Function(SignupRequest request) handler;
  final List<SignupRequest> requests = [];

  @override
  Future<void> signup(SignupRequest request) {
    requests.add(request);
    return handler(request);
  }
}

const okIndividual = SignupForm(
  name: ' 새회원 ',
  region: '경기도',
  category: '목재',
  email: ' new@ecoex.com ',
  password: 'abc12345',
);

const okCompany = SignupForm(
  businessNumber: '987-65-43210',
  companyName: '(주)새전시',
  managerName: '박대표',
  industry: '기타',
  email: 'newcompany@ecoex.com',
  password: 'abc12345',
);

void main() {
  setUp(DummyAccountStore.reset);

  SignupProvider dummyProvider([MemberType type = MemberType.individual]) =>
      SignupProvider(
        service: SignupService(useDummy: true, dummyDelay: Duration.zero),
        initialMemberType: type,
      );

  test('처음 탭은 받은 값 (로그인에서 고른 탭)', () {
    expect(dummyProvider(MemberType.company).memberType, MemberType.company);
  });

  test('개인: 빈 칸이면 서버에 요청하지 않고 칸마다 안내', () async {
    final service = FakeSignupService((_) async {});
    final provider = SignupProvider(service: service);

    expect(await provider.submit(const SignupForm()), isNull);

    expect(provider.errorOf(SignupField.name), SignupTexts.nameRequired);
    expect(provider.errorOf(SignupField.region), SignupTexts.regionRequired);
    expect(
      provider.errorOf(SignupField.category),
      SignupTexts.categoryRequired,
    );
    expect(provider.errorOf(SignupField.email), SignupTexts.emailRequired);
    expect(
      provider.errorOf(SignupField.password),
      SignupTexts.passwordRequired,
    );
    // 기업 칸은 검사하지 않는다
    expect(provider.errorOf(SignupField.businessNumber), isNull);
    expect(service.requests, isEmpty);
  });

  test('기업: 빈 칸·형식 오류를 칸마다 안내', () async {
    final provider = SignupProvider(
      service: FakeSignupService((_) async {}),
      initialMemberType: MemberType.company,
    );

    await provider.submit(
      const SignupForm(
        businessNumber: '12345',
        email: 'abc',
        password: 'abcdefgh',
      ),
    );

    expect(
      provider.errorOf(SignupField.businessNumber),
      SignupTexts.businessNumberInvalid,
    );
    expect(
      provider.errorOf(SignupField.companyName),
      SignupTexts.companyNameRequired,
    );
    expect(
      provider.errorOf(SignupField.managerName),
      SignupTexts.managerNameRequired,
    );
    expect(
      provider.errorOf(SignupField.industry),
      SignupTexts.industryRequired,
    );
    expect(provider.errorOf(SignupField.email), SignupTexts.emailInvalid);
    expect(provider.errorOf(SignupField.password), SignupTexts.passwordInvalid);
    expect(provider.errorOf(SignupField.name), isNull);
  });

  test('개인 성공: 앞뒤 공백을 지운 요청을 보내고 돌려준다', () async {
    final service = FakeSignupService((_) async {});
    final provider = SignupProvider(service: service);

    final request = await provider.submit(okIndividual);

    expect(request, isA<IndividualSignupRequest>());
    final sent = service.requests.single as IndividualSignupRequest;
    expect(sent.name, '새회원');
    expect(sent.email, 'new@ecoex.com');
    expect(sent.interestCategory, '목재');
    expect(provider.hasErrors, isFalse);
    expect(provider.isLoading, isFalse);
  });

  test('기업 성공: 사업자등록번호는 숫자 10자리로 보낸다', () async {
    final service = FakeSignupService((_) async {});
    final provider = SignupProvider(
      service: service,
      initialMemberType: MemberType.company,
    );

    await provider.submit(okCompany);

    final sent = service.requests.single as CompanySignupRequest;
    expect(sent.businessNumber, '9876543210');
    expect(sent.managerName, '박대표');
  });

  test('이미 가입된 이메일 (더미): 이메일 칸 아래 "이미 가입된 이메일입니다"', () async {
    final provider = dummyProvider();

    final request = await provider.submit(
      const SignupForm(
        name: '김',
        region: '경기도',
        category: '목재',
        email: 'personal@ecoex.com',
        password: 'abc12345',
      ),
    );

    expect(request, isNull);
    expect(provider.errorOf(SignupField.email), SignupTexts.emailDuplicated);
    expect(provider.formError, isNull);
  });

  test('이미 가입된 사업자등록번호 (더미): 그 칸 아래 안내', () async {
    final provider = dummyProvider(MemberType.company);

    await provider.submit(
      const SignupForm(
        businessNumber: '123-45-67890',
        companyName: '(주)A',
        managerName: '박',
        industry: '기타',
        email: 'other@ecoex.com',
        password: 'abc12345',
      ),
    );

    expect(
      provider.errorOf(SignupField.businessNumber),
      SignupTexts.businessNumberDuplicated,
    );
  });

  test('"이미 존재"가 아닌 서버 칸 오류는 서버 문구를 그 칸 아래에', () async {
    final provider = SignupProvider(
      service: FakeSignupService(
        (_) => throw const ApiException(
          ApiClient.badRequestError,
          statusCode: 400,
          fieldErrors: {
            'email': ['유효한 이메일 주소를 입력하십시오.'],
          },
        ),
      ),
    );

    await provider.submit(okIndividual);
    expect(provider.errorOf(SignupField.email), '유효한 이메일 주소를 입력하십시오.');
  });

  test('서버 연결 실패: 가입 버튼 위에 공통 문구', () async {
    final provider = SignupProvider(
      service: FakeSignupService(
        (_) => throw const ApiException(ApiClient.connectionError),
      ),
    );

    await provider.submit(okIndividual);
    expect(provider.formError, ApiClient.connectionError);
    expect(provider.hasErrors, isFalse);
  });

  test('예상하지 못한 오류: 다시 시도 문구', () async {
    final provider = SignupProvider(
      service: FakeSignupService((_) => throw StateError('boom')),
    );

    await provider.submit(okIndividual);
    expect(provider.formError, SignupTexts.unknownError);
  });

  test('로딩 중: 다시 눌러도 요청하지 않고, 탭도 바뀌지 않는다', () async {
    final pending = Completer<void>();
    final service = FakeSignupService((_) => pending.future);
    final provider = SignupProvider(service: service);

    final first = provider.submit(okIndividual);
    expect(provider.isLoading, isTrue);
    expect(await provider.submit(okIndividual), isNull);
    provider.selectMemberType(MemberType.company);
    expect(provider.memberType, MemberType.individual);

    pending.complete();
    expect(await first, isNotNull);
    expect(service.requests, hasLength(1));
    expect(provider.isLoading, isFalse);
  });

  test('칸을 고치면 그 칸 안내만 지우고, 탭을 바꾸면 모두 지운다', () async {
    final provider = dummyProvider();
    await provider.submit(const SignupForm());

    provider.clearError(SignupField.name);
    expect(provider.errorOf(SignupField.name), isNull);
    expect(provider.errorOf(SignupField.email), isNotNull);

    provider.selectMemberType(MemberType.company);
    expect(provider.hasErrors, isFalse);
  });

  group('Verify', () {
    test('형식이 맞으면 확인 표시, 고치면 다시 지운다', () {
      final provider = dummyProvider(MemberType.company);

      provider.verifyBusinessNumber('123-45-67890');
      expect(provider.businessNumberVerified, isTrue);
      expect(provider.errorOf(SignupField.businessNumber), isNull);

      provider.clearError(SignupField.businessNumber);
      expect(provider.businessNumberVerified, isFalse);
    });

    test('형식이 틀리면 칸 아래 안내', () {
      final provider = dummyProvider(MemberType.company);

      provider.verifyBusinessNumber('123');
      expect(provider.businessNumberVerified, isFalse);
      expect(
        provider.errorOf(SignupField.businessNumber),
        SignupTexts.businessNumberInvalid,
      );
    });
  });
}
