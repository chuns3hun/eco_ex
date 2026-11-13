/// 회원 종류. (공통 PRD 3-d)
/// - 기업 회원: 자재를 팔고 살 수 있다.
/// - 개인 회원: 자재를 살 수만 있다.
enum MemberType {
  company('기업 회원', 'company'),
  individual('개인 회원', 'individual');

  const MemberType(this.label, this.serverValue);

  /// 화면에 보여 줄 이름
  final String label;

  /// 서버와 주고받는 값 (로그인 PRD 5장)
  final String serverValue;

  /// 서버 값 → MemberType. 모르는 값이면 [FormatException]. (로그인 PRD 10-18)
  static MemberType fromServer(Object? value) {
    for (final type in values) {
      if (type.serverValue == value) return type;
    }
    throw FormatException('알 수 없는 회원 종류: $value');
  }
}
