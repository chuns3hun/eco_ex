import 'package:app/core/api_client.dart';
import 'package:app/core/app_theme.dart';
import 'package:app/features/detail/detail_service.dart';
import 'package:app/models/detail_texts.dart';
import 'package:app/models/material.dart';
import 'package:app/models/seller_profile.dart';
import 'package:app/views/detail/detail_widgets.dart';
import 'package:app/views/detail/material_detail_screen.dart';
import 'package:app/views/review/seller_profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeDetailService extends DetailService {
  FakeDetailService({
    required this.data,
    this.seller,
    this.sellerError = false,
  });

  final MaterialDetailData data;
  final SellerProfile? seller;
  final bool sellerError;

  @override
  Future<MaterialDetailData> getMaterialDetail(int materialId) async => data;

  @override
  Future<SellerProfile> getSellerProfile(
    int companyId, {
    String? defaultName,
  }) async {
    if (sellerError || seller == null) {
      throw const ApiException(DetailTexts.sellerError);
    }
    return seller!;
  }
}

void main() {
  Widget createTestWidget(Widget child) {
    return MaterialApp(theme: AppTheme.light, home: child);
  }

  Future<void> openDetail(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(createTestWidget(child));
    await tester.pumpAndSettle();
  }

  final testFixedItem = MaterialItem(
    materialId: 1,
    name: '알루미늄 트러스 300각',
    category: '금속',
    conditionGrade: 'A',
    saleType: SaleType.fixed,
    quantity: 12,
    weightKg: 48.0,
    originPrice: 900000,
    price: 726000,
    currentPrice: null,
    photoUrl: null,
    pickupLocation: 'KINTEX 제1전시장 4홀',
    sellerId: 1,
    sellerName: '그린스테이지',
    timesale: null,
  );

  final testTimesaleItem = MaterialItem(
    materialId: 2,
    name: 'LED 스포트라이트',
    category: '가전',
    conditionGrade: 'B',
    saleType: SaleType.timesale,
    quantity: 5,
    weightKg: 6.0,
    originPrice: 300000,
    price: null,
    currentPrice: 85000,
    photoUrl: null,
    pickupLocation: 'SETEC 제2전시장',
    sellerId: 1,
    sellerName: '그린스테이지',
    timesale: MaterialTimesale(
      startPrice: 180000,
      minPrice: 50000,
      dropPerHour: 5000,
      startAt: DateTime.now().subtract(const Duration(hours: 2)),
      deadline: DateTime.now().add(const Duration(hours: 10)),
      isEnded: false,
    ),
  );

  final testSeller = const SellerProfile(
    companyId: 1,
    companyName: '그린스테이지',
    industry: '공간 · 인테리어 전시',
    salesCount: 2,
    ratingAverage: 5.0,
    reviewCount: 1,
    sellingCount: 4,
  );

  final testSlots = [
    PickupSlot(
      pickupId: 1,
      pickupTime: DateTime.now().add(const Duration(days: 1, hours: 2)),
      isReserved: false,
    ),
    PickupSlot(
      pickupId: 2,
      pickupTime: DateTime.now().add(const Duration(days: 1, hours: 3)),
      isReserved: true,
    ),
  ];

  group('상품 상세 레이아웃 및 렌더링 테스트', () {
    testWidgets('정가 자재 기본 화면 요소 렌더링 확인', (tester) async {
      final service = FakeDetailService(
        data: MaterialDetailData(
          material: testFixedItem,
          pickupSlots: testSlots,
        ),
        seller: testSeller,
      );

      await openDetail(
        tester,
        MaterialDetailScreen(materialId: 1, service: service),
      );

      // 상단 앱바 타이틀 & EcoEx 로고
      expect(find.text('상품 상세'), findsOneWidget);
      expect(find.text('EcoEx'), findsOneWidget);

      // 자재 정보
      expect(find.text('알루미늄 트러스 300각'), findsOneWidget);
      expect(find.text('#금속'), findsOneWidget);
      expect(find.text('고정가 자재'), findsOneWidget);
      expect(find.text('A급 · 신품급'), findsOneWidget);
      expect(find.text('수량 12개 · 중량 48kg'), findsOneWidget);
      expect(find.text('KINTEX 제1전시장 4홀'), findsOneWidget);

      // 고정가 가격 및 원가 취소선
      expect(find.text('726,000원'), findsOneWidget);
      expect(find.text('900,000원'), findsOneWidget);

      // 판매자 카드 (공통 더미 수치)
      expect(find.text('그린스테이지'), findsOneWidget);
      expect(find.text('공간 · 인테리어 전시'), findsOneWidget);
      expect(find.text('5.0'), findsOneWidget);
      expect(find.text('· 후기 1개'), findsOneWidget);
      expect(find.text('· 판매 2건'), findsOneWidget);

      // 수거 가능 시간 슬롯
      expect(find.text('수거 가능 시간'), findsOneWidget);
      expect(find.textContaining('(마감)'), findsOneWidget);

      // 하단 고정 바 & 즉시 구매 버튼
      expect(find.text('즉시 구매'), findsOneWidget);
      expect(find.textContaining('결제 완료 순으로 구매 확정'), findsOneWidget);
    });

    testWidgets('화면 바탕과 판매자 카드는 테마 바탕색(흰색)', (tester) async {
      final service = FakeDetailService(
        data: MaterialDetailData(
          material: testFixedItem,
          pickupSlots: testSlots,
        ),
        seller: testSeller,
      );
      await openDetail(
        tester,
        MaterialDetailScreen(materialId: 1, service: service),
      );
      final background = AppTheme.light.scaffoldBackgroundColor;

      // Scaffold가 그리는 바탕 Material의 색
      final page = tester.widget<Material>(
        find
            .descendant(
              of: find.byType(Scaffold),
              matching: find.byType(Material),
            )
            .first,
      );
      expect(page.color, background);

      // 판매자 카드 상자의 색
      final card = tester.widget<Container>(
        find
            .descendant(
              of: find.byType(SellerProfileCard),
              matching: find.byType(Container),
            )
            .first,
      );
      expect((card.decoration as BoxDecoration).color, background);
    });

    testWidgets('판매자 카드를 누르면 판매자 프로필 화면으로 이동', (tester) async {
      final service = FakeDetailService(
        data: MaterialDetailData(
          material: testFixedItem,
          pickupSlots: testSlots,
        ),
        seller: testSeller,
      );
      await openDetail(
        tester,
        MaterialDetailScreen(materialId: 1, service: service),
      );
      // 테스트 글꼴은 글자를 넓게 그려서, 판매자 프로필 화면은 400 너비에서 넘친다
      tester.view.physicalSize = const Size(800, 1800);

      await tester.tap(find.byType(SellerProfileCard));
      await tester.pumpAndSettle();

      final screen = tester.widget<SellerProfileScreen>(
        find.byType(SellerProfileScreen),
      );
      expect(screen.companyId, 1);
      expect(screen.companyName, '그린스테이지');
    });

    testWidgets('가격 그래프: 점이 왼쪽·오른쪽 절반 어디에 있어도 오류 없이 그린다', (tester) async {
      final start = DateTime(2026, 11, 20, 9);
      final timesale = MaterialTimesale(
        startPrice: 180000,
        minPrice: 50000,
        dropPerHour: 5000,
        startAt: start,
        deadline: start.add(const Duration(hours: 12)),
        isEnded: false,
      );
      // 2시간 지남(왼쪽 절반), 10시간 지남(오른쪽 절반)
      for (final hours in [2, 10]) {
        final now = start.add(Duration(hours: hours));
        await tester.pumpWidget(
          createTestWidget(
            Scaffold(
              body: TimesalePriceChart(
                timesale: timesale,
                currentPrice: 180000 - 5000 * hours,
                now: now,
              ),
            ),
          ),
        );
        expect(tester.takeException(), isNull);
        expect(find.byType(TimesalePriceChart), findsOneWidget);
      }
    });

    testWidgets('타임세일 자재 가격 추이 차트 렌더링 확인', (tester) async {
      final service = FakeDetailService(
        data: MaterialDetailData(
          material: testTimesaleItem,
          pickupSlots: testSlots,
        ),
        seller: testSeller,
      );

      await openDetail(
        tester,
        MaterialDetailScreen(materialId: 2, service: service),
      );

      expect(find.text('타임세일'), findsOneWidget);
      expect(find.text('B급 · 양호'), findsOneWidget);
      expect(find.text('현재 타임세일 가격'), findsOneWidget);
      expect(find.text('85,000원'), findsOneWidget);
      // 취소선은 홈과 같이 시작가 (원가 300,000원이 아님)
      expect(find.text('180,000원'), findsOneWidget);
      expect(find.text('300,000원'), findsNothing);

      // 계단식 가격 하락 추이 차트 위젯 존재
      expect(find.byType(TimesalePriceChart), findsOneWidget);
      expect(find.text('타임세일 가격 하락 추이'), findsOneWidget);
      expect(find.textContaining('시작 180,000원 → 최저 50,000원'), findsOneWidget);
    });

    testWidgets('판매자 프로필 로드 실패 시 가짜 숫자 대신 에러 문구 표시', (tester) async {
      final service = FakeDetailService(
        data: MaterialDetailData(
          material: testFixedItem,
          pickupSlots: testSlots,
        ),
        sellerError: true,
      );

      await openDetail(
        tester,
        MaterialDetailScreen(materialId: 1, service: service),
      );

      expect(find.text(DetailTexts.sellerError), findsOneWidget);
      expect(find.text('4.8'), findsNothing);
      expect(find.text('· 판매 128건'), findsNothing);
    });

    testWidgets('등급 배지 클릭 시 설명 팝업 다이얼로그 표시', (tester) async {
      await tester.pumpWidget(
        createTestWidget(const Scaffold(body: ConditionGradeBadge(grade: 'A'))),
      );

      expect(find.text('A급 · 신품급'), findsOneWidget);
      await tester.tap(find.text('A급 · 신품급'));
      await tester.pumpAndSettle();

      expect(find.text('Vision AI 상태 등급 안내'), findsOneWidget);
      expect(find.textContaining('신품급·미사용 자재입니다.'), findsOneWidget);
      expect(find.text('확인'), findsOneWidget);

      await tester.tap(find.text('확인'));
      await tester.pumpAndSettle();
      expect(find.text('Vision AI 상태 등급 안내'), findsNothing);
    });

    testWidgets('품절 또는 마감 시 구매 버튼 비활성화', (tester) async {
      final soldOutItem = MaterialItem(
        materialId: 3,
        name: '품절 자재',
        category: '목재',
        conditionGrade: 'C',
        saleType: SaleType.fixed,
        quantity: 0,
        weightKg: 10.0,
        originPrice: null,
        price: 10000,
        currentPrice: null,
        photoUrl: null,
        pickupLocation: 'KINTEX',
        sellerId: 1,
        sellerName: '그린스테이지',
        timesale: null,
      );

      final service = FakeDetailService(
        data: MaterialDetailData(material: soldOutItem, pickupSlots: const []),
        seller: testSeller,
      );

      await openDetail(
        tester,
        MaterialDetailScreen(materialId: 3, service: service),
      );

      final buttonFinder = find.widgetWithText(FilledButton, '판매 완료 (품절)');
      expect(buttonFinder, findsOneWidget);
      final button = tester.widget<FilledButton>(buttonFinder);
      expect(button.onPressed, isNull);
    });
  });
}
