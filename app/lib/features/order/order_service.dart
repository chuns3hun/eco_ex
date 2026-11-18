import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/material.dart';
import '../../models/order_item.dart';
import '../home/home_service.dart';
import '../sell/dummy_material_store.dart';
import 'dummy_order_store.dart';

/// 주문·결제 서비스 (API #11 POST /api/v1/orders/)
/// - 더미 모드: DummyOrderStore.create(request, buyer)로 서버와 동일한 주문 생성 및 중복 예약 방지
class OrderService {
  OrderService({
    ApiClient? client,
    bool? useDummy,
    this.dummyDelay = const Duration(milliseconds: 300),
  }) : _client = client ?? ApiClient(),
       _useDummy = useDummy ?? ApiConfig.useDummy;

  final ApiClient _client;
  final bool _useDummy;
  final Duration dummyDelay;

  /// 자재 정보와 수거 슬롯 목록 조회 (#7 GET /materials/{id}/)
  Future<({MaterialItem material, List<PickupSlot> slots})>
  fetchMaterialAndSlots(int materialId) async {
    if (_useDummy) {
      if (dummyDelay > Duration.zero) await Future<void>.delayed(dummyDelay);
      final rawMaterial = DummyMaterialStore.findMaterial(materialId);
      if (rawMaterial == null) {
        throw const ApiException(ApiClient.notFoundError, statusCode: 404);
      }
      final item = MaterialItem.fromJson(rawMaterial);
      final timesale = item.timesale;
      final enriched = timesale == null
          ? rawMaterial
          : {
              ...rawMaterial,
              'current_price': HomeService.currentPrice(
                timesale,
                DateTime.now(),
              ),
            };
      final material = MaterialItem.fromJson(enriched);
      final rawSlots = DummyMaterialStore.slotsOf(materialId);
      final slots = PickupSlot.listFromJson(rawSlots);
      return (material: material, slots: slots);
    }

    // 실제 서버 호출 (#7 자재 상세 + 슬롯)
    final json = await _client.get('/materials/$materialId/');
    if (json is! Map) {
      throw const ApiException(ApiClient.formatError);
    }
    final material = MaterialItem.fromJson(json);
    final rawSlots = json['pickup_slots'];
    final slots = rawSlots is List
        ? PickupSlot.listFromJson(rawSlots)
        : <PickupSlot>[];
    return (material: material, slots: slots);
  }

  /// 주문 생성 (#11 POST /api/v1/orders/)
  /// [buyer]는 더미 모드에서 산 사람으로 기록된다. (서버는 토큰으로 안다)
  Future<OrderItem> createOrder(
    OrderRequest request, {
    required DummyMember buyer,
  }) async {
    if (_useDummy) {
      if (dummyDelay > Duration.zero) await Future<void>.delayed(dummyDelay);
      final json = DummyOrderStore.create(request, buyer);
      return OrderItem.fromJson(json);
    }

    // 실제 서버 호출
    final json = await _client.post('/orders/', body: request.toJson());
    if (json is! Map) {
      throw const ApiException(ApiClient.formatError);
    }
    return OrderItem.fromJson(json);
  }
}
