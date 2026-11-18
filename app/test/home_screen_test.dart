import 'package:app/core/api_client.dart';
import 'package:app/core/app_theme.dart';
import 'package:app/features/home/home_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/material.dart';
import 'package:app/views/detail/material_detail_screen.dart';
import 'package:app/views/home/home_screen.dart';
import 'package:app/views/home/home_widgets.dart';
import 'package:app/views/search/search_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 결과를 직접 정하는 가짜 홈 서비스
class FakeHomeService extends HomeService {
  FakeHomeService(this.handler) : super(useDummy: true);

  final Future<List<MaterialItem>> Function() handler;
  int calls = 0;

  @override
  Future<List<MaterialItem>> fetchMaterials() {
    calls++;
    return handler();
  }
}

/// 시험용 자재 (v1 응답 모양). [deadline]이 있으면 타임세일
MaterialItem material(
  int id,
  String name, {
  int price = 100000,
  int? current,
  DateTime? deadline,
}) => MaterialItem.fromJson({
  'material_id': id,
  'name': name,
  'category': '가구',
  'condition_grade': null,
  'sale_type': deadline == null ? 'FIXED' : 'TIMESALE',
  'quantity': 1,
  'weight_kg': '10.00',
  'origin_price': 300000,
  'price': deadline == null ? price : null,
  'current_price': current ?? price,
  'photo_url': null,
  'pickup_location': 'KINTEX',
  'seller': {'company_id': 1, 'company_name': '(주)그린전시'},
  'timesale': deadline == null
      ? null
      : {
          'start_price': 250000,
          'min_price': 10000,
          'drop_per_hour': 10000,
          'start_at': deadline
              .subtract(const Duration(days: 1))
              .toIso8601String(),
          'deadline': deadline.toIso8601String(),
          'is_ended': false,
        },
});

