
import 'package:app/core/app_format.dart';
import 'package:app/models/order_item.dart';
import 'package:flutter/material.dart';

/// 주문 상태에 따라 상단에 표시되는 안내 배너
class OrderStatusBanner extends StatelessWidget {
  const OrderStatusBanner({
    super.key,
    required this.status,
  });

  final String status;

  @override
  Widget build(BuildContext context) {
    final title = switch (status) {
      'WAITING' => '수거 예약 완료',
      'PICKING_UP' => '수거 진행 중',
      'COMPLETED' => '수거 완료',
      _ => '주문 상태 확인 중',
    };

    final description = switch (status) {
      'WAITING' => '지정하신 수거 시간에 현장을 방문해 주세요',
      'PICKING_UP' => '현장에서 자재를 확인하고 수거 중입니다',
      'COMPLETED' => '자재 수거가 성공적으로 완료되었습니다.',
      _ => '주문 상태를 확인하고 있습니다.',
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}

/// 주문의 진행 단계를 보여 주는 위젯
class OrderStatusProgress extends StatelessWidget {
  const OrderStatusProgress({
    super.key,
    required this.status,
  });

  final String status;

  @override
  Widget build(BuildContext context) {
    final currentStep = switch (status) {
      'WAITING' => 0,
      'PICKING_UP' => 1,
      'COMPLETED' => 2,
      _ => 0,
    };

    const labels = ['수거 대기', '수거 진행', '수거 완료'];
    final primary = Theme.of(context).colorScheme.primary;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: List.generate(3, (index) {
            final isCompleted = index <= currentStep;

            return Expanded(
              child: Column(
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: index == 0
                            ? const SizedBox()
                            : Container(
                                height: 2,
                                color: index <= currentStep
                                    ? primary
                                    : Colors.grey.shade300,
                              ),
                      ),
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: isCompleted
                            ? primary
                            : Colors.grey.shade200,
                        child: isCompleted
                            ? const Icon(
                                Icons.check,
                                color: Colors.white,
                                size: 17,
                              )
                            : Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                ),
                              ),
                      ),
                      Expanded(
                        child: index == 2
                            ? const SizedBox()
                            : Container(
                                height: 2,
                                color: index < currentStep
                                    ? primary
                                    : Colors.grey.shade300,
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    labels[index],
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: isCompleted
                          ? FontWeight.bold
                          : FontWeight.normal,
                      color: isCompleted
                          ? primary
                          : Colors.grey.shade500,
                    ),
                  ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}

/// 주문한 자재 정보 카드
class OrderStatusMaterialCard extends StatelessWidget {
  const OrderStatusMaterialCard({
    super.key,
    required this.order,
  });

  final OrderItem order;

  @override
  Widget build(BuildContext context) {
    final saleType = order.saleType.toString().split('.').last;
    final category = order.category.toString().split('.').last;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: order.photoUrl != null && order.photoUrl!.isNotEmpty
                ? Image.network(
                 order.photoUrl!,
                 width: 88,
                height: 88,
                fit: BoxFit.cover,
                 errorBuilder: (_, _, _) => _imagePlaceholder(),
      )
            : _imagePlaceholder(),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      _chip('#$category'),
                      _chip(
                        saleType == 'timesale' ||
                                saleType == 'TIMESALE'
                            ? '타임세일'
                            : '고정가',
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    order.materialName,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    '${order.quantity}개',
                    style: TextStyle(
                      fontSize: 13,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    AppFormat.won(order.orderPrice),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.primary,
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

  Widget _imagePlaceholder() {
    return Container(
      width: 88,
      height: 88,
      color: Colors.grey.shade200,
      child: const Icon(
        Icons.image_outlined,
        color: Colors.grey,
        size: 32,
      ),
    );
  }

  Widget _chip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11),
      ),
    );
  }
}

/// 정보 카드 안에서 사용하는 한 줄 항목
class OrderStatusInfoRow extends StatelessWidget {
  const OrderStatusInfoRow({
    super.key,
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// 공통 정보 카드
class OrderStatusInfoCard extends StatelessWidget {
  const OrderStatusInfoCard({
    super.key,
    required this.title,
    required this.icon,
    required this.children,
  });

  final String title;
  final IconData icon;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade200),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(),
            ...children,
          ],
        ),
      ),
    );
  }
}
