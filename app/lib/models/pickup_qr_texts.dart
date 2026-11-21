/// QR 수거증 화면에서 사용하는 문구 모음.
class PickupQrTexts {
  PickupQrTexts._();

  // 화면 제목
  static const String screenTitle = 'QR 수거증';
  static const String scanScreenTitle = 'QR 스캔';

  // 수거 상태
  static const String waiting = '수거 대기';
  static const String pickingUp = '수거 중';
  static const String completed = '수거 완료';

  // QR 코드
  static const String qrCodeTitle = 'QR 수거 코드';
  static const String qrCodeDescription = '판매자에게 이 QR 코드를 보여주세요.';

  // 주문 정보
  static const String orderInfoTitle = '수거 정보';
  static const String materialName = '자재명';
  static const String quantity = '수량';
  static const String pickupLocation = '수거 장소';
  static const String pickupTime = '예약 일시';
  static const String sellerName = '판매자';

  // 안내 문구
  static const String pickupGuideTitle = '수거 안내';
  static const String pickupGuide = '판매자에게 QR 코드를 보여주고 수거를 진행해 주세요.';
  static const String scanGuide = '수거증에 표시된 QR 코드를 입력해 주세요.';

  // 버튼
  static const String back = '뒤로';
  static const String scan = 'QR 확인';
  static const String fillCurrentQr = '현재 주문 QR 불러오기';
  static const String confirmPickup = '수거 확인';
  static const String completePickup = '수거 완료 처리';

  // 메시지
  static const String emptyQrCode = 'QR 코드를 입력해 주세요.';
  static const String invalidQrCode = '올바른 QR 코드가 아닙니다.';
  static const String pickupStarted = '수거가 시작되었습니다.';
  static const String pickupCompleted = '수거가 완료되었습니다.';
  static const String pickupStartRequired = '수거를 시작한 후 완료할 수 있습니다.';
  static const String confirmComplete = '수거를 완료 처리하시겠습니까?';
}
