import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/material.dart';
import '../sell/dummy_material_store.dart';

/// 앱 홈 자재 목록: GET /api/v1/materials/ (앱 홈 PRD 5장, archive/v1과 같음)
/// - 서버는 판매 중인 자재만(수량 > 0, 정가이거나 마감 전) 최근 등록 순으로 준다.
/// - 더미 모드면 판매 등록과 같은 더미 자재 목록(DummyMaterialStore)을 서버처럼 처리한다.
/// - 실패하면 [ApiException]을 던진다.
class HomeService {
  HomeService({
    ApiClient? client,
    bool? useDummy,
    Duration? dummyDelay,
    DateTime Function()? now,
  }) : _client = client ?? ApiClient(),
       _useDummy = useDummy ?? ApiConfig.useDummy,
       _dummyDelay = dummyDelay ?? const Duration(seconds: 1),
       _now = now ?? DateTime.now;

  final ApiClient _client;
  final bool _useDummy;

  /// 더미 모드에서 서버를 흉내 내어 기다리는 시간 (테스트에서는 0)
  final Duration _dummyDelay;

  /// 지금 시각 (테스트에서 정할 수 있다)
  final DateTime Function() _now;

  /// 판매 중인 자재 목록
  Future<List<MaterialItem>> fetchMaterials() async {
    final Object? json;
    if (_useDummy) {
      await Future<void>.delayed(_dummyDelay);
      json = _dummyList(_now());
    } else {
      json = await _client.get('/materials/');
    }
    try {
      if (json is! List) throw const FormatException('목록이 아님');
      return [for (final item in json) MaterialItem.fromJson(item)];
    } on FormatException {
      throw const ApiException(ApiClient.formatError);
    }
  }

  /// 더미: v1 서버와 같게 거르고, 지금 가격을 계산하고, 최근 등록 순으로 (PRD 3-j)
  static List<Map<String, dynamic>> _dummyList(DateTime now) {
    final result = <Map<String, dynamic>>[];
    for (final json in DummyMaterialStore.materials) {
      final item = MaterialItem.fromJson(json);
      final timesale = item.timesale;
      // 1) 팔린 자재(수량 0)와 마감된 타임세일은 뺀다
      if (item.quantity <= 0) continue;
      if (timesale != null && !timesale.deadline.isAfter(now)) continue;
      // 2) 타임세일은 지금 가격을 새로 계산해 넣는다
      if (timesale == null) {
        result.add(json);
      } else {
        result.add({...json, 'current_price': currentPrice(timesale, now)});
      }
    }
    // 3) 최근 등록한 자재(번호가 큰 것)가 앞
    result.sort(
      (a, b) => (b['material_id'] as int).compareTo(a['material_id'] as int),
    );
    return result;
  }

  /// 타임세일 지금 가격 (v1 `pricing.py`와 같은 식)
  /// 시작가 − 시간당 하락폭 × 지난 시간(시간 단위, 내림). 최저가 아래로는 내려가지 않는다.
  /// 시작 전이면 시작가, 마감 뒤에는 마감 때 가격에서 멈춘다.
  static int currentPrice(MaterialTimesale timesale, DateTime now) {
    if (!now.isAfter(timesale.startAt)) return timesale.startPrice;
    final end = now.isBefore(timesale.deadline) ? now : timesale.deadline;
    final hours = end.difference(timesale.startAt).inHours;
    final price = timesale.startPrice - timesale.dropPerHour * hours;
    return price < timesale.minPrice ? timesale.minPrice : price;
  }
}
