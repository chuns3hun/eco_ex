import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/order/order_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/material.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/order_item.dart';
import 'package:app/views/order/order_complete_screen.dart';
import 'package:app/views/order/order_payment_screen.dart';
import 'package:app/views/pickup/pickup_qr_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

/// 정해 둔 자재와 수거 시간을 돌려주는 가짜 서비스 (화면 모양 확인용)
class _FakeService extends OrderService {
  _FakeService(this.item, this.slots) : super(useDummy: true);

  final MaterialItem item;
  final List<PickupSlot> slots;

  @override
  Future<({MaterialItem material, List<PickupSlot> slots})>
  fetchMaterialAndSlots(int materialId) async => (material: item, slots: slots);
}

void main() {
  setUp(() {
    DummyMaterialStore.reset();
  });

  MaterialItem createTestItem({
    int id = 1,
    String name = 'MDF 합판 패널',
    int price = 10000,
    int quantity = 5,
  }) {
    return MaterialItem.fromJson({
      'material_id': id,
      'name': name,
      'category': '목재',
      'condition_grade': 'A',
      'sale_type': 'FIXED',
      'quantity': quantity,
      'weight_kg': '48.00',
      'origin_price': 50000,
      'price': price,
      'current_price': price,
      'photo_url': null,
      'pickup_location': 'KINTEX 제1전시장',
      'seller': {'company_id': 1, 'company_name': '(주)그린전시'},
      'timesale': null,
    });
  }

  List<PickupSlot> createTestSlots() {
    final base = DateTime(2026, 11, 20, 10, 0);
    return [
      PickupSlot(pickupId: 101, pickupTime: base, isReserved: false),
      PickupSlot(
        pickupId: 102,
        pickupTime: base.add(const Duration(hours: 1)),
        isReserved: false,
      ),
      PickupSlot(
        pickupId: 103,
        pickupTime: base.add(const Duration(hours: 2)),
        isReserved: true,
      ), // 마감
    ];
  }

  /// 로그인한 개인 회원으로 화면을 띄운다
  Widget createTestWidget(Widget child) {
    return ChangeNotifierProvider<AuthProvider>(
      create: (_) => AuthProvider()
        ..setMember(
          memberType: MemberType.individual,
          memberId: 1,
          name: '김에코',
        ),
      child: MaterialApp(theme: AppTheme.light, home: child),
    );
  }

  group('주문·결제 화면 레이아웃', () {
    testWidgets('자재 정보, 수량 조절기, 슬롯 목록, 결제 수단, 결제하기 버튼 정상 표시', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final item = createTestItem();
      final slots = createTestSlots();

      await tester.pumpWidget(
        createTestWidget(
          OrderPaymentScreen(
            materialId: item.materialId,
            service: _FakeService(item, slots),
            now: DateTime(2026, 11, 19),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 자재 정보 확인
      expect(find.text('MDF 합판 패널'), findsOneWidget);
      expect(find.text('개당 10,000원'), findsOneWidget);
      expect(find.text('남은 수량: 5개'), findsOneWidget);

      // 슬롯 표시 확인 (마감 슬롯 포함)
      expect(find.text('수거 시간 선택'), findsOneWidget);
      expect(find.text('마감'), findsOneWidget);

      // 결제 수단 확인
      expect(find.text('신용/체크카드'), findsOneWidget);
      expect(find.text('계좌이체'), findsOneWidget);

      // 결제 금액 및 버튼
      expect(find.text('10,000원'), findsWidgets);
      expect(find.text('10,000원 결제하기'), findsOneWidget);
    });

    testWidgets('수량 증가 시 총 결제 금액 실시간 갱신', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      final item = createTestItem(price: 15000, quantity: 4);
      final slots = createTestSlots();

      await tester.pumpWidget(
        createTestWidget(
          OrderPaymentScreen(
            materialId: item.materialId,
            service: _FakeService(item, slots),
            now: DateTime(2026, 11, 19),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('15,000원 결제하기'), findsOneWidget);

      // + 버튼 클릭
      await tester.tap(find.byKey(const Key('order_qty_plus')));
      await tester.pumpAndSettle();

      // 수량 2개 -> 30,000원
      expect(find.text('2'), findsOneWidget);
      expect(find.text('30,000원 결제하기'), findsOneWidget);
    });

    testWidgets('슬롯 미선택 후 결제 클릭 시 에러 안내, 슬롯 선택 후 결제 시 완료 화면으로 이동', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      // 자재 1번의 2번 슬롯을 이용 (DummyMaterialStore에 실제 존재하는 슬롯)
      await tester.pumpWidget(
        createTestWidget(
          OrderPaymentScreen(
            materialId: 1,
            service: OrderService(useDummy: true, dummyDelay: Duration.zero),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 슬롯 선택 안 하고 결제 클릭
      await tester.tap(find.byKey(const Key('order_pay_btn')));
      await tester.pumpAndSettle();

      expect(find.text('수거 시간을 선택해 주세요.'), findsOneWidget);

      // 2번 슬롯 선택
      await tester.tap(find.byKey(const Key('order_slot_2')));
      await tester.pumpAndSettle();

      // 결제 클릭
      await tester.tap(find.byKey(const Key('order_pay_btn')));
      await tester.pumpAndSettle();

      // OrderCompleteScreen으로 화면 이동 확인
      expect(find.byType(OrderCompleteScreen), findsOneWidget);
      expect(find.text('주문·예약이 완료되었습니다!'), findsOneWidget);
      expect(find.textContaining('EX-'), findsOneWidget);
      expect(find.byKey(const Key('order_complete_home_btn')), findsOneWidget);
    });
  });

  group('결제 완료 화면 레이아웃', () {
    testWidgets('수거증 번호, 상세 내역, 홈으로 버튼 표시', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        createTestWidget(
          OrderCompleteScreen(
            orderId: 1,
            qrCode: 'EX-TEST-9999',
            materialName: '알루미늄 트러스',
            quantity: 3,
            totalPrice: 45000,
            paymentMethod: PaymentMethod.card,
            pickupLocation: 'SETEC 전시장',
            pickupTime: DateTime(2026, 11, 25, 14, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('주문·예약이 완료되었습니다!'), findsOneWidget);
      expect(find.text('EX-TEST-9999'), findsOneWidget);
      expect(find.text('알루미늄 트러스'), findsOneWidget);
      expect(find.text('3개'), findsOneWidget);
      expect(find.text('45,000원'), findsOneWidget);
      expect(find.text('신용/체크카드'), findsOneWidget);
      expect(find.text('SETEC 전시장'), findsOneWidget);
      expect(find.byKey(const Key('order_complete_home_btn')), findsOneWidget);
      expect(find.byKey(const Key('order_complete_qr_btn')), findsOneWidget);
      expect(find.text('QR 수거증 보기 →'), findsOneWidget);
      expect(find.text('홈으로'), findsOneWidget);
    });

    testWidgets('QR 수거증 보기를 누르면 그 주문의 QR 수거증 화면이 열린다', (tester) async {
      tester.view.physicalSize = const Size(400, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        createTestWidget(
          OrderCompleteScreen(
            orderId: 1,
            qrCode: 'EX-TEST-9999',
            materialName: '알루미늄 트러스',
            quantity: 3,
            totalPrice: 45000,
            paymentMethod: PaymentMethod.card,
            pickupLocation: 'SETEC 전시장',
            pickupTime: DateTime(2026, 11, 25, 14, 0),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('order_complete_qr_btn')));
      await tester.pumpAndSettle();

      final screen = tester.widget<PickupQrScreen>(find.byType(PickupQrScreen));
      expect(screen.orderId, 1);
    });
  });
}
