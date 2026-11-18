import '../../core/api_client.dart';
import '../../models/material.dart';
import '../../models/member_type.dart';
import '../../models/order_item.dart';
import '../../models/order_request.dart';
import '../home/home_service.dart';
import '../sell/dummy_material_store.dart';

/// 더미 응답을 만드는 로그인한 회원 (화면이 AuthProvider에서 꺼내 넘긴다)
typedef DummyMember = ({MemberType type, int id, String name});

/// 더미 주문 하나: 서버 응답 JSON + 산 사람 (산 사람은 응답에 나가지 않는다)
class _Order {
  _Order(this.json, this.buyer);

  final Map<String, dynamic> json;
  final DummyMember buyer;
}

/// 더미 주문 목록. 앱이 켜져 있는 동안만 남는다. (API 명세 #11~#15)
/// DummyMaterialStore처럼 서버 응답과 같은 JSON 모양으로 들고 있고,
/// 실패도 서버(ApiClient)와 같은 모양의 ApiException으로 던진다.
/// 처음 쓸 때 개인 계정(김에코)의 예시 주문 4개가 들어간다. 시각은 앱을 켠 날 기준.
class DummyOrderStore {
  DummyOrderStore._();

  /// 예시 주문의 구매자: 로그인 더미 개인 계정 personal@ecoex.com
  static const DummyMember sampleBuyer = (
    type: MemberType.individual,
    id: 1,
    name: '김에코',
  );

  /// 주문 JSON + 구매자. (구매자는 응답에 나가지 않는다)
  static final List<_Order> _orders = _seeds(DateTime.now());

  /// 처음 상태(예시 주문 4개)로. DummyMaterialStore.reset()과 같이 부른다.
  static void reset() {
    _orders
      ..clear()
      ..addAll(_seeds(DateTime.now()));
  }

  /// 주문을 모두 지운다 (테스트)
  static void clear() => _orders.clear();

  // ---------- 예시 주문 ----------

  /// 자재 1~4번의 예약된 14시 슬롯을 쓴 주문 4개.
  /// 1 대기, 2 수거 중 (수거 내일) / 3 수거 완료(후기 전), 4 수거 완료(후기 후) (수거 어제)
  static List<_Order> _seeds(DateTime now) {
    final orders = <_Order>[];
    void add(int materialId, int quantity, OrderStatus status, bool reviewed) {
      final material = DummyMaterialStore.findMaterial(materialId);
      final slot = DummyMaterialStore.slotsOf(materialId)
          .where((s) => s['is_reserved'] == true)
          .firstOrNull;
      if (material == null || slot == null) return; // 예시 자재를 지운 경우
      final pickupTime = DateTime.parse(slot['pickup_time'] as String);
      final json = _orderJson(
        orderId: orders.length + 1,
        material: material,
        slot: slot,
        quantity: quantity,
        unitPrice: _unitPrice(material, now),
        method: PaymentMethod.card,
        // 주문은 수거 하루 전에 한 것으로 둔다
        orderedAt: pickupTime.subtract(const Duration(days: 1)),
      );
      json['order_status'] = status.serverValue;
      json['has_review'] = reviewed;
      orders.add(_Order(json, sampleBuyer));
    }

    add(1, 2, OrderStatus.waiting, false);
    add(2, 1, OrderStatus.pickingUp, false);
    add(3, 1, OrderStatus.completed, false);
    add(4, 2, OrderStatus.completed, true);
    return orders;
  }

  // ---------- 주문 만들기 (#11) ----------

  /// 주문·결제. 슬롯을 예약됨으로 바꾸고 자재 수량을 줄인 뒤 주문 응답을 돌려준다.
  static Map<String, dynamic> create(OrderRequest request, DummyMember buyer) {
    final now = DateTime.now();
    final material = DummyMaterialStore.findMaterial(request.materialId);
    if (material == null) throw _notFound;
    final item = MaterialItem.fromJson(material);

    final timesale = item.timesale;
    if (item.quantity <= 0) throw _bad('판매가 끝난 자재입니다.');
    if (timesale != null && !timesale.deadline.isAfter(now)) {
      throw _bad('마감된 타임세일입니다.');
    }
    if (buyer.type == MemberType.company && buyer.id == item.sellerId) {
      throw _bad('내가 등록한 자재는 주문할 수 없습니다.');
    }

    final slot = DummyMaterialStore.findSlot(request.pickupId);
    if (slot == null || slot['material_id'] != request.materialId) {
      throw _field('pickup_id', '이 자재의 수거 시간이 아닙니다.');
    }
    if (!DateTime.parse(slot['pickup_time'] as String).isAfter(now)) {
      throw _field('pickup_id', '지난 수거 시간입니다.');
    }
    if (slot['is_reserved'] == true) {
      throw _field('pickup_id', '이미 예약된 수거 시간입니다.');
    }
    if (request.quantity < 1) throw _field('quantity', '1개 이상이어야 합니다.');
    if (request.quantity > item.quantity) {
      throw _field('quantity', '남은 수량보다 많이 주문할 수 없습니다.');
    }

    final json = _orderJson(
      orderId: _orders.length + 1,
      material: material,
      slot: slot,
      quantity: request.quantity,
      unitPrice: _unitPrice(material, now),
      method: request.paymentMethod,
      orderedAt: now,
    );
    DummyMaterialStore.reserve(
      pickupId: request.pickupId,
      quantity: request.quantity,
    );
    _orders.add(_Order(json, buyer));
    return Map.of(json);
  }

