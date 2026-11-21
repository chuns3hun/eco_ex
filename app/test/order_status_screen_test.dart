
import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/models/member_type.dart';
import 'package:app/views/order/order_status_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

Widget createTestWidget({int orderId = 1}) {
  final authProvider = AuthProvider();

  authProvider.setMember(
    memberType: MemberType.individual,
    memberId: 1,
    name: '김에코',
  );

  return ChangeNotifierProvider<AuthProvider>.value(
    value: authProvider,
    child: MaterialApp(
      theme: AppTheme.light,
      home: OrderStatusScreen(orderId: orderId),
    ),
  );
}

void main() {
  setUp(() {
    DummyOrderStore.reset();
  });

  group('주문 상태 화면', () {
    testWidgets('대기 중인 주문 정보를 표시한다', (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(createTestWidget(orderId: 1));
      await tester.pumpAndSettle();

      expect(find.text('주문 상태'), findsOneWidget);
      expect(find.text('수거 정보'), findsOneWidget);
      expect(find.text('결제 정보'), findsOneWidget);
      expect(find.text('QR 수거증 보기'), findsOneWidget);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('수거 완료 후 후기 작성 완료 상태를 표시한다',
        (tester) async {
      tester.view.physicalSize = const Size(800, 1600);
      tester.view.devicePixelRatio = 1;

      await tester.pumpWidget(createTestWidget(orderId: 4));
      await tester.pumpAndSettle();

      expect(find.text('후기 작성 완료'), findsOneWidget);
      expect(find.text('수거 정보'), findsOneWidget);
      expect(find.text('결제 정보'), findsOneWidget);

      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    testWidgets('수거 완료 후 후기 작성 버튼을 표시한다',
        (tester) async {
      await tester.pumpWidget(createTestWidget(orderId: 3));
      await tester.pumpAndSettle();

      expect(find.text('판매자 후기 작성'), findsOneWidget);
    });
  });
}
