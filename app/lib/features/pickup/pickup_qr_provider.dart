import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/member_type.dart';
import '../../models/order_item.dart';
import '../../models/pickup_qr_texts.dart';
import '../auth/auth_provider.dart';
import '../order/dummy_order_store.dart';
import 'pickup_qr_service.dart';

/// QR 수거증 화면 상태와 이벤트를 관리하는 Provider.
class PickupQrProvider extends ChangeNotifier {
  PickupQrProvider({PickupQrService? service, this.auth})
    : service = service ?? PickupQrService();

  final PickupQrService service;
  final AuthProvider? auth;

  OrderItem? _order;
  bool _isLoading = false;
  bool _isProcessing = false;
  String? _error;
  String? _message;

  OrderItem? get order => _order;
  bool get isLoading => _isLoading;
  bool get isProcessing => _isProcessing;
  String? get error => _error;
  String? get message => _message;

  bool get canComplete =>
      _order?.orderStatus == OrderStatus.pickingUp && !isProcessing;

  /// 로그인한 사용자 정보를 더미 서비스에 전달한다.
  DummyMember? get _member {
    final type = auth?.memberType;
    final id = auth?.memberId;

    if (type == null || id == null) return null;

    return (type: type, id: id, name: auth?.name ?? '');
  }

  /// 주문 상세 조회 (#13).
  Future<void> load(int orderId) async {
    final member = _member;
    if (member == null) {
      _error = PickupQrTexts.loginRequired;
      notifyListeners();
      return;
    }

    _isLoading = true;
    _error = null;
    _message = null;
    notifyListeners();

    try {
      _order = await service.fetchOrder(orderId, member: member);
    } catch (e) {
      _error = _errorMessage(e);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 판매자가 QR 코드를 확인하고 수거를 시작한다 (#14).
  Future<OrderItem?> scanQr(String qrCode) async {
    final member = _member;
    if (member == null) {
      _error = PickupQrTexts.loginRequired;
      notifyListeners();
      return null;
    }

    if (qrCode.trim().isEmpty) {
      _error = PickupQrTexts.emptyQrCode;
      notifyListeners();
      return null;
    }

    if (member.type != MemberType.company) {
      _error = PickupQrTexts.sellerOnly;
      notifyListeners();
      return null;
    }

    _isProcessing = true;
    _error = null;
    _message = null;
    notifyListeners();

    try {
      final result = await service.scanQr(qrCode.trim(), seller: member);
      _order = result;
      _message = PickupQrTexts.pickupStarted;
      return result;
    } catch (e) {
      _error = _errorMessage(e);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// 구매자가 수거 완료를 처리한다 (#15).
  Future<OrderItem?> completePickup() async {
    final currentOrder = _order;
    final member = _member;

    if (currentOrder == null) {
      _error = PickupQrTexts.loadOrderFirst;
      notifyListeners();
      return null;
    }

    if (member == null) {
      _error = PickupQrTexts.loginRequired;
      notifyListeners();
      return null;
    }

    if (member.type != MemberType.individual) {
      _error = PickupQrTexts.buyerOnly;
      notifyListeners();
      return null;
    }

    if (currentOrder.orderStatus != OrderStatus.pickingUp) {
      _error = PickupQrTexts.pickupStartRequired;
      notifyListeners();
      return null;
    }

    _isProcessing = true;
    _error = null;
    _message = null;
    notifyListeners();

    try {
      final result = await service.completePickup(
        currentOrder.orderId,
        buyer: member,
      );
      _order = result;
      _message = PickupQrTexts.pickupCompleted;
      return result;
    } catch (e) {
      _error = _errorMessage(e);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// 이전 오류 및 메시지를 초기화한다.
  void clearFeedback() {
    _error = null;
    _message = null;
    notifyListeners();
  }

  String _errorMessage(Object error) {
    if (error is ApiException) return error.message;
    return ApiClient.connectionError;
  }
}
