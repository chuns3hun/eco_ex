import 'member_type.dart';

/// 회원가입 요청. archive/v1 서버와 같은 주소·칸 이름이다. (회원가입 PRD 5장, 10-21)
/// 개인과 기업은 주소와 보내는 칸이 다르다.
sealed class SignupRequest {
  const SignupRequest({required this.email, required this.password});

  final String email;
  final String password;

  MemberType get memberType;

  /// `/api/v1` 뒤의 주소
  String get path;

  /// 서버에 보낼 JSON. 회원 종류는 주소로 구분하므로 `member_type`은 넣지 않는다.
  Map<String, dynamic> toJson();
}

/// 개인 회원 가입: POST /auth/individual/signup/ (individual_member 표)
class IndividualSignupRequest extends SignupRequest {
  const IndividualSignupRequest({
    required this.name,
    required this.interestRegion,
    required this.interestCategory,
    required super.email,
    required super.password,
  });

  final String name;

  /// 관심 지역 (시·도)
  final String interestRegion;

  /// 관심 품목 (자재 카테고리 하나, 예: "목재")
  final String interestCategory;

  @override
  MemberType get memberType => MemberType.individual;

  @override
  String get path => '/auth/individual/signup/';

  @override
  Map<String, dynamic> toJson() => {
    'name': name,
    'interest_region': interestRegion,
    'interest_category': interestCategory,
    'email': email,
    'password': password,
  };
}

/// 기업 회원 가입: POST /auth/company/signup/ (company_member 표)
class CompanySignupRequest extends SignupRequest {
  const CompanySignupRequest({
    required this.companyName,
    required this.businessNumber,
    required this.managerName,
    required this.industry,
    required super.email,
    required super.password,
  });

  /// 상호명 / 법인명
  final String companyName;

  /// 사업자등록번호: 하이픈 없이 숫자 10자리
  final String businessNumber;

  /// 대표자 / 담당자명 (DB의 manager_name)
  final String managerName;

  /// 전시/인테리어 분야
  final String industry;

  @override
  MemberType get memberType => MemberType.company;

  @override
  String get path => '/auth/company/signup/';

  @override
  Map<String, dynamic> toJson() => {
    'company_name': companyName,
    'business_number': businessNumber,
    'manager_name': managerName,
    'industry': industry,
    'email': email,
    'password': password,
  };
}
