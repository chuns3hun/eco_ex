
import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../models/order_item.dart';

/// QR 수거증의 QR 그래픽 카드
class PickupQrCodeCard extends StatelessWidget {
  const PickupQrCodeCard({
    super.key,
    required this.qrCode,
  });

  final String qrCode;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      elevation: 0,
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radius),
        side: BorderSide(color: colors.outlineVariant),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(
              'QR 수거증',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: QrImageView(
  data: qrCode,
  version: QrVersions.auto,
  size: 216,
  backgroundColor: Colors.white,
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
              '수거 시 판매자에게 이 QR 번호를 보여 주세요.',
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

/// QR 모양의 시각적 매트릭스.
/// 실제 스캔용 인코딩이 아닌 PRD의 화면 표시용 모의 그래픽이다.

/// 주문 수거 상태 배지
class PickupQrStatusBadge extends StatelessWidget {
  const PickupQrStatusBadge({
    super.key,
    required this.status,
  });

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final (label, background, foreground) = switch (status) {
      OrderStatus.waiting => (
        '수거 대기',
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      OrderStatus.pickingUp => (
        '수거 진행 중',
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      OrderStatus.completed => (
        '수거 완료',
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
  const PickupQrDetailCard({
    super.key,
    required this.order,
  });

  final OrderItem order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(AppTheme.radius),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '예약 상세 정보',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const Divider(height: 24),
          _detailRow(context, '자재명', order.materialName),
          _detailRow(context, '수량', '${order.quantity}개'),
          _detailRow(context, '수거 장소', order.pickupLocation),
          _detailRow(
            context,
            '예약 일시',
            AppFormat.dateTime(order.pickupTime),
          ),
          _detailRow(context, '판매 기업', order.sellerName),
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
