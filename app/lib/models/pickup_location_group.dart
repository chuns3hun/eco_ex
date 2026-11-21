import 'material.dart';

/// 같은 수거 장소에 등록된 자재들을 묶은 모델.
class PickupLocationGroup {
  const PickupLocationGroup({required this.location, required this.materials});

  /// 수거 장소 주소
  final String location;

  /// 해당 장소에서 수거할 수 있는 자재 목록
  final List<MaterialItem> materials;

  /// 해당 장소의 자재 종류 수
  int get materialCount => materials.length;

  /// 해당 장소의 총 자재 수량
  int get totalQuantity =>
      materials.fold<int>(0, (sum, item) => sum + item.quantity);

  /// 그룹이 비어 있는지
  bool get isEmpty => materials.isEmpty;

  /// 자재 목록을 수거 장소 주소별로 묶는다.
  ///
  /// 주소 문자열이 정확히 일치하는 경우에만 같은 그룹으로 처리한다.
  static List<PickupLocationGroup> groupByLocation(List<MaterialItem> items) {
    final grouped = <String, List<MaterialItem>>{};

    for (final item in items) {
      final location = item.pickupLocation;

      if (location.trim().isEmpty) continue;

      grouped.putIfAbsent(location, () => <MaterialItem>[]).add(item);
    }

    return grouped.entries
        .map(
          (entry) => PickupLocationGroup(
            location: entry.key,
            materials: List<MaterialItem>.unmodifiable(entry.value),
          ),
        )
        .toList();
  }

  /// 장소명 검색과 카테고리 필터를 적용한 뒤 그룹화한다.
  static List<PickupLocationGroup> filterAndGroup({
    required List<MaterialItem> items,
    String query = '',
    String? category,
  }) {
    final keyword = query.trim().toLowerCase();

    final filtered = items.where((item) {
      final matchesLocation = item.pickupLocation.toLowerCase().contains(
        keyword,
      );

      final matchesCategory = category == null || item.category == category;

      return matchesLocation && matchesCategory;
    }).toList();

    return groupByLocation(filtered);
  }
}
