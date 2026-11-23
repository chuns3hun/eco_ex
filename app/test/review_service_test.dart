import 'package:app/core/api_client.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/review/review_provider.dart';
import 'package:app/features/review/review_service.dart';
import 'package:app/models/order_item.dart';
import 'package:app/models/review_item.dart';
import 'package:flutter_test/flutter_test.dart';

/// ReviewService 및 ReviewProvider 단위 테스트
void main() {
  setUp(() {
    ReviewService.resetDummyData();
    DummyOrderStore.reset();
  });

  group('ReviewService (더미 모드)', () {
    test(
      '판매자 1((주)그린전시)의 정보를 성공적으로 가져온다 (판매 중 4, 수거 완료 2, 후기 1개, 별점 5.0)',
      () async {
        final service = ReviewService(
          useDummy: true,
          dummyDelay: Duration.zero,
        );
        final profile = await service.getSellerProfile(1);

        expect(profile.companyId, 1);
        expect(profile.companyName, '(주)그린전시');
        expect(profile.salesCount, 2);
        expect(profile.reviewCount, 1);
        expect(profile.ratingAverage, 5.0);
        expect(profile.sellingCount, 4);
      },
    );

    test('존재하지 않는 판매자 조회 시 예외를 던진다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      expect(() => service.getSellerProfile(999), throwsException);
    });

    test('판매자의 후기 목록에 4번 주문 후기 1개가 들어있다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final reviews = await service.getSellerReviews(1);

      expect(reviews.length, 1);
      expect(reviews[0].orderId, 4);
      expect(reviews[0].rating, 5);
      expect(reviews[0].materialName, 'LED 스포트라이트');
      expect(reviews[0].buyerName, '김*코');
    });

    test('수거 완료 상태가 아닌 주문(1번 대기 주문)으로 후기 작성 시 예외를 던진다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);

      // 1번 주문: OrderStatus.waiting
      final order = OrderItem.fromJson(
        DummyOrderStore.find(1, DummyOrderStore.sampleBuyer),
      );
      const request = ReviewCreateRequest(rating: 5, content: '좋아요');
      expect(
        () => service.createReview(
          order: order,
          request: request,
          buyerName: '김*코',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            '수거가 완료된 주문만 후기를 쓸 수 있습니다.',
          ),
        ),
      );
    });

    test('이미 후기를 작성한 주문(4번 주문)으로 후기 작성 시 예외를 던진다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);

      // 4번 주문: hasReview == true
      final order = OrderItem.fromJson(
        DummyOrderStore.find(4, DummyOrderStore.sampleBuyer),
      );
      const request = ReviewCreateRequest(rating: 5, content: '좋아요');
      expect(
        () => service.createReview(
          order: order,
          request: request,
          buyerName: '김*코',
        ),
        throwsA(
          isA<ApiException>().having(
            (e) => e.message,
            'message',
            '이미 후기를 쓴 주문입니다.',
          ),
        ),
      );
    });

    test('수거 완료되고 후기를 쓰지 않은 3번 주문으로 후기 등록 시 성공한다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);

      const orderId = 3;
      final order = OrderItem.fromJson(
        DummyOrderStore.find(orderId, DummyOrderStore.sampleBuyer),
      );
      const request = ReviewCreateRequest(
        rating: 5,
        content: '수거 위치 안내가 정확했습니다.',
      );

      final newReview = await service.createReview(
        order: order,
        request: request,
        buyerName: '김*코',
      );

      // 1) 반환된 후기 모델 확인
      expect(newReview.orderId, orderId);
      expect(newReview.rating, 5);
      expect(newReview.content, '수거 위치 안내가 정확했습니다.');

      // 2) DummyOrderStore.markReviewed(orderId) 확인
      final orderJson = DummyOrderStore.find(
        orderId,
        DummyOrderStore.sampleBuyer,
      );
      expect(orderJson['has_review'], isTrue);

      // 3) 후기 목록에 추가되었는지 확인 (1개 -> 2개)
      final reviews = await service.getSellerReviews(1);
      expect(reviews.length, 2);
      expect(reviews.first.content, '수거 위치 안내가 정확했습니다.');

      // 4) 판매자 후기 수 및 평점 갱신 확인 (5 + 5) / 2 = 5.0
      final updatedProfile = await service.getSellerProfile(1);
      expect(updatedProfile.reviewCount, 2);
      expect(updatedProfile.ratingAverage, 5.0);
    });

    test('판매자의 판매 자재 목록에서 수량 0 및 마감된 타임세일은 제외된다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final materials = await service.getSellerMaterials(1);

      expect(materials.isNotEmpty, isTrue);
      for (final m in materials) {
        expect(m.quantity > 0, isTrue);
        if (m.timesale != null) {
          expect(m.timesale!.deadline.isAfter(DateTime.now()), isTrue);
          expect(m.currentPrice, isNotNull);
        }
      }
    });
  });

  group('ReviewProvider', () {
    test('loadSellerProfile로 판매자 프로필과 후기 목록을 함께 로드한다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final provider = ReviewProvider(service: service);

      expect(provider.isLoading, isFalse);
      expect(provider.seller, isNull);
      expect(provider.reviews.isEmpty, isTrue);

      await provider.loadSellerProfile(1);

      expect(provider.isLoading, isFalse);
      expect(provider.seller, isNotNull);
      expect(provider.seller!.companyName, '(주)그린전시');
      expect(provider.reviews.length, 1);
      expect(provider.errorMessage, isNull);
    });

    test('createReview 성공 시 리뷰 목록과 프로필이 자동 갱신된다', () async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final provider = ReviewProvider(service: service);

      await provider.loadSellerProfile(1);
      expect(provider.reviews.length, 1);

      // 3번 주문 (수거 완료, 후기 미작성)
      final order = OrderItem.fromJson(
        DummyOrderStore.find(3, DummyOrderStore.sampleBuyer),
      );
      final success = await provider.createReview(
        order: order,
        rating: 5,
        content: '아주 만족합니다.',
        buyerName: '김*코',
      );

      expect(success, isTrue);
      expect(provider.reviews.length, 2);
      expect(provider.seller!.reviewCount, 2);
    });
  });
}