/// 앱 홈 화면 (앱 홈 PRD 3장, 4장, 9장)
void main() {
  setUp(DummyMaterialStore.reset);

  Finder key(String k) => find.byKey(Key(k));

  /// 지금 시각 (테스트에서 직접 옮긴다)
  late DateTime clock;

  Future<void> openHome(WidgetTester tester, HomeService service) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: HomeScreen(homeService: service, now: () => clock),
        ),
      ),
    );
  }

  /// 불러오기가 끝날 때까지 (더미 대기 0초도 타이머라 시간을 조금 흘린다)
  Future<void> loaded(WidgetTester tester) async {
    await tester.pump(const Duration(milliseconds: 1));
    await tester.pump();
  }

  /// 더미 자재 목록(처음 예시 6개)을 쓰는 서비스
  HomeService dummy({Duration delay = Duration.zero}) =>
      HomeService(useDummy: true, dummyDelay: delay, now: () => clock);

  setUp(() => clock = DateTime.now());

  group('불러오기', () {
    testWidgets('처음에는 로딩 표시 → 예시 자재. 팔린 자재·마감된 소품은 안 나온다', (tester) async {
      await openHome(tester, dummy(delay: const Duration(milliseconds: 500)));
      await tester.pump();
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('MDF 합판 패널'), findsOneWidget);
      expect(find.text('알루미늄 트러스'), findsOneWidget);
      expect(find.text('전시용 냉장고'), findsOneWidget);
      expect(find.text('LED 스포트라이트'), findsOneWidget);
      expect(find.text('물류 팔레트'), findsNothing); // 수량 0
      expect(find.text('전시 부스 의자'), findsNothing); // 마감
      // 처음 지금 가격: 시작 13시간 뒤 → 250,000 − 10,000 × 13
      expect(find.text('120,000원'), findsOneWidget);
      expect(find.text('D-20'), findsOneWidget);
      // 최근 등록 순: 알루미늄 트러스(2번)가 MDF(1번)보다 앞
      expect(
        tester.getTopLeft(find.text('알루미늄 트러스')).dx,
        lessThan(tester.getTopLeft(find.text('MDF 합판 패널')).dx),
      );
    });

    testWidgets('판매 등록한 자재가 맨 앞에 보인다', (tester) async {
      DummyMaterialStore.addMaterial(
        const MaterialRequest.fixed(
          name: '새 선반',
          category: '금속',
          quantity: 3,
          weightKg: 30,
          originPrice: 90000,
          price: 50000,
          pickupLocation: 'KINTEX',
          photoPath: '/photos/new.jpg',
        ),
        (id: 1, name: '(주)그린전시'),
      );
      await openHome(tester, dummy());
      await loaded(tester);

      final row = key('home_fixed_row');
      final first = tester
          .widgetList<HomeMaterialCard>(
            find.descendant(of: row, matching: find.byType(HomeMaterialCard)),
          )
          .first;
      expect(first.item.name, '새 선반');
      // 폰 안 사진을 못 읽으면 회색 상자
      expect(find.byKey(const Key('home_photo_empty')), findsWidgets);
    });

    testWidgets('하나도 없으면 "아직 판매 중인 자재가 없어요"', (tester) async {
      DummyMaterialStore.clear();
      await openHome(tester, dummy());
      await loaded(tester);

      expect(find.text('아직 판매 중인 자재가 없어요'), findsOneWidget);
      expect(find.text('전시 자재'), findsNothing);
      expect(key('home_category_목재'), findsOneWidget); // 카테고리는 늘 보인다
    });

    testWidgets('한 구역만 비면 그 구역에만 안내', (tester) async {
      await openHome(tester, FakeHomeService(() async => [material(1, '선반')]));
      await tester.pump();

      expect(find.text('선반'), findsOneWidget);
      expect(find.text('진행 중인 타임세일이 없어요'), findsOneWidget);
      expect(find.text('판매 중인 전시 자재가 없어요'), findsNothing);
    });

    testWidgets('처음 불러오기 실패 → 안내 + 다시 시도', (tester) async {
      var fail = true;
      final service = FakeHomeService(() async {
        if (fail) throw const ApiException(ApiClient.connectionError);
        return [material(1, '선반')];
      });
      await openHome(tester, service);
      await tester.pump();

      expect(find.text(ApiClient.connectionError), findsOneWidget);
      expect(key('home_retry'), findsOneWidget);

      fail = false;
      await tester.tap(key('home_retry'));
      await tester.pump();
      expect(find.text('선반'), findsOneWidget);
      expect(service.calls, 2);
    });
  });

  group('당겨서 새로고침', () {
    testWidgets('새 목록·새 가격으로 바뀐다', (tester) async {
      var price = 120000;
      final deadline = clock.add(const Duration(days: 3));
      await openHome(
        tester,
        FakeHomeService(
          () async => [material(1, '냉장고', current: price, deadline: deadline)],
        ),
      );
      await tester.pump();
      expect(find.text('120,000원'), findsOneWidget);

      price = 110000;
      await tester.fling(find.text('자재명 검색'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(find.text('110,000원'), findsOneWidget);
    });

    testWidgets('새로고침만 실패하면 목록은 그대로, 안내만', (tester) async {
      var fail = false;
      await openHome(
        tester,
        FakeHomeService(() async {
          if (fail) throw const ApiException(ApiClient.timeoutError);
          return [material(1, '선반')];
        }),
      );
      await tester.pump();

      fail = true;
      await tester.fling(find.text('자재명 검색'), const Offset(0, 400), 1000);
      await tester.pumpAndSettle();

      expect(find.text('선반'), findsOneWidget);
      expect(find.text(ApiClient.timeoutError), findsOneWidget); // 스낵바
      expect(key('home_retry'), findsNothing);
    });
  });

  testWidgets('남은 시간: 1초마다 줄고, 지나면 "마감"', (tester) async {
    final deadline = clock.add(const Duration(minutes: 45, seconds: 12));
    await openHome(
      tester,
      FakeHomeService(() async => [material(1, '냉장고', deadline: deadline)]),
    );
    await tester.pump();
    expect(find.text('00:45:12'), findsOneWidget);

    clock = clock.add(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('00:45:11'), findsOneWidget);

    clock = deadline;
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('마감'), findsOneWidget);
  });

  group('모양', () {
    testWidgets('위에서부터 검색창, 전시 자재, 전시장 소품, 자재 카테고리', (tester) async {
      await openHome(tester, dummy());
      await loaded(tester);

      double top(String text) => tester.getTopLeft(find.text(text)).dy;
      expect(top('자재명 검색'), lessThan(top('전시 자재')));
      expect(top('전시 자재'), lessThan(top('전시장 소품')));
      expect(top('전시장 소품'), lessThan(top('자재 카테고리')));
      for (final c in MaterialCategory.all) {
        expect(key('home_category_$c'), findsOneWidget);
      }
    });

    testWidgets('카드는 화면에 2개 너비로 보이고 옆으로 밀린다', (tester) async {
      await openHome(tester, dummy());
      await loaded(tester);

      final row = key('home_fixed_row');
      final cards = find.descendant(
        of: row,
        matching: find.byType(HomeMaterialCard),
      );
      expect(
        tester.getSize(cards.first).width,
        closeTo((tester.getSize(row).width - HomeCardRow.gap) / 2, 0.5),
      );
      expect(
        tester
            .widget<ListView>(
              find.descendant(of: row, matching: find.byType(ListView)),
            )
            .scrollDirection,
        Axis.horizontal,
      );
    });

    testWidgets('정가 카드: 원가 취소선, 고정가 배지, 등급 분석 전', (tester) async {
      await openHome(tester, dummy());
      await loaded(tester);

      expect(find.text('24개 · 180kg · A급'), findsOneWidget);
      expect(find.text('12개 · 120kg · 등급 분석 전'), findsOneWidget);
      final strike = tester.widget<Text>(find.text('480,000원'));
      expect(strike.style?.decoration, TextDecoration.lineThrough);
      expect(find.text('고정가'), findsNWidgets(2));
    });

    // 검색 화면을 열고, 그 화면이 받은 카테고리를 돌려준다
    Future<String> openSearch(WidgetTester tester, Finder target) async {
      await openHome(tester, dummy());
      await loaded(tester);
      await tester.tap(target);
      await tester.pump(); // 화면 이동 시작
      await tester.pump(const Duration(seconds: 1)); // 이동 끝, 검색 더미 응답
      return tester
          .widget<SearchScreen>(find.byType(SearchScreen))
          .initialCategory;
    }

    testWidgets('검색창을 누르면 자재 검색 화면(전체)', (tester) async {
      expect(await openSearch(tester, key('home_search')), '전체');
    });

    testWidgets('카테고리를 누르면 그 카테고리로 검색 화면', (tester) async {
      expect(await openSearch(tester, key('home_category_가구')), '가구');
    });

    testWidgets('전체보기를 누르면 전체 카테고리로 검색 화면', (tester) async {
      expect(await openSearch(tester, find.text('전체보기')), '전체');
    });

    testWidgets('자재 카드를 누르면 상품 상세 화면으로 이동', (tester) async {
      await openHome(tester, dummy());
      await loaded(tester);

      await tester.tap(find.text('MDF 합판 패널'));
      await tester.pumpAndSettle();
      expect(find.byType(MaterialDetailScreen), findsOneWidget);
    });
  });
}
