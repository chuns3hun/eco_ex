import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/pickup/pickup_qr_provider.dart';
import '../../features/pickup/pickup_qr_service.dart';
import '../../models/member_type.dart';
import '../../models/order_item.dart';
import '../../models/pickup_qr_texts.dart';
import 'pickup_qr_widgets.dart';

/// 구매자 QR 수거증 화면. 주문 번호로 #13 주문 상세를 불러와 QR을 보여 준다.
/// 수거 중일 때 "현장 수거 완료"(#15)를 누를 수 있다.
class PickupQrScreen extends StatelessWidget {
  const PickupQrScreen({super.key, required this.orderId, this.service});

  final int orderId;

  /// 테스트에서 넣는 서비스 (없으면 기본 서비스)
  final PickupQrService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) =>
          PickupQrProvider(service: service, auth: context.read<AuthProvider>())
            ..load(orderId),
      child: _PickupQrView(orderId: orderId),
    );
  }
}

class _PickupQrView extends StatelessWidget {
  const _PickupQrView({required this.orderId});

  final int orderId;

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
            child: const Text(PickupQrTexts.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(PickupQrTexts.close),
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
              : provider.error ?? PickupQrTexts.pickupStartRequired,
        ),
      ),
    );
  }

  /// 앱바만 있는 안내 화면 (로딩·오류·로그인 안 됨)
  Widget _simplePage(Widget body) {
    return Scaffold(
      appBar: AppBar(title: const Text(PickupQrTexts.screenTitle)),
      body: Center(child: body),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final provider = context.watch<PickupQrProvider>();
    final order = provider.order;

    if (provider.isLoading && order == null) {
      return _simplePage(const CircularProgressIndicator());
    }

    if (order == null) {
      // 로그인 안 됨이면 다시 시도 버튼 없이 안내만
      final loggedIn = provider.auth?.memberType != null;
      return _simplePage(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(provider.error ?? PickupQrTexts.loadOrderFirst),
            if (loggedIn) ...[
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => provider.load(orderId),
                child: const Text(PickupQrTexts.retry),
              ),
            ],
          ],
        ),
      );
    }

    final isBuyer = provider.auth?.memberType == MemberType.individual;

    return Scaffold(
      appBar: AppBar(title: const Text(PickupQrTexts.screenTitle)),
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
                      PickupQrTexts.headline,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      PickupQrTexts.subHeadline,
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
                              PickupQrTexts.pickupGuide,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: colors.onSecondaryContainer,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (provider.isProcessing) ...[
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
                color: theme.scaffoldBackgroundColor,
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
                  // 구매자만, 수거 완료 전까지 보인다. 수거 중일 때만 눌린다.
                  if (isBuyer &&
                      order.orderStatus != OrderStatus.completed) ...[
                    SizedBox(
                      width: double.infinity,
                      height: AppTheme.buttonHeight,
                      child: FilledButton(
                        key: const Key('pickup_qr_complete_btn'),
                        onPressed: provider.canComplete
                            ? () => _completePickup(context, provider)
                            : null,
                        child: const Text(PickupQrTexts.completePickup),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  SizedBox(
                    width: double.infinity,
                    height: AppTheme.buttonHeight,
                    child: OutlinedButton(
                      key: const Key('pickup_qr_back_btn'),
                      onPressed: () => Navigator.of(context).maybePop(),
                      child: const Text(PickupQrTexts.close),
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
