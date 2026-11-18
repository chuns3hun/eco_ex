import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/material.dart';
import '../../models/order_item.dart';
import '../../models/order_request.dart';
import '../../models/order_texts.dart';
import '../sell/dummy_material_store.dart';

/// 주문·결제 서비스 (API #11 POST /api/v1/orders/)
/// - 더미 모드: DummyMaterialStore에서 자재/슬롯 확인 및 중복 예약 방지 잠금
class OrderService {
  OrderService({
    ApiClient? client,
    bool? useDummy,
    this.dummyDelay = const Duration(milliseconds: 300),
  })  : _client = client ?? ApiClient(),
        _useDummy = useDummy ?? ApiConfig.useDummy;

  final ApiClient _client;
  final bool _useDummy;
  final Duration dummyDelay;

  int _orderSequence = 142;

  /// 자재 정보와 수거 슬롯 목록 조회
  Future<({MaterialItem material, List<PickupSlot> slots})> fetchMaterialAndSlots(
    int materialId,
  ) async {
    if (_useDummy) {
      if (dummyDelay > Duration.zero) await Future<void>.delayed(dummyDelay);
      final rawMaterial = DummyMaterialStore.findMaterial(materialId);
      if (rawMaterial == null) {
        throw const ApiException(ApiClient.notFoundError, statusCode: 404);
      }
      final material = MaterialItem.fromJson(rawMaterial);
      final rawSlots = DummyMaterialStore.slotsOf(materialId);
      final slots = PickupSlot.listFromJson(rawSlots);
      return (material: material, slots: slots);
    }

    // 실제 서버 호출 (#7 자재 상세 + 슬롯)
    final res = await _client.get('/materials/$materialId/');
    final map = res as Map<String, dynamic>;
    final material = MaterialItem.fromJson(map);
    final slots = PickupSlot.listFromJson(map['pickup_slots'] ?? []);
    return (material: material, slots: slots);
  }

  /// 주문 생성 (#11 POST /api/v1/orders/)
  Future<OrderItem> createOrder(OrderRequest request) async {
    if (_useDummy) {
      if (dummyDelay > Duration.zero) await Future<void>.delayed(dummyDelay);

      final materialMap = DummyMaterialStore.findMaterial(request.materialId);
      if (materialMap == null) {
        throw const ApiException(ApiClient.notFoundError, statusCode: 404);
      }

      final slotMap = DummyMaterialStore.findSlot(request.pickupId) ?? {
        'pickup_id': request.pickupId,
        'material_id': request.materialId,
        'pickup_time': DateTime.now().add(const Duration(days: 1)).toIso8601String(),
        'is_reserved': false,
      };

      // 1) 중복 슬롯 예약 방지 (API 명세 8장 7)
      if (slotMap['is_reserved'] == true) {
        throw const ApiException(OrderTexts.alreadyReservedError, statusCode: 400);
      }

      // 2) 잔여 수량 검증
      final currentQty = materialMap['quantity'] as int;
      if (request.quantity > currentQty) {
        throw const ApiException(OrderTexts.invalidQuantityError, statusCode: 400);
      }

      // 3) 예약 확정 및 수량 차감
      if (DummyMaterialStore.findSlot(request.pickupId) != null) {
        DummyMaterialStore.reserve(
          pickupId: request.pickupId,
          quantity: request.quantity,
        );
      }

      final orderId = ++_orderSequence;
      final unitPrice = (materialMap['current_price'] ?? materialMap['price'] ?? 0) as int;
      final totalPrice = unitPrice * request.quantity;

      final sellerMap = materialMap['seller'] as Map<String, dynamic>;
      final qrNumber = 'EX-260930-${orderId.toString().padLeft(4, '0')}';

      final dummyOrderJson = <String, dynamic>{
        'order_id': orderId,
        'qr_code': qrNumber,
        'order_status': 'WAITING',
        'ordered_at': DateTime.now().toIso8601String(),
        'quantity': request.quantity,
        'order_price': totalPrice,
        'material': {
          'material_id': materialMap['material_id'],
          'name': materialMap['name'],
          'category': materialMap['category'],
          'sale_type': materialMap['sale_type'],
          'photo_url': materialMap['photo_url'],
          'pickup_location': materialMap['pickup_location'],
        },
        'seller': {
          'company_id': sellerMap['company_id'],
          'company_name': sellerMap['company_name'],
        },
        'pickup': {
          'pickup_id': slotMap['pickup_id'],
          'pickup_time': slotMap['pickup_time'],
        },
        'payment': {
          'payment_id': orderId + 500,
          'payment_amount': totalPrice,
          'payment_method': request.paymentMethod,
        },
        'has_review': false,
      };

      return OrderItem.fromJson(dummyOrderJson);
    }

    // 실제 서버 호출
    final res = await _client.post('/orders/', body: request.toJson());
    final map = res as Map<String, dynamic>;
    return OrderItem.fromJson(map);
  }
}
