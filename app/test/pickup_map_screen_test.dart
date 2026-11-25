import 'dart:async';

import 'package:app/core/api_client.dart';
import 'package:app/core/app_theme.dart';
import 'package:app/features/map/pickup_map_service.dart';
import 'package:app/models/common_texts.dart';
import 'package:app/models/material.dart';
import 'package:app/models/pickup_map_texts.dart';
import 'package:app/views/detail/material_detail_screen.dart';
import 'package:app/views/home/home_widgets.dart';
import 'package:app/views/map/pickup_map_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 정해 둔 자재를 돌려주는 가짜 서비스 (실패·대기도 흉내 낸다)
class _FakeMapService extends PickupMapService {
  _FakeMapService({this.items = const [], this.fail = false, this.wait});

  final List<MaterialItem> items;
  final bool fail;
  final Completer<void>? wait;

  @override
  Future<List<MaterialItem>> fetchMaterials() async {
    if (wait != null) await wait!.future;
    if (fail) throw const ApiException('서버 오류');
    return items;
  }
}

MaterialItem _item(int id, String name, String category, String location) =>
    MaterialItem(
      materialId: id,
      name: name,
      category: category,
      conditionGrade: 'A',
      saleType: SaleType.fixed,
      quantity: 3,
      weightKg: 10,
      originPrice: 20000,
      price: 10000,
      currentPrice: 10000,
      photoUrl: null,
      pickupLocation: location,
      sellerId: 1,
      sellerName: '(주)그린전시',
      timesale: null,
    );

const _kintex = 'KINTEX 제1전시장 4홀';
const _coex = 'COEX A홀';

final _items = [
  _item(1, 'MDF 합판 패널', '목재', _kintex),
  _item(2, '알루미늄 트러스', '금속', _kintex),
  _item(3, 'LED 스포트라이트', '가전', _coex),
];

Future<void> openMap(WidgetTester tester, PickupMapService service) async {
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: AppTheme.light,
      home: PickupMapScreen(service: service),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('불러오는 동안 로딩 표시', (tester) async {
    final wait = Completer<void>();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: PickupMapScreen(service: _FakeMapService(wait: wait)),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    wait.complete();
    await tester.pumpAndSettle();
    expect(find.text(PickupMapTexts.emptyMaterials), findsOneWidget);
  });

  testWidgets('불러오기 실패: 오류 문구와 다시 시도', (tester) async {
    await openMap(tester, _FakeMapService(fail: true));

    expect(find.text('서버 오류'), findsOneWidget);
    expect(find.text(CommonTexts.retry), findsOneWidget);
  });

  testWidgets('판매 중인 자재가 없으면 안내', (tester) async {
    await openMap(tester, _FakeMapService());

    expect(find.text(PickupMapTexts.emptyMaterials), findsOneWidget);
  });

  testWidgets('장소별 핀이 보이고, 처음에는 첫 장소의 자재 카드', (tester) async {
    await openMap(tester, _FakeMapService(items: _items));

    expect(find.text(PickupMapTexts.locationCount(2)), findsOneWidget);
    expect(find.byKey(const Key('pickup_pin_$_kintex')), findsOneWidget);
    expect(find.byKey(const Key('pickup_pin_$_coex')), findsOneWidget);
    expect(find.byType(HomeMaterialCard), findsNWidgets(2)); // KINTEX 2개
  });

  testWidgets('핀을 누르면 그 장소의 자재 카드로 바뀐다', (tester) async {
    await openMap(tester, _FakeMapService(items: _items));

    await tester.tap(find.byKey(const Key('pickup_pin_$_coex')));
    await tester.pumpAndSettle();

    expect(find.byType(HomeMaterialCard), findsOneWidget);
    expect(find.text('LED 스포트라이트'), findsOneWidget);
    expect(find.text('MDF 합판 패널'), findsNothing);
  });

  testWidgets('카테고리 칩을 고르면 그 카테고리 자재가 있는 장소만', (tester) async {
    await openMap(tester, _FakeMapService(items: _items));

    await tester.tap(find.text('#가전'));
    await tester.pumpAndSettle();

    expect(find.text(PickupMapTexts.locationCount(1)), findsOneWidget);
    expect(find.byKey(const Key('pickup_pin_$_kintex')), findsNothing);
    expect(find.text('LED 스포트라이트'), findsOneWidget);
  });

  testWidgets('검색 결과가 없으면 지도에 안내', (tester) async {
    await openMap(tester, _FakeMapService(items: _items));

    await tester.enterText(find.byType(TextField), '없는전시장');
    await tester.pumpAndSettle();

    expect(find.text(PickupMapTexts.emptyLocations), findsOneWidget);
    expect(find.byType(HomeMaterialCard), findsNothing);
  });

  testWidgets('자재 카드를 누르면 그 자재의 상품 상세', (tester) async {
    await openMap(tester, _FakeMapService(items: _items));

    await tester.tap(find.text('알루미늄 트러스'));
    await tester.pumpAndSettle();

    final detail = tester.widget<MaterialDetailScreen>(
      find.byType(MaterialDetailScreen),
    );
    expect(detail.materialId, 2);
  });
}
