import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/material.dart';
import '../../models/review_item.dart';
import '../../models/seller_profile.dart';
import '../order/dummy_order_store.dart';
import '../sell/dummy_material_store.dart';

/// 후기 및 판매자 프로필 서비스. (API 명세 #16, #18, #19, #6, PRD 5장)
/// - 후기 작성: POST /orders/{id}/review/ (#16)
/// - 판매자 정보: GET /sellers/{id}/ (#18)
/// - 판매자 후기 목록: GET /sellers/{id}/reviews/ (#19)
/// - 판매자의 판매 자재: GET /materials/?seller={id} (#6)
/// - 더미 모드(ApiConfig.useDummy == true)면 자체 더미 저장소를 사용하여 처리한다.
class ReviewService {
  ReviewService({
    ApiClient? client,
    bool? useDummy,
    Duration? dummyDelay,
  }) : _client = client ?? ApiClient(),
       _useDummy = useDummy ?? ApiConfig.useDummy,
       _dummyDelay = dummyDelay ?? const Duration(milliseconds: 500);

  final ApiClient _client;
  final bool _useDummy;
  final Duration _dummyDelay;

  // ---------- 더미 데이터 저장소 ----------

  /// 더미 판매자 2곳 (PRD 3-g)
  static final Map<int, Map<String, dynamic>> _dummySellers = _seedSellers();

  /// 더미 후기 목록 (판매자 번호 -> 후기 리스트, PRD 3-g)
  static final Map<int, List<Map<String, dynamic>>> _dummyReviews =
      _seedReviews();

  static Map<int, Map<String, dynamic>> _seedSellers() => {
    1: {
      'company_id': 1,
      'company_name': '그린스테이지',
      'industry': '공간 · 인테리어 전시',
      'sales_count': 128,
      'rating_average': 4.8,
      'review_count': 2,
      'selling_count': 2,
    },
    2: {
      'company_id': 2,
      'company_name': '(주)에코목재',
      'industry': '전시 목재 철거',
      'sales_count': 5,
      'rating_average': null,
      'review_count': 0,
      'selling_count': 1,
    },
  };

  static Map<int, List<Map<String, dynamic>>> _seedReviews() => {
    1: [
      {
        'review_id': 55,
        'order_id': 142,
        'rating': 5,
        'content': '사진과 상태가 같고 수거 시간도 정확했어요.',
        'created_at': '2026-09-30T16:02:00+09:00',
        'material_name': '알루미늄 트러스 300각',
        'seller': {
          'company_id': 1,
          'company_name': '그린스테이지',
        },
        'buyer_name': '김*지',
      },
      {
        'review_id': 54,
        'order_id': 141,
        'rating': 4,
        'content': '현장 상태 양호했습니다. 다음 전시 때도 이용할게요.',
        'created_at': '2026-09-28T14:30:00+09:00',
        'material_name': '화이트 라운지 체어',
        'seller': {
          'company_id': 1,
          'company_name': '그린스테이지',
        },
        'buyer_name': '(주)공간기획',
      },
    ],
    2: [],
  };

  /// 더미 데이터를 초기 상태로 리셋 (테스트용)
  static void resetDummyData() {
    _dummySellers
      ..clear()
      ..addAll(_seedSellers());
    _dummyReviews
      ..clear()
      ..addAll(_seedReviews());
  }

  // ---------- API 호출 메서드 ----------

  /// 1. 판매자 프로필 조회: GET /api/v1/sellers/{company_id}/ (#18)
  Future<SellerProfile> getSellerProfile(int companyId) async {
    if (_useDummy) {
      await Future<void>.delayed(_dummyDelay);
      final seller = _dummySellers[companyId];
      if (seller == null) {
        throw const ApiException(ApiClient.notFoundError, statusCode: 404);
      }
      return SellerProfile.fromJson(seller);
    }

    final json = await _client.get('/sellers/$companyId/');
    return SellerProfile.fromJson(json);
  }

