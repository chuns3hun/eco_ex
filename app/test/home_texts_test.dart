import 'package:app/models/home_texts.dart';
import 'package:app/models/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 앱 홈 3단계: 카드 글자 만들기 (앱 홈 PRD 3-c, 3-d)
void main() {
  /// 시험용 자재. [start]가 있으면 타임세일, 없으면 정가.
  MaterialItem item({
    String? grade,
    double weight = 48,
    int? price,
    int? origin,
    int? current,
    int? start,
  }) => MaterialItem(
    materialId: 1,
    name: '체어',
    category: '가구',
    conditionGrade: grade,
    saleType: start == null ? SaleType.fixed : SaleType.timesale,
    quantity: 4,
    weightKg: weight,
    originPrice: origin,
    price: price,
    currentPrice: current ?? price,
    photoUrl: null,
    pickupLocation: 'KINTEX',
    sellerId: 1,
    sellerName: '(주)그린전시',
    timesale: start == null
        ? null
        : MaterialTimesale(
            startPrice: start,
            minPrice: 0,
            dropPerHour: 1000,
            startAt: DateTime(2026, 9, 1),
            deadline: DateTime(2026, 9, 30, 18),
            isEnded: false,
          ),
  );

  group('정보 줄', () {
    test('수량 · 중량 · 등급', () {
      expect(
        HomeTexts.info(item(grade: 'A', weight: 48.5)),
        '4개 · 48.5kg · A급',
      );
    });

    test('등급이 없으면 "등급 분석 전"', () {
      expect(HomeTexts.info(item(weight: 6)), '4개 · 6kg · 등급 분석 전');
    });
  });

  group('가격', () {
    test('정가: 판매가, 원가가 더 크면 원가 취소선', () {
      final fixed = item(price: 264000, origin: 480000);
      expect(HomeTexts.price(fixed), '264,000원');
      expect(HomeTexts.strikePrice(fixed), '480,000원');
    });

    test('정가: 원가가 없거나 판매가 이하면 취소선 없음', () {
      expect(HomeTexts.strikePrice(item(price: 1000)), isNull);
      expect(HomeTexts.strikePrice(item(price: 1000, origin: 800)), isNull);
    });

    test('타임세일: 지금 가격, 시작가가 더 크면 시작가 취소선', () {
      final sale = item(current: 120000, start: 250000, origin: 900000);
      expect(HomeTexts.price(sale), '120,000원');
      expect(HomeTexts.strikePrice(sale), '250,000원'); // 원가가 아니라 시작가
    });

    test('타임세일: 아직 안 내려갔으면 취소선 없음', () {
      expect(
        HomeTexts.strikePrice(item(current: 250000, start: 250000)),
        isNull,
      );
    });
  });

  group('남은 시간', () {
    final deadline = DateTime(2026, 9, 30, 18); // 수요일 18:00

    test('24시간 미만: 시:분:초', () {
      expect(
        HomeTexts.remaining(deadline, DateTime(2026, 9, 30, 17, 14, 48)),
        '00:45:12',
      );
      expect(
        HomeTexts.remaining(deadline, DateTime(2026, 9, 29, 18, 0, 1)),
        '23:59:59',
      );
    });

    test('24시간 이상: D-n (날짜 기준)', () {
      expect(HomeTexts.remaining(deadline, DateTime(2026, 9, 29, 18)), 'D-1');
      expect(HomeTexts.remaining(deadline, DateTime(2026, 9, 10, 9)), 'D-20');
      // 30시간 남았지만 마감이 모레면 D-2 (PRD 10-10)
      expect(HomeTexts.remaining(deadline, DateTime(2026, 9, 28, 12)), 'D-2');
    });

    test('마감이 지났거나 같은 시각이면 "마감"', () {
      expect(HomeTexts.remaining(deadline, deadline), '마감');
      expect(
        HomeTexts.remaining(deadline, deadline.add(const Duration(seconds: 1))),
        '마감',
      );
      expect(HomeTexts.isEnded(deadline, DateTime(2026, 9, 30, 17)), isFalse);
    });
  });
}
