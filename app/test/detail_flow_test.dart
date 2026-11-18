import 'package:app/core/api_client.dart';
import 'package:app/core/app_theme.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/detail/detail_provider.dart';
import 'package:app/features/detail/detail_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/detail_texts.dart';
import 'package:app/models/material.dart';
import 'package:app/models/order_texts.dart';
import 'package:app/models/member_type.dart';
import 'package:app/views/detail/material_detail_screen.dart';
import 'package:app/views/order/order_payment_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    DummyMaterialStore.reset();
  });

  group('DetailService 테스트', () {
    test('더미 모드: 자재 상세(#7) 및 슬롯 조회 성공', () async {
      final service = DetailService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final data = await service.getMaterialDetail(1);
      expect(data.material.materialId, 1);
      expect(data.material.name, 'MDF 합판 패널');
      expect(data.pickupSlots, isNotEmpty);
    });

    test('더미 모드: 타임세일 자재(#4) 조회 시 current_price 계산 반영', () async {
      final service = DetailService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final data = await service.getMaterialDetail(4);
      expect(data.material.saleType, SaleType.timesale);
      expect(data.material.currentPrice, isNotNull);
    });

    test('더미 모드: 존재하지 않는 자재 조회 시 404 ApiException 발생', () async {
      final service = DetailService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      expect(
        () => service.getMaterialDetail(9999),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'statusCode', 404)),
      );
    });

    test('더미 모드: 판매자 프로필(#18) 조회 성공', () async {
      final service = DetailService(
        useDummy: true,
        dummyDelay: Duration.zero,
      );

      final seller = await service.getSellerProfile(1, defaultName: '(주)그린전시');
      expect(seller.companyId, 1);
      expect(seller.companyName, '(주)그린전시');
      expect(seller.salesCount, 2);
      expect(seller.ratingAverage, 5.0);
      expect(seller.reviewCount, 1);
      expect(seller.sellingCount, 4);
    });
  });

  group('DetailProvider 테스트', () {
    test('load() 성공 시 자재, 슬롯, 판매자 정보 로드 완료', () async {
      final service = DetailService(useDummy: true, dummyDelay: Duration.zero);
      final provider = DetailProvider(service: service);

      expect(provider.isLoading, isFalse);
      final future = provider.load(1);
      expect(provider.isLoading, isTrue);

      await future;
      expect(provider.isLoading, isFalse);
      expect(provider.material, isNotNull);
      expect(provider.slots, isNotEmpty);
      expect(provider.seller, isNotNull);
      expect(provider.error, isNull);
    });

    test('없는 자재 load() 시 error 설정', () async {
      final service = DetailService(useDummy: true, dummyDelay: Duration.zero);
      final provider = DetailProvider(service: service);

      await provider.load(9999);
      expect(provider.isLoading, isFalse);
      expect(provider.material, isNull);
      expect(provider.error, '자재를 찾을 수 없습니다.');
    });

    test('본인 등록 자재 여부(isMyMaterial)와 구매 가능 여부(canBuy) 판별', () async {
      final auth = AuthProvider();
      auth.setMember(
        memberType: MemberType.company,
        memberId: 1, // sellerId와 일치하는 기업
        name: '그린전시',
      );

      final service = DetailService(useDummy: true, dummyDelay: Duration.zero);
      final provider = DetailProvider(service: service, auth: auth);

      await provider.load(1); // sellerId가 1인 자재
      expect(provider.isMyMaterial, isTrue);
      expect(provider.canBuy, isFalse);
    });
  });

  group('MaterialDetailScreen 로직 및 화면 전환 테스트', () {
    Future<void> openScreen(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(400, 1800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: child,
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('DetailService를 통해 실제 더미 자재 상세 로드 및 렌더링', (tester) async {
      final service = DetailService(useDummy: true, dummyDelay: Duration.zero);
      await openScreen(tester, MaterialDetailScreen(materialId: 1, service: service));

      expect(find.text('MDF 합판 패널'), findsOneWidget);
      expect(find.text('#목재'), findsOneWidget);
      expect(find.text('수거 가능 시간'), findsOneWidget);
      expect(find.text(DetailTexts.buyButton), findsOneWidget);
    });

    testWidgets('즉시 구매 버튼 클릭 시 OrderPaymentScreen으로 화면 이동', (tester) async {
      final service = DetailService(useDummy: true, dummyDelay: Duration.zero);
      await openScreen(tester, MaterialDetailScreen(materialId: 1, service: service));

      final buyButton = find.widgetWithText(FilledButton, DetailTexts.buyButton);
      expect(buyButton, findsOneWidget);

      await tester.tap(buyButton);
      await tester.pumpAndSettle();

      expect(find.byType(OrderPaymentScreen), findsOneWidget);
      expect(find.text(OrderTexts.orderPaymentTitle), findsOneWidget);
    });
  });
}
