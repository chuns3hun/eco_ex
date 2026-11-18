import 'package:app/models/order_item.dart';
import 'package:app/models/order_request.dart';
import 'package:app/models/order_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OrderRequest 모델 테스트 (API #11)', () {
    test('toJson() 정상 직렬화: amount 없이 필요한 필드만 포함', () {
      const request = OrderRequest(
        materialId: 7,
        pickupId: 31,
        quantity: 2,
        paymentMethod: OrderRequest.card,
      );

      final json = request.toJson();
      expect(json, {
        'material_id': 7,
        'pickup_id': 31,
        'quantity': 2,
        'payment_method': 'CARD',
      });
      // 금액은 보안상 클라이언트가 임의로 전송하지 않는다
      expect(json.containsKey('amount'), isFalse);
    });

    test('fromJson() 역직렬화 정상 동작', () {
      final json = {
        'material_id': 12,
        'pickup_id': 50,
        'quantity': 4,
        'payment_method': 'BANK_TRANSFER',
      };

      final request = OrderRequest.fromJson(json);
      expect(request.materialId, 12);
      expect(request.pickupId, 50);
      expect(request.quantity, 4);
      expect(request.paymentMethod, PaymentMethod.bankTransfer);
    });
  });

  group('OrderItem 모델 테스트 (API #11 201 응답 및 #13 상세)', () {
    final sampleJson = <String, dynamic>{
      'order_id': 142,
      'qr_code': 'EX-260930-0142',
      'order_status': 'WAITING',
      'ordered_at': '2026-09-28T11:20:00+09:00',
      'quantity': 2,
      'order_price': 120000,
      'material': {
        'material_id': 7,
        'name': '알루미늄 트러스 300각',
        'category': '금속',
        'sale_type': 'FIXED',
        'photo_url': 'http://10.0.2.2:8000/media/materials/a.jpg',
        'pickup_location': 'KINTEX 제1전시장 4홀',
      },
      'seller': {
        'company_id': 1,
        'company_name': '그린스테이지',
      },
      'pickup': {
        'pickup_id': 31,
        'pickup_time': '2026-09-30T14:00:00+09:00',
      },
      'payment': {
        'payment_id': 98,
        'payment_amount': 120000,
        'payment_method': 'CARD',
      },
      'has_review': false,
    };

    test('fromJson() 정상 파싱', () {
      final order = OrderItem.fromJson(sampleJson);

      expect(order.orderId, 142);
      expect(order.qrCode, 'EX-260930-0142');
      expect(order.orderStatus, OrderStatus.waiting);
      expect(order.quantity, 2);
      expect(order.orderPrice, 120000);
      expect(order.hasReview, isFalse);

      expect(order.material.materialId, 7);
      expect(order.material.name, '알루미늄 트러스 300각');
      expect(order.material.pickupLocation, 'KINTEX 제1전시장 4홀');

      expect(order.seller.companyId, 1);
      expect(order.seller.companyName, '그린스테이지');

      expect(order.pickup.pickupId, 31);
      expect(order.payment.paymentId, 98);
      expect(order.payment.paymentMethod, PaymentMethod.card);
      expect(order.payment.paymentAmount, 120000);
    });

    test('toJson() 직렬화 및 역직렬화 왕복 일치', () {
      final order = OrderItem.fromJson(sampleJson);
      final generatedJson = order.toJson();
      final roundTripOrder = OrderItem.fromJson(generatedJson);

      expect(roundTripOrder.orderId, order.orderId);
      expect(roundTripOrder.qrCode, order.qrCode);
      expect(roundTripOrder.orderPrice, order.orderPrice);
      expect(roundTripOrder.material.name, order.material.name);
      expect(roundTripOrder.seller.companyName, order.seller.companyName);
      expect(roundTripOrder.pickup.pickupId, order.pickup.pickupId);
      expect(roundTripOrder.payment.paymentAmount, order.payment.paymentAmount);
    });
  });

  group('OrderTexts 문구 상수 테스트', () {
    test('주요 안내 문구 정의 확인', () {
      expect(OrderTexts.orderPaymentTitle, '주문·결제');
      expect(OrderTexts.orderCompleteTitle, '주문 완료');
      expect(OrderTexts.selectSlotError, '수거 시간을 선택해 주세요.');
      expect(OrderTexts.cardLabel, '신용/체크카드');
      expect(OrderTexts.bankTransferLabel, '계좌이체');
      expect(OrderTexts.remainQuantity(5), '남은 수량: 5개');
      expect(OrderTexts.payButton('30,000원'), '30,000원 결제하기');
    });
  });
}
