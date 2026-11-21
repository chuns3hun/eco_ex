import 'package:flutter_test/flutter_test.dart';
import 'package:app/models/order_item.dart';
import 'package:app/models/order_status_texts.dart';

void main() {
  group('OrderStatusTexts', () {
    test('대기 중인 주문의 문구를 표시한다', () {
      expect(OrderStatusTexts.bannerTitle(OrderStatus.waiting), '수거 예약 완료');
      expect(
        OrderStatusTexts.bannerDescription(OrderStatus.waiting),
        '지정하신 수거 시간에 현장을 방문해 주세요',
      );
      expect(
        OrderStatusTexts.actionLabel(OrderStatus.waiting, false),
        'QR 수거증 보기',
      );
    });

    test('수거 진행 중인 주문의 문구를 표시한다', () {
      expect(OrderStatusTexts.bannerTitle(OrderStatus.pickingUp), '수거 진행 중');
      expect(
        OrderStatusTexts.bannerDescription(OrderStatus.pickingUp),
        '현장에서 자재를 확인하고 수거 중입니다',
      );
      expect(
        OrderStatusTexts.actionLabel(OrderStatus.pickingUp, false),
        'QR 수거증 보기',
      );
    });

    test('수거 완료 후 후기 작성 전 문구를 표시한다', () {
      expect(OrderStatusTexts.bannerTitle(OrderStatus.completed), '수거 완료');
      expect(
        OrderStatusTexts.actionLabel(OrderStatus.completed, false),
        '판매자 후기 작성',
      );
    });

    test('후기 작성 완료 문구를 표시한다', () {
      expect(
        OrderStatusTexts.actionLabel(OrderStatus.completed, true),
        '후기 작성 완료',
      );
    });

    test('결제 방법 이름', () {
      expect(OrderStatusTexts.paymentMethod(PaymentMethod.card), '신용/체크카드');
      expect(
        OrderStatusTexts.paymentMethod(PaymentMethod.bankTransfer),
        '계좌이체',
      );
    });
  });
}
