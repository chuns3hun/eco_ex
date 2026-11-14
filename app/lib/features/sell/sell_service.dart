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
/// 홈·상세 화면도 더미로 쓸 수 있게 v1 응답과 같은 JSON 모양으로 둔다.
/// 처음 쓸 때 예시 자재 6개가 들어간다. 시각은 그때(앱을 켠 뒤 처음) 기준이다. (앱 홈 PRD 3-j)
class DummyMaterialStore {
  DummyMaterialStore._();

  static final List<Map<String, dynamic>> _materials = _seeds(DateTime.now());
  static final List<Map<String, dynamic>> _slots = [];

  /// 등록한 자재 (v1 자재 응답 모양)
  static List<Map<String, dynamic>> get materials =>
      List.unmodifiable(_materials);

  /// 등록한 수거 슬롯 (`material_id` 포함)
  static List<Map<String, dynamic>> get slots => List.unmodifiable(_slots);

  /// 처음 상태(예시 자재 6개)로. 시각은 지금 기준
  static void reset() {
    _materials
      ..clear()
      ..addAll(_seeds(DateTime.now()));
    _slots.clear();
  }

  /// 자재를 모두 지운다 (빈 목록 확인, 테스트)
  static void clear() {
    _materials.clear();
    _slots.clear();
  }

  /// 예시 자재 6개 (앱 홈 PRD 3-j 표). [now]는 앱을 켠 시각.
  /// 마지막 2개는 팔렸거나(수량 0) 마감이 지나 홈 목록에 나오지 않는다.
  static List<Map<String, dynamic>> _seeds(DateTime now) => [
    _seed(1, 'MDF 합판 패널', '목재', 'A', 24, 180, price: 264000, origin: 480000),
    _seed(2, '알루미늄 트러스', '금속', null, 12, 120, price: 726000, origin: 1320000),
    _seed(
      3,
      '전시용 냉장고',
      '가전',
      'B',
      2,
      90,
      origin: 900000,
      start: 250000,
      min: 100000,
      drop: 10000,
      startAt: now.subtract(const Duration(hours: 13)),
      deadline: now.add(const Duration(hours: 5)),
    ),
    _seed(
      4,
      'LED 스포트라이트',
      '가전',
      'A',
      12,
      6,
      origin: 300000,
      start: 180000,
      min: 50000,
      drop: 5000,
      startAt: now.subtract(const Duration(hours: 19)),
      deadline: now.add(const Duration(days: 20)),
    ),
    _seed(5, '물류 팔레트', '물류', 'C', 0, 25, price: 30000, origin: 50000),
    _seed(
      6,
      '전시 부스 의자',
      '가구',
      'B',
      10,
      40,
      origin: 80000,
      start: 50000,
      min: 20000,
      drop: 1000,
      startAt: now.subtract(const Duration(days: 2)),
      deadline: now.subtract(const Duration(hours: 1)),
    ),
  ];

  /// 예시 자재 하나 (v1 자재 응답 모양). [start]가 있으면 타임세일, 없으면 정가.
  static Map<String, dynamic> _seed(
    int id,
    String name,
    String category,
    String? grade,
    int quantity,
    double weightKg, {
    int? price,
    int? origin,
    int? start,
    int? min,
    int? drop,
    DateTime? startAt,
    DateTime? deadline,
  }) => {
    'material_id': id,
    'name': name,
    'category': category,
    'condition_grade': grade,
    'sale_type': start == null ? 'FIXED' : 'TIMESALE',
    'quantity': quantity,
    'weight_kg': weightKg.toStringAsFixed(2),
    'origin_price': origin,
    'price': price,
    'current_price': price ?? start, // 타임세일 지금 가격은 홈이 불러올 때 계산
    'photo_url': null,
    'pickup_location': 'KINTEX 제1전시장',
    'seller': {'company_id': 1, 'company_name': '(주)그린전시'},
    'timesale': start == null
        ? null
        : {
            'start_price': start,
            'min_price': min,
            'drop_per_hour': drop,
            'start_at': _time(startAt!),
            'deadline': _time(deadline!),
            'is_ended': false,
          },
  };

  static String _time(DateTime time) => time.toLocal().toIso8601String();

  /// 자재를 더하고 v1 응답 모양을 돌려준다. 번호는 예시 자재 다음부터 (7, 8, …)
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
