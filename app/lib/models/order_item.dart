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
  final String orderStatus; // 'WAITING', 'PICKED_UP', 'CANCELLED'
  final DateTime orderedAt;
  final int quantity;
  final int orderPrice;
  final OrderMaterialSummary material;
  final OrderSellerSummary seller;
  final OrderPickupSummary pickup;
  final OrderPaymentSummary payment;
  final bool hasReview;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      orderId: json['order_id'] as int,
      qrCode: json['qr_code'] as String,
      orderStatus: json['order_status'] as String,
      orderedAt: DateTime.parse(json['ordered_at'] as String),
      quantity: json['quantity'] as int,
      orderPrice: json['order_price'] as int,
      material: OrderMaterialSummary.fromJson(json['material'] as Map<String, dynamic>),
      seller: OrderSellerSummary.fromJson(json['seller'] as Map<String, dynamic>),
      pickup: OrderPickupSummary.fromJson(json['pickup'] as Map<String, dynamic>),
      payment: OrderPaymentSummary.fromJson(json['payment'] as Map<String, dynamic>),
      hasReview: json['has_review'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'order_id': orderId,
      'qr_code': qrCode,
      'order_status': orderStatus,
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
  final String paymentMethod;

  factory OrderPaymentSummary.fromJson(Map<String, dynamic> json) {
    return OrderPaymentSummary(
      paymentId: json['payment_id'] as int,
      paymentAmount: json['payment_amount'] as int,
      paymentMethod: json['payment_method'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'payment_id': paymentId,
      'payment_amount': paymentAmount,
      'payment_method': paymentMethod,
    };
  }
}
