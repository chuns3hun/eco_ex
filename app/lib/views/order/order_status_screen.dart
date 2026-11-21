
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/features/order/order_status_provider.dart';
import 'package:app/models/order_item.dart';
import 'package:app/views/order/order_status_widgets.dart';
import 'package:app/views/review/review_modal.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class OrderStatusScreen extends StatelessWidget {
  const OrderStatusScreen({
    super.key,
    required this.orderId,
  });

  final int orderId;

  @override
  Widget build(BuildContext context) {
    final auth = context.read<AuthProvider>();

    final member = auth.memberType != null && auth.memberId != null
        ? (
            type: auth.memberType!,
            id: auth.memberId!,
            name: auth.name ?? '',
          )
        : null;

    return ChangeNotifierProvider(
      create: (_) {
        final provider = OrderStatusProvider();

        if (member != null) {
          provider.loadOrder(orderId, member: member);
        }

        return provider;
      },
      child: _OrderStatusContent(
        orderId: orderId,
        member: member,
      ),
    );
  }
}

class _OrderStatusContent extends StatelessWidget {
  const _OrderStatusContent({
    required this.orderId,
    required this.member,
  });

  final int orderId;
  final DummyMember? member;

  String _paymentMethod(PaymentMethod method) {
    switch (method) {
      case PaymentMethod.card:
        return '신용/체크카드';
      case PaymentMethod.bankTransfer:
        return '계좌이체';
    }
  }

  Future<void> _refresh(
    BuildContext context,
    OrderStatusProvider provider,
  ) async {
    if (member == null) return;

    final error = await provider.refresh(
      orderId: orderId,
      member: member!,
    );

    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  Future<void> _handleAction(
    BuildContext context,
    OrderStatusProvider provider,
    OrderItem order,
  ) async {
    if (order.orderStatus != OrderStatus.completed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('준비 중입니다.')),
      );
      return;
    }

    if (order.hasReview) return;

    final result = await ReviewModal.show(
      context,
      order: order,
    );

    if (result == true && context.mounted && member != null) {
      await provider.refresh(
        orderId: orderId,
        member: member!,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<OrderStatusProvider>();
    final order = provider.order;

    if (member == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('주문 상태'),
          centerTitle: true,
        ),
        body: const Center(
          child: Text('로그인 후 이용할 수 있습니다.'),
        ),
      );
    }

    if (provider.isLoading && order == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('주문 상태'),
          centerTitle: true,
        ),
        body: const Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    if (provider.error != null && order == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('주문 상태'),
          centerTitle: true,
        ),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(provider.error!),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  provider.loadOrder(
                    orderId,
                    member: member!,
                  );
                },
                child: const Text('다시 시도'),
              ),
            ],
          ),
        ),
      );
    }

    if (order == null) {
      return Scaffold(
        appBar: AppBar(
          title: const Text('주문 상태'),
          centerTitle: true,
        ),
        body: const Center(
          child: Text('주문 정보가 없습니다.'),
        ),
      );
    }

    final status = order.orderStatus.name.toUpperCase();

    return Scaffold(
      appBar: AppBar(
        title: const Text('주문 상태'),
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
              title: '수거 정보',
              icon: Icons.location_on_outlined,
              children: [
                OrderStatusInfoRow(
                  label: '수거 장소',
                  value: order.pickupLocation.toString(),
                ),
                OrderStatusInfoRow(
                  label: '수거 예정 시간',
                  value: order.pickupTime.toString(),
                ),
                OrderStatusInfoRow(
                  label: '판매자',
                  value: order.sellerName,
                ),
              ],
            ),
            const SizedBox(height: 16),

            OrderStatusInfoCard(
              title: '결제 정보',
              icon: Icons.credit_card_outlined,
              children: [
                OrderStatusInfoRow(
                  label: '결제 금액',
                  value: '${order.paymentAmount}원',
                ),
                OrderStatusInfoRow(
                  label: '결제 방법',
                  value: _paymentMethod(order.paymentMethod),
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
            height: 52,
            child: FilledButton(
              onPressed: order.hasReview
                  ? null
                  : () => _handleAction(context, provider, order),
              child: Text(
                order.orderStatus != OrderStatus.completed
                    ? 'QR 수거증 보기'
                    : order.hasReview
                        ? '후기 작성 완료'
                        : '판매자 후기 작성',
              ),
            ),
          ),
        ),
      ),
    );
  }
}
