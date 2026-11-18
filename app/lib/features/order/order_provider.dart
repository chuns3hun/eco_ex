import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/material.dart';
import '../../models/order_item.dart';
import '../../models/order_texts.dart';
import '../auth/auth_provider.dart';
import 'dummy_order_store.dart';
import 'order_service.dart';

/// 주문·결제 화면 상태 관리 Provider (PRD 3장, 4장)
class OrderProvider extends ChangeNotifier {
  OrderProvider({
    OrderService? service,
    this.auth,
    MaterialItem? initialMaterial,
    List<PickupSlot>? initialSlots,
  })  : service = service ?? OrderService(),
        _material = initialMaterial,
        _slots = initialSlots ?? [];

  final OrderService service;
  final AuthProvider? auth;

  MaterialItem? _material;
  List<PickupSlot> _slots = [];
  int _quantity = 1;
  int? _selectedSlotId;
  PaymentMethod _paymentMethod = PaymentMethod.card;

  bool _isLoading = false;
  bool _isPaying = false;
  String? _error;
  String? _payError;
  OrderItem? _createdOrder;

  MaterialItem? get material => _material;
  List<PickupSlot> get slots => _slots;
  int get quantity => _quantity;
  int? get selectedSlotId => _selectedSlotId;
  PaymentMethod get paymentMethod => _paymentMethod;

  bool get isLoading => _isLoading;
  bool get isPaying => _isPaying;
  String? get error => _error;
  String? get payError => _payError;
  OrderItem? get createdOrder => _createdOrder;

  int get unitPrice => _material?.currentPrice ?? _material?.price ?? 0;
  int get totalPrice => unitPrice * _quantity;
  bool get canPay => _material != null && _selectedSlotId != null && !isPaying;

  /// 자재 및 슬롯 초기 로드
  Future<void> load(int materialId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final res = await service.fetchMaterialAndSlots(materialId);
      _material = res.material;
      _slots = res.slots;
      _quantity = 1;
      _selectedSlotId = null;
    } catch (e) {
      _error = e is ApiException ? e.message : ApiClient.connectionError;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 수량 변경
  void setQuantity(int qty) {
    final max = _material?.quantity ?? 1;
    if (qty < 1 || qty > max) {
      _payError = OrderTexts.invalidQuantityError;
      notifyListeners();
      return;
    }
    _quantity = qty;
    _payError = null;
    notifyListeners();
  }

  /// 슬롯 선택
  void selectSlot(int pickupId) {
    _selectedSlotId = pickupId;
    _payError = null;
    notifyListeners();
  }

  /// 결제 수단 변경
  void setPaymentMethod(PaymentMethod method) {
    _paymentMethod = method;
    notifyListeners();
  }

  /// 결제 요청
  Future<OrderItem?> pay({bool isMyMaterial = false}) async {
    final mat = _material;
    if (mat == null) return null;

    if (isMyMaterial) {
      _payError = OrderTexts.myMaterialOrderError;
      notifyListeners();
      return null;
    }

    final slotId = _selectedSlotId;
    if (slotId == null) {
      _payError = OrderTexts.selectSlotError;
      notifyListeners();
      return null;
    }

    _isPaying = true;
    _payError = null;
    notifyListeners();

    try {
      final request = OrderRequest(
        materialId: mat.materialId,
        pickupId: slotId,
        quantity: _quantity,
        paymentMethod: _paymentMethod,
      );

      final a = auth;
      final buyer = (a != null && a.memberType != null && a.memberId != null && a.name != null)
          ? (type: a.memberType!, id: a.memberId!, name: a.name!)
          : DummyOrderStore.sampleBuyer;

      final order = await service.createOrder(request, buyer: buyer);
      _createdOrder = order;
      return order;
    } catch (e) {
      if (e is ApiException) {
        final slotMsg = e.fieldErrors['pickup_id']?.firstOrNull;
        _payError = slotMsg ?? e.message;
      } else {
        _payError = ApiClient.connectionError;
      }
      return null;
    } finally {
      _isPaying = false;
      notifyListeners();
    }
  }
}
