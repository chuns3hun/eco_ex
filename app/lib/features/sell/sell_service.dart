import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/material.dart';
import 'dummy_material_store.dart';

/// 판매 등록 요청 (판매 등록 PRD 5장, archive/v1과 같음)
/// 1) 자재 등록 `POST /materials/` (multipart, 사진 포함)
/// 2) 수거 슬롯 등록 `POST /materials/{id}/pickup-slots/` (JSON)
/// 더미 모드면 서버에 요청하지 않고 [DummyMaterialStore]에 넣고 v1과 같은 모양으로 돌려준다.
/// 실패하면 [ApiException]을 던진다.
class SellService {
  SellService({
    ApiClient? client,
    bool? useDummy,
    Duration? dummyDelay,
    DummySeller? dummySeller,
  }) : _client = client ?? ApiClient(),
       _useDummy = useDummy ?? ApiConfig.useDummy,
       _dummyDelay = dummyDelay ?? const Duration(seconds: 1),
       _dummySeller = dummySeller ?? (id: 0, name: '');

  final ApiClient _client;
  final bool _useDummy;

  /// 더미 모드에서 서버를 흉내 내어 기다리는 시간 (테스트에서는 0)
  final Duration _dummyDelay;
  final DummySeller _dummySeller;

  /// 1) 자재 등록. 등록된 자재를 돌려준다.
  Future<MaterialItem> registerMaterial(MaterialRequest request) async {
    final json = _useDummy
        ? await _dummy(
            () => DummyMaterialStore.addMaterial(request, _dummySeller),
          )
        : await _client.postMultipart(
            MaterialRequest.path,
            fields: request.toFields(),
            files: {MaterialRequest.photoField: request.photoPath},
          );
    return _read(() => MaterialItem.fromJson(json));
  }

  /// 2) 수거 슬롯 등록. 등록된 슬롯을 시간순으로 돌려준다.
  Future<List<PickupSlot>> registerSlots(PickupSlotRequest request) async {
    final json = _useDummy
        ? await _dummy(() => DummyMaterialStore.addSlots(request))
        : await _client.post(request.path, body: request.toJson());
    return _read(() => PickupSlot.listFromJson(json));
  }

  Future<Object?> _dummy(Object? Function() action) async {
    await Future<void>.delayed(_dummyDelay);
    return action();
  }

  /// 응답 모양이 다르면 공통 문구 "서버 응답을 읽을 수 없습니다."
  static T _read<T>(T Function() parse) {
    try {
      return parse();
    } on FormatException {
      throw const ApiException(ApiClient.formatError);
    }
  }
}
