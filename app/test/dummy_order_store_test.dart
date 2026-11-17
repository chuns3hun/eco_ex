import 'package:app/core/api_client.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/order_item.dart';
import 'package:flutter_test/flutter_test.dart';

/// 더미 주문 저장소: 서버(#11~#15)와 같은 응답·실패
void main() {
  setUp(() {
    DummyMaterialStore.reset();
    DummyOrderStore.reset();
  });

  const buyer = DummyOrderStore.sampleBuyer; // 개인 김에코
  const other = (type: MemberType.individual, id: 2, name: '박구매');
  const seller = (type: MemberType.company, id: 1, name: '(주)그린전시');

  OrderItem read(Map<String, dynamic> json) => OrderItem.fromJson(json);

  /// 자재의 예약 안 된 첫 슬롯 번호
  int freeSlot(int materialId) =>
      DummyMaterialStore.slotsOf(materialId)
              .firstWhere((s) => s['is_reserved'] == false)['pickup_id']
          as int;

  TypeMatcher<ApiException> apiError(int code) =>
      isA<ApiException>().having((e) => e.statusCode, 'statusCode', code);

  group('예시 주문', () {
    test('김에코의 주문 4개: 대기·수거 중·수거 완료 2개, 최근 순', () {
      final orders = DummyOrderStore.mine(buyer).map(read).toList();

      expect(orders.map((o) => o.orderId), [4, 3, 2, 1]);
      expect(orders.map((o) => o.orderStatus), [
        OrderStatus.completed,
        OrderStatus.completed,
        OrderStatus.pickingUp,
        OrderStatus.waiting,
      ]);
      expect(orders.map((o) => o.hasReview), [true, false, false, false]);
      expect(DummyOrderStore.mine(other), isEmpty);
    });

    test('날짜는 앱을 켠 날 기준: 대기·수거 중은 내일, 수거 완료는 어제 14시', () {
      final now = DateTime.now();
      final yesterday = DateTime(now.year, now.month, now.day - 1, 14);
      final tomorrow = DateTime(now.year, now.month, now.day + 1, 14);
      final byId = {
        for (final o in DummyOrderStore.mine(buyer).map(read)) o.orderId: o,
      };

      expect(byId[1]!.pickupTime, tomorrow);
      expect(byId[2]!.pickupTime, tomorrow);
      expect(byId[3]!.pickupTime, yesterday);
      expect(byId[4]!.pickupTime, yesterday);
    });

    test('수거증 번호는 EX-수거날짜-주문번호 4자리, 예약 슬롯과 같다', () {
      final first = read(DummyOrderStore.find(1, buyer));
      final t = first.pickupTime;
      String two(int n) => n.toString().padLeft(2, '0');
      expect(
        first.qrCode,
        'EX-${two(t.year % 100)}${two(t.month)}${two(t.day)}-0001',
      );
      expect(
        DummyMaterialStore.findSlot(first.pickupId)!['is_reserved'],
        isTrue,
      );
      expect(first.paymentAmount, first.orderPrice); // 수수료 없음
    });
  });

  group('주문 만들기 (#11)', () {
    test('1개 가격 × 수량, 슬롯 예약, 수량 줄이기, 대기 상태', () {
      final pickupId = freeSlot(1); // MDF 합판 패널 264,000원 × 24개

      final order = read(
        DummyOrderStore.create(
          OrderRequest(
            materialId: 1,
            pickupId: pickupId,
            quantity: 3,
            paymentMethod: PaymentMethod.bankTransfer,
          ),
          other,
        ),
      );

      expect(order.orderId, 5); // 예시 주문 4개 다음
      expect(order.orderPrice, 264000 * 3);
      expect(order.paymentAmount, order.orderPrice);
      expect(order.orderStatus, OrderStatus.waiting);
      expect(order.paymentMethod, PaymentMethod.bankTransfer);
      expect(DummyMaterialStore.findSlot(pickupId)!['is_reserved'], isTrue);
      expect(DummyMaterialStore.findMaterial(1)!['quantity'], 21);
      expect(DummyOrderStore.mine(other), hasLength(1));
    });

    test('타임세일은 지금 가격으로 계산한다', () {
      final order = read(
        DummyOrderStore.create(
          OrderRequest(
            materialId: 4, // LED: 시작 −19시간 → 180,000 − 5,000 × 19
            pickupId: freeSlot(4),
            quantity: 2,
            paymentMethod: PaymentMethod.card,
          ),
          other,
        ),
      );
      expect(order.orderPrice, 85000 * 2);
    });

    test('같은 슬롯 두 번: 400 + pickup_id 칸 오류 (서버와 같은 모양)', () {
      final pickupId = freeSlot(2);
      final request = OrderRequest(
        materialId: 2,
        pickupId: pickupId,
        quantity: 1,
        paymentMethod: PaymentMethod.card,
      );
      DummyOrderStore.create(request, other);

      expect(
        () => DummyOrderStore.create(request, buyer),
        throwsA(
          apiError(400)
              .having((e) => e.message, 'message', ApiClient.badRequestError)
              .having((e) => e.fieldErrors['pickup_id'], 'pickup_id', [
                '이미 예약된 수거 시간입니다.',
              ]),
        ),
      );
    });

    test('수량·자기 자재·없는 자재·다른 자재 슬롯', () {
      OrderRequest req(int materialId, int pickupId, int quantity) =>
          OrderRequest(
            materialId: materialId,
            pickupId: pickupId,
            quantity: quantity,
            paymentMethod: PaymentMethod.card,
          );

      expect(
        () => DummyOrderStore.create(req(2, freeSlot(2), 13), other),
        throwsA(
          apiError(400).having((e) => e.fieldErrors['quantity'], 'quantity', [
            '남은 수량보다 많이 주문할 수 없습니다.',
          ]),
        ),
      );
      expect(
        () => DummyOrderStore.create(req(2, freeSlot(2), 1), seller),
        throwsA(
          apiError(400)
              .having((e) => e.message, 'message', '내가 등록한 자재는 주문할 수 없습니다.'),
        ),
      );
      expect(
        () => DummyOrderStore.create(req(99, 1, 1), other),
        throwsA(apiError(404)),
      );
      expect(
        () => DummyOrderStore.create(req(2, freeSlot(1), 1), other),
        throwsA(
          apiError(400).having((e) => e.fieldErrors['pickup_id'], 'pickup_id', [
            '이 자재의 수거 시간이 아닙니다.',
          ]),
        ),
      );
    });

    test('팔린 자재·마감된 타임세일은 판매가 끝났다', () {
      expect(
        () => DummyOrderStore.create(
          const OrderRequest(
            materialId: 5, // 수량 0
            pickupId: 1,
            quantity: 1,
            paymentMethod: PaymentMethod.card,
          ),
          other,
        ),
        throwsA(
          apiError(400).having((e) => e.message, 'message', '판매가 끝난 자재입니다.'),
        ),
      );
    });
  });

  group('조회와 상태 바꾸기 (#13~#15)', () {
    test('주문 하나: 구매자·판매자는 보고, 다른 사람은 403, 없으면 404', () {
      expect(read(DummyOrderStore.find(1, buyer)).orderId, 1);
      expect(read(DummyOrderStore.find(1, seller)).orderId, 1);
      expect(() => DummyOrderStore.find(1, other), throwsA(apiError(403)));
      expect(() => DummyOrderStore.find(99, buyer), throwsA(apiError(404)));
    });

    test('판매자 QR 확인 → 수거 중, 구매자 수거 완료 → 수거 완료', () {
      final qr = read(DummyOrderStore.find(1, buyer)).qrCode;

      // 구매자는 스캔할 수 없다 (판매자만)
      expect(() => DummyOrderStore.scan(qr, buyer), throwsA(apiError(403)));
      // 대기에서 바로 완료할 수 없다
      expect(() => DummyOrderStore.complete(1, buyer), throwsA(apiError(400)));

      final scanned = read(DummyOrderStore.scan(qr, seller));
      expect(scanned.orderStatus, OrderStatus.pickingUp);
      expect(() => DummyOrderStore.scan(qr, seller), throwsA(apiError(400)));

      expect(() => DummyOrderStore.complete(1, other), throwsA(apiError(403)));
      final done = read(DummyOrderStore.complete(1, buyer));
      expect(done.orderStatus, OrderStatus.completed);
      expect(
        () => DummyOrderStore.scan('EX-000000-9999', seller),
        throwsA(apiError(404)),
      );
    });

    test('후기를 쓰면 has_review가 true', () {
      DummyOrderStore.markReviewed(3);
      expect(read(DummyOrderStore.find(3, buyer)).hasReview, isTrue);
    });
  });
}
