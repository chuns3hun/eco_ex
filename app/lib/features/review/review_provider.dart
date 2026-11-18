import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../models/material.dart';
import '../../models/order_item.dart';
import '../../models/review_item.dart';
import '../../models/seller_profile.dart';
import 'review_service.dart';

/// 후기 및 판매자 프로필 화면의 상태 관리 Provider. (PRD 6장)
/// - 판매자 정보(#18) 및 후기 목록(#19) 불러오기
/// - 당겨서 새로고침
/// - 판매자의 판매 상품 목록(#6) 불러오기
/// - 후기 작성(#16) 및 주문 후기 상태 갱신
class ReviewProvider extends ChangeNotifier {
  ReviewProvider({ReviewService? service})
    : _service = service ?? ReviewService();

  final ReviewService _service;

  SellerProfile? _seller;
  List<ReviewItem> _reviews = const [];
  List<MaterialItem> _materials = const [];

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;

  // ---------- Getters ----------
  SellerProfile? get seller => _seller;
  List<ReviewItem> get reviews => _reviews;
  List<MaterialItem> get materials => _materials;
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;

  /// 판매자 프로필 및 후기 목록을 함께 불러온다. (화면 첫 진입)
  Future<void> loadSellerProfile(int companyId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _service.getSellerProfile(companyId),
        _service.getSellerReviews(companyId),
      ]);
      _seller = results[0] as SellerProfile;
      _reviews = results[1] as List<ReviewItem>;
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = ApiClient.connectionError;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 당겨서 새로고침 (기존 화면 유지하며 백그라운드 갱신)
  Future<String?> refresh(int companyId) async {
    try {
      final results = await Future.wait([
        _service.getSellerProfile(companyId),
        _service.getSellerReviews(companyId),
      ]);
      _seller = results[0] as SellerProfile;
      _reviews = results[1] as List<ReviewItem>;
      _errorMessage = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return ApiClient.connectionError;
    }
  }

  /// 판매자의 판매 중인 자재 목록을 불러온다.
  Future<void> loadSellerMaterials(int companyId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _materials = await _service.getSellerMaterials(companyId);
      _errorMessage = null;
    } on ApiException catch (e) {
      _errorMessage = e.message;
    } catch (_) {
      _errorMessage = ApiClient.connectionError;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 후기 등록 (모달에서 호출)
  /// 성공 시 true, 실패 시 false 반환.
  Future<bool> createReview({
    required int orderId,
    required int rating,
    String content = '',
    required int companyId,
    OrderItem? order,
    String materialName = '알루미늄 트러스 300각',
    String buyerName = '김*코',
  }) async {
    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final request = ReviewCreateRequest(rating: rating, content: content);
      final newReview = await _service.createReview(
        orderId: orderId,
        request: request,
        order: order,
        companyId: companyId,
        materialName: materialName,
        buyerName: buyerName,
      );

      // 등록 성공 시 현재 들고 있는 후기 목록 맨 앞에 추가
      _reviews = [newReview, ..._reviews];

      // 판매자 프로필도 다시 불러와서 평점/후기 수 반영
      final updatedProfile = await _service.getSellerProfile(companyId);
      _seller = updatedProfile;

      _errorMessage = null;
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = ApiClient.connectionError;
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
