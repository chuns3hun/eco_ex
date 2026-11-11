/// 회원 종류. (PRD 3-d)
/// - 기업 회원: 자재를 팔고 살 수 있다.
/// - 개인 회원: 자재를 살 수만 있다.
enum MemberType {
  company('기업 회원'),
  individual('개인 회원');

  const MemberType(this.label);

  /// 화면에 보여 줄 이름
  final String label;
}
