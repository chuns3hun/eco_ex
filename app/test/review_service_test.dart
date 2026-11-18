import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/review/review_provider.dart';
import 'package:app/features/review/review_service.dart';
import 'package:app/models/review_item.dart';
import 'package:flutter_test/flutter_test.dart';

/// ReviewService 및 ReviewProvider 단위 테스트
void main() {
  setUp(() {
    ReviewService.resetDummyData();
    DummyOrderStore.reset();
  });

  group('ReviewService (더미 모드)', () {
    test('판매자 1(그린스테이지)의 정보를 성공적으로 가져온다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final profile = await service.getSellerProfile(1);

      expect(profile.companyId, 1);
      expect(profile.companyName, '그린스테이지');
      expect(profile.salesCount, 128);
      expect(profile.reviewCount, 2);
      expect(profile.ratingAverage, 4.8);
      expect(profile.sellingCount, 2);
    });

    test('판매자 2(에코목재)는 후기가 없어 ratingAverage가 null이다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final profile = await service.getSellerProfile(2);

      expect(profile.companyId, 2);
      expect(profile.companyName, '(주)에코목재');
      expect(profile.reviewCount, 0);
      expect(profile.ratingAverage, isNull);
    });

    test('존재하지 않는 판매자 조회 시 예외를 던진다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      expect(() => service.getSellerProfile(999), throwsException);
    });

    test('판매자의 후기 목록을 최근 순으로 가져온다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final reviews = await service.getSellerReviews(1);

      expect(reviews.length, 2);
      expect(reviews[0].reviewId, 55);
      expect(reviews[0].rating, 5);
      expect(reviews[1].reviewId, 54);
      expect(reviews[1].rating, 4);
    });

    test('후기가 없는 판매자는 빈 목록을 반환한다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final reviews = await service.getSellerReviews(2);

      expect(reviews.isEmpty, isTrue);
    });

    test('후기 등록 시 DummyOrderStore.markReviewed가 호출되고 판매자 통계가 갱신된다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);

      const orderId = 3;
      const request = ReviewCreateRequest(
        rating: 5,
        content: '수거 위치 안내가 정확했습니다.',
      );

      final newReview = await service.createReview(
        orderId: orderId,
        request: request,
        companyId: 1,
        materialName: '화이트 라운지 체어',
      );

      // 1) 반환된 후기 모델 확인
      expect(newReview.orderId, orderId);
      expect(newReview.rating, 5);
      expect(newReview.content, '수거 위치 안내가 정확했습니다.');

      // 2) 규칙 3 검증: DummyOrderStore.markReviewed(orderId) 호출 확인
      final orderJson = DummyOrderStore.find(orderId, DummyOrderStore.sampleBuyer);
      expect(orderJson['has_review'], isTrue);

      // 3) 후기 목록에 추가되었는지 확인
      final reviews = await service.getSellerReviews(1);
      expect(reviews.length, 3);
      expect(reviews.first.content, '수거 위치 안내가 정확했습니다.');

      // 4) 판매자 후기 수 및 평점 갱신 확인 (5 + 4 + 5) / 3 = 4.666... -> 4.7
      final updatedProfile = await service.getSellerProfile(1);
      expect(updatedProfile.reviewCount, 3);
      expect(updatedProfile.ratingAverage, 4.7);
    });

    test('판매자의 판매 자재 목록을 가져온다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final materials = await service.getSellerMaterials(1);

      expect(materials.isNotEmpty, isTrue);
      for (final m in materials) {
        expect(m.quantity > 0, isTrue);
      }
    });
  });

  group('ReviewProvider 상태 관리', () {
    test('loadSellerProfile() 호출 시 프로필과 후기 목록이 정상 적재된다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final provider = ReviewProvider(service: service);

      expect(provider.isLoading, isFalse);
      expect(provider.seller, isNull);

      await provider.loadSellerProfile(1);

      expect(provider.isLoading, isFalse);
      expect(provider.seller, isNotNull);
      expect(provider.seller!.companyName, '그린스테이지');
      expect(provider.reviews.length, 2);
      expect(provider.errorMessage, isNull);
    });

    test('createReview() 성공 시 provider의 reviews 목록 맨 앞에 새 후기가 추가된다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final provider = ReviewProvider(service: service);

      await provider.loadSellerProfile(1);
      expect(provider.reviews.length, 2);

      final success = await provider.createReview(
        orderId: 3,
        rating: 5,
        content: '좋은 거래였습니다.',
        companyId: 1,
      );

      expect(success, isTrue);
      expect(provider.reviews.length, 3);
      expect(provider.reviews.first.content, '좋은 거래였습니다.');
      expect(provider.seller!.reviewCount, 3);
    });

    test('refresh() 호출 시 에러 없이 최신 정보를 다시 불러온다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final provider = ReviewProvider(service: service);

      await provider.loadSellerProfile(1);
      final error = await provider.refresh(1);

      expect(error, isNull);
      expect(provider.seller, isNotNull);
    });
  });
}
