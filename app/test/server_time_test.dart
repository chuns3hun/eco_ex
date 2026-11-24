import 'package:app/models/material.dart';
import 'package:app/models/order_item.dart';
import 'package:app/models/review_item.dart';
import 'package:flutter_test/flutter_test.dart';

/// 서버는 한국 시각("+09:00")으로 보낸다. 모델은 읽을 때 모두 폰 시간대(toLocal)로 바꾼다.
/// (앱-서버 연동 PRD 15, 3-c)
void main() {
  const kst = '2026-09-30T14:00:00+09:00';
  final local = DateTime.parse(kst).toLocal();

  test('+09:00 시각을 넣으면 모든 모델이 toLocal 값으로 읽는다', () {
    const seller = {'company_id': 1, 'company_name': '(주)그린전시'};

    final material = MaterialItem.fromJson({
      'material_id': 1,
      'name': 'LED 스포트라이트',
      'category': '가전',
      'condition_grade': null,
      'sale_type': 'TIMESALE',
      'quantity': 1,
      'weight_kg': '6.00',
      'origin_price': 300000,
      'price': null,
      'current_price': 180000,
      'photo_url': null,
      'pickup_location': 'SETEC 제2전시장',
      'seller': seller,
      'timesale': {
        'start_price': 180000,
        'min_price': 50000,
        'drop_per_hour': 5000,
        'start_at': kst,
        'deadline': kst,
        'is_ended': false,
      },
    });
    final slot = PickupSlot.fromJson({
      'pickup_id': 1,
      'pickup_time': kst,
      'is_reserved': false,
    });
    final order = OrderItem.fromJson({
      'order_id': 1,
      'qr_code': 'EX-260930-0001',
      'order_status': 'WAITING',
      'ordered_at': kst,
      'quantity': 1,
      'order_price': 180000,
      'material': {
        'material_id': 1,
        'name': 'LED 스포트라이트',
        'category': '가전',
        'sale_type': 'TIMESALE',
        'photo_url': null,
        'pickup_location': 'SETEC 제2전시장',
      },
      'seller': seller,
      'pickup': {'pickup_id': 1, 'pickup_time': kst},
      'payment': {
        'payment_id': 1,
        'payment_amount': 180000,
        'payment_method': 'CARD',
      },
      'has_review': false,
    });
    final review = ReviewItem.fromJson({
      'review_id': 1,
      'order_id': 1,
      'rating': 5,
      'content': '좋아요',
      'created_at': kst,
      'material_name': 'LED 스포트라이트',
      'seller': seller,
      'buyer_name': '김*코',
    });

    final times = [
      material.timesale!.startAt,
      material.timesale!.deadline,
      slot.pickupTime,
      order.orderedAt,
      order.pickupTime,
      review.createdAt,
    ];
    for (final time in times) {
      expect(time, local);
      expect(time.isUtc, isFalse); // UTC로 남아 있으면 화면이 9시간 어긋난다
    }
  });
}
