import 'package:app/core/app_format.dart';
import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/order/order_status_service.dart';
import 'package:app/models/order_item.dart';
import 'package:app/views/order/order_status_screen.dart';
import 'package:app/views/pickup/pickup_qr_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// 예시 주문의 구매자(김에코)로 로그인한 상태에서 주문 상태 화면을 띄운다
Widget createTestWidget({int orderId = 1}) {
  const buyer = DummyOrderStore.sampleBuyer;
  final authProvider = AuthProvider()
    ..setMember(memberType: buyer.type, memberId: buyer.id, name: buyer.name);

  return ChangeNotifierProvider<AuthProvider>.value(
    value: authProvider,
    child: MaterialApp(
      theme: AppTheme.light,
      home: OrderStatusScreen(
        orderId: orderId,
        service: OrderStatusService(useDummy: true, dummyDelay: Duration.zero),
      ),
    ),
  );
}

/// 예시 주문 하나 (화면에 나와야 할 값 계산용)
OrderItem sampleOrder(int orderId) => OrderItem.fromJson(
  DummyOrderStore.find(orderId, DummyOrderStore.sampleBuyer),
);

Future<void> openScreen(WidgetTester tester, int orderId) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(createTestWidget(orderId: orderId));
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    DummyOrderStore.reset();
  });

  group('주문 상태 화면', () {
    testWidgets('대기 중인 주문 정보를 표시한다', (tester) async {
      await openScreen(tester, 1);
      final order = sampleOrder(1);

      expect(find.text('주문 상태'), findsOneWidget);
      expect(find.text('수거 예약 완료'), findsOneWidget);
      expect(find.text('수거 정보'), findsOneWidget);
      expect(find.text('결제 정보'), findsOneWidget);
      expect(find.text('QR 수거증 보기'), findsOneWidget);

      // 수거 시간은 "2026.09.30 (수) · 14:00" 모양, 금액은 쉼표가 있는 원
      expect(find.text(AppFormat.dateTime(order.pickupTime)), findsOneWidget);
      expect(find.text(AppFormat.won(order.paymentAmount)), findsWidgets);
      expect(find.text('신용/체크카드'), findsOneWidget);
    });

    testWidgets('수거 중인 주문은 "수거 진행 중"과 QR 수거증 버튼을 표시한다', (tester) async {
      await openScreen(tester, 2);

      expect(find.text('수거 진행 중'), findsOneWidget);
      expect(find.text('현장에서 자재를 확인하고 수거 중입니다'), findsOneWidget);
      expect(find.text('QR 수거증 보기'), findsOneWidget);
    });

    testWidgets('QR 수거증 보기를 누르면 그 주문의 QR 수거증 화면이 열린다', (tester) async {
      await openScreen(tester, 2);

      await tester.tap(find.text('QR 수거증 보기'));
      await tester.pumpAndSettle();

      final screen = tester.widget<PickupQrScreen>(find.byType(PickupQrScreen));
      expect(screen.orderId, 2);
    });

    testWidgets('수거 완료 후 후기 작성 완료 상태를 표시한다', (tester) async {
      await openScreen(tester, 4);

      expect(find.text('후기 작성 완료'), findsOneWidget);
      expect(find.text('수거 정보'), findsOneWidget);
      expect(find.text('결제 정보'), findsOneWidget);
    });

    testWidgets('수거 완료 후 후기 작성 버튼을 표시한다', (tester) async {
      await openScreen(tester, 3);

      expect(find.text('판매자 후기 작성'), findsOneWidget);
    });
  });
}
