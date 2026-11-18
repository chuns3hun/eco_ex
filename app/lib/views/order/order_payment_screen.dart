import 'package:flutter/material.dart';

/// 주문·결제 화면 스텁 (PRD 08에서 본격 구현 예정)
class OrderPaymentScreen extends StatelessWidget {
  const OrderPaymentScreen({super.key, required this.materialId});

  final int materialId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('주문·결제')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('주문·결제 화면 (자재 ID: $materialId)'),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('뒤로 가기'),
            ),
          ],
        ),
      ),
    );
  }
}
