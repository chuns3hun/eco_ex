/// 후기 및 판매자 프로필에서 쓰는 한국어 문구 모음. (PRD 6장, 7장)
/// 화면 코드에 글자를 직접 쓰지 않고 이 파일의 상수를 참조한다.
class ReviewTexts {
  ReviewTexts._();

  // ---------- 제목 및 헤더 ----------
  static const String reviewModalTitle = '판매자 후기 작성';
  static const String sellerProfileTitle = '판매자 프로필';
  static const String logoText = 'EcoEx';
  static const String transactionQuestion = '거래는 어떠셨나요?';
  static const String reviewContentLabel = '후기 내용';
  static const String reviewContentHint =
      '사진과 상태가 같고 수거 시간도 정확했어요. 포장까지 도와주셔서 감사합니다!';

  // ---------- 버튼 문구 ----------
  static const String submitReviewButton = '후기 등록하기';
  static const String retryButton = '다시 시도';

  // ---------- 프로필 및 통계 라벨 ----------
  static const String accumulatedSales = '누적 판매';
  static const String purchaseReviews = '구매 후기';
  static const String noRating = '평가 없음';
  static const String sortLatest = '최신순';
  static const String purchasedItemPrefix = '구매 상품';
  static const String reviewNotice = '※ 수거를 완료한 구매자만 후기를 작성할 수 있어요.';

  // ---------- 빈 상태 및 안내 문구 ----------
  static const String emptyReviews = '아직 등록된 후기가 없어요';
  static const String emptyMaterials = '현재 판매 중인 자재가 없어요';
  static const String reviewSubmitted = '후기가 등록되었습니다.';

  // ---------- 동적 서식 함수 ----------
  /// 최대 500자 카운터: "52 / 500자"
  static String charCount(int current, int max) => '$current / ${max}자';

  /// 수량 표시: "4개" (AppFormat.pieces 대신 사용)
  static String pieces(int quantity) => '$quantity개';

  /// 누적 판매 표시: "128건"
  static String salesCount(int count) => '$count건';

  /// 구매 후기 개수 라벨: "구매 후기 24개"
  static String reviewCountLabel(int count) => '구매 후기 $count개';

  /// 구매 후기 헤더: "구매 후기 24"
  static String reviewSectionHeader(int count) => '구매 후기 $count';

  /// 판매 상품 보기 버튼: "판매 상품 18개 보기"
  static String viewSellerMaterialsButton(int count) => '판매 상품 $count개 보기';

  /// 판매자의 판매 상품 화면 제목: "(주)그린전시의 판매 상품"
  static String sellerMaterialsTitle(String companyName) =>
      '$companyName의 판매 상품';

  /// 평점 표시: "4.8 / 5.0"
  static String ratingScore(double rating) =>
      '${rating.toStringAsFixed(1)} / 5.0';

  /// 별점(1~5점) 점수에 따른 설명 텍스트
  static String ratingDescription(int rating) {
    switch (rating) {
      case 5:
        return '5점 · 아주 만족해요';
      case 4:
        return '4점 · 만족해요';
      case 3:
        return '3점 · 보통이에요';
      case 2:
        return '2점 · 아쉬워요';
      case 1:
        return '1점 · 별로예요';
      default:
        return '';
    }
  }

  // ---------- 오류 문구 ----------
  static const String ratingRequired = '1에서 5 사이로 입력해 주세요.';
  static const String contentTooLong = '500자 이하로 입력해 주세요.';
  static const String sellerNotFound = '판매자를 찾을 수 없습니다.';
  static const String onlyCompletedCanReview = '수거가 완료된 주문만 후기를 쓸 수 있습니다.';
  static const String alreadyReviewed = '이미 후기를 쓴 주문입니다.';
}
