
import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/order_item.dart';
import 'dummy_order_store.dart';
import 'order_status_service.dart';

/// 주문 상태 화면의 데이터와 로딩·오류 상태를 관리한다.
class OrderStatusProvider extends ChangeNotifier {
  OrderStatusProvider({OrderStatusService? service})
      : _service = service ?? OrderStatusService();

  final OrderStatusService _service;

  OrderItem? _order;
  bool _isLoading = false;
  String? _error;

  OrderItem? get order => _order;

  bool get isLoading => _isLoading;

  String? get error => _error;

  /// 주문 상세 정보를 처음 불러온다.
  Future<void> loadOrder(
    int orderId, {
    required DummyMember member,
  }) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _order = await _service.fetchOrder(
        orderId,
        member: member,
      );
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = '주문 정보를 불러오지 못했습니다.';
    }

    _isLoading = false;
    notifyListeners();
  }

  /// 주문 상세 정보를 다시 불러온다.
  Future<String?> refresh({
    required int orderId,
    required DummyMember member,
  }) async {
    try {
      _order = await _service.fetchOrder(
        orderId,
        member: member,
      );
      _error = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return '주문 정보를 새로고침하지 못했습니다.';
    }
  }
}
