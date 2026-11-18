/// 자재 상세 검색 화면에서 사용하는 모든 한국어 텍스트 상수 및 서식.
class SearchTexts {
  SearchTexts._();

  // ── 상단 검색바 ────────────────────────────────────────────────────────────
  static const String hint = '자재명, 전시 소품 검색';

  // ── 카테고리 칩 ───────────────────────────────────────────────────────────
  static const String categoryAll = '전체';
  static const List<String> categories = ['전체', '목재', '금속', '가전', '가구', '물류'];

  // ── 상태 등급 칩 ──────────────────────────────────────────────────────────
  static const String gradeAll = '전체';
  static const List<String> grades = ['전체', 'A등급', 'B등급', 'C등급'];

  // ── 가격 범위 필터 ────────────────────────────────────────────────────────
  static const String priceFilterDefault = '가격대 설정';
  static const String priceFilterTitle = '가격 범위 설정';
  static const String minPriceLabel = '최소 금액';
  static const String maxPriceLabel = '최대 금액';
  static const String priceWon = '원';
  static const String unlimited = '무제한';
  static const String reset = '초기화';
  static const String apply = '적용하기';

  // ── 정렬 옵션 ─────────────────────────────────────────────────────────────
  static const String sortRecent = '최근 등록 순';
  static const String sortDeadline = '마감 임박순';
  static const String sortPriceAsc = '가격 낮은 순';
  static const String sortPriceDesc = '가격 높은 순';

  static const List<String> sortOptions = [
    sortRecent,
    sortDeadline,
    sortPriceAsc,
    sortPriceDesc,
  ];

  // ── 최근 검색어 ───────────────────────────────────────────────────────────
  static const String recentKeywordsTitle = '최근 검색어';
  static const String clearAll = '전체 삭제';

  // ── 결과 건수 및 수량 서식 ─────────────────────────────────────────────────
  /// 결과 건수 서식 ('검색 결과 N건' 또는 'XX N건')
  static String resultCount(String category, int count) =>
      category == categoryAll ? '검색 결과 ${count}건' : '$category ${count}건';

  /// 수량 서식 (AppFormat.pieces 사용 금지 규칙 준수)
  static String pieces(int quantity) => '${quantity}개';

  // ── 빈 결과 및 오류 안내 ───────────────────────────────────────────────────
  static const String emptyTitle = '검색 결과가 없어요';
  static const String emptySubtitle = '다른 검색어나 필터를 선택해 보세요';
  static const String retry = '다시 시도';
  static const String unknownError = '일시적인 오류가 발생했습니다. 잠시 후 다시 시도해 주세요.';
  static const String detailComingSoon = '상세 (준비 중)';
}
