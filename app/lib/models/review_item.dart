/// 후기 응답 및 후기 작성 요청 모델. (API 명세 #16, #19, PRD 5장)
class ReviewItem {
  const ReviewItem({
    required this.reviewId,
    required this.orderId,
    required this.rating,
    required this.content,
    required this.createdAt,
    required this.materialName,
    required this.sellerCompanyId,
    required this.sellerCompanyName,
    required this.buyerName,
  });

  /// 후기 고유 번호
  final int reviewId;

  /// 연결된 주문 번호
  final int orderId;

  /// 별점 (1~5)
  final int rating;

  /// 후기 내용 (비어 있을 수 있음)
  final String content;

  /// 작성 일시
  final DateTime createdAt;

  /// 거래 자재명
  final String materialName;

  /// 판매자 기업 회원 번호
  final int sellerCompanyId;

  /// 판매자 기업 상호명
  final String sellerCompanyName;

  /// 구매자 이름 (개인은 가운데 글자 마스킹된 이름, 기업은 상호명)
  final String buyerName;

  /// YYYY.MM.DD 형식의 작성 일자 문자열
  String get createdAtFormatted {
    final y = createdAt.year.toString().padLeft(4, '0');
    final m = createdAt.month.toString().padLeft(2, '0');
    final d = createdAt.day.toString().padLeft(2, '0');
    return '$y.$m.$d';
  }

  /// 서버 JSON → ReviewItem. 값이 없거나 형식이 다르면 [FormatException] 던짐.
  factory ReviewItem.fromJson(Object? json) {
    if (json is! Map) {
      throw const FormatException('후기 응답이 JSON 객체가 아님');
    }

    int requireInt(String key) {
      final value = json[key];
      if (value is int) return value;
      throw FormatException('$key가 정수가 아님: $value');
    }

    String requireString(String key) {
      final value = json[key];
      if (value is String) return value;
      throw FormatException('$key가 문자열이 아님: $value');
    }

    final seller = json['seller'];
    if (seller is! Map) {
      throw const FormatException('seller 정보가 JSON 객체가 아님');
    }

    final sellerCompanyId = seller['company_id'];
    if (sellerCompanyId is! int) {
      throw const FormatException('seller.company_id가 정수가 아님');
    }

    final sellerCompanyName = seller['company_name'];
    if (sellerCompanyName is! String || sellerCompanyName.isEmpty) {
      throw const FormatException('seller.company_name이 없거나 비어 있음');
    }

    // "2026-09-30T16:02:00+09:00" → 폰 시각 (자재·주문 모델과 같은 방식)
    final createdAtRaw = requireString('created_at');
    final createdAt = DateTime.tryParse(createdAtRaw)?.toLocal();
    if (createdAt == null) {
      throw FormatException('created_at 날짜 형식이 올바르지 않음: $createdAtRaw');
    }

    return ReviewItem(
      reviewId: requireInt('review_id'),
      orderId: requireInt('order_id'),
      rating: requireInt('rating'),
      content: json['content'] as String? ?? '',
      createdAt: createdAt,
      materialName: requireString('material_name'),
      sellerCompanyId: sellerCompanyId,
      sellerCompanyName: sellerCompanyName,
      buyerName: requireString('buyer_name'),
    );
  }

  /// ReviewItem → JSON (API 명세서 1-4 "후기" 응답 모양)
  Map<String, dynamic> toJson() => {
    'review_id': reviewId,
    'order_id': orderId,
    'rating': rating,
    'content': content,
    'created_at': createdAt.toIso8601String(),
    'material_name': materialName,
    'seller': {
      'company_id': sellerCompanyId,
      'company_name': sellerCompanyName,
    },
    'buyer_name': buyerName,
  };
}

/// 후기 작성 요청 모델. `POST /api/v1/orders/{order_id}/review/` (#16)
class ReviewCreateRequest {
  const ReviewCreateRequest({required this.rating, this.content = ''});

  /// 별점 (1~5 필수)
  final int rating;

  /// 후기 내용 (최대 500자, 비워도 됨)
  final String content;

  /// 요청 유효성 검사 (실패 시 오류 메시지 반환, 유효하면 null)
  String? validate() {
    if (rating < 1 || rating > 5) {
      return '1에서 5 사이로 입력해 주세요.';
    }
    if (content.length > 500) {
      return '500자 이하로 입력해 주세요.';
    }
    return null;
  }

  /// 서버 요청 JSON 모양
  Map<String, dynamic> toJson() => {'rating': rating, 'content': content};
}
