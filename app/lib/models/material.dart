/// 자재 데이터: 카테고리, 판매 방식, 등록 요청, 서버 응답.
/// archive/v1 서버(`backend/core/serializers.py`)와 같은 칸 이름을 쓴다. (판매 등록 PRD 5장)
library;

/// 자재 카테고리 5개 (v1 `material.category`). 회원가입 관심 품목·판매 등록·앱 홈이 같이 쓴다.
class MaterialCategory {
  MaterialCategory._();

  static const List<String> all = ['목재', '금속', '가전', '가구', '물류'];

  /// 칩에 보이는 글자: "#목재" (서버에는 "목재")
  static String chipLabel(String category) => '#$category';
}

/// 판매 방식. 탭 순서도 이 순서다 (왼쪽 전시 소품, PRD 10-3).
enum SaleType {
  timesale('TIMESALE'), // 전시 소품: 타임세일
  fixed('FIXED'); // 전시 자재: 정가

  const SaleType(this.serverValue);

  /// 서버 `sale_type` 값
  final String serverValue;

  /// 서버 값 → SaleType. 모르는 값이면 [FormatException].
  static SaleType fromServer(Object? value) => values.firstWhere(
    (type) => type.serverValue == value,
    orElse: () => throw FormatException('sale_type 값이 이상함: $value'),
  );
}

/// 날짜·시각은 UTC로 보낸다. v1 서버(USE_TZ, Asia/Seoul)가 9시간 어긋나지 않게 (PRD 10-15)
String _utc(DateTime time) => time.toUtc().toIso8601String();

/// 타임세일 조건 (전시 소품만)
class TimesaleTerms {
  const TimesaleTerms({
    required this.startPrice,
    required this.minPrice,
    required this.dropPerHour,
    required this.startAt,
    required this.deadline,
  });

  final int startPrice;
  final int minPrice;
  final int dropPerHour;
  final DateTime startAt; // 등록 버튼을 누른 순간 (PRD 3-d)
  final DateTime deadline;
}

/// 자재 등록 요청 `POST /materials/` (multipart: 글자 칸 + 사진 파일)
class MaterialRequest {
  /// 전시 자재(정가): 판매가를 보내고, 타임세일 칸은 보내지 않는다.
  const MaterialRequest.fixed({
    required this.name,
    required this.category,
    required this.quantity,
    required this.weightKg,
    required this.originPrice,
    required int this.price,
    required this.pickupLocation,
    required this.photoPath,
  }) : timesale = null;

  /// 전시 소품(타임세일): 타임세일 칸을 보내고, `price`는 보내지 않는다.
  const MaterialRequest.timesale({
    required this.name,
    required this.category,
    required this.quantity,
    required this.weightKg,
    required this.originPrice,
    required TimesaleTerms this.timesale,
    required this.pickupLocation,
    required this.photoPath,
  }) : price = null;

  static const String path = '/materials/';

  static const String photoField = 'photo'; // 사진 파일 칸 이름

  final String name;
  final String category;
  final int quantity;
  final double weightKg;
  final int originPrice;
  final int? price;
  final TimesaleTerms? timesale;
  final String pickupLocation;

  final String photoPath; // 폰 안의 사진 경로 (photo_picker가 돌려준 파일)

  SaleType get saleType =>
      timesale == null ? SaleType.fixed : SaleType.timesale;

  /// multipart 글자 칸. 사진은 [photoField]로 따로 붙인다.
  Map<String, String> toFields() {
    final terms = timesale;
    return {
      'name': name,
      'category': category,
      'sale_type': saleType.serverValue,
      'quantity': '$quantity',
      'weight_kg': '$weightKg',
      'origin_price': '$originPrice',
      'pickup_location': pickupLocation,
      if (price != null) 'price': '$price',
      if (terms != null) ...{
        'start_price': '${terms.startPrice}',
        'min_price': '${terms.minPrice}',
        'drop_per_hour': '${terms.dropPerHour}',
        'start_at': _utc(terms.startAt),
        'deadline': _utc(terms.deadline),
      },
    };
  }
}

/// 수거 슬롯 등록 요청 `POST /materials/{id}/pickup-slots/` (JSON)
class PickupSlotRequest {
  const PickupSlotRequest({
    required this.materialId,
    required this.pickupTimes,
  });

  final int materialId;

  /// 각 슬롯의 시작 시각 (예: 14:00~15:00 → 14:00)
  final List<DateTime> pickupTimes;

  String get path => '/materials/$materialId/pickup-slots/';

  Map<String, dynamic> toJson() => {
    'pickup_times': [for (final time in pickupTimes) _utc(time)],
  };
}

/// 자재 응답 (등록·조회 공통 모양). 값이 없거나 모양이 다르면 [FormatException].
/// (Flutter의 Material 위젯과 이름이 겹치지 않게 MaterialItem으로 부른다)
class MaterialItem {
  const MaterialItem({
    required this.materialId,
    required this.name,
    required this.category,
    required this.conditionGrade,
    required this.saleType,
    required this.quantity,
    required this.weightKg,
    required this.originPrice,
    required this.price,
    required this.currentPrice,
    required this.photoUrl,
    required this.pickupLocation,
    required this.sellerId,
    required this.sellerName,
    required this.timesale,
  });

  final int materialId;
  final String name;
  final String category;

