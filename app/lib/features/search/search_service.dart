import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/material.dart';
import '../../models/search_texts.dart';
import '../home/home_service.dart';
import '../sell/dummy_material_store.dart';

/// 자재 상세 검색 API 및 더미 데이터 서비스.
/// - GET /api/v1/materials/?q=...&category=...&grade=...&min_price=...&max_price=...&sort=...
/// - 더미 모드 시 [DummyMaterialStore]의 자재 목록을 다중 조건으로 필터링 및 정렬한다.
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

  /// 자재 상세 검색 요청
  Future<List<MaterialItem>> search({
    String? q,
    String? category,
    String? grade,
    int? minPrice,
    int? maxPrice,
    String? sort,
  }) async {
    if (_useDummy) {
      if (_dummyDelay > Duration.zero) {
        await Future<void>.delayed(_dummyDelay);
      }
      return _dummySearch(
        q: q,
        category: category,
        grade: grade,
        minPrice: minPrice,
        maxPrice: maxPrice,
        sort: sort,
        now: _now(),
      );
    }

    final path = _buildPath(
      q: q,
      category: category,
      grade: grade,
      minPrice: minPrice,
      maxPrice: maxPrice,
      sort: sort,
    );

    final Object? json = await _client.get(path);
    try {
      if (json is! List) throw const FormatException('자재 목록이 아님');
      return [for (final item in json) MaterialItem.fromJson(item)];
    } on FormatException {
      throw const ApiException(ApiClient.formatError);
    }
  }

  /// 요청 주소 조합
  static String _buildPath({
    String? q,
    String? category,
    String? grade,
    int? minPrice,
    int? maxPrice,
    String? sort,
  }) {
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
    final normalizedGrade = _normalizeGrade(grade);
    if (normalizedGrade != null) {
      params['grade'] = normalizedGrade;
    }
    if (minPrice != null) {
      params['min_price'] = minPrice.toString();
    }
    if (maxPrice != null) {
      params['max_price'] = maxPrice.toString();
    }
    final sortCode = _normalizeSort(sort);
    if (sortCode != null) {
      params['sort'] = sortCode;
    }

    if (params.isEmpty) return '/materials/';
    final query = params.entries
        .map((e) =>
            '${Uri.encodeQueryComponent(e.key)}=${Uri.encodeQueryComponent(e.value)}')
        .join('&');
    return '/materials/?$query';
  }

  /// 상태 등급 정규화 ('A등급' -> 'A', '전체' -> null)
  static String? _normalizeGrade(String? grade) {
    if (grade == null || grade.isEmpty || grade == SearchTexts.gradeAll) {
      return null;
    }
    return grade.replaceAll('등급', '').trim();
  }

  /// 정렬 옵션 코드 변환
  static String? _normalizeSort(String? sort) {
    if (sort == null || sort.isEmpty || sort == SearchTexts.sortRecent) {
      return null;
    }
    if (sort == SearchTexts.sortDeadline || sort == 'deadline') {
      return 'deadline';
    }
    if (sort == SearchTexts.sortPriceAsc || sort == 'price_asc') {
      return 'price_asc';
    }
    if (sort == SearchTexts.sortPriceDesc || sort == 'price_desc') {
      return 'price_desc';
    }
    return sort;
  }

  /// 더미 모드 다중 조건 필터링 및 정렬
  static List<MaterialItem> _dummySearch({
    String? q,
    String? category,
    String? grade,
    int? minPrice,
    int? maxPrice,
    String? sort,
    required DateTime now,
  }) {
    final trimmedQ = q?.trim() ?? '';
    final hasCategory = category != null &&
        category.isNotEmpty &&
        category != SearchTexts.categoryAll;
    final normalizedGrade = _normalizeGrade(grade);

    final results = <MaterialItem>[];

    for (final raw in DummyMaterialStore.materials) {
      final item = MaterialItem.fromJson(raw);
      final timesale = item.timesale;

      // 1. 판매 중인 자재만: 수량 > 0, 마감 전
      if (item.quantity <= 0) continue;
      if (timesale != null && !timesale.deadline.isAfter(now)) continue;

      // 2. 카테고리 필터
      if (hasCategory && item.category != category) continue;

      // 3. 상태 등급 필터
      if (normalizedGrade != null && item.conditionGrade != normalizedGrade) {
        continue;
      }

      // 4. 키워드 필터 (상품명 포함)
      if (trimmedQ.isNotEmpty && !item.name.contains(trimmedQ)) continue;

      // 5. 타임세일 실시간 가격 계산 및 모델 구성
      final MaterialItem targetItem;
      final int effectivePrice;
      if (timesale != null) {
        final current = HomeService.currentPrice(timesale, now);
        effectivePrice = current;
        targetItem = MaterialItem.fromJson({...raw, 'current_price': current});
      } else {
        effectivePrice = item.price ?? 0;
        targetItem = item;
      }

      // 6. 가격 범위 필터
      if (minPrice != null && effectivePrice < minPrice) continue;
      if (maxPrice != null && effectivePrice > maxPrice) continue;

      results.add(targetItem);
    }

    // 7. 정렬
    final sortCode = _normalizeSort(sort);
    if (sortCode == 'deadline') {
      // 마감 임박순: 타임세일 우선 (deadline 오름차순), 그다음 정가 (id 내림차순)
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
    } else if (sortCode == 'price_asc') {
      // 가격 낮은 순
      results.sort((a, b) {
        final priceA = a.currentPrice ?? a.price ?? 0;
        final priceB = b.currentPrice ?? b.price ?? 0;
        return priceA.compareTo(priceB);
      });
    } else if (sortCode == 'price_desc') {
      // 가격 높은 순
      results.sort((a, b) {
        final priceA = a.currentPrice ?? a.price ?? 0;
        final priceB = b.currentPrice ?? b.price ?? 0;
        return priceB.compareTo(priceA);
      });
    } else {
      // 최근 등록 순 (materialId 내림차순)
      results.sort((a, b) => b.materialId.compareTo(a.materialId));
    }

    return results;
  }
}
