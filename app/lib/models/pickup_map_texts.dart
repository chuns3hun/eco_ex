/// 수거 지도 화면에서 사용하는 문구 모음.
class PickupMapTexts {
  PickupMapTexts._();

  // 화면 제목
  static const String screenTitle = '수거 지도';

  // 검색
  static const String searchHint = '수거 장소명 또는 전시장 검색';
  static const String clearSearch = '검색어 지우기';

  // 카테고리
  static const String allCategories = '전체';

  // 지도
  static const String refresh = '새로고침';
  static const String locationCountPrefix = '현장 수거 가능 지점';
  static const String locationCountSuffix = '곳';

  static String locationCount(int count) =>
      '$locationCountPrefix $count$locationCountSuffix';

  static String materialCount(int count) => '$count건';

  // 자재 카드
  static const String fixedPrice = '고정가';
  static const String timesale = '타임세일';
  static const String gradePending = '등급 분석 전';
  static const String priceUnavailable = '가격 정보 없음';

  static String materialQuantity(int quantity, double weightKg) =>
      '$quantity개 · ${_formatWeight(weightKg)}kg';

  static String _formatWeight(double weightKg) {
    final text = weightKg.toStringAsFixed(2);
    return text.replaceFirst(RegExp(r'\.?0+$'), '');
  }

  // 상태 안내
  static const String emptyLocations = '검색 조건에 맞는 수거 장소가 없어요';
  static const String emptyMaterials = '현재 수거 가능한 자재가 없습니다';

  // 오류 및 로딩
  static const String loading = '수거 장소를 불러오는 중입니다';
  static const String loadError = '수거 장소를 불러오지 못했습니다';
  static const String retry = '다시 시도';

  // 수거 장소
  static const String pickupLocation = '수거 장소';
  static const String availableMaterials = '수거 가능한 자재';

  // 접근성
  static const String selectLocation = '수거 장소 선택';
}
