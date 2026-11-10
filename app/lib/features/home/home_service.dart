import '../../core/api_client.dart';
import '../../models/material_item.dart';

/// 홈(자재 목록) 관련 서버 통신만 한다. (상태 관리는 HomeProvider)
class HomeService {
  /// GET /materials/ (누구나. 토큰을 보내지 않는다)
  /// 서버가 수량 0, 마감된 타임세일을 빼고 최신 등록순으로 준다.
  Future<List<MaterialItem>> fetchMaterials() async {
    final list = await ApiClient.getForList('/materials/');
    return [
      for (final item in list)
        MaterialItem.fromJson(item as Map<String, dynamic>),
    ];
  }
}
