/// QR 수거증 화면과 판매자 QR 확인 화면에서 사용하는 문구 모음.
class PickupQrTexts {
  PickupQrTexts._();

  // 화면 제목
  static const String screenTitle = 'QR 수거증';
  static const String scanScreenTitle = '판매자 QR 확인';

  // 수거 상태 배지
  static const String waiting = '수거 대기';
  static const String pickingUp = '수거 진행 중';
  static const String completed = '수거 완료';

  // 수거증 화면
  static const String headline = '수거증을 준비했어요';
  static const String subHeadline = '수거 장소에서 판매자에게 QR 수거증을 보여 주세요.';
  static const String qrCodeDescription = '수거 시 판매자에게 이 QR 번호를 보여 주세요.';
  static const String pickupGuide = '판매자에게 QR 코드를 보여주고 수거를 진행해 주세요.';

  // 예약 상세 정보 카드
  static const String orderInfoTitle = '예약 상세 정보';
  static const String materialName = '자재명';
  static const String quantity = '수량';
  static const String pickupLocation = '수거 장소';
  static const String pickupTime = '예약 일시';
  static const String sellerName = '판매 기업';

  // 판매자 QR 확인 화면
  static const String scanHeadline = '수거 QR 번호 확인';
  static const String scanGuide = '구매자가 보여 주는 QR 수거증 번호를 입력해 주세요.';
  static const String qrInputLabel = 'QR 번호';
  static const String qrInputHint = '예: EX-260930-0142';
  static const String scanNotice =
      'QR 번호를 확인하면 해당 주문의 수거가 시작됩니다. 잘못된 주문 번호가 아닌지 확인해 주세요.';

  // 버튼
  static const String confirmPickup = '수거 확인';
  static const String completePickup = '현장 수거 완료';
  static const String close = '확인';
  static const String cancel = '취소';
  static const String retry = '다시 시도';

  // 메시지
  static const String loginRequired = '로그인이 필요합니다.';
  static const String emptyQrCode = 'QR 번호를 입력해 주세요.';
  static const String sellerOnly = '판매자만 수거를 시작할 수 있습니다.';
  static const String buyerOnly = '구매자만 수거 완료를 처리할 수 있습니다.';
  static const String loadOrderFirst = '주문 정보를 먼저 불러와 주세요.';
  static const String pickupStarted = '수거가 시작되었습니다.';
  static const String pickupCompleted = '수거가 완료되었습니다.';
  static const String pickupStartRequired = '수거를 시작한 후 완료할 수 있습니다.';
  static const String confirmComplete = '수거를 완료 처리하시겠습니까?';
}
