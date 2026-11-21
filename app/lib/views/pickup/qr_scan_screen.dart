import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/auth/auth_provider.dart';
import '../../features/pickup/pickup_qr_provider.dart';
import '../../features/pickup/pickup_qr_service.dart';
import '../../models/pickup_qr_texts.dart';

/// 판매자가 구매자의 QR 수거증 번호를 입력해 수거를 시작하는 화면.
/// 확인을 누르면 #14(POST /orders/scan/)를 불러 대기 → 수거 중으로 바꾼다.
class QrScanScreen extends StatelessWidget {
  const QrScanScreen({super.key, this.service});

  /// 테스트에서 넣는 서비스 (없으면 기본 서비스)
  final PickupQrService? service;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PickupQrProvider(
        service: service,
        auth: context.read<AuthProvider>(),
      ),
      child: const _QrScanView(),
    );
  }
}

class _QrScanView extends StatefulWidget {
  const _QrScanView();

  @override
  State<_QrScanView> createState() => _QrScanViewState();
}

class _QrScanViewState extends State<_QrScanView> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    final provider = context.read<PickupQrProvider>();
    final result = await provider.scanQr(_controller.text);
    if (result != null && mounted) _controller.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final provider = context.watch<PickupQrProvider>();

    // 성공 문구(초록) 또는 서버·더미가 보낸 실패 문구(빨강)
    final message = provider.error ?? provider.message;
    final isError = provider.error != null;

    return Scaffold(
      appBar: AppBar(title: const Text(PickupQrTexts.scanScreenTitle)),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    Icon(
                      Icons.qr_code_scanner,
                      size: 76,
                      color: colors.primary,
                    ),
                    const SizedBox(height: 20),
                    Text(
                      PickupQrTexts.scanHeadline,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      PickupQrTexts.scanGuide,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      PickupQrTexts.qrInputLabel,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('pickup_qr_code_input'),
                      controller: _controller,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        hintText: PickupQrTexts.qrInputHint,
                        prefixIcon: Icon(Icons.qr_code),
                      ),
                    ),
                    if (message != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        message,
                        key: const Key('pickup_qr_scan_message'),
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: isError ? colors.error : colors.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(AppTheme.radius),
                      ),
                      child: Text(
                        PickupQrTexts.scanNotice,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSecondaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(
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
              child: SizedBox(
                width: double.infinity,
                height: AppTheme.buttonHeight,
                child: FilledButton(
                  key: const Key('pickup_qr_confirm_btn'),
                  onPressed: provider.isProcessing ? null : _confirm,
                  child: provider.isProcessing
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2.5),
                        )
                      : const Text(PickupQrTexts.confirmPickup),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
