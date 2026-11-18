/// 결제 수단 (PRD 3-d, API 명세 8장 4)
enum PaymentMethod {
  card('CARD', '신용/체크카드'),
  bankTransfer('BANK_TRANSFER', '계좌이체');

  const PaymentMethod(this.serverValue, this.label);

  final String serverValue;
  final String label;

  static PaymentMethod fromServer(Object? value) => values.firstWhere(
        (m) => m.serverValue == value,
        orElse: () => PaymentMethod.card,
      );
}

/// 주문·결제 생성 요청 DTO (API #11 POST /api/v1/orders/)
/// - 클라이언트는 가격(amount)을 보내지 않으며 수량만 전달 (PRD 5장)
class OrderRequest {
  const OrderRequest({
    required this.materialId,
    required this.pickupId,
    required this.quantity,
    required this.paymentMethod,
  });

  final int materialId;
  final int pickupId;
  final int quantity;
  final PaymentMethod paymentMethod;

  static const PaymentMethod card = PaymentMethod.card;
  static const PaymentMethod bankTransfer = PaymentMethod.bankTransfer;

  Map<String, dynamic> toJson() {
    return {
      'material_id': materialId,
      'pickup_id': pickupId,
      'quantity': quantity,
      'payment_method': paymentMethod.serverValue,
    };
  }

  factory OrderRequest.fromJson(Map<String, dynamic> json) {
    return OrderRequest(
      materialId: json['material_id'] as int,
      pickupId: json['pickup_id'] as int,
      quantity: json['quantity'] as int,
      paymentMethod: PaymentMethod.fromServer(json['payment_method']),
    );
  }
}
