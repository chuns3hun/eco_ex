
import 'package:app/core/api_client.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/pickup/pickup_qr_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/order_item.dart';
import 'package:flutter_test/flutter_test.dart';


void main() {
  setUp(() {
    DummyMaterialStore.reset();
    DummyOrderStore.reset();
  });

  const buyer = DummyOrderStore.sampleBuyer;
  const seller = (
    type: MemberType.company,
    id: 1,
    name: '(주)그린전시',
  );

  final service = PickupQrService(
    useDummy: true,
    dummyDelay: Duration.zero,
  );

  group('QR 수거증 서비스', () {
    test('구매자가 자신의 QR 수거증을 조회한다', () async {
      final order = await service.fetchOrder(1, member: buyer);

      expect(order.orderId, 1);
      expect(order.orderStatus, OrderStatus.waiting);
      expect(order.qrCode, startsWith('EX-'));
    });

    test('판매자가 QR을 확인하면 수거 중으로 변경된다', () async {
      final order = await service.fetchOrder(1, member: buyer);

      final scanned = await service.scanQr(
        order.qrCode,
        seller: seller,
      );

      expect(scanned.orderStatus, OrderStatus.pickingUp);
    });

    test('구매자가 수거 완료 처리하면 완료 상태가 된다', () async {
      final order = await service.fetchOrder(1, member: buyer);

      await service.scanQr(order.qrCode, seller: seller);

      final completed = await service.completePickup(
        order.orderId,
        buyer: buyer,
      );

      expect(completed.orderStatus, OrderStatus.completed);
    });

    test('잘못된 QR 코드는 거부한다', () async {
      await expectLater(
        service.scanQr('INVALID-QR', seller: seller),
        throwsA(isA<ApiException>()),
      );
    });

    test('다른 구매자는 주문을 조회할 수 없다', () async {
      const otherBuyer = (
        type: MemberType.individual,
        id: 999,
        name: '다른 구매자',
      );

      await expectLater(
        service.fetchOrder(1, member: otherBuyer),
        throwsA(isA<ApiException>()),
      );
    });
  });
}
