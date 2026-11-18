import 'order_request.dart';
export 'order_request.dart' show OrderRequest, PaymentMethod;

/// 주문 상태
enum OrderStatus {
  waiting('WAITING', '수거 대기'),
  pickingUp('PICKING_UP', '수거 중'),
  completed('COMPLETED', '수거 완료'),
  cancelled('CANCELLED', '주문 취소');

  const OrderStatus(this.serverValue, this.label);

  final String serverValue;
  final String label;

  static OrderStatus fromServer(Object? value) => values.firstWhere(
        (s) => s.serverValue == value,
        orElse: () => OrderStatus.waiting,
      );
}

/// 주문 생성(#11) 및 주문 상세(#13) 응답 모델 (PRD 5장)
class OrderItem {
  const OrderItem({
    required this.orderId,
    required this.qrCode,
    required this.orderStatus,
    required this.orderedAt,
    required this.quantity,
    required this.orderPrice,
    required this.material,
    required this.seller,
    required this.pickup,
    required this.payment,
    this.hasReview = false,
  });

  final int orderId;
  final String qrCode;
  final OrderStatus orderStatus;
  final DateTime orderedAt;
  final int quantity;
  final int orderPrice;
  final OrderMaterialSummary material;
  final OrderSellerSummary seller;
  final OrderPickupSummary pickup;
  final OrderPaymentSummary payment;
  final bool hasReview;

  DateTime get pickupTime => pickup.pickupTime;
  int get pickupId => pickup.pickupId;
  int get paymentAmount => payment.paymentAmount;
  PaymentMethod get paymentMethod => payment.paymentMethod;

  static Map<String, dynamic> _toMap(dynamic val) {
    if (val is Map) return Map<String, dynamic>.from(val);
    return {};
  }

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      orderId: json['order_id'] as int,
      qrCode: json['qr_code'] as String,
      orderStatus: OrderStatus.fromServer(json['order_status']),
      orderedAt: DateTime.parse(json['ordered_at'] as String),
      quantity: json['quantity'] as int,
      orderPrice: json['order_price'] as int,
      material: OrderMaterialSummary.fromJson(_toMap(json['material'])),
      seller: OrderSellerSummary.fromJson(_toMap(json['seller'])),
      pickup: OrderPickupSummary.fromJson(_toMap(json['pickup'])),
      payment: OrderPaymentSummary.fromJson(_toMap(json['payment'])),
      hasReview: json['has_review'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'order_id': orderId,
      'qr_code': qrCode,
      'order_status': orderStatus.serverValue,
      'ordered_at': orderedAt.toIso8601String(),
      'quantity': quantity,
      'order_price': orderPrice,
      'material': material.toJson(),
      'seller': seller.toJson(),
      'pickup': pickup.toJson(),
      'payment': payment.toJson(),
      'has_review': hasReview,
    };
  }
}

class OrderMaterialSummary {
  const OrderMaterialSummary({
    required this.materialId,
    required this.name,
    required this.category,
    required this.saleType,
    required this.photoUrl,
    required this.pickupLocation,
  });

  final int materialId;
  final String name;
  final String category;
  final String saleType;
  final String? photoUrl;
  final String pickupLocation;

  factory OrderMaterialSummary.fromJson(Map<String, dynamic> json) {
    return OrderMaterialSummary(
      materialId: json['material_id'] as int,
      name: json['name'] as String,
      category: json['category'] as String,
      saleType: json['sale_type'] as String,
      photoUrl: json['photo_url'] as String?,
      pickupLocation: json['pickup_location'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'material_id': materialId,
      'name': name,
      'category': category,
      'sale_type': saleType,
      'photo_url': photoUrl,
      'pickup_location': pickupLocation,
    };
  }
}

class OrderSellerSummary {
  const OrderSellerSummary({
    required this.companyId,
    required this.companyName,
  });

  final int companyId;
  final String companyName;

  factory OrderSellerSummary.fromJson(Map<String, dynamic> json) {
    return OrderSellerSummary(
      companyId: json['company_id'] as int,
      companyName: json['company_name'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'company_id': companyId,
      'company_name': companyName,
    };
  }
}

class OrderPickupSummary {
  const OrderPickupSummary({
    required this.pickupId,
    required this.pickupTime,
  });

  final int pickupId;
  final DateTime pickupTime;

  factory OrderPickupSummary.fromJson(Map<String, dynamic> json) {
    return OrderPickupSummary(
      pickupId: json['pickup_id'] as int,
      pickupTime: DateTime.parse(json['pickup_time'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'pickup_id': pickupId,
      'pickup_time': pickupTime.toIso8601String(),
    };
  }
}

class OrderPaymentSummary {
  const OrderPaymentSummary({
    required this.paymentId,
    required this.paymentAmount,
    required this.paymentMethod,
  });

  final int paymentId;
  final int paymentAmount;
  final PaymentMethod paymentMethod;

  factory OrderPaymentSummary.fromJson(Map<String, dynamic> json) {
    return OrderPaymentSummary(
      paymentId: json['payment_id'] as int,
      paymentAmount: json['payment_amount'] as int,
      paymentMethod: PaymentMethod.fromServer(json['payment_method']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'payment_id': paymentId,
      'payment_amount': paymentAmount,
      'payment_method': paymentMethod.serverValue,
    };
  }
}
