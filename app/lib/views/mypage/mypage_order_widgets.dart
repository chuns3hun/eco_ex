import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../models/mypage_texts.dart';
import '../../models/order_item.dart';

/// 주문 상태 배지 위젯. (대기: 초록 테두리, 진행 중: 초록 채움, 완료: 회색 채움)
class OrderStatusBadge extends StatelessWidget {
  const OrderStatusBadge({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    String text;
    Color bgColor;
    Color textColor;
    Border? border;

    switch (status) {
      case OrderStatus.waiting:
        text = OrderStatus.waiting.label;
        bgColor = Colors.transparent;
        textColor = AppTheme.primary;
        border = Border.all(color: AppTheme.primary);
      case OrderStatus.pickingUp:
        text = OrderStatus.pickingUp.label;
        bgColor = AppTheme.primary;
        textColor = colorScheme.onPrimary;
        border = null;
      case OrderStatus.completed:
        text = OrderStatus.completed.label;
        bgColor = colorScheme.surfaceContainerHighest;
        textColor = colorScheme.onSurfaceVariant;
        border = null;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: border,
      ),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          color: textColor,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// 내 주문 카드 위젯.
class MyOrderCard extends StatelessWidget {
  const MyOrderCard({
    super.key,
    required this.materialName,
    required this.quantity,
    required this.orderPrice,
    required this.orderedAt,
    required this.status,
    this.photoUrl,
    this.onTap,
  });

  final String materialName;
  final int quantity;
  final int orderPrice;
  final DateTime orderedAt;
  final OrderStatus status;
  final String? photoUrl;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainerLowest,
          borderRadius: BorderRadius.circular(AppTheme.radius),
          border: Border.all(color: colorScheme.outlineVariant),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 자재 사진 (로드 실패 시 플레이스홀더)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                width: 64,
                height: 64,
                child: photoUrl != null && photoUrl!.isNotEmpty
                    ? Image.network(
                        photoUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) =>
                            _buildPlaceholder(colorScheme),
                      )
                    : _buildPlaceholder(colorScheme),
              ),
            ),
            const SizedBox(width: 12),
            // 주문 정보
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      OrderStatusBadge(status: status),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          AppFormat.dateTime(orderedAt),
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    materialName,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    MypageTexts.quantityAndPrice(
                      quantity,
                      AppFormat.won(orderPrice),
                    ),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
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

  Widget _buildPlaceholder(ColorScheme colorScheme) {
    return Container(
      color: colorScheme.surfaceContainerHighest,
      alignment: Alignment.center,
      child: Icon(
        Icons.inventory_2_outlined,
        color: colorScheme.onSurfaceVariant,
        size: 28,
      ),
    );
  }
}
