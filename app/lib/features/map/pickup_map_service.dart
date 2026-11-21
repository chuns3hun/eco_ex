import '../../models/material.dart';
import '../home/home_service.dart';

/// 수거 지도에서 사용할 자재 목록을 조회하는 서비스.
///
/// 기존 HomeService를 재사용하여 더미 모드와 실제 API 모드를
/// 동일한 방식으로 처리한다.
class PickupMapService {
  PickupMapService({HomeService? homeService})
    : _homeService = homeService ?? HomeService();

  final HomeService _homeService;

  /// 현재 수거 가능한 자재 목록을 불러온다.
  Future<List<MaterialItem>> fetchMaterials() async {
    final items = await _homeService.fetchMaterials();

    return items.where((item) {
      if (item.quantity <= 0) return false;
      if (item.pickupLocation.trim().isEmpty) return false;
      return true;
    }).toList();
  }
}
