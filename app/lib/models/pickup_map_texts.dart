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
  static String locationCount(int count) => '현장 수거 가능 지점 $count곳';

  /// 핀에 붙는 자재 수
  static String materialCount(int count) => '$count건';

  // 빈 화면
  static const String emptyLocations = '검색 조건에 맞는 수거 장소가 없어요';
  static const String emptyMaterials = '현재 수거 가능한 자재가 없습니다';

  // 오류
  static const String loadError = '수거 장소를 불러오지 못했습니다';
  static const String refreshError = '수거 장소를 새로고침하지 못했습니다';
  static const String retry = '다시 시도';
}
