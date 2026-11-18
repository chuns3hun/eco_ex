import 'package:app/core/api_client.dart';
import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/order/order_provider.dart';
import 'package:app/features/order/order_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/order_item.dart';
import 'package:app/models/order_texts.dart';
import 'package:app/views/order/order_complete_screen.dart';
import 'package:app/views/order/order_payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  setUp(() {
    DummyMaterialStore.reset();
    DummyOrderStore.reset();
  });

  /// 로그인한 개인 회원 (예시 주문의 구매자와 같은 사람)
  AuthProvider loggedIn() => AuthProvider()
    ..setMember(memberType: MemberType.individual, memberId: 1, name: '김에코');

  group('OrderService 더미 모드 테스트', () {
    test('자재 및 수거 슬롯 목록 조회 성공', () async {
      final service = OrderService(useDummy: true, dummyDelay: Duration.zero);
      final res = await service.fetchMaterialAndSlots(1);

      expect(res.material.materialId, 1);
      expect(res.material.name, 'MDF 합판 패널');
      expect(res.slots.length, 3);
      // 첫 번째 슬롯은 더미 시드에서 이미 예약된 슬롯
      expect(res.slots.first.isReserved, isTrue);
      expect(res.slots[1].isReserved, isFalse);
    });

    test('정상 주문 생성 시 슬롯 예약 완료 및 자재 수량 차감 (DummyOrderStore 연동)', () async {
      final service = OrderService(useDummy: true, dummyDelay: Duration.zero);
      final initialMaterial = DummyMaterialStore.findMaterial(1)!;
      final initialQty = initialMaterial['quantity'] as int; // 24

      // 예약 가능한 두 번째 슬롯(pickup_id: 2)으로 2개 주문
      final request = OrderRequest(
        materialId: 1,
        pickupId: 2,
        quantity: 2,
        paymentMethod: PaymentMethod.card,
      );

      final order = await service.createOrder(
        request,
        buyer: DummyOrderStore.sampleBuyer,
      );

      expect(order.orderId, greaterThan(0));
      expect(order.qrCode, matches(RegExp(r'^EX-\d{6}-\d{4}$')));
      expect(order.quantity, 2);
      expect(order.orderPrice, 264000 * 2);

      // 슬롯 예약 상태 확인
      final slot = DummyMaterialStore.findSlot(2)!;
      expect(slot['is_reserved'], isTrue);

      // 자재 수량 차감 확인
      final updatedMaterial = DummyMaterialStore.findMaterial(1)!;
      expect(updatedMaterial['quantity'], initialQty - 2);
    });

    test('이미 예약된 슬롯 주문 시 400 에러 발생 (중복 예약 방지)', () async {
      final service = OrderService(useDummy: true, dummyDelay: Duration.zero);

      // 1번 슬롯은 이미 is_reserved == true
      final request = OrderRequest(
        materialId: 1,
        pickupId: 1,
        quantity: 1,
        paymentMethod: PaymentMethod.card,
      );

      try {
        await service.createOrder(request, buyer: DummyOrderStore.sampleBuyer);
        fail('이미 예약된 슬롯에 대해 예외가 발생해야 합니다.');
      } on ApiException catch (e) {
        expect(e.statusCode, 400);
        expect(e.fieldErrors['pickup_id']?.firstOrNull, '이미 예약된 수거 시간입니다.');
      }
    });

    test('잔여 수량 초과 주문 시 400 에러 발생', () async {
      final service = OrderService(useDummy: true, dummyDelay: Duration.zero);

      final request = OrderRequest(
        materialId: 1,
        pickupId: 2,
        quantity: 999, // 잔여 수량 초과
        paymentMethod: PaymentMethod.card,
      );

      try {
        await service.createOrder(request, buyer: DummyOrderStore.sampleBuyer);
        fail('수량 초과에 대해 예외가 발생해야 합니다.');
      } on ApiException catch (e) {
        expect(e.statusCode, 400);
        expect(
          e.fieldErrors['quantity']?.firstOrNull,
          '남은 수량보다 많이 주문할 수 없습니다.',
        );
      }
    });
  });

  group('OrderProvider 상태 관리 테스트', () {
    test('load() 성공 시 자재 및 슬롯 설정, 수량 변경 시 totalPrice 계산', () async {
      final service = OrderService(useDummy: true, dummyDelay: Duration.zero);
      final provider = OrderProvider(service: service);

      await provider.load(1);

      expect(provider.material, isNotNull);
      expect(provider.slots.length, 3);
      expect(provider.quantity, 1);
      expect(provider.totalPrice, 264000);

      // 수량 변경
      provider.setQuantity(3);
      expect(provider.quantity, 3);
      expect(provider.totalPrice, 264000 * 3);

      // 슬롯 선택
      provider.selectSlot(2);
      expect(provider.selectedSlotId, 2);
      expect(provider.canPay, isTrue);
    });

    test('슬롯 미선택 결제 시도 시 payError 설정', () async {
      final service = OrderService(useDummy: true, dummyDelay: Duration.zero);
      final provider = OrderProvider(service: service);

      await provider.load(1);
      final order = await provider.pay();

      expect(order, isNull);
      expect(provider.payError, OrderTexts.selectSlotError);
    });

    test('본인 등록 자재 결제 시도 시 payError 설정', () async {
      final service = OrderService(useDummy: true, dummyDelay: Duration.zero);
      final provider = OrderProvider(service: service);

      await provider.load(1);
      provider.selectSlot(2);

      final order = await provider.pay(isMyMaterial: true);
      expect(order, isNull);
      expect(provider.payError, OrderTexts.myMaterialOrderError);
    });

    test('로그인 정보가 없으면 주문이 막히고 안내 문구', () async {
      final service = OrderService(useDummy: true, dummyDelay: Duration.zero);
      final provider = OrderProvider(service: service);

      await provider.load(1);
      provider.selectSlot(2);

      final order = await provider.pay();
      expect(order, isNull);
      expect(provider.payError, OrderTexts.loginRequired);
      // 주문이 만들어지지 않아 슬롯도 그대로 비어 있다
      expect(DummyMaterialStore.findSlot(2)?['is_reserved'], isFalse);
    });

    test(
      '중복 예약 오류 발생 시 e.fieldErrors["pickup_id"] 문구가 payError에 우선 노출',
      () async {
        final service = OrderService(useDummy: true, dummyDelay: Duration.zero);
        final provider = OrderProvider(service: service, auth: loggedIn());

        await provider.load(1);
        // 이미 예약된 1번 슬롯 선택
        provider.selectSlot(1);

        final order = await provider.pay();
        expect(order, isNull);
        expect(provider.payError, '이미 예약된 수거 시간입니다.');
      },
    );
  });

  group('주문·결제 화면 통합 플로우 위젯 테스트', () {
    testWidgets('자재 로드 → 수량 변경 → 슬롯 선택 → 결제하기 → 완료 화면 전환', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final service = OrderService(useDummy: true, dummyDelay: Duration.zero);

      await tester.pumpWidget(
        ChangeNotifierProvider<AuthProvider>.value(
          value: loggedIn(),
          child: MaterialApp(
            theme: AppTheme.light,
            home: OrderPaymentScreen(materialId: 1, service: service),
          ),
        ),
      );

      // 비동기 로딩 대기
      await tester.pumpAndSettle();

      // 자재 정보 렌더링 확인
      expect(find.text('MDF 합판 패널'), findsOneWidget);
      expect(find.text('개당 264,000원'), findsOneWidget);

      // 수량 2개로 변경
      await tester.tap(find.byKey(const Key('order_qty_plus')));
      await tester.pumpAndSettle();
      expect(find.text('528,000원 결제하기'), findsOneWidget);

      // 두 번째 슬롯(pickup_id: 2) 선택
      await tester.tap(find.byKey(const Key('order_slot_2')));
      await tester.pumpAndSettle();

      // 결제하기 클릭
      await tester.tap(find.byKey(const Key('order_pay_btn')));
      await tester.pumpAndSettle();

      // 결제 완료 화면으로 전환 확인
      expect(find.byType(OrderCompleteScreen), findsOneWidget);
      expect(find.text('주문·예약이 완료되었습니다!'), findsOneWidget);
      expect(find.text('528,000원'), findsOneWidget);
      expect(find.text('2개'), findsOneWidget);
      expect(find.byKey(const Key('order_complete_home_btn')), findsOneWidget);
    });
  });
}
