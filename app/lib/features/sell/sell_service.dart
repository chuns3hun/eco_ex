import '../../core/api_client.dart';
import '../../core/formatters.dart';
import '../../models/material_create_request.dart';
import '../../models/material_item.dart';
import '../../models/pickup_slot.dart';

/// 판매 등록 관련 서버 통신만 한다. (상태 관리는 SellProvider)
class SellService {
  /// ① POST /materials/ (multipart: 글자 필드 + 사진)
  Future<MaterialItem> createMaterial(
    MaterialCreateRequest request,
    String token,
  ) async {
    final json = await ApiClient.postMultipart(
      '/materials/',
      fields: request.toFields(),
      fileField: 'photo',
      fileName: request.photo.fileName,
      fileBytes: request.photo.bytes,
      token: token,
    );
    return MaterialItem.fromJson(json);
  }

  /// ② `POST /materials/<id>/pickup-slots/` {"pickup_times": [...]}
  Future<List<PickupSlot>> createPickupSlots(
    int materialId,
    List<DateTime> pickupTimes, // 한국 시각
    String token,
  ) async {
    final list = await ApiClient.postForList(
      '/materials/$materialId/pickup-slots/',
      {
        'pickup_times': [for (final t in pickupTimes) Formatters.toServer(t)],
      },
      token: token,
    );
    return [
      for (final slot in list)
        PickupSlot.fromJson(slot as Map<String, dynamic>),
    ];
  }
}
