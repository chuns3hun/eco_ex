import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/order_item.dart';
import '../order/dummy_order_store.dart';

/// QR 수거증 서비스.
///
/// API #13: GET /orders/{order_id/}
/// API #14: POST /orders/scan/
/// API #15: POST /orders/{order_id}/complete/
class PickupQrService {
  PickupQrService({
    ApiClient? client,
    bool? useDummy,
    this.dummyDelay = const Duration(milliseconds: 500),
  }) : _client = client ?? ApiClient(),
       _useDummy = useDummy ?? ApiConfig.useDummy;

  final ApiClient _client;
  final bool _useDummy;
  final Duration dummyDelay;

  /// 더미 모드 요청에 지연을 적용한다.
  Future<void> _waitIfDummy() async {
    if (_useDummy && dummyDelay > Duration.zero) {
      await Future<void>.delayed(dummyDelay);
    }
  }

  /// 주문 상세 조회 (#13 GET /orders/{order_id}/)
  ///
  /// 더미 모드에서는 구매자 또는 판매자 본인만 조회할 수 있다.
  Future<OrderItem> fetchOrder(
    int orderId, {
    required DummyMember member,
  }) async {
    await _waitIfDummy();

    if (_useDummy) {
      final json = DummyOrderStore.find(orderId, member);
      return OrderItem.fromJson(json);
    }

    final json = await _client.get('/orders/$orderId/');
    if (json is! Map) {
      throw const ApiException(ApiClient.formatError);
    }

    return OrderItem.fromJson(json);
  }

  /// 판매자가 QR 코드를 확인하고 수거를 시작한다.
  /// (#14 POST /orders/scan/)
  ///
  /// QR 코드 문자열만 서버에 전달한다.
  Future<OrderItem> scanQr(String qrCode, {required DummyMember seller}) async {
    await _waitIfDummy();

    if (_useDummy) {
      final json = DummyOrderStore.scan(qrCode, seller);
      return OrderItem.fromJson(json);
    }

    final json = await _client.post('/orders/scan/', body: {'qr_code': qrCode});

    if (json is! Map) {
      throw const ApiException(ApiClient.formatError);
    }

    return OrderItem.fromJson(json);
  }

  /// 구매자가 수거 완료를 처리한다.
  /// (#15 POST /orders/{order_id}/complete/)
  ///
  /// 수거 중(PICKING_UP) 상태에서만 완료할 수 있다.
  Future<OrderItem> completePickup(
    int orderId, {
    required DummyMember buyer,
  }) async {
    await _waitIfDummy();

    if (_useDummy) {
      final json = DummyOrderStore.complete(orderId, buyer);
      return OrderItem.fromJson(json);
    }

    final json = await _client.post('/orders/$orderId/complete/');

    if (json is! Map) {
      throw const ApiException(ApiClient.formatError);
    }

    return OrderItem.fromJson(json);
  }
}
