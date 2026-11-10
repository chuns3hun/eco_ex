import 'material_category.dart';
import 'member_type.dart';

/// 회원가입 요청. 개인/기업 모두 이 모양을 따른다.
abstract class SignupRequest {
  const SignupRequest({required this.email, required this.password});

  final String email;
  final String password;

  MemberType get memberType;

  /// 서버로 보낼 JSON. 값이 없는 선택 항목은 아예 보내지 않는다.
  Map<String, dynamic> toJson();
}

/// POST /auth/individual/signup/
class IndividualSignupRequest extends SignupRequest {
  const IndividualSignupRequest({
    required this.name,
    this.interestRegion,
    this.interestCategory,
    required super.email,
    required super.password,
  });

  final String name;
  final String? interestRegion; // 선택
  final MaterialCategory? interestCategory; // 선택 (하나만)

  @override
  MemberType get memberType => MemberType.individual;

  @override
  Map<String, dynamic> toJson() => {
        'name': name,
        if (interestRegion != null) 'interest_region': interestRegion,
        if (interestCategory != null) 'interest_category': interestCategory!.label,
        'email': email,
        'password': password,
      };
}

/// POST /auth/company/signup/
class CompanySignupRequest extends SignupRequest {
  const CompanySignupRequest({
    required this.businessNumber,
    required this.companyName,
    required this.managerName,
    this.industry,
    required super.email,
    required super.password,
  });

  final String businessNumber; // 하이픈 없는 숫자 10자리
  final String companyName;
  final String managerName;
  final String? industry; // 선택

  @override
  MemberType get memberType => MemberType.company;

  @override
  Map<String, dynamic> toJson() => {
        'business_number': businessNumber,
        'company_name': companyName,
        'manager_name': managerName,
        if (industry != null) 'industry': industry,
        'email': email,
        'password': password,
      };
}
