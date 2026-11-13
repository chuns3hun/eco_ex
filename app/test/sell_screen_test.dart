import 'package:app/core/app_theme.dart';
import 'package:app/features/sell/sell_service.dart';
import 'package:app/models/material.dart';
import 'package:app/views/sell/sell_complete_screen.dart';
import 'package:app/views/sell/sell_screen.dart';
import 'package:app/views/sell/sell_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 판매 등록 2단계(레이아웃) 확인 (판매 등록 PRD 4장)
void main() {
  Finder key(String k) => find.byKey(Key(k));

  Future<void> openSell(WidgetTester tester) async {
    // 칸이 많아 세로로 긴 화면에서 확인한다
    tester.view.physicalSize = const Size(400, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: SellScreen(
          sellService: SellService(useDummy: true, dummyDelay: Duration.zero),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  bool enabled(WidgetTester tester, String k) =>
      tester.widget<TextField>(key(k)).enabled ?? true;

  Future<void> selectTab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(of: key('sell_tab'), matching: find.text(label)),
    );
    await tester.pumpAndSettle();
  }

  group('판매 상품 등록 화면', () {
    testWidgets('처음에는 전시 소품 탭: 판매가 칸 없이 타임세일 칸을 쓴다', (tester) async {
      await openSell(tester);

      expect(find.text('판매 상품 등록'), findsOneWidget);
      expect(find.text('분석 준비 중'), findsOneWidget);
      expect(key('sell_price'), findsNothing);
      expect(key('sell_origin_price'), findsOneWidget);
      expect(tester.widget<Switch>(key('sell_timesale_switch')).value, isTrue);
      for (final k in ['sell_start_price', 'sell_min_price', 'sell_drop']) {
        expect(enabled(tester, k), isTrue, reason: k);
      }
      expect(find.text('마감 일시를 선택해 주세요'), findsOneWidget);
      // 상품 설명 칸은 없다 (PRD 8장)
      expect(find.text('상품 설명'), findsNothing);
    });

    testWidgets('전시 자재 탭: 판매가 칸, 흐린 타임세일 상자(설정 불가)', (tester) async {
      await openSell(tester);
      await tester.enterText(key('sell_name'), '알루미늄 트러스');

      await selectTab(tester, '전시 자재');

      expect(key('sell_price'), findsOneWidget);
      expect(find.text('판매가 (고정가)'), findsOneWidget);
      final timesaleSwitch = tester.widget<Switch>(key('sell_timesale_switch'));
      expect(timesaleSwitch.value, isFalse);
      expect(timesaleSwitch.onChanged, isNull);
      expect(find.text('설정 불가'), findsOneWidget);
      for (final k in ['sell_start_price', 'sell_min_price', 'sell_drop']) {
        expect(enabled(tester, k), isFalse, reason: k);
      }
      // 공통 칸 입력값은 남는다
      expect(find.text('알루미늄 트러스'), findsOneWidget);
    });

    testWidgets('카테고리는 하나만 골라진다', (tester) async {
      await openSell(tester);

      await tester.tap(key('sell_category_목재'));
      await tester.pump();
      await tester.tap(key('sell_category_금속'));
      await tester.pump();

      bool selected(String c) =>
          tester.widget<ChoiceChip>(key('sell_category_$c')).selected;
      expect(selected('목재'), isFalse);
      expect(selected('금속'), isTrue);
    });

    testWidgets('숫자 칸은 숫자만, 중량은 소수 둘째 자리까지', (tester) async {
      await openSell(tester);

      await tester.enterText(key('sell_quantity'), '1a2');
      await tester.enterText(key('sell_weight'), '12.345');
      await tester.pump();

      expect(find.text('12'), findsOneWidget);
      expect(find.text('12.34'), findsOneWidget);

      // 가격 칸은 세 자리마다 쉼표 (PRD 10-8)
      await tester.enterText(key('sell_origin_price'), '160000');
      await tester.pump();
      expect(find.text('160,000'), findsOneWidget);
    });

    testWidgets('수거 시간 칩 9개를 여러 개 고르고, 다시 누르면 풀린다', (tester) async {
      await openSell(tester);

      expect(
        find.textContaining(RegExp(r'^\d\d:00~\d\d:00$')),
        findsNWidgets(9),
      );
      expect(find.text('09:00~10:00'), findsOneWidget);
      expect(find.text('17:00~18:00'), findsOneWidget);

      bool selected(int h) =>
          tester
              .widget<Text>(
                find.descendant(
                  of: key('sell_slot_$h'),
                  matching: find.byType(Text),
                ),
              )
              .style!
              .fontWeight ==
          FontWeight.bold;

      await tester.tap(key('sell_slot_14'));
      await tester.tap(key('sell_slot_15'));
      await tester.pump();
      expect([selected(14), selected(15), selected(16)], [true, true, false]);

      await tester.tap(key('sell_slot_14'));
      await tester.pump();
      expect(selected(14), isFalse);
    });

    testWidgets('수거 날짜를 오늘로 고르면 이미 시작한 시간은 누를 수 없다', (tester) async {
      await openSell(tester);

      await tester.tap(key('sell_pickup_date'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK')); // 처음 골라진 날짜 = 오늘
      await tester.pumpAndSettle();

      final now = DateTime.now();
      const weekdays = ['월', '화', '수', '목', '금', '토', '일'];
      expect(
        find.text('${now.month}월 ${now.day}일 (${weekdays[now.weekday - 1]})'),
        findsOneWidget,
      );
      for (var h = 9; h <= 17; h++) {
        final chip = tester.widget<InkWell>(
          find.descendant(
            of: key('sell_slot_$h'),
            matching: find.byType(InkWell),
          ),
        );
        expect(chip.onTap == null, h <= now.hour, reason: '$h시');
      }
    });
  });

  group('자재 등록 완료 화면', () {
    // v1 자재 응답 모양 (시각은 폰 시각 그대로 넣어 어느 시간대에서도 같게 보이게 한다)
    Map<String, dynamic> materialJson({required bool isTimesale}) => {
      'material_id': 12,
      'name': '화이트 라운지 체어',
      'category': '가구',
      'condition_grade': null,
      'sale_type': isTimesale ? 'TIMESALE' : 'FIXED',
      'quantity': 4,
      'weight_kg': '12.50',
      'origin_price': 300000,
      'price': isTimesale ? null : 160000,
      'current_price': 160000,
      'photo_url': null,
      'pickup_location': 'KINTEX 4홀',
      'seller': {'company_id': 1, 'company_name': '(주)그린전시'},
      'timesale': isTimesale
          ? {
              'start_price': 160000,
              'min_price': 100000,
              'drop_per_hour': 10000,
              'start_at': DateTime(2026, 9, 28, 10).toIso8601String(),
              'deadline': DateTime(2026, 9, 30, 18).toIso8601String(),
              'is_ended': false,
            }
          : null,
    };

    Map<String, dynamic> slotJson(int id, DateTime time) => {
      'pickup_id': id,
      'pickup_time': time.toIso8601String(),
      'is_reserved': false,
    };

    Future<void> openComplete(
      WidgetTester tester, {
      required bool isTimesale,
    }) async {
      tester.view.physicalSize = const Size(400, 1400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => SellCompleteScreen(
                      material: MaterialItem.fromJson(
                        materialJson(isTimesale: isTimesale),
                      ),
                      slots: PickupSlot.listFromJson([
                        slotJson(2, DateTime(2026, 9, 30, 15)),
                        slotJson(1, DateTime(2026, 9, 30, 14)),
                      ]),
                    ),
                  ),
                ),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('타임세일: 시작가·최저가·마감, 등급 분석 전, 수거 일정', (tester) async {
      await openComplete(tester, isTimesale: true);

      expect(find.text('자재가 등록되었어요'), findsOneWidget);
      expect(find.text('가구 > 화이트 라운지 체어'), findsOneWidget);
      expect(find.text('등급 분석 전'), findsOneWidget);
      expect(find.text('수량 4개 · 중량 12.5kg'), findsOneWidget);
      expect(find.text('시작가'), findsOneWidget);
      expect(find.text('160,000원'), findsOneWidget);
      expect(find.text('최저가'), findsOneWidget);
      expect(find.text('100,000원'), findsOneWidget);
      expect(find.text('마감 2026.09.30 (수) · 18:00'), findsOneWidget);
      expect(find.text('KINTEX 4홀'), findsOneWidget);
      expect(find.text('2026년 9월 30일 (수)'), findsOneWidget);
      // 슬롯은 시간순으로 보인다
      expect(
        tester
            .widgetList<SellBadge>(find.byType(SellBadge))
            .map((badge) => badge.text),
        ['등급 분석 전', '14:00~15:00', '15:00~16:00'],
      );
    });

    testWidgets('정가: 판매가·원가, 마감 없음', (tester) async {
      await openComplete(tester, isTimesale: false);

      expect(find.text('판매가'), findsOneWidget);
      expect(find.text('160,000원'), findsOneWidget);
      expect(find.text('원가'), findsOneWidget);
      expect(find.text('300,000원'), findsOneWidget);
      expect(find.textContaining('마감'), findsNothing);
    });

    testWidgets('등록 자재 확인은 준비 중 안내, 홈으로는 화면을 닫는다', (tester) async {
      await openComplete(tester, isTimesale: true);

      await tester.tap(key('sell_complete_detail'));
      await tester.pump();
      expect(find.text('준비 중인 기능이에요'), findsOneWidget);

      await tester.tap(key('sell_complete_home'));
      await tester.pumpAndSettle();
      expect(find.byType(SellCompleteScreen), findsNothing);
    });
  });
}
