import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/material.dart';
import '../../models/seller_profile.dart';
import '../home/home_service.dart';
import '../sell/dummy_material_store.dart';

/// 자재 상세와 수거 슬롯 묶음 결과
class MaterialDetailData {
  const MaterialDetailData({
    required this.material,
    required this.pickupSlots,
  });

  final MaterialItem material;
  final List<PickupSlot> pickupSlots;
}

/// 상품 상세 서비스:
/// 1) 자재 상세 조회 (#7 GET /materials/{id}/)
/// 2) 판매자 프로필 조회 (#18 GET /sellers/{company_id}/)
class DetailService {
  DetailService({
    ApiClient? client,
    bool? useDummy,
    Duration? dummyDelay,
    DateTime Function()? now,
  })  : _client = client ?? ApiClient(),
        _useDummy = useDummy ?? ApiConfig.useDummy,
        _dummyDelay = dummyDelay ?? const Duration(milliseconds: 300),
        _now = now ?? DateTime.now;

  final ApiClient _client;
  final bool _useDummy;
  final Duration _dummyDelay;
  final DateTime Function() _now;

  /// 자재 상세 조회 (#7 GET /materials/{material_id}/)
  Future<MaterialDetailData> getMaterialDetail(int materialId) async {
    if (_useDummy) {
      await Future<void>.delayed(_dummyDelay);
      final raw = DummyMaterialStore.findMaterial(materialId);
      if (raw == null) {
        throw const ApiException('자재를 찾을 수 없습니다.', statusCode: 404);
      }
      final rawSlots = DummyMaterialStore.slotsOf(materialId);
      final item = MaterialItem.fromJson(raw);
      final timesale = item.timesale;
      final now = _now();

      final Map<String, dynamic> enriched;
      if (timesale != null) {
        final calculatedPrice = HomeService.currentPrice(timesale, now);
        final isEnded = !now.isBefore(timesale.deadline);
        enriched = {
          ...raw,
          'current_price': calculatedPrice,
          'timesale': {
            'start_price': timesale.startPrice,
            'min_price': timesale.minPrice,
            'drop_per_hour': timesale.dropPerHour,
            'start_at': timesale.startAt.toUtc().toIso8601String(),
            'deadline': timesale.deadline.toUtc().toIso8601String(),
            'is_ended': isEnded,
          },
        };
      } else {
        enriched = raw;
      }

      return MaterialDetailData(
        material: MaterialItem.fromJson(enriched),
        pickupSlots: [for (final s in rawSlots) PickupSlot.fromJson(s)],
      );
    }

    final json = await _client.get('/materials/$materialId/');
    if (json is! Map) {
      throw const ApiException(ApiClient.formatError);
    }
    final material = MaterialItem.fromJson(json);
    final slotsList = json['pickup_slots'];
    final slots = (slotsList is List)
        ? [for (final s in slotsList) PickupSlot.fromJson(s)]
        : <PickupSlot>[];

    return MaterialDetailData(material: material, pickupSlots: slots);
  }

  /// 판매자 프로필 조회 (#18 GET /sellers/{company_id}/)
  Future<SellerProfile> getSellerProfile(
    int companyId, {
    String? defaultName,
  }) async {
    if (_useDummy) {
      await Future<void>.delayed(_dummyDelay);
      if (companyId == 1) {
        return SellerProfile(
          companyId: 1,
          companyName: defaultName ?? '(주)그린전시',
          industry: '공간 · 인테리어 전시',
          salesCount: 2,
          ratingAverage: 5.0,
          reviewCount: 1,
          sellingCount: 4,
        );
      }
      throw const ApiException('판매자를 찾을 수 없습니다.', statusCode: 404);
    }

    final json = await _client.get('/sellers/$companyId/');
    return SellerProfile.fromJson(json);
  }
}
