import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/order/order_provider.dart';
import '../../features/order/order_service.dart';
import '../../models/material.dart';
import '../../models/order_texts.dart';
import 'order_complete_screen.dart';
import 'order_widgets.dart';

/// 주문·결제 화면 (Figma: docs/figma/order_payment.png)
class OrderPaymentScreen extends StatelessWidget {
  const OrderPaymentScreen({
    super.key,
    required this.materialId,
    this.service,
    this.dummyItem,
    this.dummySlots,
    this.now,
  });

  final int materialId;
  final OrderService? service;
  final MaterialItem? dummyItem;
  final List<PickupSlot>? dummySlots;
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<OrderProvider>(
      create: (ctx) {
        AuthProvider? auth;
        try {
          auth = ctx.read<AuthProvider>();
        } catch (_) {}
        final provider = OrderProvider(
          service: service,
          auth: auth,
          initialMaterial: dummyItem,
          initialSlots: dummySlots,
        );
        if (dummyItem == null) {
          provider.load(materialId);
        }
        return provider;
      },
      child: _OrderPaymentView(
        materialId: materialId,
        now: now,
      ),
    );
  }
}

class _OrderPaymentView extends StatelessWidget {
  const _OrderPaymentView({
    required this.materialId,
    this.now,
  });

  final int materialId;
  final DateTime? now;

  Future<void> _handlePay(BuildContext context, OrderProvider provider) async {
    final auth = context.read<AuthProvider?>();
    final mat = provider.material;
    if (mat == null) return;

    final isMyMaterial = auth != null &&
        auth.isCompany &&
        auth.memberId == mat.sellerId;

    final order = await provider.pay(isMyMaterial: isMyMaterial);
    if (order != null && context.mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => OrderCompleteScreen(
            qrCode: order.qrCode,
            materialName: order.materialName,
            quantity: order.quantity,
            totalPrice: order.orderPrice,
            paymentMethod: order.paymentMethod,
            pickupLocation: order.pickupLocation,
            pickupTime: order.pickupTime,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final provider = context.watch<OrderProvider>();

    if (provider.isLoading) {
      return Scaffold(
        appBar: AppBar(title: const Text(OrderTexts.orderPaymentTitle)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (provider.error != null) {
      return Scaffold(
        appBar: AppBar(title: const Text(OrderTexts.orderPaymentTitle)),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.error!),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => provider.load(materialId),
                child: const Text('다시 시도'),
              ),
            ],
          ),
        ),
      );
    }

    final item = provider.material;
    final slots = provider.slots;

    if (item == null) {
      return Scaffold(
        appBar: AppBar(title: const Text(OrderTexts.orderPaymentTitle)),
        body: const Center(child: Text(OrderTexts.notFoundMaterial)),
      );
    }

    final totalPrice = provider.totalPrice;
    final errorMessage = provider.payError;

    return Scaffold(
      appBar: AppBar(title: const Text(OrderTexts.orderPaymentTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    OrderMaterialSummaryCard(item: item),
                    const SizedBox(height: 16),
                    OrderQuantityStepper(
                      quantity: provider.quantity,
                      maxQuantity: item.quantity,
                      onChanged: provider.setQuantity,
                    ),
                    const SizedBox(height: 20),
                    OrderSlotSelector(
                      slots: slots,
                      selectedSlotId: provider.selectedSlotId,
                      onSelect: provider.selectSlot,
                      now: now,
                    ),
                    const SizedBox(height: 20),
                    PaymentMethodSelector(
                      selectedMethod: provider.paymentMethod,
                      onChanged: provider.setPaymentMethod,
                    ),
                    const SizedBox(height: 24),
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
                  if (errorMessage != null) ...[
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        errorMessage,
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
                    onPressed: provider.isPaying ? null : () => _handlePay(context, provider),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(52),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                    ),
                    child: provider.isPaying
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
