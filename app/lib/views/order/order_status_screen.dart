import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../common/simple_page.dart';
import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/order/dummy_order_store.dart';
import '../../features/order/order_status_provider.dart';
import '../../features/order/order_status_service.dart';
import '../../models/common_texts.dart';
import '../../models/order_item.dart';
import '../../models/order_status_texts.dart';
import '../../models/order_texts.dart';
import '../pickup/pickup_qr_screen.dart';
import '../review/review_modal.dart';
import 'order_status_widgets.dart';

/// 주문 상태 화면. 주문 번호로 #13 주문 상세를 불러와 보여 준다.
class OrderStatusScreen extends StatelessWidget {
  const OrderStatusScreen({super.key, required this.orderId, this.service});

  final int orderId;

  /// 테스트에서 넣는 서비스 (없으면 기본 서비스)
  final OrderStatusService? service;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();

    final member = auth.memberType != null && auth.memberId != null
        ? (type: auth.memberType!, id: auth.memberId!, name: auth.name ?? '')
        : null;

    return ChangeNotifierProvider(
      create: (_) {
        final provider = OrderStatusProvider(service: service);

        if (member != null) {
          provider.loadOrder(orderId, member: member);
        }

        return provider;
      },
      child: _OrderStatusContent(orderId: orderId, member: member),
    );
  }
}

class _OrderStatusContent extends StatelessWidget {
  const _OrderStatusContent({required this.orderId, required this.member});

  final int orderId;
  final DummyMember? member;

  Future<void> _refresh(
    BuildContext context,
    OrderStatusProvider provider,
  ) async {
    if (member == null) return;

    final error = await provider.refresh(orderId: orderId, member: member!);

    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  Future<void> _handleAction(
    BuildContext context,
    OrderStatusProvider provider,
    OrderItem order,
  ) async {
    // 대기·수거 중: QR 수거증 화면으로 간다
    if (order.orderStatus != OrderStatus.completed) {
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => PickupQrScreen(orderId: order.orderId),
        ),
      );
      return;
    }

    if (order.hasReview) return;

    final result = await ReviewModal.show(context, order: order);

    if (result == true && context.mounted && member != null) {
      await provider.refresh(orderId: orderId, member: member!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderStatusProvider>();
    final order = provider.order;

    if (member == null) {
      return SimplePage(
        title: OrderStatusTexts.title,
        centerTitle: true,
        child: const Text(OrderStatusTexts.loginRequired),
      );
    }

    if (provider.isLoading && order == null) {
      return SimplePage(
        title: OrderStatusTexts.title,
        centerTitle: true,
        child: const CircularProgressIndicator(),
      );
    }

    if (provider.error != null && order == null) {
      return SimplePage(
        title: OrderStatusTexts.title,
        centerTitle: true,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(provider.error!),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => provider.loadOrder(orderId, member: member!),
              child: const Text(CommonTexts.retry),
            ),
          ],
        ),
      );
    }

    if (order == null) {
      return SimplePage(
        title: OrderStatusTexts.title,
        centerTitle: true,
        child: const Text(OrderStatusTexts.empty),
      );
    }

    final status = order.orderStatus;

    return Scaffold(
      appBar: AppBar(
        title: const Text(OrderStatusTexts.title),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: () => _refresh(context, provider),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          children: [
            OrderStatusBanner(status: status),
            const SizedBox(height: 24),

            OrderStatusProgress(status: status),
            const SizedBox(height: 24),

            OrderStatusMaterialCard(order: order),
            const SizedBox(height: 16),

            OrderStatusInfoCard(
              title: OrderStatusTexts.pickupTitle,
              icon: Icons.location_on_outlined,
              children: [
                OrderStatusInfoRow(
                  label: OrderStatusTexts.pickupLocation,
                  value: order.pickupLocation,
                ),
                OrderStatusInfoRow(
                  label: OrderStatusTexts.pickupTime,
                  value: AppFormat.dateTime(order.pickupTime),
                ),
                OrderStatusInfoRow(
                  label: OrderStatusTexts.seller,
                  value: order.sellerName,
                ),
              ],
            ),
            const SizedBox(height: 16),

            OrderStatusInfoCard(
              title: OrderStatusTexts.paymentTitle,
              icon: Icons.credit_card_outlined,
              children: [
                OrderStatusInfoRow(
                  label: OrderStatusTexts.paymentAmount,
                  value: AppFormat.won(order.paymentAmount),
                ),
                OrderStatusInfoRow(
                  label: OrderStatusTexts.paymentMethodLabel,
                  value: order.paymentMethod.label,
                ),
              ],
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: AppTheme.buttonHeight,
            child: FilledButton(
              onPressed: order.hasReview
                  ? null
                  : () => _handleAction(context, provider, order),
              child: Text(
                OrderStatusTexts.actionLabel(status, order.hasReview),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
