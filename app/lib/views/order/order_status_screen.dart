
import 'package:app/models/order_item.dart';
import 'package:app/views/order/order_status_widgets.dart';
import 'package:flutter/material.dart';

class OrderStatusScreen extends StatelessWidget {
  const OrderStatusScreen({
    super.key,
    required this.order,
  });

  final OrderItem order;

  String get _status {
    return order.orderStatus.toString().split('.').last.toUpperCase();
  }

  String get _paymentMethod {
    final method = order.paymentMethod.toString().split('.').last;

    switch (method.toUpperCase()) {
      case 'CARD':
        return '신용/체크카드';
      case 'BANKTRANSFER':
      case 'BANK_TRANSFER':
        return '계좌이체';
      default:
        return method;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCompleted = _status == 'COMPLETED';
    final hasReview = order.hasReview;

    return Scaffold(
      appBar: AppBar(
        title: const Text('주문 상태'),
        centerTitle: true,
      ),
      body: RefreshIndicator(
        onRefresh: () async {},
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            OrderStatusBanner(status: _status),
            const SizedBox(height: 24),

            OrderStatusProgress(status: _status),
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
                  value: order.sellerName.toString(),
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
                  value: _paymentMethod,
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
              onPressed: () {
                if (!isCompleted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('준비 중입니다.')),
                  );
                } else if (!hasReview) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('후기 작성 기능은 다음 단계에서 연결합니다.'),
                    ),
                  );
                }
              },
              child: Text(
                !isCompleted
                    ? 'QR 수거증 보기'
                    : hasReview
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
