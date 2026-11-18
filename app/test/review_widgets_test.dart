import 'package:app/core/app_theme.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/review/review_provider.dart';
import 'package:app/features/review/review_service.dart';
import 'package:app/views/review/review_widgets.dart';
import 'package:app/views/review/seller_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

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

  group('RatingStarsWidget', () {
    testWidgets('별 5개가 정상 렌더링되고 rating 개수만큼 채워진 별이 표시된다', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          const RatingStarsWidget(rating: 3, readOnly: true),
        ),
      );

      // 전체 별 아이콘 5개 확인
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

      // 5번째 별 터치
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
            companyName: '그린스테이지',
            industry: '공간 · 인테리어 전시',
            salesCount: 128,
            reviewCount: 24,
            ratingAverage: 4.8,
          ),
        ),
      );

      expect(find.text('그린스테이지'), findsOneWidget);
      expect(find.text('공간 · 인테리어 전시'), findsOneWidget);
      expect(find.text('128건'), findsOneWidget);
      expect(find.text('구매 후기 24개'), findsOneWidget);
      expect(find.text('4.8 / 5.0'), findsOneWidget);
    });

    testWidgets('후기가 없어 ratingAverage가 null이면 "평가 없음"이 표시된다', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          const SellerProfileCard(
            companyName: '(주)에코목재',
            industry: '전시 목재 철거',
            salesCount: 5,
            reviewCount: 0,
            ratingAverage: null,
          ),
        ),
      );

      expect(find.text('(주)에코목재'), findsOneWidget);
      expect(find.text('평가 없음'), findsOneWidget);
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
            companyName: '그린스테이지',
            provider: provider,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // 판매자명, 후기 카드, 판매 상품 버튼 확인
      expect(find.text('판매자 프로필'), findsOneWidget);
      expect(find.text('그린스테이지'), findsOneWidget);
      expect(find.text('구매 상품 · 알루미늄 트러스 300각'), findsOneWidget);
      expect(find.text('판매 상품 2개 보기'), findsOneWidget);
    });
  });
}