  // ---------- 조회 (#12, #13) ----------

  /// 내가 산 주문, 최근 주문 순
  static List<Map<String, dynamic>> mine(DummyMember buyer) => [
    for (final order in _orders.reversed)
      if (_isBuyer(order.buyer, buyer)) Map.of(order.json),
  ];

  /// 주문 하나. 주문자 본인이나 그 자재 판매자만 볼 수 있다.
  static Map<String, dynamic> find(int orderId, DummyMember member) {
    final order = _byId(orderId);
    if (!_isBuyer(order.buyer, member) && !_isSeller(order.json, member)) {
      throw _forbidden;
    }
    return Map.of(order.json);
  }

  // ---------- 상태 바꾸기 (#14, #15) ----------

  /// 판매자가 QR을 확인: 대기 → 수거 중
  static Map<String, dynamic> scan(String qrCode, DummyMember seller) {
    final order = _orders.where((o) => o.json['qr_code'] == qrCode).firstOrNull;
    if (order == null) throw _notFound;
    if (!_isSeller(order.json, seller)) throw _forbidden;
    if (order.json['order_status'] != OrderStatus.waiting.serverValue) {
      throw _bad('대기 중인 주문만 수거를 시작할 수 있습니다.');
    }
    order.json['order_status'] = OrderStatus.pickingUp.serverValue;
    return Map.of(order.json);
  }

  /// 구매자가 "현장 수거 완료": 수거 중 → 수거 완료
  static Map<String, dynamic> complete(int orderId, DummyMember buyer) {
    final order = _byId(orderId);
    if (!_isBuyer(order.buyer, buyer)) throw _forbidden;
    if (order.json['order_status'] != OrderStatus.pickingUp.serverValue) {
      throw _bad('수거 중인 주문만 완료할 수 있습니다.');
    }
    order.json['order_status'] = OrderStatus.completed.serverValue;
    return Map.of(order.json);
  }

  /// 후기를 쓰면 has_review를 true로 (후기·판매자 프로필 10번이 부른다)
  static void markReviewed(int orderId) {
    _byId(orderId).json['has_review'] = true;
  }

  // ---------- 작은 도우미 ----------

  static _Order _byId(int orderId) {
    final order = _orders
        .where((o) => o.json['order_id'] == orderId)
        .firstOrNull;
    if (order == null) throw _notFound;
    return order;
  }

  static bool _isBuyer(DummyMember a, DummyMember b) =>
      a.type == b.type && a.id == b.id;

  static bool _isSeller(Map<String, dynamic> order, DummyMember member) =>
      member.type == MemberType.company &&
      (order['seller'] as Map)['company_id'] == member.id;

  /// 1개 가격: 정가는 판매가, 타임세일은 지금 가격 (홈과 같은 식)
  static int _unitPrice(Map<String, dynamic> material, DateTime now) {
    final item = MaterialItem.fromJson(material);
    final timesale = item.timesale;
    return timesale == null
        ? item.price!
        : HomeService.currentPrice(timesale, now);
  }

  /// 서버 주문 응답 모양 (API 명세 1-4). 결제 금액 = 주문 가격 (수수료 없음)
  static Map<String, dynamic> _orderJson({
    required int orderId,
    required Map<String, dynamic> material,
    required Map<String, dynamic> slot,
    required int quantity,
    required int unitPrice,
    required PaymentMethod method,
    required DateTime orderedAt,
  }) {
    final orderPrice = unitPrice * quantity;
    final pickupTime = DateTime.parse(slot['pickup_time'] as String);
    return {
      'order_id': orderId,
      'qr_code': qrCode(pickupTime, orderId),
      'order_status': OrderStatus.waiting.serverValue,
      'ordered_at': orderedAt.toIso8601String(),
      'quantity': quantity,
      'order_price': orderPrice,
      'material': {
        'material_id': material['material_id'],
        'name': material['name'],
        'category': material['category'],
        'sale_type': material['sale_type'],
        'photo_url': material['photo_url'],
        'pickup_location': material['pickup_location'],
      },
      'seller': Map.of(material['seller'] as Map),
      'pickup': {
        'pickup_id': slot['pickup_id'],
        'pickup_time': slot['pickup_time'],
      },
      'payment': {
        'payment_id': orderId,
        'payment_amount': orderPrice,
        'payment_method': method.serverValue,
      },
      'has_review': false,
    };
  }

  /// 수거증 번호: EX-수거날짜(YYMMDD)-주문번호 4자리 (API 명세 8장 5)
  static String qrCode(DateTime pickupTime, int orderId) {
    String two(int n) => n.toString().padLeft(2, '0');
    final day =
        '${two(pickupTime.year % 100)}${two(pickupTime.month)}${two(pickupTime.day)}';
    return 'EX-$day-${orderId.toString().padLeft(4, '0')}';
  }

  // ---------- 서버(ApiClient)와 같은 실패 ----------

  static const ApiException _notFound = ApiException(
    ApiClient.notFoundError,
    statusCode: 404,
  );

  static const ApiException _forbidden = ApiException(
    ApiClient.forbiddenError,
    statusCode: 403,
  );

  /// 400 {"detail": "문구"} → ApiClient는 문구를 그대로 보여 준다
  static ApiException _bad(String message) =>
      ApiException(message, statusCode: 400);

  /// 400 {"칸": ["문구"]} → 칸별 오류
  static ApiException _field(String field, String message) => ApiException(
    ApiClient.badRequestError,
    statusCode: 400,
    fieldErrors: {
      field: [message],
    },
  );
}
