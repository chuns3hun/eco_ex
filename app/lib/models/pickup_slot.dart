import '../core/formatters.dart';

/// 수거 슬롯 (`GET/POST /materials/<id>/pickup-slots/` 응답 한 개)
/// {"pickup_id": 1, "pickup_time": "2026-11-13T14:00:00+09:00", "is_reserved": false}
class PickupSlot {
  const PickupSlot({
    required this.pickupId,
    required this.pickupTime,
    required this.isReserved,
  });

  final int pickupId;
  final DateTime pickupTime; // 한국 시각 (슬롯 시작 시각, 1시간 단위)
  final bool isReserved; // 연결된 주문이 있으면 true

  factory PickupSlot.fromJson(Map<String, dynamic> json) => PickupSlot(
    pickupId: json['pickup_id'] as int,
    pickupTime: Formatters.fromServer(json['pickup_time'] as String),
    isReserved: json['is_reserved'] as bool,
  );
}
