import 'material.dart';
import 'signup_options.dart';

/// 판매 상품 등록·자재 등록 완료 화면에 보이는 글자와 선택 목록.
/// (구현 가이드라인 4장 2단계 2번: 정적 텍스트 분리, 판매 등록 PRD 3-h·4장)
/// 문구를 바꿀 때는 이 파일만 고친다.
class SellTexts {
  SellTexts._();

  // ---------- 선택 목록 ----------

  /// 카테고리 5개: 회원가입 관심 품목과 같은 목록 (v1 material.category)
  static const List<String> categories = SignupOptions.categories;

  /// 칩에 보이는 글자: "#목재" (서버에는 "목재")
  static String categoryChipLabel(String category) =>
      SignupOptions.categoryChipLabel(category);

  /// 수거 시간 칩의 시작 시각: 09:00~18:00, 1시간씩 9개 (PRD 10-4)
  static const List<int> slotHours = [9, 10, 11, 12, 13, 14, 15, 16, 17];

  /// 입력 칸 길이 (v1: name 100자, pickup_location 255자, PRD 10-22)
  static const int nameMaxLength = 100;
  static const int locationMaxLength = 255;
  static const int priceMaxDigits = 9; // 999,999,999원
  static const int quantityMaxDigits = 5;

  // ---------- 판매 상품 등록 화면 ----------

  static const String title = '판매 상품 등록';
  static const String subtitle = '사진부터 수거 일정까지 한 번에';

  /// 머리줄 오른쪽 로고 (Figma대로 영어)
  static const String logo = 'EcoEx';

  /// 위쪽 탭: 전시 소품(타임세일) / 전시 자재(정가)
  static String tabLabel(SaleType type) => switch (type) {
    SaleType.timesale => '전시 소품',
    SaleType.fixed => '전시 자재',
  };

  static const String visionTitle = 'Vision AI 이미지 업로드';
  static const String visionBadge = '분석 준비 중';
  static const String visionDescription = '사진 분석은 준비 중이에요.\n카테고리를 직접 골라 주세요.';

  /// 사진 상자 아래 "0 / 1" (1장만 받는다)
  static String photoCount(bool hasPhoto) => hasPhoto ? '1 / 1' : '0 / 1';

  static const String nameLabel = '상품명';
  static const String nameHint = '예: 화이트 라운지 체어 4개 세트';
  static const String categoryLabel = '카테고리';
  static const String quantityLabel = '수량';
  static const String weightLabel = '중량(kg)';
  static const String priceLabel = '판매가 (고정가)';
  static const String originPriceLabel = '원가';

  static const String timesaleTitle = 'D-Day 타임세일';
  static const String timesaleOn = '소품은 시간에 따라 가격을 자동으로 낮출 수 있어요.';
  static const String timesaleOff = '전시 자재는 고정가 상품으로 타임세일을 사용할 수 없어요.';
  static const String deadlineLabel = '마감 일시';
  static const String deadlineHint = '마감 일시를 선택해 주세요';
  static const String notAvailable = '설정 불가';
  static const String startPriceLabel = '시작 가격';
  static const String minPriceLabel = '최저 가격';
  static const String dropLabel = '시간당 하락폭';

  static const String locationLabel = '수거 장소';
  static const String locationHint = '예: KINTEX 제2전시장 4홀';
  static const String pickupDateLabel = '수거 날짜';
  static const String pickupDateHint = '수거 날짜를 선택해 주세요';
  static const String slotLabel = '수거 시간 슬롯 · 복수 선택';
  static const String submitButton = '상품 등록하기';

  static const String unitCount = '개';
  static const String unitKg = 'kg';
  static const String unitWon = '원';

  /// 흐린 칸에 보이는 글자
  static const String disabledValue = '—';

  // 사진 고르기 (PRD 10-20)
  static const String photoFromCamera = '카메라로 찍기';
  static const String photoFromGallery = '갤러리에서 고르기';
  static const String photoFailed = '사진을 불러오지 못했어요';

