import 'order_item.dart';

/// 주문 상태 화면에서 사용하는 한국어 문구
class OrderStatusTexts {
  OrderStatusTexts._();

  // 앱바와 안내
  static const String title = '주문 상태';
  static const String loginRequired = '로그인 후 이용할 수 있습니다.';
  static const String retry = '다시 시도';
  static const String empty = '주문 정보가 없습니다.';
  static const String qrComingSoon = '준비 중입니다.';

  // 오류 (ApiException이 아닌 오류일 때)
  static const String loadError = '주문 정보를 불러오지 못했습니다.';
  static const String refreshError = '주문 정보를 새로고침하지 못했습니다.';

  // 진행 단계 (대기 → 수거 중 → 수거 완료)
  static const List<String> progressLabels = ['수거 대기', '수거 진행', '수거 완료'];

  // 자재 카드 배지
  static const String timesale = '타임세일';
  static const String fixed = '고정가';

  // 수거 정보 카드
  static const String pickupTitle = '수거 정보';
  static const String pickupLocation = '수거 장소';
  static const String pickupTime = '수거 예정 시간';
  static const String seller = '판매자';

  // 결제 정보 카드
  static const String paymentTitle = '결제 정보';
  static const String paymentAmount = '결제 금액';
  static const String paymentMethodLabel = '결제 방법';

  static String paymentMethod(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.card:
        return '신용/체크카드';
      case PaymentMethod.bankTransfer:
        return '계좌이체';
    }
  }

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
