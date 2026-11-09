import 'member_type.dart';

/// POST /auth/login/ 응답
/// {"access": "...", "refresh": "...", "member_type": "company",
///  "member_id": 1, "name": "테스트전시"}
class LoginResult {
  const LoginResult({
    required this.accessToken,
    required this.refreshToken,
    required this.memberType,
    required this.memberId,
    required this.name,
  });

  final String accessToken;
  final String refreshToken;
  final MemberType memberType;
  final int memberId;
  final String name;

  factory LoginResult.fromJson(Map<String, dynamic> json) {
    return LoginResult(
      accessToken: json['access'] as String,
      refreshToken: json['refresh'] as String,
      memberType: MemberType.fromApi(json['member_type'] as String),
      memberId: json['member_id'] as int,
      name: json['name'] as String,
    );
  }
}
