import 'member_type.dart';

/// GET /auth/me/ 응답
/// 기업: {"member_type": "company", "company_id": 1, "company_name": ..., "email": ...}
/// 개인: {"member_type": "individual", "individual_id": 1, "name": ..., "email": ...}
class MemberInfo {
  const MemberInfo({
    required this.memberType,
    required this.id,
    required this.name,
    required this.email,
  });

  final MemberType memberType;
  final int id;
  final String name;
  final String email;

  factory MemberInfo.fromJson(Map<String, dynamic> json) {
    final type = MemberType.fromApi(json['member_type'] as String);
    final isCompany = type == MemberType.company;
    return MemberInfo(
      memberType: type,
      id: (isCompany ? json['company_id'] : json['individual_id']) as int,
      name: (isCompany ? json['company_name'] : json['name']) as String,
      email: json['email'] as String,
    );
  }
}
