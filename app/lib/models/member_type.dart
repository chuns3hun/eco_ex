/// 회원 종류. 화면에 보이는 이름과 서버로 보내는 값을 함께 가진다.
enum MemberType {
  individual(apiValue: 'individual', label: '개인 회원'),
  company(apiValue: 'company', label: '기업 회원');

  const MemberType({required this.apiValue, required this.label});

  /// 서버 API의 member_type 값 (individual / company)
  final String apiValue;

  /// 화면에 보이는 이름
  final String label;

  static MemberType fromApi(String value) =>
      MemberType.values.firstWhere((type) => type.apiValue == value);
}