  /// 2. 판매자가 받은 후기 목록 조회: GET /api/v1/sellers/{company_id}/reviews/ (#19)
  Future<List<ReviewItem>> getSellerReviews(int companyId) async {
    if (_useDummy) {
      await Future<void>.delayed(_dummyDelay);
      if (!_dummySellers.containsKey(companyId)) {
        throw const ApiException(ApiClient.notFoundError, statusCode: 404);
      }
      final list = _dummyReviews[companyId] ?? [];
      return [for (final r in list) ReviewItem.fromJson(r)];
    }

    final json = await _client.get('/sellers/$companyId/reviews/');
    if (json is! List) throw const FormatException('후기 목록 응답이 배열이 아님');
    return [for (final r in json) ReviewItem.fromJson(r)];
  }

  /// 3. 판매자의 판매 중인 자재 목록 조회: GET /api/v1/materials/?seller={company_id} (#6)
  Future<List<MaterialItem>> getSellerMaterials(int companyId) async {
    if (_useDummy) {
      await Future<void>.delayed(_dummyDelay);
      // 더미 자재 저장소에서 해당 판매자의 자재 필터링
      final list = <MaterialItem>[];
      for (final json in DummyMaterialStore.materials) {
        final seller = json['seller'];
        if (seller is Map && seller['company_id'] == companyId) {
          final item = MaterialItem.fromJson(json);
          if (item.quantity > 0) {
            list.add(item);
          }
        }
      }
      return list;
    }

    final json = await _client.get('/materials/?seller=$companyId');
    if (json is! List) throw const FormatException('자재 목록 응답이 배열이 아님');
    return [for (final m in json) MaterialItem.fromJson(m)];
  }

  /// 4. 후기 작성: POST /api/v1/orders/{order_id}/review/ (#16)
  /// 규칙 2: 더미 모드에서는 반드시 DummyOrderStore.markReviewed(orderId)를 호출한다.
  Future<ReviewItem> createReview({
    required int orderId,
    required ReviewCreateRequest request,
    int companyId = 1,
    String materialName = '알루미늄 트러스 300각',
    String buyerName = '김*지',
  }) async {
    final validationError = request.validate();
    if (validationError != null) {
      throw ApiException(
        ApiClient.badRequestError,
        statusCode: 400,
        fieldErrors: {
          if (request.rating < 1 || request.rating > 5)
            'rating': [validationError],
          if (request.content.length > 500) 'content': [validationError],
        },
      );
    }

    if (_useDummy) {
      await Future<void>.delayed(_dummyDelay);

      // 규칙 2 준수: 주문의 후기 작성 상태를 갱신
      DummyOrderStore.markReviewed(orderId);

      final seller = _dummySellers[companyId] ?? _dummySellers[1]!;
      final newReviewJson = {
        'review_id': 100 + (_dummyReviews[companyId]?.length ?? 0) + 1,
        'order_id': orderId,
        'rating': request.rating,
        'content': request.content,
        'created_at': DateTime.now().toIso8601String(),
        'material_name': materialName,
        'seller': {
          'company_id': seller['company_id'],
          'company_name': seller['company_name'],
        },
        'buyer_name': buyerName,
      };

      // 후기 목록 맨 앞에 추가
      final reviews = _dummyReviews.putIfAbsent(companyId, () => []);
      reviews.insert(0, newReviewJson);

      // 판매자 후기 수 및 평점 재계산
      final newCount = (seller['review_count'] as int) + 1;
      seller['review_count'] = newCount;

      final totalRating = reviews.fold<int>(
        0,
        (sum, item) => sum + (item['rating'] as int),
      );
      final avg = double.parse((totalRating / newCount).toStringAsFixed(1));
      seller['rating_average'] = avg;

      return ReviewItem.fromJson(newReviewJson);
    }

    final json = await _client.post(
      '/orders/$orderId/review/',
      body: request.toJson(),
    );
    return ReviewItem.fromJson(json);
  }
}
