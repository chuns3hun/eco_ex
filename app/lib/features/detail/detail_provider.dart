import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/detail_texts.dart';
import '../../models/material.dart';
import '../../models/seller_profile.dart';
import '../auth/auth_provider.dart';
import 'detail_service.dart';

/// 상품 상세 상태 관리 Provider
class DetailProvider extends ChangeNotifier {
  DetailProvider({
    required DetailService service,
    AuthProvider? auth,
  })  : _service = service,
        _auth = auth;

  final DetailService _service;
  final AuthProvider? _auth;

  MaterialItem? _material;
  List<PickupSlot> _slots = const [];
  SellerProfile? _seller;

  bool _isLoading = false;
  String? _error;

  bool _isSellerLoading = false;
  String? _sellerError;

  MaterialItem? get material => _material;
  List<PickupSlot> get slots => _slots;
  SellerProfile? get seller => _seller;

  bool get isLoading => _isLoading;
  String? get error => _error;

  bool get isSellerLoading => _isSellerLoading;
  String? get sellerError => _sellerError;

  /// 내가 등록한 자재인지 확인 (API 명세 8장 8: 본인 자재 구매 불가)
  bool get isMyMaterial {
    final auth = _auth;
    if (auth == null || !auth.isCompany) return false;
    return auth.memberId == _material?.sellerId;
  }

  /// 구매 버튼 활성화 가능 여부
  bool get canBuy {
    if (_material == null || isMyMaterial) return false;
    if (_material!.quantity <= 0) return false;
    if (_material!.timesale?.isEnded ?? false) return false;
    return true;
  }

  /// 자재 상세 정보(#7) 및 판매자 프로필(#18) 로드
  Future<void> load(int materialId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final data = await _service.getMaterialDetail(materialId);
      _material = data.material;
      _slots = data.pickupSlots;
      _isLoading = false;
      notifyListeners();

      // 자재 정보 로드 후 판매자 프로필 비동기 로드
      await _loadSeller(data.material.sellerId, data.material.sellerName);
    } on ApiException catch (e) {
      _error = e.message;
      _isLoading = false;
      notifyListeners();
    } catch (_) {
      _error = ApiClient.serverError;
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> _loadSeller(int companyId, String defaultName) async {
    _isSellerLoading = true;
    _sellerError = null;
    notifyListeners();

    try {
      _seller = await _service.getSellerProfile(companyId, defaultName: defaultName);
    } catch (_) {
      _sellerError = DetailTexts.sellerError;
    } finally {
      _isSellerLoading = false;
      notifyListeners();
    }
  }
}
