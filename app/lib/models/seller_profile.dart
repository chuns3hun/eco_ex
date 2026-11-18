/// 판매자 프로필 `GET /sellers/{company_id}/` (#18) 응답. 판매자는 기업 회원만 있다.
/// 상품 상세(06)의 판매자 카드와 후기·판매자 프로필(10)이 같이 쓴다.
class SellerProfile {
  const SellerProfile({
    required this.companyId,
    required this.companyName,
    required this.industry,
    required this.salesCount,
    required this.ratingAverage,
    required this.reviewCount,
    required this.sellingCount,
  });

  final int companyId;
  final String companyName;

  /// 업종 (없을 수 있음)
  final String? industry;

  /// 누적 판매: 수거 완료된 주문 수
  final int salesCount;

  /// 받은 후기 평점 평균 (소수 첫째 자리). 후기가 없으면 null → 화면에는 "평가 없음"
  final double? ratingAverage;
  final int reviewCount;

  /// 지금 판매 중인 자재 수
  final int sellingCount;

  /// 서버 JSON → SellerProfile. 값이 없거나 모양이 다르면 [FormatException].
  factory SellerProfile.fromJson(Object? json) {
    if (json is! Map) throw const FormatException('판매자 응답이 JSON 객체가 아님');
    int count(String key) {
      final value = json[key];
      if (value is int) return value;
      throw FormatException('$key가 없음');
    }

    final name = json['company_name'];
    if (name is! String || name.isEmpty) {
      throw const FormatException('company_name이 없음');
    }
    final rating = json['rating_average'];
    return SellerProfile(
      companyId: count('company_id'),
      companyName: name,
      industry: json['industry'] as String?,
      salesCount: count('sales_count'),
      ratingAverage: rating == null ? null : (rating as num).toDouble(),
      reviewCount: count('review_count'),
      sellingCount: count('selling_count'),
    );
  }

  /// SellerProfile → JSON 맵
  Map<String, dynamic> toJson() => {
    'company_id': companyId,
    'company_name': companyName,
    'industry': industry,
    'sales_count': salesCount,
    'rating_average': ratingAverage,
    'review_count': reviewCount,
    'selling_count': sellingCount,
  };
}
