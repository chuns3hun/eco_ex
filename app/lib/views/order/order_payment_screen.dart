import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../features/sell/dummy_material_store.dart';
import '../../models/material.dart';
import '../../models/order_texts.dart';
import 'order_complete_screen.dart';
import 'order_widgets.dart';

/// 주문·결제 화면 (Figma: docs/figma/order_payment.png)
/// - 구매 수량 조절, 수거 시간 슬롯 선택, 결제 수단 선택
/// - 실시간 총 예상 금액 산출 (단가 x 수량)
/// - 결제 완료 시 OrderCompleteScreen 이동
class OrderPaymentScreen extends StatefulWidget {
  const OrderPaymentScreen({
    super.key,
    required this.materialId,
    this.dummyItem,
    this.dummySlots,
    this.now,
  });

  final int materialId;
  final MaterialItem? dummyItem;
  final List<PickupSlot>? dummySlots;
  final DateTime? now;

  @override
  State<OrderPaymentScreen> createState() => _OrderPaymentScreenState();
}

class _OrderPaymentScreenState extends State<OrderPaymentScreen> {
  late MaterialItem? _item;
  late List<PickupSlot> _slots;

  int _quantity = 1;
  int? _selectedSlotId;
  String _paymentMethod = 'CARD';
  String? _errorMessage;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.dummyItem != null) {
      _item = widget.dummyItem;
      _slots = widget.dummySlots ?? [];
    } else {
      final raw = DummyMaterialStore.findMaterial(widget.materialId);
      if (raw != null) {
        _item = MaterialItem.fromJson(raw);
        _slots = PickupSlot.listFromJson(DummyMaterialStore.slotsOf(widget.materialId));
      } else {
        _item = null;
        _slots = [];
      }
    }
  }

  int get _unitPrice => _item?.currentPrice ?? _item?.price ?? 0;

  void _onQuantityChanged(int qty) {
    setState(() {
      _quantity = qty;
      _errorMessage = null;
    });
  }

  void _onSlotSelected(int slotId) {
    setState(() {
      _selectedSlotId = slotId;
      _errorMessage = null;
    });
  }

  void _onPaymentMethodChanged(String method) {
    setState(() {
      _paymentMethod = method;
    });
  }

  void _handlePay() {
    final item = _item;
    if (item == null) return;

    if (_selectedSlotId == null) {
      setState(() {
        _errorMessage = OrderTexts.selectSlotError;
      });
      return;
    }

    final selectedSlot = _slots.firstWhere((s) => s.pickupId == _selectedSlotId);
    final totalPrice = _unitPrice * _quantity;

    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => OrderCompleteScreen(
          qrCode: 'EX-260930-0142',
          materialName: item.name,
          quantity: _quantity,
          totalPrice: totalPrice,
          paymentMethod: _paymentMethod,
          pickupLocation: item.pickupLocation,
          pickupTime: selectedSlot.pickupTime,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final item = _item;

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(OrderTexts.orderPaymentTitle)),
        body: const Center(child: Text(OrderTexts.notFoundMaterial)),
      );
    }

    final totalPrice = _unitPrice * _quantity;

    return Scaffold(
      appBar: AppBar(
        title: const Text(OrderTexts.orderPaymentTitle),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. 자재 요약 카드
                    OrderMaterialSummaryCard(item: item),
                    const SizedBox(height: 16),

                    // 2. 수량 선택
                    OrderQuantityStepper(
                      quantity: _quantity,
                      maxQuantity: item.quantity,
                      onChanged: _onQuantityChanged,
                    ),
                    const SizedBox(height: 20),

                    // 3. 수거 시간 슬롯 선택
                    OrderSlotSelector(
                      slots: _slots,
                      selectedSlotId: _selectedSlotId,
                      onSelect: _onSlotSelected,
                      now: widget.now,
                    ),
                    const SizedBox(height: 20),

                    // 4. 결제 수단 선택
                    PaymentMethodSelector(
                      selectedMethod: _paymentMethod,
                      onChanged: _onPaymentMethodChanged,
                    ),
                    const SizedBox(height: 24),

                    // 5. 금액 요약 영역
                    const Divider(),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          OrderTexts.totalPriceTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          AppFormat.won(totalPrice),
                          style: theme.textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: colors.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                ),
              ),
            ),

            // 하단 결제 바
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(10),
                    blurRadius: 6,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_errorMessage != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _errorMessage!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.error,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                  FilledButton(
                    key: const Key('order_pay_btn'),
                    onPressed: _isLoading ? null : _handlePay,
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(
                            OrderTexts.payButton(AppFormat.won(totalPrice)),
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
