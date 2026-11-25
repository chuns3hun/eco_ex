/// 주문 데이터: 주문 상태, 결제 수단, 주문 요청, 주문 응답. (API 명세 1-4 "주문", #11~#15)
/// 주문·결제(08), 마이페이지(09), 후기(10), 주문 상태(12), QR 수거증(14)이 같이 쓴다.
library;

import 'material.dart';

/// 주문 상태: 대기 → 수거 중 → 수거 완료 (한 칸씩만 앞으로)
enum OrderStatus {
  waiting('WAITING', '수거 대기'), // 결제 직후
  pickingUp('PICKING_UP', '수거 진행 중'), // 판매자가 QR 확인
  completed('COMPLETED', '수거 완료'); // 구매자가 "현장 수거 완료"

  const OrderStatus(this.serverValue, this.label);

  final String serverValue;

  /// 화면에 보여 줄 상태 이름 (마이페이지 배지, QR 수거증 배지가 같이 쓴다)
  final String label;

  static OrderStatus fromServer(Object? value) => values.firstWhere(
    (status) => status.serverValue == value,
    orElse: () => throw FormatException('order_status 값이 이상함: $value'),
  );
}

/// 결제 수단 두 가지 (API 명세 8장 4)
enum PaymentMethod {
  card('CARD'), // 신용/체크카드
  bankTransfer('BANK_TRANSFER'); // 계좌이체

  const PaymentMethod(this.serverValue);

  final String serverValue;

  static PaymentMethod fromServer(Object? value) => values.firstWhere(
    (method) => method.serverValue == value,
    orElse: () => throw FormatException('payment_method 값이 이상함: $value'),
  );
}

/// 주문·결제 요청 `POST /orders/` (#11). 금액은 보내지 않는다 (서버가 계산).
class OrderRequest {
  const OrderRequest({
    required this.materialId,
    required this.pickupId,
    required this.quantity,
    required this.paymentMethod,
  });

  static const String path = '/orders/';

  final int materialId;
  final int pickupId;
  final int quantity;
  final PaymentMethod paymentMethod;

  Map<String, dynamic> toJson() => {
    'material_id': materialId,
    'pickup_id': pickupId,
    'quantity': quantity,
    'payment_method': paymentMethod.serverValue,
  };
}

/// 주문 응답 하나 (#11~#15). 응답의 묶음(material, seller, pickup, payment)은
/// MaterialItem처럼 한 줄로 펴서 가진다. 값이 없거나 모양이 다르면 [FormatException].
class OrderItem {
  const OrderItem({
    required this.orderId,
    required this.qrCode,
    required this.orderStatus,
    required this.orderedAt,
    required this.quantity,
    required this.orderPrice,
    required this.materialId,
    required this.materialName,
    required this.category,
    required this.saleType,
    required this.photoUrl,
    required this.pickupLocation,
    required this.sellerId,
    required this.sellerName,
    required this.pickupId,
    required this.pickupTime,
    required this.paymentId,
    required this.paymentAmount,
    required this.paymentMethod,
    required this.hasReview,
  });

  final int orderId;

  /// 수거증 번호이자 QR 내용 (예: EX-260930-0142)
  final String qrCode;
  final OrderStatus orderStatus;
  final DateTime orderedAt;
  final int quantity;
  final int orderPrice; // 1개 가격 × 수량

  // material
  final int materialId;
  final String materialName;
  final String category;
  final SaleType saleType;
  final String? photoUrl;
  final String pickupLocation;

  // seller (판매자는 기업만)
  final int sellerId;
  final String sellerName;

  // pickup (수거 슬롯 시작 시각)
  final int pickupId;
  final DateTime pickupTime;

  // payment (결제 금액 = 주문 가격, 수수료 없음)
  final int paymentId;
  final int paymentAmount;
  final PaymentMethod paymentMethod;

  final bool hasReview;

  factory OrderItem.fromJson(Object? json) {
    final map = _map(json, '주문');
    final material = _map(map['material'], 'material');
    final seller = _map(map['seller'], 'seller');
    final pickup = _map(map['pickup'], 'pickup');
    final payment = _map(map['payment'], 'payment');
    return OrderItem(
      orderId: _int(map, 'order_id'),
      qrCode: _string(map, 'qr_code'),
      orderStatus: OrderStatus.fromServer(map['order_status']),
      orderedAt: _time(map, 'ordered_at'),
      quantity: _int(map, 'quantity'),
      orderPrice: _int(map, 'order_price'),
      materialId: _int(material, 'material_id'),
      materialName: _string(material, 'name'),
      category: _string(material, 'category'),
      saleType: SaleType.fromServer(material['sale_type']),
      photoUrl: material['photo_url'] as String?,
      pickupLocation: _string(material, 'pickup_location'),
      sellerId: _int(seller, 'company_id'),
      sellerName: _string(seller, 'company_name'),
      pickupId: _int(pickup, 'pickup_id'),
      pickupTime: _time(pickup, 'pickup_time'),
      paymentId: _int(payment, 'payment_id'),
      paymentAmount: _int(payment, 'payment_amount'),
      paymentMethod: PaymentMethod.fromServer(payment['payment_method']),
      hasReview: map['has_review'] == true,
    );
  }

  /// 응답 목록 → OrderItem 목록 (#12 내 주문 목록)
  static List<OrderItem> listFromJson(Object? json) {
    if (json is! List) throw const FormatException('주문 응답이 목록이 아님');
    return [for (final item in json) OrderItem.fromJson(item)];
  }
}

// ---------- JSON 읽기 ----------

Map<dynamic, dynamic> _map(Object? json, String name) {
  if (json is Map) return json;
  throw FormatException('$name 응답이 JSON 객체가 아님');
}

int _int(Map<dynamic, dynamic> map, String key) {
  final value = map[key];
  if (value is int) return value;
  throw FormatException('$key가 없음');
}

String _string(Map<dynamic, dynamic> map, String key) {
  final value = map[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('$key가 없음');
}

/// "2026-09-30T14:00:00+09:00" → 폰 시각
DateTime _time(Map<dynamic, dynamic> map, String key) {
  final value = map[key];
  final time = value is String ? DateTime.tryParse(value) : null;
  if (time != null) return time.toLocal();
  throw FormatException('$key가 날짜가 아님');
}
