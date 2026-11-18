import 'member_type.dart';

/// 내 정보 API (`GET /api/v1/auth/me/`) 응답 모델. (PRD §5-1, API 명세 #5)
class UserInfo {
  const UserInfo({
    required this.memberType,
    required this.memberId,
    required this.name,
    required this.email,
    this.interestRegion,
    this.interestCategory,
    this.companyName,
    this.businessNumber,
    this.managerName,
    this.industry,
  });

  /// 회원 종류 (개인 / 기업)
  final MemberType memberType;

  /// 회원 식별자 (개인: individual_id, 기업: company_id)
  final int memberId;

  /// 표시용 이름 (개인: name, 기업: company_name)
  final String name;

  /// 이메일
  final String email;

  // ── 개인 회원 전용 필드 ──
  final String? interestRegion;
  final String? interestCategory;

  // ── 기업 회원 전용 필드 ──
  final String? companyName;
  final String? businessNumber;
  final String? managerName;
  final String? industry;

  /// 기업 회원 여부
  bool get isCompany => memberType == MemberType.company;

  /// JSON → UserInfo.
  factory UserInfo.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('회원 정보 응답이 JSON 객체가 아님');
    }

    final memberTypeRaw = json['member_type'];
    final memberType = MemberType.fromServer(memberTypeRaw);
    final email = json['email'] as String? ?? '';

    if (memberType == MemberType.company) {
      final companyId = json['company_id'];
      if (companyId is! int) {
        throw const FormatException('company_id가 없거나 정수가 아님');
      }
      final companyName = json['company_name'] as String? ?? '';
      return UserInfo(
        memberType: memberType,
        memberId: companyId,
        name: companyName,
        email: email,
        companyName: companyName,
        businessNumber: json['business_number'] as String?,
        managerName: json['manager_name'] as String?,
        industry: json['industry'] as String?,
      );
    } else {
      final individualId = json['individual_id'];
      if (individualId is! int) {
        throw const FormatException('individual_id가 없거나 정수가 아님');
      }
      final name = json['name'] as String? ?? '';
      return UserInfo(
        memberType: memberType,
        memberId: individualId,
        name: name,
        email: email,
        interestRegion: json['interest_region'] as String?,
        interestCategory: json['interest_category'] as String?,
      );
    }
  }

  /// UserInfo → JSON
  Map<String, dynamic> toJson() {
    if (isCompany) {
      return {
        'member_type': memberType.serverValue,
        'company_id': memberId,
        'company_name': companyName ?? name,
        if (businessNumber != null) 'business_number': businessNumber,
        if (managerName != null) 'manager_name': managerName,
        if (industry != null) 'industry': industry,
        'email': email,
      };
    } else {
      return {
        'member_type': memberType.serverValue,
        'individual_id': memberId,
        'name': name,
        if (interestRegion != null) 'interest_region': interestRegion,
        if (interestCategory != null) 'interest_category': interestCategory,
        'email': email,
      };
    }
  }
}
