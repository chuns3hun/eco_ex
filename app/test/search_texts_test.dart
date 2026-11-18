import 'package:flutter_test/flutter_test.dart';

import 'package:app/models/search_texts.dart';

void main() {
  group('SearchTexts 모델 테스트', () {
    test('기본 텍스트 및 라벨 목록이 비어있지 않고 올바른 값을 가진다', () {
      expect(SearchTexts.hint, equals('자재명, 전시 소품 검색'));
      expect(SearchTexts.categories, equals(['전체', '목재', '금속', '가전', '가구', '물류']));
      expect(SearchTexts.grades, equals(['전체', 'A등급', 'B등급', 'C등급']));
      expect(SearchTexts.sortOptions.length, equals(4));
      expect(SearchTexts.sortOptions, contains('최근 등록 순'));
      expect(SearchTexts.sortOptions, contains('마감 임박순'));
      expect(SearchTexts.sortOptions, contains('가격 낮은 순'));
      expect(SearchTexts.sortOptions, contains('가격 높은 순'));
    });

    test('결과 건수 서식(resultCount)이 카테고리 선택 여부에 따라 올바르게 생성된다', () {
      // 전체일 때
      expect(SearchTexts.resultCount('전체', 5), equals('검색 결과 5건'));
      // 특정 카테고리일 때
      expect(SearchTexts.resultCount('금속', 3), equals('금속 3건'));
    });

    test('수량 서식(pieces)이 AppFormat.pieces 없이 올바른 문자열을 반환한다', () {
      expect(SearchTexts.pieces(12), equals('12개'));
      expect(SearchTexts.pieces(0), equals('0개'));
    });

    test('가격 범위 관련 텍스트들이 올바르게 정의되어 있다', () {
      expect(SearchTexts.priceFilterDefault, equals('가격대 설정'));
      expect(SearchTexts.priceFilterTitle, equals('가격 범위 설정'));
      expect(SearchTexts.minPriceLabel, equals('최소 금액'));
      expect(SearchTexts.maxPriceLabel, equals('최대 금액'));
      expect(SearchTexts.reset, equals('초기화'));
      expect(SearchTexts.apply, equals('적용하기'));
    });
  });
}
