import 'order_item.dart';

/// 주문·결제 및 완료 화면 한국어 문구 모음 (PRD 3장, 4장, 7장)
class OrderTexts {
  OrderTexts._();

  // 앱바 제목
  static const String orderPaymentTitle = '주문·결제';
  static const String orderCompleteTitle = '주문 완료';

  // 자재 요약 카드
  static const String pickupLocationPrefix = '수거 장소: ';
  static const String unitPricePrefix = '개당 ';
  static const String notFoundMaterial = '자재 정보를 찾을 수 없습니다.';

  // 수량 선택
  static const String quantityTitle = '구매 수량';
  static String remainQuantity(int count) => '남은 수량: $count개';

  // 수거 시간 슬롯
  static const String slotTitle = '수거 시간 선택';
  static const String emptySlots = '선택 가능한 수거 시간이 없습니다.';
  static const String slotClosed = '마감';

  // 결제 수단
  static const String paymentMethodTitle = '결제 수단';
  static const String cardLabel = '신용/체크카드';
  static const String bankTransferLabel = '계좌이체';

  // 금액 및 결제 버튼
  static const String totalPriceTitle = '총 결제 금액';
  static String payButton(String price) => '$price 결제하기';

  // 에러 안내 (PRD 3-g)
  static const String selectSlotError = '수거 시간을 선택해 주세요.';
  static const String invalidQuantityError = '1개 이상 남은 수량 이하로 입력해 주세요.';
  static const String alreadyReservedError = '이미 예약된 수거 시간입니다.';
  static const String myMaterialOrderError = '내가 등록한 자재는 주문할 수 없습니다.';
  static const String closedMaterialError = '판매가 끝난 자재입니다.';
  static const String loginRequired = '로그인 후 주문할 수 있어요.';

  // 완료 화면 (PRD 4-2)
  static const String completeHeadline = '주문·예약이 완료되었습니다!';
  static const String completeSubHeadline = '현장 방문 시 QR 수거증을 보여주세요.';
  static const String qrCodeLabel = '수거증 번호';
  static const String orderDetailTitle = '예약 상세 내역';
  static const String labelMaterialName = '자재명';
  static const String labelQuantity = '구매 수량';
  static const String labelTotalPrice = '결제 금액';
  static const String labelPaymentMethod = '결제 수단';
  static const String labelPickupLocation = '수거 장소';
  static const String labelPickupTime = '예약 일시';
  static const String viewQrBtn = 'QR 수거증 보기 →';
  static const String goHomeBtn = '홈으로';
  static const String qrComingSoon = 'QR 수거증은 준비 중입니다.';
}

extension PaymentMethodLabel on PaymentMethod {
  String get label => switch (this) {
    PaymentMethod.card => OrderTexts.cardLabel,
    PaymentMethod.bankTransfer => OrderTexts.bankTransferLabel,
  };
}
