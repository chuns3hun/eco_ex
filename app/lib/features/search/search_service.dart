import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/material.dart';
import '../../models/search_texts.dart';
import '../home/home_service.dart';
import '../sell/dummy_material_store.dart';

/// 자재 검색 API 및 더미 데이터 서비스. (PRD §3, §5)
/// - GET /api/v1/materials/?q=...&category=...&sort=deadline
/// - 더미 모드일 때는 [DummyMaterialStore]의 자재를 검색·필터·정렬한다.
class SearchService {
  SearchService({
    ApiClient? client,
    bool? useDummy,
    Duration? dummyDelay,
    DateTime Function()? now,
  }) : _client = client ?? ApiClient(),
       _useDummy = useDummy ?? ApiConfig.useDummy,
       _dummyDelay = dummyDelay ?? const Duration(milliseconds: 500),
       _now = now ?? DateTime.now;

  final ApiClient _client;
  final bool _useDummy;
  final Duration _dummyDelay;
  final DateTime Function() _now;

  /// 자재 검색 요청
  /// - [q]: 검색어 (상품명 검색, 없으면 생략)
  /// - [category]: 카테고리 (전체가 아니면 한글 명칭 그대로 전송)
  /// - [sort]: 'deadline'(마감 임박순) 또는 null(최근 등록 순)
  Future<List<MaterialItem>> search({
    String? q,
    String? category,
    String? sort,
  }) async {
    if (_useDummy) {
      if (_dummyDelay > Duration.zero) {
        await Future<void>.delayed(_dummyDelay);
      }
      return _dummySearch(q: q, category: category, sort: sort, now: _now());
    }

    final path = _buildPath(q: q, category: category, sort: sort);
    final Object? json = await _client.get(path);

    try {
      if (json is! List) throw const FormatException('자재 목록이 아님');
      return [for (final item in json) MaterialItem.fromJson(item)];
    } on FormatException {
      throw const ApiException(ApiClient.formatError);
    }
  }

  /// 요청 주소 조합: 쿼리 파라미터가 있는 경우만 ?k=v 형태로 연결
  static String _buildPath({String? q, String? category, String? sort}) {
    final params = <String, String>{};
    final trimmedQ = q?.trim();
    if (trimmedQ != null && trimmedQ.isNotEmpty) {
      params['q'] = trimmedQ;
    }
    if (category != null &&
        category.isNotEmpty &&
        category != SearchTexts.categoryAll) {
      params['category'] = category;
    }
    if (sort != null && sort.isNotEmpty) {
      params['sort'] = sort;
    }

    if (params.isEmpty) return '/materials/';
    final query = params.entries
        .map(
          (e) =>
              '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}',
        )
        .join('&');
    return '/materials/?$query';
  }

  /// 더미 모드 검색·필터·정렬 로직 (PRD §3-g)
  static List<MaterialItem> _dummySearch({
    String? q,
    String? category,
    String? sort,
    required DateTime now,
  }) {
    final trimmedQ = q?.trim() ?? '';
    final lowerQ = trimmedQ.toLowerCase();
    final hasCategory =
        category != null &&
        category.isNotEmpty &&
        category != SearchTexts.categoryAll;

    final results = <MaterialItem>[];

    for (final raw in DummyMaterialStore.materials) {
      final item = MaterialItem.fromJson(raw);
      final timesale = item.timesale;

      // 1. 판매 중인 자재만: 수량 > 0, 마감 전
      if (item.quantity <= 0) continue;
      if (timesale != null && !timesale.deadline.isAfter(now)) continue;

      // 2. 카테고리 필터
      if (hasCategory && item.category != category) continue;

      // 3. 키워드 필터 (대소문자 구분 없이 상품명 포함 여부)
      if (lowerQ.isNotEmpty && !item.name.toLowerCase().contains(lowerQ)) {
        continue;
      }

      // 4. 타임세일 지금 가격 계산 반영
      if (timesale != null) {
        final current = HomeService.currentPrice(timesale, now);
        final updatedJson = {...raw, 'current_price': current};
        results.add(MaterialItem.fromJson(updatedJson));
      } else {
        results.add(item);
      }
    }

    // 5. 정렬
    if (sort == 'deadline') {
      // 마감 임박순: 타임세일 우선(마감일시 오름차순), 그다음 정가 자재(id 내림차순)
      results.sort((a, b) {
        final aTs = a.timesale;
        final bTs = b.timesale;
        if (aTs != null && bTs != null) {
          return aTs.deadline.compareTo(bTs.deadline);
        }
        if (aTs != null) return -1;
        if (bTs != null) return 1;
        return b.materialId.compareTo(a.materialId);
      });
    } else {
      // 기본: 최근 등록 순 (materialId 내림차순)
      results.sort((a, b) => b.materialId.compareTo(a.materialId));
    }

    return results;
  }
}
