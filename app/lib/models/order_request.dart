/// 주문·결제 생성 요청 DTO (API #11 POST /api/v1/orders/)
/// - 클라이언트는 가격(amount)을 보내지 않으며 수량만 전달 (PRD 5장)
/// - 결제 수단은 'CARD' 또는 'BANK_TRANSFER'만 허용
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
  final String paymentMethod; // 'CARD' | 'BANK_TRANSFER'

  static const String card = 'CARD';
  static const String bankTransfer = 'BANK_TRANSFER';

  Map<String, dynamic> toJson() {
    return {
      'material_id': materialId,
      'pickup_id': pickupId,
      'quantity': quantity,
      'payment_method': paymentMethod,
    };
  }

  factory OrderRequest.fromJson(Map<String, dynamic> json) {
    return OrderRequest(
      materialId: json['material_id'] as int,
      pickupId: json['pickup_id'] as int,
      quantity: json['quantity'] as int,
      paymentMethod: json['payment_method'] as String,
    );
  }
}
