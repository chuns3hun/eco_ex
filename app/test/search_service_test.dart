import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/search/search_provider.dart';
import 'package:app/features/search/search_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/search_texts.dart';

void main() {
  setUp(() {
    DummyMaterialStore.reset();
  });

  tearDown(() {
    DummyMaterialStore.reset();
  });

  group('SearchService (더미 모드 다중 조건 검색)', () {
    test('기본 검색 시 판매 중인 자재(수량>0, 마감 전)가 최근 등록 순으로 반환된다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final items = await service.search();

      expect(items, isNotEmpty);
      for (final item in items) {
        expect(item.quantity > 0, isTrue);
        if (item.timesale != null) {
          expect(item.timesale!.deadline.isAfter(DateTime.now()), isTrue);
        }
      }
      for (var i = 0; i < items.length - 1; i++) {
        expect(items[i].materialId >= items[i + 1].materialId, isTrue);
      }
    });

    test('키워드 검색(q)으로 상품명에 포함된 자재만 필터링된다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final items = await service.search(q: '트러스');

      expect(items, isNotEmpty);
      for (final item in items) {
        expect(item.name.contains('트러스'), isTrue);
      }
    });

    test('카테고리 및 상태 등급 다중 필터링이 올바르게 동작한다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final items = await service.search(category: '가전', grade: 'A등급');

      expect(items, isNotEmpty);
      for (final item in items) {
        expect(item.category, equals('가전'));
        expect(item.conditionGrade, equals('A'));
      }
    });

    test('가격 범위(minPrice, maxPrice) 필터링이 올바르게 동작한다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final items = await service.search(minPrice: 50000, maxPrice: 100000);

      expect(items, isNotEmpty);
      for (final item in items) {
        final price = item.currentPrice ?? item.price ?? 0;
        expect(price >= 50000 && price <= 100000, isTrue);
      }
    });

    test('정렬 옵션(마감 임박순, 가격 낮은 순, 가격 높은 순)이 올바르게 정렬된다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      // 1. 마감 임박순
      final deadlineItems = await service.search(sort: SearchTexts.sortDeadline);
      expect(deadlineItems, isNotEmpty);
      var switchedToFixed = false;
      for (final item in deadlineItems) {
        if (item.timesale == null) {
          switchedToFixed = true;
        } else {
          expect(switchedToFixed, isFalse);
        }
      }

      // 2. 가격 낮은 순
      final ascItems = await service.search(sort: SearchTexts.sortPriceAsc);
      for (var i = 0; i < ascItems.length - 1; i++) {
        final priceA = ascItems[i].currentPrice ?? ascItems[i].price ?? 0;
        final priceB = ascItems[i + 1].currentPrice ?? ascItems[i + 1].price ?? 0;
        expect(priceA <= priceB, isTrue);
      }

      // 3. 가격 높은 순
      final descItems = await service.search(sort: SearchTexts.sortPriceDesc);
      for (var i = 0; i < descItems.length - 1; i++) {
        final priceA = descItems[i].currentPrice ?? descItems[i].price ?? 0;
        final priceB = descItems[i + 1].currentPrice ?? descItems[i + 1].price ?? 0;
        expect(priceA >= priceB, isTrue);
      }
    });
  });

  group('SearchProvider 다중 조건 상태 관리', () {
    test('다중 필터(카테고리, 상태 등급, 가격 범위, 정렬) 설정 시 재검색이 수행된다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );
      final provider = SearchProvider(
        service: service,
        autoStartTimer: false,
      );

      await provider.search();
      expect(provider.hasLoaded, isTrue);

      provider.setCategory('금속');
      expect(provider.selectedCategory, equals('금속'));

      provider.setGrade('A등급');
      expect(provider.selectedGrade, equals('A등급'));

      provider.setPriceRange(100000, 800000);
      expect(provider.minPrice, equals(100000));
      expect(provider.maxPrice, equals(800000));

      provider.setSort(SearchTexts.sortPriceAsc);
      expect(provider.selectedSort, equals(SearchTexts.sortPriceAsc));

      provider.resetPriceRange();
      expect(provider.minPrice, isNull);
      expect(provider.maxPrice, isNull);
    });

    test('최근 검색어 관리 (최대 5개, 중복 방지, 삭제)', () {
      final provider = SearchProvider(
        service: SearchService(useDummy: true, dummyDelay: Duration.zero),
        initialRecentKeywords: [],
        autoStartTimer: false,
      );

      provider.addRecentKeyword('1');
      provider.addRecentKeyword('2');
      provider.addRecentKeyword('3');
      provider.addRecentKeyword('4');
      provider.addRecentKeyword('5');
      provider.addRecentKeyword('6');

      expect(provider.recentKeywords.length, equals(5));
      expect(provider.recentKeywords.first, equals('6'));
      expect(provider.recentKeywords.contains('1'), isFalse);

      provider.removeRecentKeyword('6');
      expect(provider.recentKeywords.contains('6'), isFalse);

      provider.clearRecentKeywords();
      expect(provider.recentKeywords, isEmpty);
    });

    test('당겨서 새로고침이 성공하면 에러 없이 갱신된다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );
      final provider = SearchProvider(
        service: service,
        autoStartTimer: false,
      );

      final error = await provider.refresh();
      expect(error, isNull);
      expect(provider.hasLoaded, isTrue);
    });
  });
}
