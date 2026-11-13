import 'member_type.dart';

/// 로그인 성공 응답. archive/v1 서버와 같은 모양이다. (로그인 PRD 5장)
/// ```json
/// {
///   "access": "토큰",
///   "refresh": "토큰",
///   "member_type": "company",
///   "member_id": 1,
///   "name": "(주)그린전시"
/// }
/// ```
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

  /// 회원 번호 (개인: individual_id, 기업: company_id)
  final int memberId;

  /// 이름 (개인: 이름, 기업: 상호명)
  final String name;

  /// 서버 JSON → LoginResult.
  /// 값이 없거나 모양이 다르면 [FormatException]을 던진다.
  /// (서비스에서 "서버 응답을 읽을 수 없습니다."로 바꾼다)
  factory LoginResult.fromJson(Object? json) {
    if (json is! Map) throw const FormatException('로그인 응답이 JSON 객체가 아님');

    final memberId = json['member_id'];
    if (memberId is! int) throw const FormatException('member_id가 없음');

    return LoginResult(
      accessToken: _string(json, 'access'),
      refreshToken: _string(json, 'refresh'),
      memberType: MemberType.fromServer(json['member_type']),
      memberId: memberId,
      name: _string(json, 'name'),
    );
  }

  /// LoginResult → 서버 JSON (더미 응답을 만들 때 쓴다)
  Map<String, dynamic> toJson() => {
    'access': accessToken,
    'refresh': refreshToken,
    'member_type': memberType.serverValue,
    'member_id': memberId,
    'name': name,
  };

  static String _string(Map<dynamic, dynamic> map, String key) {
    final value = map[key];
    if (value is String && value.isNotEmpty) return value;
    throw FormatException('$key가 없음');
  }
}
