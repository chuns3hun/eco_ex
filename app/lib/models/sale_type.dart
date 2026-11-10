/// 판매 방식. 서버(material.sale_type)에는 FIXED / TIMESALE로 저장된다.
enum SaleType {
  /// 전시 소품: 마감에 맞춰 1시간마다 가격이 내려가는 타임세일
  timesale(apiValue: 'TIMESALE', tabLabel: '전시 소품', label: '타임세일'),

  /// 전시 자재: 정가
  fixed(apiValue: 'FIXED', tabLabel: '전시 자재', label: '정가');

  const SaleType({
    required this.apiValue,
    required this.tabLabel,
    required this.label,
  });

  final String apiValue;
  final String tabLabel; // 판매 등록 화면의 탭 이름
  final String label;

  static SaleType fromApi(String value) =>
      SaleType.values.firstWhere((type) => type.apiValue == value);
}
