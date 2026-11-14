import 'dart:convert';

import 'package:app/models/material.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/signup_options.dart';
import 'package:app/models/signup_request.dart';
import 'package:app/models/signup_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SignupOptions', () {
    test('관심 지역: 시·도 17개, 겹치지 않음', () {
      expect(SignupOptions.regions.length, 17);
      expect(SignupOptions.regions.toSet().length, 17);
      expect(SignupOptions.regions, contains('경기도'));
      expect(SignupOptions.regions, contains('제주특별자치도'));
    });

    test('관심 품목: 판매 등록과 같은 자재 카테고리 5개 (v1 material.category)', () {
      expect(MaterialCategory.all, ['목재', '금속', '가전', '가구', '물류']);
      expect(MaterialCategory.chipLabel('목재'), '#목재');
    });

    test('전시/인테리어 분야: 임시 6개, Figma 예시 값 포함', () {
      expect(SignupOptions.industries.length, 6);
      expect(SignupOptions.industries.first, '공간 · 인테리어 전시');
    });

    test('서버 칸 길이 안에 들어간다 (v1: 지역·분야 50자, 품목 20자)', () {
      for (final r in SignupOptions.regions) {
        expect(r.length, lessThanOrEqualTo(50));
      }
      for (final i in SignupOptions.industries) {
        expect(i.length, lessThanOrEqualTo(50));
      }
      for (final c in MaterialCategory.all) {
        expect(c.length, lessThanOrEqualTo(20));
      }
    });
  });

  group('SignupTexts', () {
    test('회원 종류마다 탭·제목·버튼 글자가 다르다 (Figma)', () {
      expect(SignupTexts.typeLabel(MemberType.individual), '개인회원');
      expect(SignupTexts.typeLabel(MemberType.company), '기업회원');
      expect(SignupTexts.headline(MemberType.individual), '다음 전시를 더 가볍게');
      expect(SignupTexts.headline(MemberType.company), '전시의 끝을, 새로운 시작으로');
      expect(SignupTexts.submitButton(MemberType.individual), '회원가입');
      expect(SignupTexts.submitButton(MemberType.company), '기업 회원가입');
      expect(SignupTexts.emailHint(MemberType.company), 'business@company.com');
    });

    test('완료 화면 설명에 가입한 회원 종류가 들어간다', () {
      expect(
        SignupTexts.completeDescription(MemberType.individual),
        startsWith('개인회원 가입이 완료되었어요.'),
      );
      expect(
        SignupTexts.completeDescription(MemberType.company),
        startsWith('기업회원 가입이 완료되었어요.'),
      );
    });

    test('오류 문구는 PRD 3-f와 같다', () {
      expect(SignupTexts.emailInvalid, '이메일 형식이 올바르지 않습니다');
      expect(SignupTexts.passwordInvalid, '비밀번호는 영문과 숫자를 섞어 8자 이상 입력해 주세요');
      expect(SignupTexts.businessNumberInvalid, '사업자등록번호는 숫자 10자리입니다');
      expect(SignupTexts.emailDuplicated, '이미 가입된 이메일입니다');
      expect(SignupTexts.businessNumberDuplicated, '이미 가입된 사업자등록번호입니다');
    });
  });

  group('SignupRequest', () {
    const individual = IndividualSignupRequest(
      name: '김에코',
      interestRegion: '경기도',
      interestCategory: '목재',
      email: 'kim@example.com',
      password: 'abc12345',
    );

    const company = CompanySignupRequest(
      companyName: '(주)그린전시',
      businessNumber: '1234567890',
      managerName: '박대표',
      industry: '공간 · 인테리어 전시',
      email: 'green@company.com',
      password: 'abc12345',
    );

    test('개인: v1 주소와 칸 이름 (member_type 없음)', () {
      expect(individual.memberType, MemberType.individual);
      expect(individual.path, '/auth/individual/signup/');
      expect(individual.toJson(), {
        'name': '김에코',
        'interest_region': '경기도',
        'interest_category': '목재',
        'email': 'kim@example.com',
        'password': 'abc12345',
      });
    });

    test('기업: v1 주소와 칸 이름, 대표자는 manager_name', () {
      expect(company.memberType, MemberType.company);
      expect(company.path, '/auth/company/signup/');
      expect(company.toJson(), {
        'company_name': '(주)그린전시',
        'business_number': '1234567890',
        'manager_name': '박대표',
        'industry': '공간 · 인테리어 전시',
        'email': 'green@company.com',
        'password': 'abc12345',
      });
      expect(company.toJson().containsKey('member_type'), isFalse);
    });

    test('JSON 문자열로 바꿔도 한글이 그대로 남는다', () {
      final decoded = jsonDecode(jsonEncode(company.toJson()));
      expect(decoded['company_name'], '(주)그린전시');
      expect(decoded['industry'], '공간 · 인테리어 전시');
    });

    test('개인·기업 요청을 한 가지 타입으로 다룰 수 있다', () {
      const List<SignupRequest> requests = [individual, company];
      final paths = [
        for (final r in requests)
          switch (r) {
            IndividualSignupRequest() => 'individual:${r.path}',
            CompanySignupRequest() => 'company:${r.path}',
          },
      ];
      expect(paths, [
        'individual:/auth/individual/signup/',
        'company:/auth/company/signup/',
      ]);
    });
  });
}
