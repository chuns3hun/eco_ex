import 'package:flutter/material.dart';

import '../../core/app_format.dart';
import '../../core/app_theme.dart';
import '../../models/order_item.dart';
import '../../models/order_texts.dart';

import 'package:provider/provider.dart';

import '../../features/pickup/pickup_qr_provider.dart';
import '../pickup/pickup_qr_screen.dart';
import '../../features/auth/auth_provider.dart';

/// 주문·예약 완료 화면 (Figma: docs/figma/order_complete.png)
/// - 초록 체크 아이콘 + 완료 안내 문구
/// - 수거증 번호 (QR 코드 번호) 표시
/// - 주문 요약 카드 (자재명, 수량, 금액, 결제수단, 수거장소, 예약일시)
/// - 하단 버튼 2개: [QR 수거증 보기 →], [홈으로]
class OrderCompleteScreen extends StatelessWidget {
  const OrderCompleteScreen({
    super.key,
    required this.qrCode,
    required this.materialName,
    required this.quantity,
    required this.totalPrice,
    required this.paymentMethod,
    required this.pickupLocation,
    required this.pickupTime,
    this.order,
  });

  final String qrCode;
  final String materialName;
  final int quantity;
  final int totalPrice;
  final PaymentMethod paymentMethod;
  final String pickupLocation;
  final DateTime pickupTime;
  final OrderItem? order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final methodLabel = paymentMethod.label;

    return Scaffold(
      appBar: AppBar(
        title: const Text(OrderTexts.orderCompleteTitle),
        automaticallyImplyLeading: false, // 결제 완료 후 뒤로 가기 차단
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      const SizedBox(height: 16),
                      // 상단 완료 체크 아이콘
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: colors.primary.withValues(alpha: 0.12),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.check_circle,
                          size: 56,
                          color: colors.primary,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        OrderTexts.completeHeadline,
                        style: theme.textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        OrderTexts.completeSubHeadline,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 24),

                      // 수거증 번호 영역
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 16,
                        ),
                        decoration: BoxDecoration(
                          color: colors.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(AppTheme.radius),
                          border: Border.all(color: colors.outlineVariant),
                        ),
                        child: Column(
                          children: [
                            Text(
                              OrderTexts.qrCodeLabel,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              qrCode,
                              style: theme.textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: colors.primary,
                                letterSpacing: 1.2,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),

                      // 주문 상세 정보 카드
                      Container(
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
                              OrderTexts.orderDetailTitle,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const Divider(height: 24),
                            _summaryRow(
                              context,
                              OrderTexts.labelMaterialName,
                              materialName,
                            ),
                            _summaryRow(
                              context,
                              OrderTexts.labelQuantity,
                              '$quantity개',
                            ),
                            _summaryRow(
                              context,
                              OrderTexts.labelTotalPrice,
                              AppFormat.won(totalPrice),
                              isHighlight: true,
                            ),
                            _summaryRow(
                              context,
                              OrderTexts.labelPaymentMethod,
                              methodLabel,
                            ),
                            _summaryRow(
                              context,
                              OrderTexts.labelPickupLocation,
                              pickupLocation,
                            ),
                            _summaryRow(
                              context,
                              OrderTexts.labelPickupTime,
                              AppFormat.dateTime(pickupTime),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 하단 버튼 2개
              Column(
                children: [
                  OutlinedButton(
                    key: const Key('order_complete_qr_btn'),
                    onPressed: order == null
                        ? null
                        : () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ChangeNotifierProvider(
                                  create: (_) => PickupQrProvider(
                                    auth: context.read<AuthProvider>(),
                                  )..load(order!.orderId),
                                  child: PickupQrScreen(order: order!),
                                ),
                              ),
                            );
                          },
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                    ),
                    child: const Text(OrderTexts.viewQrBtn),
                  ),
                  const SizedBox(height: 8),
                  FilledButton(
                    key: const Key('order_complete_home_btn'),
                    onPressed: () {
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(50),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                    ),
                    child: const Text(OrderTexts.goHomeBtn),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryRow(
    BuildContext context,
    String label,
    String value, {
    bool isHighlight = false,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isHighlight ? FontWeight.bold : FontWeight.w500,
                color: isHighlight ? colors.primary : colors.onSurface,
              ),
              textAlign: TextAlign.end,
            ),
          ),
        ],
      ),
    );
  }
}
