import 'package:app/core/api_client.dart';
import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/pickup/pickup_qr_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/common_texts.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/order_item.dart';
import 'package:app/models/pickup_qr_texts.dart';
import 'package:app/views/pickup/pickup_qr_screen.dart';
import 'package:app/views/pickup/qr_scan_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

PickupQrService fastService() =>
    PickupQrService(useDummy: true, dummyDelay: Duration.zero);

/// 로그인한 회원으로 화면을 띄운다
Future<void> openScreen(
  WidgetTester tester,
  Widget screen, {
  required MemberType type,
  required int id,
  required String name,
}) async {
  tester.view.physicalSize = const Size(800, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final auth = AuthProvider()
    ..setMember(memberType: type, memberId: id, name: name);
  await tester.pumpWidget(
    ChangeNotifierProvider<AuthProvider>.value(
      value: auth,
      child: MaterialApp(theme: AppTheme.light, home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

/// 예시 주문의 구매자(김에코)로 수거증 화면을 연다
Future<void> openReceipt(WidgetTester tester, int orderId) {
  const buyer = DummyOrderStore.sampleBuyer;
  return openScreen(
    tester,
    PickupQrScreen(orderId: orderId, service: fastService()),
    type: buyer.type,
    id: buyer.id,
    name: buyer.name,
  );
}

/// 판매자로 QR 확인 화면을 열고 번호를 넣어 확인을 누른다
Future<void> scanAs(
  WidgetTester tester, {
  required int sellerId,
  required String qrCode,
}) async {
  await openScreen(
    tester,
    QrScanScreen(service: fastService()),
    type: MemberType.company,
    id: sellerId,
    name: '판매자',
  );
  await tester.enterText(find.byKey(const Key('pickup_qr_code_input')), qrCode);
  await tester.tap(find.byKey(const Key('pickup_qr_confirm_btn')));
  await tester.pumpAndSettle();
}

FilledButton completeButton(WidgetTester tester) => tester.widget<FilledButton>(
  find.byKey(const Key('pickup_qr_complete_btn')),
);

/// 예시 주문의 수거증 번호
String qrOf(int orderId) =>
    DummyOrderStore.find(orderId, DummyOrderStore.sampleBuyer)['qr_code']
        as String;

String statusOf(int orderId) =>
    DummyOrderStore.find(orderId, DummyOrderStore.sampleBuyer)['order_status']
        as String;

void main() {
  setUp(() {
    DummyMaterialStore.reset();
    DummyOrderStore.reset();
  });

  group('QR 수거증 화면 (구매자)', () {
    testWidgets('대기: QR과 수거증 번호가 보이고 현장 수거 완료는 꺼져 있다', (tester) async {
      await openReceipt(tester, 1);

      expect(find.byType(QrImageView), findsOneWidget);
      expect(find.text(qrOf(1)), findsOneWidget);
      expect(find.text(OrderStatus.waiting.label), findsOneWidget);
      expect(find.text(PickupQrTexts.completePickup), findsOneWidget);
      expect(completeButton(tester).onPressed, isNull);
      // 앱바에 판매자 버튼이 없다
      expect(find.text('판매자 확인'), findsNothing);
    });

    testWidgets('기업 회원도 구매자면 수거 완료 버튼이 보이고 완료할 수 있다', (tester) async {
      // 다른 기업(2번)이 (주)그린전시 자재를 사고, 판매자가 QR을 확인해 수거 중으로
      const companyBuyer = (type: MemberType.company, id: 2, name: '(주)다른기업');
      final json = DummyOrderStore.create(
        const OrderRequest(
          materialId: 1,
          pickupId: 2,
          quantity: 1,
          paymentMethod: PaymentMethod.card,
        ),
        companyBuyer,
      );
      final order = OrderItem.fromJson(json);
      DummyOrderStore.scan(order.qrCode, (
        type: MemberType.company,
        id: 1,
        name: '(주)그린전시',
      ));

      await openScreen(
        tester,
        PickupQrScreen(orderId: order.orderId, service: fastService()),
        type: companyBuyer.type,
        id: companyBuyer.id,
        name: companyBuyer.name,
      );

      expect(completeButton(tester).onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('pickup_qr_complete_btn')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(PickupQrTexts.close).last);
      await tester.pumpAndSettle();

      expect(find.text(OrderStatus.completed.label), findsOneWidget);
    });

    testWidgets('수거 중: 현장 수거 완료 → 확인 창 → 수거 완료', (tester) async {
      await openReceipt(tester, 2);

      expect(find.text(OrderStatus.pickingUp.label), findsOneWidget);
      expect(completeButton(tester).onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('pickup_qr_complete_btn')));
      await tester.pumpAndSettle();
      expect(find.text(PickupQrTexts.confirmComplete), findsOneWidget);

      await tester.tap(find.text(PickupQrTexts.close).last); // 확인 창의 "확인"
      await tester.pumpAndSettle();

      expect(find.text(OrderStatus.completed.label), findsOneWidget);
      expect(find.byKey(const Key('pickup_qr_complete_btn')), findsNothing);
      expect(statusOf(2), OrderStatus.completed.serverValue);
    });

    testWidgets('수거 완료: 현장 수거 완료 버튼이 없다', (tester) async {
      await openReceipt(tester, 3);

      expect(find.text(OrderStatus.completed.label), findsOneWidget);
      expect(find.byKey(const Key('pickup_qr_complete_btn')), findsNothing);
    });

    testWidgets('없는 주문이면 오류와 다시 시도', (tester) async {
      await openReceipt(tester, 999);

      expect(find.text(ApiClient.notFoundError), findsOneWidget);
      expect(find.text(CommonTexts.retry), findsOneWidget);
    });
  });

  group('QR 확인 화면 (판매자)', () {
    testWidgets('대기 주문 번호를 넣으면 수거 중으로 바뀐다', (tester) async {
      await scanAs(tester, sellerId: 1, qrCode: qrOf(1));

      expect(find.text(PickupQrTexts.pickupStarted), findsOneWidget);
      expect(statusOf(1), OrderStatus.pickingUp.serverValue);
    });

    testWidgets('대기가 아닌 주문이면 더미 문구를 그대로 보여 준다', (tester) async {
      await scanAs(tester, sellerId: 1, qrCode: qrOf(2));

      expect(find.text('대기 중인 주문만 수거를 시작할 수 있습니다.'), findsOneWidget);
    });

    testWidgets('다른 판매자의 주문이면 권한 문구', (tester) async {
      await scanAs(tester, sellerId: 2, qrCode: qrOf(1));

      expect(find.text(ApiClient.forbiddenError), findsOneWidget);
      expect(statusOf(1), OrderStatus.waiting.serverValue);
    });

    testWidgets('없는 번호면 찾을 수 없다는 문구', (tester) async {
      await scanAs(tester, sellerId: 1, qrCode: 'EX-000000-9999');

      expect(find.text(ApiClient.notFoundError), findsOneWidget);
    });
  });
}
