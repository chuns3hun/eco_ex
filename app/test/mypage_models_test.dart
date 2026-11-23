import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/member_type.dart';
import 'package:app/models/mypage_texts.dart';
import 'package:app/models/user_info.dart';

void main() {
  group('UserInfo Model', () {
    test('개인 회원 GET /api/v1/auth/me/ 응답 JSON을 정상 파싱한다', () {
      final json = {
        'member_type': 'individual',
        'individual_id': 3,
        'name': '김문영',
        'interest_region': '경기도',
        'interest_category': '가구',
        'email': 'kim@example.com',
      };

      final user = UserInfo.fromJson(json);

      expect(user.memberType, MemberType.individual);
      expect(user.memberId, 3);
      expect(user.name, '김문영');
      expect(user.email, 'kim@example.com');
      expect(user.interestRegion, '경기도');
      expect(user.interestCategory, '가구');
      expect(user.isCompany, isFalse);
    });

    test('기업 회원 GET /api/v1/auth/me/ 응답 JSON을 정상 파싱한다', () {
      final json = {
        'member_type': 'company',
        'company_id': 1,
        'company_name': '(주)그린전시',
        'business_number': '1234567890',
        'manager_name': '박대표',
        'industry': '공간 · 인테리어 전시',
        'email': 'company@ecoex.com',
      };

      final user = UserInfo.fromJson(json);

      expect(user.memberType, MemberType.company);
      expect(user.memberId, 1);
      expect(user.name, '(주)그린전시');
      expect(user.companyName, '(주)그린전시');
      expect(user.email, 'company@ecoex.com');
      expect(user.businessNumber, '1234567890');
      expect(user.managerName, '박대표');
      expect(user.industry, '공간 · 인테리어 전시');
      expect(user.isCompany, isTrue);
    });

    test('개인 회원 UserInfo -> toJson() 직렬화가 정상 동작한다', () {
      const user = UserInfo(
        memberType: MemberType.individual,
        memberId: 3,
        name: '김문영',
        email: 'kim@example.com',
        interestRegion: '경기도',
        interestCategory: '가구',
      );

      final json = user.toJson();

      expect(json['member_type'], 'individual');
      expect(json['individual_id'], 3);
      expect(json['name'], '김문영');
      expect(json['email'], 'kim@example.com');
      expect(json['interest_region'], '경기도');
      expect(json['interest_category'], '가구');
    });

    test('기업 회원 UserInfo -> toJson() 직렬화가 정상 동작한다', () {
      const user = UserInfo(
        memberType: MemberType.company,
        memberId: 1,
        name: '(주)그린전시',
        companyName: '(주)그린전시',
        email: 'company@ecoex.com',
        managerName: '박대표',
        industry: '공간 · 인테리어 전시',
        businessNumber: '1234567890',
      );

      final json = user.toJson();

      expect(json['member_type'], 'company');
      expect(json['company_id'], 1);
      expect(json['company_name'], '(주)그린전시');
      expect(json['manager_name'], '박대표');
      expect(json['industry'], '공간 · 인테리어 전시');
      expect(json['business_number'], '1234567890');
      expect(json['email'], 'company@ecoex.com');
    });

    test('JSON 객체가 아니거나 필수 필드가 없으면 FormatException을 던진다', () {
      expect(
        () => UserInfo.fromJson('invalid'),
        throwsA(isA<FormatException>()),
      );

      final noId = {
        'member_type': 'individual',
        'name': '김문영',
        'email': 'kim@example.com',
      };
      expect(() => UserInfo.fromJson(noId), throwsA(isA<FormatException>()));

      final unknownType = {'member_type': 'unknown', 'individual_id': 1};
      expect(
        () => UserInfo.fromJson(unknownType),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('MypageTexts 서식 검증', () {
    test(r'수량은 "$quantity개" 형식으로 포맷된다', () {
      expect(MypageTexts.pieces(1), '1개');
      expect(MypageTexts.pieces(10), '10개');
    });

    test(r'건수는 "총 $count건" 형식으로 포맷된다', () {
      expect(MypageTexts.orderCount(0), '총 0건');
      expect(MypageTexts.orderCount(5), '총 5건');
    });

    test('수량과 금액 결합 서식이 올바르게 포맷된다', () {
      expect(MypageTexts.quantityAndPrice(12, '726,000원'), '12개 · 726,000원');
    });
  });
}
