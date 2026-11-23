import '../../core/api_client.dart';
import '../../models/material.dart';

/// 더미 응답의 판매자 (로그인한 기업 회원, PRD 10-18)
typedef DummySeller = ({int id, String name});

/// 더미 자재·수거 슬롯 목록. 앱이 켜져 있는 동안만 남는다. (PRD 3-k, 10-13)
/// 홈·상세 화면도 더미로 쓸 수 있게 v1 응답과 같은 JSON 모양으로 둔다.
/// 처음 쓸 때 예시 자재 6개와 수거 슬롯이 들어간다. 시각은 그때(앱을 켠 뒤 처음) 기준이다. (앱 홈 PRD 3-j)
class DummyMaterialStore {
  DummyMaterialStore._();

  static final List<Map<String, dynamic>> _materials = _seeds(DateTime.now());
  static final List<Map<String, dynamic>> _slots = _seedSlots(DateTime.now());

  /// 등록한 자재 (v1 자재 응답 모양)
  static List<Map<String, dynamic>> get materials =>
      List.unmodifiable(_materials);

  /// 등록한 수거 슬롯 (`material_id` 포함)
  static List<Map<String, dynamic>> get slots => List.unmodifiable(_slots);

  /// 처음 상태(예시 자재 6개, 수거 슬롯)로. 시각은 지금 기준
  static void reset() {
    final now = DateTime.now();
    _materials
      ..clear()
      ..addAll(_seeds(now));
    _slots
      ..clear()
      ..addAll(_seedSlots(now));
  }

  /// 자재를 모두 지운다 (빈 목록 확인, 테스트)
  static void clear() {
    _materials.clear();
    _slots.clear();
  }

  /// 예시 자재 6개 (앱 홈 PRD 3-j 표). [now]는 앱을 켠 시각.
  /// 마지막 2개는 팔렸거나(수량 0) 마감이 지나 홈 목록에 나오지 않는다.
  static List<Map<String, dynamic>> _seeds(DateTime now) => [
    _seed(
      1,
      'MDF 합판 패널',
      '목재',
      'A',
      24,
      180,
      _kintex,
      price: 264000,
      origin: 480000,
    ),
    _seed(
      2,
      '알루미늄 트러스',
      '금속',
      null,
      12,
      120,
      _coex,
      price: 726000,
      origin: 1320000,
    ),
    _seed(
      3,
      '전시용 냉장고',
      '가전',
      'B',
      2,
      90,
      _setec,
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
      _kintex,
      origin: 300000,
      start: 180000,
      min: 50000,
      drop: 5000,
      startAt: now.subtract(const Duration(hours: 19)),
      deadline: now.add(const Duration(days: 20)),
    ),
    _seed(5, '물류 팔레트', '물류', 'C', 0, 25, _kintex, price: 30000, origin: 50000),
    _seed(
      6,
      '전시 부스 의자',
      '가구',
      'B',
      10,
      40,
      _coex,
      origin: 80000,
      start: 50000,
      min: 20000,
      drop: 1000,
      startAt: now.subtract(const Duration(days: 2)),
      deadline: now.subtract(const Duration(hours: 1)),
    ),
  ];

  // 예시 수거 장소: 지도에 핀이 여러 개 나오게 나눈다 (수거 지도 PRD)
  static const String _kintex = 'KINTEX 제1전시장 4홀';
  static const String _coex = 'COEX A홀';
  static const String _setec = 'SETEC 제2전시장';

  /// 예시 수거 슬롯: 목록에 보이는 자재 1~4번에 3개씩. 날짜는 앱을 켠 날 기준.
  /// 첫 슬롯(14시)은 예시 주문(DummyOrderStore)이 예약해 둔 것이다 (`is_reserved: true`).
  /// - 자재 1·2번(대기·수거 중 주문): 내일 14·15·16시
  /// - 자재 3·4번(수거 완료 주문): 어제 14시 + 내일 15·16시
  static List<Map<String, dynamic>> _seedSlots(DateTime now) {
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final slots = <Map<String, dynamic>>[];
    void add(int materialId, DateTime day, int hour, bool reserved) {
      slots.add({
        'pickup_id': slots.length + 1,
        'material_id': materialId,
        'pickup_time': _time(day.add(Duration(hours: hour))),
        'is_reserved': reserved,
      });
    }

    for (var materialId = 1; materialId <= 4; materialId++) {
      final reservedDay = materialId <= 2 ? tomorrow : yesterday;
      add(materialId, reservedDay, 14, true);
      add(materialId, tomorrow, 15, false);
      add(materialId, tomorrow, 16, false);
    }
    return slots;
  }

  /// 예시 자재 하나 (v1 자재 응답 모양). [start]가 있으면 타임세일, 없으면 정가.
  static Map<String, dynamic> _seed(
    int id,
    String name,
    String category,
    String? grade,
    int quantity,
    double weightKg,
    String location, {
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
    'pickup_location': location,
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
      'condition_grade': null, // 더미는 등급 분석 전. 실제 서버는 Vision AI가 등록 때 채운다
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

  // ---------- 더미 주문(DummyOrderStore)이 쓰는 함수 ----------

  /// 자재 하나. 없으면 null
  static Map<String, dynamic>? findMaterial(int materialId) =>
      _materials.where((m) => m['material_id'] == materialId).firstOrNull;

  /// 수거 슬롯 하나. 없으면 null
  static Map<String, dynamic>? findSlot(int pickupId) =>
      _slots.where((s) => s['pickup_id'] == pickupId).firstOrNull;

  /// 그 자재의 수거 슬롯 (시간순)
  static List<Map<String, dynamic>> slotsOf(int materialId) =>
      _slots.where((s) => s['material_id'] == materialId).toList();

  /// 주문이 들어오면: 슬롯을 예약됨으로 바꾸고 자재 수량을 줄인다
  static void reserve({required int pickupId, required int quantity}) {
    final slot = findSlot(pickupId)!;
    slot['is_reserved'] = true;
    final material = findMaterial(slot['material_id'] as int)!;
    material['quantity'] = (material['quantity'] as int) - quantity;
  }
}
