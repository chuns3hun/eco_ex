import 'package:app/models/detail_texts.dart';
import 'package:app/models/seller_profile.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SellerProfile 모델 테스트 (API #18)', () {
    Map<String, dynamic> sampleJson() => {
          'company_id': 1,
          'company_name': '(주)그린전시',
          'industry': '공간 · 인테리어 전시',
          'sales_count': 128,
          'rating_average': 4.8,
          'review_count': 24,
          'selling_count': 18,
        };

    test('정상 JSON 파싱', () {
      final profile = SellerProfile.fromJson(sampleJson());
      expect(profile.companyId, 1);
      expect(profile.companyName, '(주)그린전시');
      expect(profile.industry, '공간 · 인테리어 전시');
      expect(profile.salesCount, 128);
      expect(profile.ratingAverage, 4.8);
      expect(profile.reviewCount, 24);
      expect(profile.sellingCount, 18);
    });

    test('rating_average가 null인 경우 (후기 없음)', () {
      final json = sampleJson()..['rating_average'] = null;
      final profile = SellerProfile.fromJson(json);
      expect(profile.ratingAverage, isNull);
    });

    test('rating_average가 정수 5로 온 경우 5.0 double로 변환', () {
      final json = sampleJson()..['rating_average'] = 5;
      final profile = SellerProfile.fromJson(json);
      expect(profile.ratingAverage, 5.0);
    });

    test('industry가 null인 경우', () {
      final json = sampleJson()..['industry'] = null;
      final profile = SellerProfile.fromJson(json);
      expect(profile.industry, isNull);
    });

    test('toJson 직렬화 및 역직렬화 왕복 일치', () {
      final original = SellerProfile.fromJson(sampleJson());
      final json = original.toJson();
      final restored = SellerProfile.fromJson(json);

      expect(restored.companyId, original.companyId);
      expect(restored.companyName, original.companyName);
      expect(restored.industry, original.industry);
      expect(restored.salesCount, original.salesCount);
      expect(restored.ratingAverage, original.ratingAverage);
      expect(restored.reviewCount, original.reviewCount);
      expect(restored.sellingCount, original.sellingCount);
    });

    test('잘못된 JSON 형식 예외 처리', () {
      expect(() => SellerProfile.fromJson(null), throwsFormatException);
      expect(() => SellerProfile.fromJson('not a map'), throwsFormatException);
      expect(
        () => SellerProfile.fromJson(sampleJson()..remove('company_name')),
        throwsFormatException,
      );
      expect(
        () => SellerProfile.fromJson(sampleJson()..remove('company_id')),
        throwsFormatException,
      );
    });
  });

  group('DetailTexts 문자열 포맷팅 헬퍼 테스트', () {
    test('자재 규격 포맷팅 (spec)', () {
      expect(DetailTexts.spec(12, 48.0), '수량 12개 · 중량 48kg');
      expect(DetailTexts.spec(5, 6.5), '수량 5개 · 중량 6.5kg');
    });

    test('차트 텍스트 포맷팅 (chartRange, chartCurrent)', () {
      expect(
        DetailTexts.chartRange(180000, 50000),
        '시작 180,000원 → 최저 50,000원',
      );
      expect(DetailTexts.chartCurrent(85000), '현재 85,000원');
    });

    test('판매자 카드 카운트 라벨 포맷팅', () {
      expect(DetailTexts.reviewCount(24), '· 후기 24개');
      expect(DetailTexts.salesCount(128), '· 판매 128건');
      expect(DetailTexts.sellingCount(18), '· 판매 중 18개');
    });
  });
}