  /// 상태 등급 A/B/C. Vision AI 판정 전에는 null (PRD 3-f)
  final String? conditionGrade;
  final SaleType saleType;
  final int quantity;
  final double weightKg;
  final int? originPrice;

  final int? price; // 정가 판매가 (타임세일은 null)
  final int? currentPrice; // 지금 가격 (서버가 계산)
  final String? photoUrl;
  final String pickupLocation;
  final int sellerId;
  final String sellerName;

  final MaterialTimesale? timesale; // 타임세일 조건 (정가는 null)

  /// 취소선 가격. 홈 카드와 상품 상세가 같이 쓴다. 보일 필요가 없으면 null
  /// - 정가: 원가가 판매가보다 클 때 원가 (원가가 없으면 null)
  /// - 타임세일: 시작가가 지금 가격보다 클 때 시작가
  int? get strikePrice {
    final sale = timesale;
    if (sale == null) {
      final origin = originPrice;
      final fixed = price;
      if (origin != null && fixed != null && origin > fixed) return origin;
      return null;
    }
    final current = currentPrice;
    if (current != null && sale.startPrice > current) return sale.startPrice;
    return null;
  }

  factory MaterialItem.fromJson(Object? json) {
    final map = _map(json, '자재');
    final seller = _map(map['seller'], 'seller');
    final timesale = map['timesale'];
    return MaterialItem(
      materialId: _int(map, 'material_id'),
      name: _string(map, 'name'),
      category: _string(map, 'category'),
      conditionGrade: map['condition_grade'] as String?,
      saleType: SaleType.fromServer(map['sale_type']),
      quantity: _int(map, 'quantity'),
      // v1은 DecimalField라 "48.00"처럼 글자로 온다
      weightKg: _number(map, 'weight_kg'),
      originPrice: _intOrNull(map, 'origin_price'),
      price: _intOrNull(map, 'price'),
      currentPrice: _intOrNull(map, 'current_price'),
      photoUrl: map['photo_url'] as String?,
      pickupLocation: _string(map, 'pickup_location'),
      sellerId: _int(seller, 'company_id'),
      sellerName: _string(seller, 'company_name'),
      timesale: timesale == null ? null : MaterialTimesale.fromJson(timesale),
    );
  }
}

/// 자재 응답 안의 타임세일 정보
class MaterialTimesale {
  const MaterialTimesale({
    required this.startPrice,
    required this.minPrice,
    required this.dropPerHour,
    required this.startAt,
    required this.deadline,
    required this.isEnded,
  });

  final int startPrice;
  final int minPrice;
  final int dropPerHour;
  final DateTime startAt;
  final DateTime deadline;
  final bool isEnded;

  factory MaterialTimesale.fromJson(Object? json) {
    final map = _map(json, 'timesale');
    return MaterialTimesale(
      startPrice: _int(map, 'start_price'),
      minPrice: _int(map, 'min_price'),
      dropPerHour: _int(map, 'drop_per_hour'),
      startAt: _time(map, 'start_at'),
      deadline: _time(map, 'deadline'),
      isEnded: map['is_ended'] == true,
    );
  }
}

/// 수거 슬롯 응답
class PickupSlot {
  const PickupSlot({
    required this.pickupId,
    required this.pickupTime,
    required this.isReserved,
  });

  final int pickupId;

  final DateTime pickupTime; // 폰 시각으로 바꾼 슬롯 시작 시각
  final bool isReserved;

  factory PickupSlot.fromJson(Object? json) {
    final map = _map(json, '수거 슬롯');
    return PickupSlot(
      pickupId: _int(map, 'pickup_id'),
      pickupTime: _time(map, 'pickup_time'),
      isReserved: map['is_reserved'] == true,
    );
  }

  /// 응답 목록 → 시간순 PickupSlot 목록
  static List<PickupSlot> listFromJson(Object? json) {
    if (json is! List) throw const FormatException('수거 슬롯 응답이 목록이 아님');
    return [for (final item in json) PickupSlot.fromJson(item)]
      ..sort((a, b) => a.pickupTime.compareTo(b.pickupTime));
  }
}

// ---------- JSON 읽기 ----------

Map<dynamic, dynamic> _map(Object? json, String name) {
  if (json is Map) return json;
  throw FormatException('$name 응답이 JSON 객체가 아님');
}

int _int(Map<dynamic, dynamic> map, String key) {
  final value = map[key];
  if (value is int) return value;
  throw FormatException('$key가 없음');
}

int? _intOrNull(Map<dynamic, dynamic> map, String key) =>
    map[key] == null ? null : _int(map, key);

double _number(Map<dynamic, dynamic> map, String key) {
  final value = map[key];
  final number = value is num ? value.toDouble() : double.tryParse('$value');
  if (number != null) return number;
  throw FormatException('$key가 숫자가 아님');
}

String _string(Map<dynamic, dynamic> map, String key) {
  final value = map[key];
  if (value is String && value.isNotEmpty) return value;
  throw FormatException('$key가 없음');
}

/// "2026-09-30T14:00:00+09:00" → 폰 시각
DateTime _time(Map<dynamic, dynamic> map, String key) {
  final value = map[key];
  final time = value is String ? DateTime.tryParse(value) : null;
  if (time != null) return time.toLocal();
  throw FormatException('$key가 날짜가 아님');
}
