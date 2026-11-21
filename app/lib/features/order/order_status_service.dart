
import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/order_item.dart';
import 'dummy_order_store.dart';

/// 주문 상태 상세 조회 서비스 (API #13 GET /orders/{order_id}/)
class OrderStatusService {
  OrderStatusService({
    ApiClient? client,
    bool? useDummy,
    this.dummyDelay = const Duration(milliseconds: 300),
  }) : _client = client ?? ApiClient(),
       _useDummy = useDummy ?? ApiConfig.useDummy;

  final ApiClient _client;
  final bool _useDummy;
  final Duration dummyDelay;

  /// 주문 번호로 상세 정보를 조회한다.
  ///
  /// 더미 모드에서는 로그인 회원 정보를 이용해 접근 권한을 확인한다.
  /// 실제 서버 모드에서는 ApiClient가 로그인 토큰을 처리한다.
  Future<OrderItem> fetchOrder(
    int orderId, {
    required DummyMember member,
  }) async {
    if (_useDummy) {
      if (dummyDelay > Duration.zero) {
        await Future<void>.delayed(dummyDelay);
      }

      final json = DummyOrderStore.find(orderId, member);
      return OrderItem.fromJson(json);
    }

    final json = await _client.get('/orders/$orderId/');

    if (json is! Map) {
      throw const ApiException(ApiClient.formatError);
    }

    return OrderItem.fromJson(json);
  }
}
