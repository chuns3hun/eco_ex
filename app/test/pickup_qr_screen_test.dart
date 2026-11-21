import 'package:app/features/order/dummy_order_store.dart';
import 'package:app/models/order_item.dart';
import 'package:app/views/pickup/pickup_qr_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_flutter/qr_flutter.dart';

void main() {
  testWidgets('QR 수거증 화면에 실제 QR 코드와 수거 정보가 표시된다', (
    tester,
  ) async {
    DummyOrderStore.reset();

    final order = OrderItem.fromJson(
      DummyOrderStore.find(
  1,
  DummyOrderStore.sampleBuyer,
),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PickupQrScreen(order: order),
      ),
    );

    expect(find.text('QR 수거증'), findsWidgets);
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text(order.qrCode), findsOneWidget);
    expect(find.byKey(const Key('pickup_qr_back_btn')), findsOneWidget);
  });
}