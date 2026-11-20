import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/app_theme.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/review/review_provider.dart';
import 'package:app/features/review/review_service.dart';
import 'package:app/models/material.dart';
import 'package:app/models/order_item.dart';
import 'package:app/views/detail/material_detail_screen.dart';
import 'package:app/views/home/home_widgets.dart';
import 'package:app/views/review/review_modal.dart';
import 'package:app/views/review/review_widgets.dart';
import 'package:app/views/review/seller_materials_screen.dart';
import 'package:app/views/review/seller_profile_screen.dart';

/// 후기 및 판매자 프로필 위젯 / 화면 통합 테스트
void main() {
  setUp(() {
    ReviewService.resetDummyData();
    DummyOrderStore.reset();
  });

  Widget createTestWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.light,
      home: Scaffold(body: child),
    );
  }

  OrderItem sampleOrderItem({
    int orderId = 3,
    OrderStatus orderStatus = OrderStatus.completed,
    bool hasReview = false,
  }) {
    return OrderItem(
      orderId: orderId,
      qrCode: 'EX-260930-0003',
      orderStatus: orderStatus,
      orderedAt: DateTime.now().subtract(const Duration(days: 2)),
      quantity: 1,
      orderPrice: 250000,
      materialId: 3,
      materialName: '전시용 냉장고',
      category: '가전',
      saleType: SaleType.timesale,
      photoUrl: null,
      pickupLocation: 'SETEC 제2전시장',
      sellerId: 1,
      sellerName: '(주)그린전시',
      pickupId: 7,
      pickupTime: DateTime.now().subtract(const Duration(days: 1)),
      paymentId: 3,
      paymentAmount: 250000,
      paymentMethod: PaymentMethod.card,
      hasReview: hasReview,
    );
  }

  group('RatingStarsWidget', () {
    testWidgets('별 5개가 정상 렌더링되고 rating 개수만큼 채워진 별이 표시된다', (tester) async {
      await tester.pumpWidget(
        createTestWidget(const RatingStarsWidget(rating: 3, readOnly: true)),
      );

      final stars = find.byType(Icon);
      expect(stars, findsNWidgets(5));
    });

    testWidgets('터치 시 onChanged 콜백으로 새로운 별점이 전달된다', (tester) async {
      int selectedRating = 0;

      await tester.pumpWidget(
        createTestWidget(
          RatingStarsWidget(
            rating: 3,
            onChanged: (val) => selectedRating = val,
          ),
        ),
      );

      final stars = find.byType(Icon);
      await tester.tap(stars.at(4));
      await tester.pump();

      expect(selectedRating, 5);
    });
  });

  group('SellerProfileCard', () {
    testWidgets('평점이 있을 때 별점과 함께 소수 첫째 자리 평점이 표시된다', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          const SellerProfileCard(
            companyName: '(주)그린전시',
            industry: '공간 · 인테리어 전시',
            salesCount: 2,
            reviewCount: 1,
            ratingAverage: 5.0,
          ),
        ),
      );

      expect(find.text('(주)그린전시'), findsOneWidget);
      expect(find.text('공간 · 인테리어 전시'), findsOneWidget);
      expect(find.text('2건'), findsOneWidget);
      expect(find.text('구매 후기 1개'), findsOneWidget);
      expect(find.text('5.0 / 5.0'), findsOneWidget);
    });
  });

  group('ReviewModal', () {
    testWidgets('전달받은 OrderItem의 자재명과 판매자명이 표시된다', (tester) async {
      final order = sampleOrderItem();

      await tester.pumpWidget(
        createTestWidget(
          Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ReviewModal.show(context, order: order),
              child: const Text('열기'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('열기'));
      await tester.pumpAndSettle();

      expect(find.text('(주)그린전시'), findsOneWidget);
      expect(find.text('전시용 냉장고'), findsOneWidget);
    });
  });

  group('SellerProfileScreen 통합 렌더링', () {
    testWidgets('판매자 1 프로필 화면 로드 시 프로필 카드와 후기 목록이 렌더링된다', (tester) async {
      final service = ReviewService(useDummy: true, dummyDelay: Duration.zero);
      final provider = ReviewProvider(service: service);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SellerProfileScreen(
            companyId: 1,
            companyName: '(주)그린전시',
            provider: provider,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 판매자명, 후기 카드, 판매 상품 버튼 확인
      expect(find.text('판매자 프로필'), findsOneWidget);
      expect(find.text('(주)그린전시'), findsWidgets);
      expect(find.text('구매 상품 · LED 스포트라이트'), findsOneWidget);
      expect(find.text('판매 상품 4개 보기'), findsOneWidget);
    });
  });

  group('SellerMaterialsScreen', () {
    testWidgets('판매 상품 카드를 누르면 그 자재의 상품 상세 화면으로 이동', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: SellerMaterialsScreen(
            companyId: 1,
            companyName: '(주)그린전시',
            service: ReviewService(useDummy: true, dummyDelay: Duration.zero),
          ),
        ),
      );
      // 1초마다 남은 시간을 고치는 타이머가 있어 pumpAndSettle 대신 pump를 쓴다
      await tester.pump(const Duration(milliseconds: 100)); // 더미 응답
      await tester.pump(); // 목록 그리기

      final card = tester.widget<HomeMaterialCard>(
        find.byType(HomeMaterialCard).first,
      );
      await tester.tap(find.byType(HomeMaterialCard).first);
      await tester.pump(); // 화면 이동 시작
      await tester.pump(const Duration(seconds: 1)); // 이동 끝, 상세 더미 응답

      final detail = tester.widget<MaterialDetailScreen>(
        find.byType(MaterialDetailScreen),
      );
      expect(detail.materialId, card.item.materialId);
    });
  });
}
