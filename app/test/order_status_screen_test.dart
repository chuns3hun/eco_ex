
import 'package:app/core/app_theme.dart';
import 'package:app/models/material.dart' as material;
import 'package:app/models/order_item.dart';
import 'package:app/views/order/order_status_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

OrderItem createTestOrder({
  OrderStatus status = OrderStatus.waiting,
  bool hasReview = false,
}) {
  return OrderItem(
    orderId: 101,
    qrCode: 'EX-260930-0142',
    orderStatus: status,
    orderedAt: DateTime(2026, 9, 30, 10),
    quantity: 2,
    orderPrice: 20000,
    materialId: 1,
    materialName: 'MDF 합판',
    category: 'WOOD',
    saleType: material.SaleType.fixed,
    photoUrl: null,
    pickupLocation: '서울 전시장 A구역',
    sellerId: 10,
    sellerName: '에코 기업',
    pickupId: 1,
    pickupTime: DateTime(2026, 9, 30, 14),
    paymentId: 1,
    paymentAmount: 20000,
    paymentMethod: PaymentMethod.card,
    hasReview: hasReview,
  );
}

Widget createTestWidget(OrderItem order) {
  return MaterialApp(
    theme: AppTheme.light,
    home: OrderStatusScreen(order: order),
  );
}

void main() {
  group('주문 상태 화면', () {
    testWidgets('대기 중인 주문 정보를 표시한다', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
        tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        createTestWidget(createTestOrder()),
      );
      await tester.pumpAndSettle();

      expect(find.text('주문 상태'), findsOneWidget);
      expect(find.text('수거 정보'), findsOneWidget);
      expect(find.text('결제 정보'), findsOneWidget);
      expect(find.text('QR 수거증 보기'), findsOneWidget);
      expect(find.text('MDF 합판'), findsOneWidget);
      expect(find.text('에코 기업'), findsOneWidget);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('수거 완료 후 후기 작성 완료 상태를 표시한다', (tester) async {
     tester.view.physicalSize = const Size(800, 1600);
     tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(
        createTestWidget(
          createTestOrder(
            status: OrderStatus.completed,
            hasReview: true,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('후기 작성 완료'), findsOneWidget);
      expect(find.text('수거 정보'), findsOneWidget);
      expect(find.text('결제 정보'), findsOneWidget);

     tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('수거 완료 후 후기 작성 버튼을 표시한다', (tester) async {
      await tester.pumpWidget(
        createTestWidget(
          createTestOrder(
            status: OrderStatus.completed,
            hasReview: false,
          ),
        ),
      );

      expect(find.text('판매자 후기 작성'), findsOneWidget);
    });
  });
}