  // 작성 중 나가기 (PRD 3-j)
  static const String leaveTitle = '작성 중인 내용이 사라져요. 나갈까요?';
  static const String leaveStay = '계속 작성';
  static const String leaveConfirm = '나가기';

  // ---------- 오류 문구 (PRD 3-h) ----------

  static const String photoRequired = '사진을 등록해 주세요';
  static const String nameRequired = '상품명을 입력해 주세요';
  static const String categoryRequired = '카테고리를 선택해 주세요';
  static const String quantityRequired = '수량을 입력해 주세요';
  static const String weightRequired = '중량을 입력해 주세요';
  static const String priceRequired = '판매가를 입력해 주세요';
  static const String originPriceRequired = '원가를 입력해 주세요';
  static const String deadlineRequired = '마감 일시를 선택해 주세요';
  static const String startPriceRequired = '시작 가격을 입력해 주세요';
  static const String minPriceRequired = '최저 가격을 입력해 주세요';
  static const String dropRequired = '시간당 하락폭을 입력해 주세요';
  static const String locationRequired = '수거 장소를 입력해 주세요';
  static const String pickupDateRequired = '수거 날짜를 선택해 주세요';
  static const String quantityTooSmall = '수량은 1개 이상이어야 합니다';
  static const String weightInvalid = '중량은 0보다 크게, 소수점 둘째 자리까지 입력해 주세요';
  static const String minPriceTooHigh = '최저 가격은 시작 가격보다 클 수 없습니다';
  static const String dropTooLarge = '시간당 하락폭은 시작가와 최저가의 차이보다 클 수 없습니다';
  static const String dropTooSmall = '시간당 하락폭은 1원 이상이어야 합니다';
  static const String deadlinePast = '마감 일시는 지금보다 뒤여야 합니다';
  static const String slotRequired = '수거 시간을 하나 이상 선택해 주세요';
  static const String slotPast = '지난 수거 시간이 있습니다. 다시 선택해 주세요';

  /// 예상하지 못한 오류 (등록 버튼 위)
  static const String unknownError = '등록하지 못했어요. 잠시 후 다시 시도해 주세요.';

  // ---------- 자재 등록 완료 화면 ----------

  static const String completeTitle = '자재 등록 완료';
  static const String completeHeadline = '자재가 등록되었어요';
  static const String completeDescription =
      '등록한 자재와 판매 조건을 확인해 주세요.\n새로운 거래를 시작할 준비가 되었어요.';
  static const String summaryTitle = '등록 요약';

  /// 등급 배지: Vision AI 판정 전에는 "등급 분석 전" (PRD 3-f)
  static String gradeBadge(String? grade) =>
      grade == null ? '등급 분석 전' : '$grade급';

  /// "목재 > 상품명"
  static String categoryPath(String category, String name) =>
      '$category > $name';

  /// "수량 4개 · 중량 12.5kg"
  static String amountLine(int quantity, String weight) =>
      '수량 $quantity$unitCount · 중량 $weight$unitKg';

  static const String startPrice = '시작가';
  static const String minPrice = '최저가';
  static const String price = '판매가';
  static const String originPrice = '원가';

  /// "마감 2026.09.30 (수) · 18:00"
  static String deadlineLine(String dateTime) => '마감 $dateTime';

  static const String scheduleTitle = '수거 일정';
  static const String scheduleLocation = '수거 장소';
  static const String scheduleDate = '수거 날짜';
  static const String scheduleTimes = '수거 가능 시간';
  static const String nextTitle = '등록 자재를 확인해 보세요';
  static const String nextDescription = '자재 상세 화면에서 등록 내용과 판매 조건을 확인할 수 있어요.';
  static const String detailButton = '등록 자재 확인';
  static const String homeButton = '홈으로';

  /// 등록 자재 확인: 자재 상세 화면이 아직 없다 (PRD 10-10)
  static const String comingSoon = '준비 중인 기능이에요';
}
