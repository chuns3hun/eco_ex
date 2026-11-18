import '../core/app_format.dart';

/// 상품 상세 화면의 모든 한국어 문자열 모음 (PRD 6장 models/detail_texts.dart)
class DetailTexts {
  DetailTexts._();

  // ---------- 앱바 및 기본 화면 ----------
  static const String appBarTitle = '상품 상세';
  static const String brandName = 'EcoEx';
  static const String backButton = '뒤로 가기';
  static const String notFound = '자재를 찾을 수 없습니다.';
  static const String retryButton = '다시 시도';
  static const String comingSoonSeller = '판매자의 다른 상품 보기 기능은 준비 중입니다.';
  static const String defaultSellerName = '판매자';
  static const String navigateOrderPayment = '주문·결제 화면으로 이동';

  // ---------- 자재 정보 배지 및 라벨 ----------
  static const String fixedBadge = '고정가 자재';
  static const String timesaleBadge = '타임세일';
  static const String fixedPriceLabel = '고정 판매가';
  static const String timesalePriceLabel = '현재 타임세일 가격';
  static const String fixedPriceDesc = '시간에 따라 가격이 변하지 않아요.';
  static const String timesalePriceDesc = '마감 시한까지 실시간으로 가격이 내려갑니다.';

  // ---------- Vision AI 상태 등급 ----------
  static const String gradeA = 'A급 · 신품급';
  static const String gradeB = 'B급 · 양호';
  static const String gradeC = 'C급 · 사용감';
  static const String noGrade = '등급 분석 전';
  static const String gradeDialogTitle = 'Vision AI 상태 등급 안내';
  static const String gradeADesc = '신품급·미사용 자재입니다.\n파손, 휨, 흠집, 변색이 거의 없는 최상급 자재/소품입니다.';
  static const String gradeBDesc = '경미한 사용감·스크래치가 있으나,\n구조적 결함이 없는 양호한 자재입니다.';
  static const String gradeCDesc = '외관 손상·오염이 있으나,\n보수 또는 부품용으로 재사용 가능한 자재입니다.';
  static const String gradeNoneDesc = 'Vision AI가 사진을 바탕으로\n상태 등급을 판정하기 전입니다.';
  static const String gradeDialogSummary =
      'A급: 신품급 · 미사용\nB급: 경미한 스크래치 · 구조 양호\nC급: 외관 손상 · 부품 재사용용';
  static const String confirm = '확인';

  // ---------- 타임세일 가격 추이 차트 ----------
  static const String chartTitle = '타임세일 가격 하락 추이';
  static const String chartDesc = '시간당 정해진 금액만큼 가격이 하락하며 최저가 도달 시 유지됩니다.';
  static String chartRange(int start, int min) =>
      '시작 ${AppFormat.won(start)} → 최저 ${AppFormat.won(min)}';
  static String chartCurrent(int price) => '현재 ${AppFormat.won(price)}';

  // ---------- 판매자 프로필 카드 ----------
  static const String sellerLoading = '판매자 정보 로딩 중';
  static const String sellerError = '판매자 정보를 불러올 수 없습니다';
  static const String noRating = '평가 없음';
  static String reviewCount(int n) => '· 후기 $n개';
  static String salesCount(int n) => '· 판매 $n건';
  static String sellingCount(int n) => '· 판매 중 $n개';

  // ---------- 수거 가능 시간 슬롯 ----------
  static const String pickupSectionTitle = '수거 가능 시간';
  static const String emptySlots = '등록된 수거 가능 시간이 없습니다.';
  static const String slotClosed = '(마감)';

  // ---------- 하단 구매 바 ----------
  static const String bottomNotice = '결제 완료 순으로 구매 확정 · 슬롯 예약만으로 확보되지 않아요.';
  static const String buyButton = '즉시 구매';
  static const String soldOutButton = '판매 완료 (품절)';
  static const String endedButton = '타임세일 마감';
  static const String myMaterialButton = '내가 등록한 자재';
  static const String myMaterialNotice = '내가 등록한 자재는 구매할 수 없습니다.';

  // ---------- 헬퍼 함수 ----------
  /// 수량 및 중량 포맷팅: "수량 12개 · 중량 48kg"
  static String spec(int quantity, double weightKg) =>
      '수량 $quantity개 · 중량 ${AppFormat.weight(weightKg)}kg';
}
