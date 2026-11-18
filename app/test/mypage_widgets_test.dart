import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/app_theme.dart';
import 'package:app/models/order_item.dart';
import 'package:app/views/mypage/mypage_screen.dart';
import 'package:app/views/mypage/mypage_widgets.dart';

void main() {
  Widget buildTestWidget(Widget child) {
    return MaterialApp(
      theme: AppTheme.light,
      home: child,
    );
  }

  group('UserProfileCard', () {
    testWidgets('개인 회원 프로필 카드 정보가 정상 렌더링된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const Scaffold(
            body: UserProfileCard(
              isCompany: false,
              name: '김문영',
              email: 'kim@example.com',
              interestRegion: '경기',
              interestCategory: '가구',
            ),
          ),
        ),
      );

      expect(find.text('김문영'), findsOneWidget);
      expect(find.text('개인 회원'), findsOneWidget);
      expect(find.text('kim@example.com'), findsOneWidget);
      expect(find.text('경기'), findsOneWidget);
      expect(find.text('가구'), findsOneWidget);
      expect(find.byIcon(Icons.person), findsOneWidget);
    });

    testWidgets('기업 회원 프로필 카드 정보가 정상 렌더링된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const Scaffold(
            body: UserProfileCard(
              isCompany: true,
              name: '(주)그린전시',
              email: 'company@ecoex.com',
              managerName: '박대표',
              industry: '전시 인테리어',
              businessNumber: '123-45-67890',
            ),
          ),
        ),
      );

      expect(find.text('(주)그린전시'), findsOneWidget);
      expect(find.text('기업 회원'), findsOneWidget);
      expect(find.text('company@ecoex.com'), findsOneWidget);
      expect(find.text('박대표'), findsOneWidget);
      expect(find.text('전시 인테리어'), findsOneWidget);
      expect(find.text('123-45-67890'), findsOneWidget);
      expect(find.byIcon(Icons.business), findsOneWidget);
    });
  });

  group('OrderStatusBadge', () {
    testWidgets('주문 상태별 라벨이 올바르게 표시된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const Scaffold(
            body: Column(
              children: [
                OrderStatusBadge(status: OrderStatus.waiting),
                OrderStatusBadge(status: OrderStatus.pickingUp),
                OrderStatusBadge(status: OrderStatus.completed),
              ],
            ),
          ),
        ),
      );

      expect(find.text('수거 대기'), findsOneWidget);
      expect(find.text('수거 진행 중'), findsOneWidget);
      expect(find.text('수거 완료'), findsOneWidget);
    });
  });

  group('MyOrderCard', () {
    testWidgets('주문 카드에 자재명, 수량, 가격 서식이 올바르게 표시된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          Scaffold(
            body: MyOrderCard(
              materialName: '알루미늄 트러스 300각',
              quantity: 12,
              orderPrice: 726000,
              orderedAt: DateTime(2026, 9, 28, 11, 20),
              status: OrderStatus.waiting,
            ),
          ),
        ),
      );

      expect(find.text('알루미늄 트러스 300각'), findsOneWidget);
      expect(find.text('수거 대기'), findsOneWidget);
      expect(find.text('12개 · 726,000원'), findsOneWidget);
    });
  });

  group('MypageScreen UI 레이아웃 통합', () {
    testWidgets('개인 회원 화면 로드 시 QR 스캔 버튼이 보이지 않고 샘플 주문 3건이 렌더링된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const MypageScreen(isCompanyOverride: false),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('마이페이지'), findsOneWidget);
      expect(find.byIcon(Icons.qr_code_scanner), findsNothing);
      expect(find.text('김문영'), findsOneWidget);
      expect(find.text('개인 회원'), findsOneWidget);
      expect(find.text('내 주문 내역'), findsOneWidget);
      expect(find.text('총 3건'), findsOneWidget);
      expect(find.text('알루미늄 트러스 300각'), findsOneWidget);
      expect(find.text('LED 스포트라이트'), findsOneWidget);
      expect(find.text('화이트 라운지 체어'), findsOneWidget);

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('로그아웃'), findsOneWidget);
    });

    testWidgets('기업 회원 화면 로드 시 상단에 QR 스캔 버튼이 표시된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const MypageScreen(isCompanyOverride: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.qr_code_scanner), findsOneWidget);
      expect(find.text('(주)그린전시'), findsOneWidget);
      expect(find.text('기업 회원'), findsOneWidget);
    });

    testWidgets('주문 목록이 비어 있으면 EmptyOrdersWidget이 표시된다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const MypageScreen(
            isCompanyOverride: false,
            sampleOrders: [],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('총 0건'), findsOneWidget);
      expect(find.byType(EmptyOrdersWidget), findsOneWidget);
      expect(find.text('아직 주문 내역이 없어요'), findsOneWidget);
    });

    testWidgets('로그아웃 버튼 클릭 시 확인 다이얼로그가 뜬다', (tester) async {
      await tester.pumpWidget(
        buildTestWidget(
          const MypageScreen(isCompanyOverride: false),
        ),
      );
      await tester.pumpAndSettle();

      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();

      await tester.tap(find.widgetWithText(OutlinedButton, '로그아웃'));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.text('로그아웃 하시겠습니까?'), findsOneWidget);
      expect(find.text('취소'), findsOneWidget);
    });
  });
}
