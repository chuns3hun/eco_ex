import 'package:app/models/material.dart';
import 'package:app/models/pickup_location_group.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  MaterialItem makeMaterial({
    required int id,
    required String location,
    required String category,
    int quantity = 5,
  }) {
    return MaterialItem(
      materialId: id,
      name: '테스트 자재 $id',
      category: category,
      conditionGrade: 'A',
      saleType: SaleType.fixed,
      quantity: quantity,
      weightKg: 10,
      originPrice: null,
      price: 10000,
      currentPrice: null,
      photoUrl: null,
      pickupLocation: location,
      sellerId: 1,
      sellerName: '테스트 판매자',
      timesale: null,
    );
  }

  group('수거 장소 그룹화', () {
    final items = [
      makeMaterial(id: 1, location: '킨텍스', category: '목재'),
      makeMaterial(id: 2, location: '코엑스', category: '금속'),
      makeMaterial(id: 3, location: '킨텍스', category: '가전'),
    ];

    test('같은 수거 장소의 자재를 하나로 묶는다', () {
      final groups = PickupLocationGroup.groupByLocation(items);

      expect(groups.length, 2);
      expect(groups.first.location, '킨텍스');
      expect(groups.first.materialCount, 2);
      expect(groups.first.totalQuantity, 10);
      expect(groups.last.location, '코엑스');
    });

    test('수거 장소 이름으로 검색한다', () {
      final groups = PickupLocationGroup.filterAndGroup(
        items: items,
        query: '킨텍스',
      );

      expect(groups.length, 1);
      expect(groups.first.location, '킨텍스');
      expect(groups.first.materialCount, 2);
    });

    test('카테고리별로 필터링한다', () {
      final groups = PickupLocationGroup.filterAndGroup(
        items: items,
        category: '목재',
      );

      expect(groups.length, 1);
      expect(groups.first.materials.single.category, '목재');
    });

    test('검색어와 카테고리를 동시에 적용한다', () {
      final groups = PickupLocationGroup.filterAndGroup(
        items: items,
        query: '킨텍스',
        category: '금속',
      );

      expect(groups, isEmpty);
    });

    test('검색 결과가 없으면 빈 목록을 반환한다', () {
      final groups = PickupLocationGroup.filterAndGroup(
        items: items,
        query: '없는 전시장',
      );

      expect(groups, isEmpty);
    });

    test('수거 장소가 비어 있는 자재는 제외한다', () {
      final groups = PickupLocationGroup.groupByLocation([
        makeMaterial(id: 4, location: '  ', category: '목재'),
      ]);

      expect(groups, isEmpty);
    });
  });
}
