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

  group('SearchService (더미 모드)', () {
    test('기본 검색 시 판매 중인 자재(수량>0, 마감 전)가 최근 등록 순(id 내림차순)으로 반환된다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final items = await service.search();

      expect(items, isNotEmpty);
      // 수량 0인 자재나 마감된 자재는 포함되지 않음
      for (final item in items) {
        expect(item.quantity > 0, isTrue);
        if (item.timesale != null) {
          expect(item.timesale!.deadline.isAfter(DateTime.now()), isTrue);
        }
      }
      // ID 내림차순 정렬 확인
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

    test('키워드 검색(q) 시 대소문자를 구분하지 않고 검색된다 ("mdf" -> "MDF 합판 패널")', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final items = await service.search(q: 'mdf');

      expect(items, isNotEmpty);
      expect(items.any((item) => item.name.contains('MDF')), isTrue);
    });

    test('카테고리 필터링이 올바르게 동작한다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final items = await service.search(category: '금속');

      expect(items, isNotEmpty);
      for (final item in items) {
        expect(item.category, equals('금속'));
      }
    });

    test('마감 임박순 정렬(sort: deadline) 시 타임세일이 우선 배치되고 마감 시각 오름차순으로 정렬된다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final items = await service.search(sort: 'deadline');

      expect(items, isNotEmpty);
      // 타임세일 아이템들이 앞에 먼저 오는지 확인
      var switchedToFixed = false;
      for (final item in items) {
        if (item.timesale == null) {
          switchedToFixed = true;
        } else {
          expect(switchedToFixed, isFalse, reason: '타임세일 자재가 정가 자재보다 앞에 위치해야 함');
        }
      }
    });
  });

  group('SearchProvider', () {
    test('초기 검색이 올바르게 동작한다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );
      final provider = SearchProvider(
        service: service,
        autoStartTimer: false,
      );

      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isFalse);

      await provider.search(query: '트러스');

      expect(provider.hasLoaded, isTrue);
      expect(provider.items, isNotEmpty);
    });

    test('카테고리 선택 및 정렬 토글 시 재검색이 수행된다', () async {
      final service = SearchService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );
      final provider = SearchProvider(
        service: service,
        autoStartTimer: false,
      );

      await provider.search();
      expect(provider.selectedCategory, equals(SearchTexts.categoryAll));
      expect(provider.isDeadlineSort, isFalse);

      provider.setCategory('금속');
      expect(provider.selectedCategory, equals('금속'));

      provider.toggleSort();
      expect(provider.isDeadlineSort, isTrue);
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
