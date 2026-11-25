import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../models/order_item.dart';
import '../../models/pickup_qr_texts.dart';

/// QR 수거증의 QR 그래픽 카드. QR 안에는 수거증 번호(qr_code)만 넣는다.
class PickupQrCodeCard extends StatelessWidget {
  const PickupQrCodeCard({super.key, required this.qrCode});

  final String qrCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    // QR은 흰 바탕이어야 잘 읽힌다 (테마 바탕색 = 흰색)
    final background = theme.scaffoldBackgroundColor;

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              PickupQrTexts.screenTitle,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(8),
              ),
              child: QrImageView(
                data: qrCode,
                version: QrVersions.auto,
                size: 216,
                backgroundColor: background,
                errorCorrectionLevel: QrErrorCorrectLevel.M,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              qrCode,
              style: theme.textTheme.titleLarge?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              PickupQrTexts.qrCodeDescription,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 주문 수거 상태 배지
class PickupQrStatusBadge extends StatelessWidget {
  const PickupQrStatusBadge({super.key, required this.status});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final (label, background, foreground) = switch (status) {
      OrderStatus.waiting => (
        OrderStatus.waiting.label,
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      OrderStatus.pickingUp => (
        OrderStatus.pickingUp.label,
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      OrderStatus.completed => (
        OrderStatus.completed.label,
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: theme.textTheme.labelMedium?.copyWith(
          color: foreground,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

/// 주문의 자재 및 수거 예약 정보 카드
class PickupQrDetailCard extends StatelessWidget {
  const PickupQrDetailCard({super.key, required this.order});

  final OrderItem order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            PickupQrTexts.orderInfoTitle,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(height: 24),
          _detailRow(context, PickupQrTexts.materialName, order.materialName),
          _detailRow(context, PickupQrTexts.quantity, '${order.quantity}개'),
          _detailRow(
            context,
            PickupQrTexts.pickupLocation,
            order.pickupLocation,
          ),
          _detailRow(
            context,
            PickupQrTexts.pickupTime,
            AppFormat.dateTime(order.pickupTime),
          ),
          _detailRow(context, PickupQrTexts.sellerName, order.sellerName),
        ],
      ),
    );
  }

  Widget _detailRow(BuildContext context, String label, String value) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 84,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
