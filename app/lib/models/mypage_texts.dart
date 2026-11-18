/// 마이페이지 화면 및 위젯에서 사용하는 모든 한국어 텍스트 상수. (PRD §4, §9)
class MypageTexts {
  MypageTexts._();

  // ── 상단 앱바 ──────────────────────────────────────────────────────────────
  static const String title = '마이페이지';
  static const String qrScanTooltip = 'QR 스캔';

  // ── 아직 없는 화면 (다른 담당) ─────────────────────────────────────────────
  static const String qrScanComingSoon = 'QR 스캔 화면 (준비 중)';
  static String orderStatusComingSoon(String materialName) =>
      '$materialName 주문 상태 화면 (준비 중)';

  // ── 회원 정보 배지 및 필드 라벨 ─────────────────────────────────────────────
  static const String badgeIndividual = '개인 회원';
  static const String badgeCompany = '기업 회원';

  static const String labelManager = '담당자';
  static const String labelIndustry = '업종';
  static const String labelBusinessNumber = '사업자번호';
  static const String labelInterestRegion = '관심 지역';
  static const String labelInterestCategory = '관심 카테고리';
  static const String emptyValue = '—';

  // ── 내 주문 내역 ───────────────────────────────────────────────────────────
  static const String ordersHeader = '내 주문 내역';
  static String orderCount(int count) => '총 $count건';

  // ── 주문 상태 배지 ─────────────────────────────────────────────────────────
  static const String statusWaiting = '수거 대기';
  static const String statusPickingUp = '수거 진행 중';
  static const String statusCompleted = '수거 완료';

  // ── 빈 상태 ────────────────────────────────────────────────────────────────
  static const String emptyOrdersTitle = '아직 주문 내역이 없어요';
  static const String emptyOrdersSubtitle = '자재를 구매하면 이곳에서 주문 내역을 확인할 수 있어요';

  // ── 오류 및 재시도 ─────────────────────────────────────────────────────────
  static const String retry = '다시 시도';

  // ── 로그아웃 ───────────────────────────────────────────────────────────────
  static const String logout = '로그아웃';
  static const String logoutConfirmTitle = '로그아웃';
  static const String logoutConfirmMessage = '로그아웃 하시겠습니까?';
  static const String cancel = '취소';
  static const String logoutSuccess = '로그아웃 되었습니다.';

  // ── 서식 (수량 '$quantity개' 규칙 준수) ───────────────────────────────────
  static String pieces(int quantity) => '$quantity개';
  static String quantityAndPrice(int quantity, String formattedPrice) =>
      '$quantity개 · $formattedPrice';
}
