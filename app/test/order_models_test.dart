import 'package:app/models/material.dart';
import 'package:app/models/order_item.dart';
import 'package:app/models/seller_profile.dart';
import 'package:flutter_test/flutter_test.dart';

/// 주문·판매자 공통 모델 (API 명세 1-4, #11~#15, #18)
void main() {
  Map<String, dynamic> orderJson() => {
    'order_id': 142,
    'qr_code': 'EX-260930-0142',
    'order_status': 'WAITING',
    'ordered_at': '2026-09-28T11:20:00+09:00',
    'quantity': 12,
    'order_price': 726000,
    'material': {
      'material_id': 7,
      'name': '알루미늄 트러스 300각',
      'category': '금속',
      'sale_type': 'FIXED',
      'photo_url': null,
      'pickup_location': 'KINTEX 제1전시장 4홀',
    },
    'seller': {'company_id': 1, 'company_name': '(주)그린전시'},
    'pickup': {'pickup_id': 31, 'pickup_time': '2026-09-30T14:00:00+09:00'},
    'payment': {
      'payment_id': 98,
      'payment_amount': 726000,
      'payment_method': 'CARD',
    },
    'has_review': false,
  };

  group('OrderItem', () {
    test('API 명세의 주문 응답을 한 줄로 펴서 읽는다', () {
      final order = OrderItem.fromJson(orderJson());

      expect(order.orderId, 142);
      expect(order.qrCode, 'EX-260930-0142');
      expect(order.orderStatus, OrderStatus.waiting);
      expect(order.orderPrice, 726000);
      expect(order.materialName, '알루미늄 트러스 300각');
      expect(order.saleType, SaleType.fixed);
      expect(order.photoUrl, isNull);
      expect(order.sellerName, '(주)그린전시');
      expect(order.pickupId, 31);
      expect(order.pickupTime, DateTime.utc(2026, 9, 30, 5).toLocal());
      expect(order.paymentAmount, 726000);
      expect(order.paymentMethod, PaymentMethod.card);
      expect(order.hasReview, isFalse);
    });

    test('목록으로 읽기 (#12)', () {
      final orders = OrderItem.listFromJson([orderJson(), orderJson()]);
      expect(orders, hasLength(2));
      expect(() => OrderItem.listFromJson({}), throwsFormatException);
    });

    test('모양이 다르면 FormatException', () {
      expect(() => OrderItem.fromJson(null), throwsFormatException);
      expect(
        () => OrderItem.fromJson({...orderJson(), 'order_status': 'PAID'}),
        throwsFormatException,
      );
      expect(
        () => OrderItem.fromJson({...orderJson()}..remove('payment')),
        throwsFormatException,
      );
    });

    test('서버 값', () {
      expect(OrderStatus.values.map((s) => s.serverValue), [
        'WAITING',
        'PICKING_UP',
        'COMPLETED',
      ]);
      expect(
        PaymentMethod.fromServer('BANK_TRANSFER'),
        PaymentMethod.bankTransfer,
      );
    });
  });

  test('OrderRequest: 금액 없이 네 칸만 보낸다 (#11)', () {
    const request = OrderRequest(
      materialId: 7,
      pickupId: 31,
      quantity: 2,
      paymentMethod: PaymentMethod.bankTransfer,
    );
    expect(request.toJson(), {
      'material_id': 7,
      'pickup_id': 31,
      'quantity': 2,
      'payment_method': 'BANK_TRANSFER',
    });
    expect(OrderRequest.path, '/orders/');
  });

  group('SellerProfile (#18)', () {
    Map<String, dynamic> json() => {
      'company_id': 1,
      'company_name': '(주)그린전시',
      'industry': '공간 · 인테리어 전시',
      'sales_count': 128,
      'rating_average': 4.8,
      'review_count': 24,
      'selling_count': 18,
    };

    test('응답 그대로 읽는다', () {
      final seller = SellerProfile.fromJson(json());
      expect(seller.companyId, 1);
      expect(seller.companyName, '(주)그린전시');
      expect(seller.salesCount, 128);
      expect(seller.ratingAverage, 4.8);
      expect(seller.reviewCount, 24);
      expect(seller.sellingCount, 18);
    });

    test('후기가 없으면 평점은 null, 정수 평점도 읽는다', () {
      expect(
        SellerProfile.fromJson({...json(), 'rating_average': null})
            .ratingAverage,
        isNull,
      );
      expect(
        SellerProfile.fromJson({...json(), 'rating_average': 5}).ratingAverage,
        5.0,
      );
    });

    test('모양이 다르면 FormatException', () {
      expect(() => SellerProfile.fromJson(null), throwsFormatException);
      expect(
        () => SellerProfile.fromJson({...json()}..remove('company_name')),
        throwsFormatException,
      );
    });
  });
}
