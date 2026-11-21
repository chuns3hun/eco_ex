import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/pickup/pickup_qr_provider.dart';
import '../../models/member_type.dart';
import '../../models/order_item.dart';
import '../../models/pickup_qr_texts.dart';
import 'pickup_qr_widgets.dart';
import 'qr_scan_screen.dart';

/// 구매자 QR 수거증 화면.
/// 기존 order 전달 방식을 유지하면서 Provider 상태를 반영한다.
class PickupQrScreen extends StatelessWidget {
  const PickupQrScreen({super.key, required this.order, this.onBack});

  final OrderItem order;
  final VoidCallback? onBack;

  Future<void> _openSellerScan(
    BuildContext context,
    PickupQrProvider provider,
  ) async {
    if (provider.auth?.memberType != MemberType.company) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('판매자 계정에서만 QR을 확인할 수 있습니다.')),
      );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (scanContext) => QrScanScreen(
          currentQrCode: provider.order?.qrCode ?? order.qrCode,
          onConfirm: (code) async {
            final result = await provider.scanQr(code);

            if (!scanContext.mounted) return;

            if (result != null) {
              Navigator.of(scanContext).pop();
            } else {
              ScaffoldMessenger.of(scanContext).showSnackBar(
                SnackBar(content: Text(provider.error ?? 'QR 확인에 실패했습니다.')),
              );
            }
          },
        ),
      ),
    );
  }

  Future<void> _completePickup(
    BuildContext context,
    PickupQrProvider provider,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text(PickupQrTexts.completePickup),
        content: const Text(PickupQrTexts.confirmComplete),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('확인'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final result = await provider.completePickup();

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          result != null
              ? PickupQrTexts.pickupCompleted
              : provider.error ?? '수거 완료 처리에 실패했습니다.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    // Provider가 없는 기존 호출 화면에서도 레이아웃을 표시한다.
    final provider = context.watch<PickupQrProvider?>();
    final currentOrder = provider?.order ?? order;

    final isBuyer = provider?.auth?.memberType == MemberType.individual;
    final canComplete =
        isBuyer &&
        provider?.canComplete == true &&
        currentOrder.orderStatus == OrderStatus.pickingUp;

    return Scaffold(
      appBar: AppBar(
        title: const Text(PickupQrTexts.screenTitle),
        actions: [
          if (provider != null)
            TextButton(
              key: const Key('pickup_qr_seller_scan_btn'),
              onPressed: provider.isProcessing
                  ? null
                  : () => _openSellerScan(context, provider),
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
                      child: PickupQrStatusBadge(
                        status: currentOrder.orderStatus,
                      ),
                    ),
                    const SizedBox(height: 20),
                    PickupQrCodeCard(qrCode: currentOrder.qrCode),
                    const SizedBox(height: 20),
                    PickupQrDetailCard(order: currentOrder),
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
                              PickupQrTexts.pickupGuide,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (provider?.isProcessing == true) ...[
                      const SizedBox(height: 16),
                      const Center(child: CircularProgressIndicator()),
                    ],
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isBuyer &&
                      currentOrder.orderStatus != OrderStatus.completed) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        key: const Key('pickup_qr_complete_btn'),
                        onPressed: canComplete && provider != null
                            ? () => _completePickup(context, provider)
                            : null,
                        child: const Text(PickupQrTexts.completePickup),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      key: const Key('pickup_qr_back_btn'),
                      onPressed:
                          onBack ?? () => Navigator.of(context).maybePop(),
                      child: const Text('확인'),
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
