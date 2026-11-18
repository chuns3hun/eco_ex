/// 자재 검색 화면에서 사용하는 모든 한국어 텍스트 상수. (PRD §4)
/// 화면에 하드코딩된 문자열을 이 클래스에서만 관리한다.
class SearchTexts {
  SearchTexts._();

  // ── 검색바 ────────────────────────────────────────────────────────────────
  static const String hint = '자재명, 전시 소품 검색';

  // ── 카테고리 칩 ───────────────────────────────────────────────────────────
  static const String categoryAll = '전체';

  /// '전체'를 맨 앞에 붙인 전체 카테고리 목록.
  /// MaterialCategory.all = ['목재', '금속', '가전', '가구', '물류']
  static const List<String> categories = ['전체', '목재', '금속', '가전', '가구', '물류'];

  // ── 정렬 ──────────────────────────────────────────────────────────────────
  static const String sortDefault = '최근 등록 순';
  static const String sortDeadline = '마감 임박순';

  // ── 결과 건수 ─────────────────────────────────────────────────────────────
  /// 카테고리 선택 시: 'XX 3건', 전체: '검색 결과 3건'
  static String resultCount(String category, int count) =>
      category == categoryAll ? '검색 결과 ${count}건' : '$category ${count}건';

  // ── 최근 검색어 ───────────────────────────────────────────────────────────
  static const String recentLabel = '최근 검색어';
  static const String clearAll = '전체 삭제';

  // ── 빈 결과 및 오류 ───────────────────────────────────────────────────────
  static const String emptyTitle = '검색 결과가 없어요';
  static const String emptySubtitle = '다른 검색어나 필터를 선택해 보세요';
  static const String retry = '다시 시도';

  // ── 수량 (AppFormat.pieces 사용 금지) ─────────────────────────────────────
  static String pieces(int quantity) => '${quantity}개';
}
