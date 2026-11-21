
import 'package:flutter/material.dart';

import '../../core/app_theme.dart';

/// 판매자가 QR 번호를 입력해 수거를 확인하는 화면의 레이아웃
class QrScanScreen extends StatefulWidget {
  const QrScanScreen({
    super.key,
    this.currentQrCode,
    this.onConfirm,
  });

  final String? currentQrCode;
  final ValueChanged<String>? onConfirm;

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.currentQrCode ?? '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _fillCurrentCode() {
    final code = widget.currentQrCode;
    if (code == null || code.isEmpty) return;

    setState(() {
      _controller.text = code;
    });
  }

  void _confirm() {
    final code = _controller.text.trim();
    if (code.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('QR 번호를 입력해 주세요.')),
      );
      return;
    }

    widget.onConfirm?.call(code);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('판매자 QR 확인'),
      ),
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
                      '수거 QR 번호 확인',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '구매자가 보여 주는 QR 수거증 번호를 입력해 주세요.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      'QR 번호',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      key: const Key('pickup_qr_code_input'),
                      controller: _controller,
                      textCapitalization: TextCapitalization.characters,
                      decoration: InputDecoration(
                        hintText: '예: EX-260930-0142',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radius,
                          ),
                        ),
                        prefixIcon: const Icon(Icons.qr_code),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      key: const Key('pickup_qr_fill_btn'),
                      onPressed: widget.currentQrCode == null
                          ? null
                          : _fillCurrentCode,
                      icon: const Icon(Icons.content_paste),
                      label: const Text('현재 주문 QR 번호 채우기'),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                            AppTheme.radius,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.secondaryContainer,
                        borderRadius: BorderRadius.circular(
                          AppTheme.radius,
                        ),
                      ),
                      child: Text(
                        'QR 번호를 확인하면 해당 주문의 수거가 시작됩니다. '
                        '잘못된 주문 번호가 아닌지 확인해 주세요.',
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
                key: const Key('pickup_qr_confirm_btn'),
                onPressed: _confirm,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(52),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppTheme.radius),
                  ),
                ),
                child: const Text('수거 확인'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
