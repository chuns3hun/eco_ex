import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/material.dart';

/// 더미 응답의 판매자 (로그인한 기업 회원, PRD 10-18)
typedef DummySeller = ({int id, String name});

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

/// 더미 자재·수거 슬롯 목록. 앱이 켜져 있는 동안만 남는다. (PRD 3-k, 10-13)
/// 홈·상세 화면 담당자도 더미로 쓸 수 있게 v1 응답과 같은 JSON 모양으로 둔다.
class DummyMaterialStore {
  DummyMaterialStore._();

  static final List<Map<String, dynamic>> _materials = [];
  static final List<Map<String, dynamic>> _slots = [];

  /// 등록한 자재 (v1 자재 응답 모양)
  static List<Map<String, dynamic>> get materials =>
      List.unmodifiable(_materials);

  /// 등록한 수거 슬롯 (`material_id` 포함)
  static List<Map<String, dynamic>> get slots => List.unmodifiable(_slots);

  /// 테스트용: 처음 상태로
  static void reset() {
    _materials.clear();
    _slots.clear();
  }

  static String _time(DateTime time) => time.toLocal().toIso8601String();

  /// 자재를 더하고 v1 응답 모양을 돌려준다. 번호는 1, 2, 3, …
  static Map<String, dynamic> addMaterial(
    MaterialRequest request,
    DummySeller seller,
  ) {
    final terms = request.timesale;
    final json = <String, dynamic>{
      'material_id': _materials.length + 1,
      'name': request.name,
      'category': request.category,
      'condition_grade': null, // 나중에 Vision AI가 채운다
      'sale_type': request.saleType.serverValue,
      'quantity': request.quantity,
      'weight_kg': request.weightKg.toStringAsFixed(2), // v1처럼 글자
      'origin_price': request.originPrice,
      'price': request.price,
      'current_price': terms?.startPrice ?? request.price,
      'photo_url': request.photoPath, // 더미: 폰 안의 경로
      'pickup_location': request.pickupLocation,
      'seller': {'company_id': seller.id, 'company_name': seller.name},
      'timesale': terms == null
          ? null
          : {
              'start_price': terms.startPrice,
              'min_price': terms.minPrice,
              'drop_per_hour': terms.dropPerHour,
              'start_at': _time(terms.startAt),
              'deadline': _time(terms.deadline),
              'is_ended': false,
            },
    };
    _materials.add(json);
    return json;
  }

  /// 수거 슬롯을 더하고 v1 응답 모양(목록)을 돌려준다. 없는 자재면 404.
  static List<Map<String, dynamic>> addSlots(PickupSlotRequest request) {
    final exists = _materials.any(
      (m) => m['material_id'] == request.materialId,
    );
    if (!exists) {
      throw const ApiException(ApiClient.notFoundError, statusCode: 404);
    }
    final added = [
      for (final (i, time) in request.pickupTimes.indexed)
        <String, dynamic>{
          'pickup_id': _slots.length + i + 1,
          'material_id': request.materialId,
          'pickup_time': _time(time),
          'is_reserved': false,
        },
    ];
    _slots.addAll(added);
    return added;
  }
}
