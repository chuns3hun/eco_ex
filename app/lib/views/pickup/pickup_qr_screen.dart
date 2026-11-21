
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/order_item.dart';
import 'pickup_qr_widgets.dart';

/// 구매자 QR 수거증 화면의 레이아웃
class PickupQrScreen extends StatelessWidget {
  const PickupQrScreen({
    super.key,
    required this.order,
    this.onBack,
  });

  final OrderItem order;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('QR 수거증'),
        actions: [
          TextButton(
            key: const Key('pickup_qr_seller_scan_btn'),
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('판매자 QR 확인 화면은 다음 단계에서 연결합니다.'),
                ),
              );
            },
            child: const Text('판매자 확인'),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 8),
                    Icon(
                      Icons.confirmation_number_outlined,
                      size: 42,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '수거증을 준비했어요',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '수거 장소에서 판매자에게 QR 수거증을 보여 주세요.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Center(
                      child: PickupQrStatusBadge(status: order.orderStatus),
                    ),
                    const SizedBox(height: 20),
                    PickupQrCodeCard(qrCode: order.qrCode),
                    const SizedBox(height: 20),
                    PickupQrDetailCard(order: order),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline,
                            color: colors.onSecondaryContainer,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'QR 수거증은 예약한 본인만 사용할 수 있습니다. '
                              '판매자가 확인하기 전까지 화면을 유지해 주세요.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colors.surface,
                boxShadow: [
                  BoxShadow(
                    color: colors.shadow.withAlpha(10),
                    blurRadius: 6,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: FilledButton(
                key: const Key('pickup_qr_back_btn'),
                onPressed: onBack ?? () => Navigator.of(context).maybePop(),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                ),
                child: const Text('확인'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
