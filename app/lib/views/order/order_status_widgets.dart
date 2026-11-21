import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../models/material.dart';
import '../../models/order_item.dart';
import '../../models/order_status_texts.dart';

/// 주문 상태에 따라 상단에 표시되는 안내 배너
class OrderStatusBanner extends StatelessWidget {
  const OrderStatusBanner({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            OrderStatusTexts.bannerTitle(status),
            style: TextStyle(
              color: colors.onPrimary,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            OrderStatusTexts.bannerDescription(status),
            style: TextStyle(color: colors.onPrimary, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

/// 주문의 진행 단계를 보여 주는 위젯 (대기 → 수거 중 → 수거 완료)
class OrderStatusProgress extends StatelessWidget {
  const OrderStatusProgress({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final currentStep = switch (status) {
      OrderStatus.waiting => 0,
      OrderStatus.pickingUp => 1,
      OrderStatus.completed => 2,
    };
    const labels = OrderStatusTexts.progressLabels;
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: List.generate(labels.length, (index) {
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
                                    ? colors.primary
                                    : colors.outlineVariant,
                              ),
                      ),
                      CircleAvatar(
                        radius: 15,
                        backgroundColor: isCompleted
                            ? colors.primary
                            : colors.surfaceContainerHighest,
                        child: isCompleted
                            ? Icon(
                                Icons.check,
                                color: colors.onPrimary,
                                size: 17,
                              )
                            : Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: colors.onSurfaceVariant,
                                ),
                              ),
                      ),
                      Expanded(
                        child: index == labels.length - 1
                            ? const SizedBox()
                            : Container(
                                height: 2,
                                color: index < currentStep
                                    ? colors.primary
                                    : colors.outlineVariant,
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
                          ? colors.primary
                          : colors.onSurfaceVariant,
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
  const OrderStatusMaterialCard({super.key, required this.order});

  final OrderItem order;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final photoUrl = order.photoUrl;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: photoUrl != null && photoUrl.isNotEmpty
                  ? Image.network(
                      photoUrl,
                      width: 88,
                      height: 88,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _imagePlaceholder(colors),
                    )
                  : _imagePlaceholder(colors),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    children: [
                      _chip(colors, MaterialCategory.chipLabel(order.category)),
                      _chip(
                        colors,
                        order.saleType == SaleType.timesale
                            ? OrderStatusTexts.timesale
                            : OrderStatusTexts.fixed,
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
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    AppFormat.won(order.orderPrice),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colors.primary,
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

  Widget _imagePlaceholder(ColorScheme colors) {
    return Container(
      width: 88,
      height: 88,
      color: colors.surfaceContainerHighest,
      child: Icon(
        Icons.image_outlined,
        color: colors.onSurfaceVariant,
        size: 32,
      ),
    );
  }

  Widget _chip(ColorScheme colors, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: colors.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11)),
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
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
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
    final colors = Theme.of(context).colorScheme;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: colors.primary),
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
