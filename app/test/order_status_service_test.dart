
import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/order/order_status_service.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/order_item.dart';
import 'package:app/core/api_client.dart';

void main() {
  late OrderStatusService service;

  const buyer = (
    type: MemberType.individual,
    id: 1,
    name: '김에코',
  );

  setUp(() {
    DummyOrderStore.reset();

    service = OrderStatusService(
      useDummy: true,
      dummyDelay: Duration.zero,
    );
  });

  group('주문 상태 Service', () {
    test('주문 번호로 상세 정보를 조회한다', () async {
      final order = await service.fetchOrder(
        1,
        member: buyer,
      );

      expect(order.orderId, 1);
      expect(order.orderStatus, OrderStatus.waiting);
    });

    test('수거 중인 주문 상태를 조회한다', () async {
      final order = await service.fetchOrder(
        2,
        member: buyer,
      );

      expect(order.orderStatus, OrderStatus.pickingUp);
    });

    test('수거 완료 및 후기 미작성 주문을 조회한다', () async {
      final order = await service.fetchOrder(
        3,
        member: buyer,
      );

      expect(order.orderStatus, OrderStatus.completed);
      expect(order.hasReview, false);
    });

    test('후기 작성 완료 주문을 조회한다', () async {
      final order = await service.fetchOrder(
        4,
        member: buyer,
      );

      expect(order.orderStatus, OrderStatus.completed);
      expect(order.hasReview, true);
    });

    test('존재하지 않는 주문은 404 오류를 반환한다', () async {
      expect(
        () => service.fetchOrder(999, member: buyer),
        throwsA(
          isA<ApiException>().having(
            (error) => error.statusCode,
            'statusCode',
            404,
          ),
        ),
      );
    });
  });
}
