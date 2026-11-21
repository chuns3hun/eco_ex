
import 'package:app/models/order_item.dart';

/// 주문 상태 화면에서 사용하는 한국어 문구
class OrderStatusTexts {
  OrderStatusTexts._();

  static String bannerTitle(OrderStatus status) {
    switch (status) {
      case OrderStatus.waiting:
        return '수거 예약 완료';
      case OrderStatus.pickingUp:
        return '수거 진행 중';
      case OrderStatus.completed:
        return '수거 완료';
    }
  }

  static String bannerDescription(OrderStatus status) {
    switch (status) {
      case OrderStatus.waiting:
        return '지정하신 수거 시간에 현장을 방문해 주세요';
      case OrderStatus.pickingUp:
        return '현장에서 자재를 확인하고 수거 중입니다';
      case OrderStatus.completed:
        return '자재 수거가 성공적으로 완료되었습니다.';
    }
  }

  static String actionLabel(OrderStatus status, bool hasReview) {
    switch (status) {
      case OrderStatus.waiting:
      case OrderStatus.pickingUp:
        return 'QR 수거증 보기';
      case OrderStatus.completed:
        return hasReview ? '후기 작성 완료' : '판매자 후기 작성';
    }
  }
}
