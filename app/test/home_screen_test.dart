import 'package:app/core/app_theme.dart';
import 'package:app/views/home/home_screen.dart';
import 'package:app/views/home/home_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// 앱 홈 2단계(레이아웃) 확인 (앱 홈 PRD 4장)
void main() {
  Future<void> openHome(WidgetTester tester) async {
    tester.view.physicalSize = const Size(400, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: const Scaffold(body: HomeScreen()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('위에서부터 검색창, 전시 자재, 전시장 소품, 자재 카테고리', (tester) async {
    await openHome(tester);

    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    expect(find.text('자재명 검색'), findsOneWidget);
    expect(top('자재명 검색'), lessThan(top('전시 자재')));
    expect(top('전시 자재'), lessThan(top('전시장 소품')));
    expect(top('전시장 소품'), lessThan(top('자재 카테고리')));
    expect(find.text('고정가 자재'), findsOneWidget);
    expect(find.text('D-Day 타임세일'), findsOneWidget);
    for (final c in ['목재', '금속', '가전', '가구', '물류']) {
      expect(find.byKey(Key('home_category_$c')), findsOneWidget);
    }
  });

  testWidgets('카드는 화면에 2개 너비로 보이고 옆으로 밀린다', (tester) async {
    await openHome(tester);

    final row = find.byKey(const Key('home_fixed_row'));
    final cards = find.descendant(
      of: row,
      matching: find.byType(HomeMaterialCard),
    );
    final rowWidth = tester.getSize(row).width;
    final cardWidth = tester.getSize(cards.first).width;
    expect(cardWidth, closeTo((rowWidth - HomeCardRow.gap) / 2, 0.5));
    expect(
      tester
          .widget<ListView>(
            find.descendant(of: row, matching: find.byType(ListView)),
          )
          .scrollDirection,
      Axis.horizontal,
    );
  });

  testWidgets('카드: 카테고리 배지, 정보 줄, 가격·취소선, 배지', (tester) async {
    await openHome(tester);

    expect(find.text('MDF 합판 패널'), findsOneWidget);
    expect(find.text('24개 · 180kg · A급'), findsOneWidget);
    expect(find.text('12개 · 120kg · 등급 분석 전'), findsOneWidget);
    expect(find.text('264,000원'), findsOneWidget);
    final strike = tester.widget<Text>(find.text('480,000원'));
    expect(strike.style?.decoration, TextDecoration.lineThrough);
    expect(find.text('고정가'), findsNWidgets(2));
    expect(find.text('05:00:00'), findsOneWidget);
    expect(find.text('D-20'), findsOneWidget);
    // 사진이 없으면 회색 상자
    expect(find.byKey(const Key('home_photo_empty')), findsWidgets);
  });

  testWidgets('검색창·카테고리·카드를 누르면 준비 중 안내', (tester) async {
    await openHome(tester);

    for (final target in [
      find.byKey(const Key('home_search')),
      find.byKey(const Key('home_category_가구')),
      find.text('MDF 합판 패널'),
    ]) {
      await tester.tap(target);
      await tester.pump();
      expect(find.text('준비 중인 기능이에요'), findsOneWidget);
      ScaffoldMessenger.of(tester.element(find.byType(HomeScreen)))
          .removeCurrentSnackBar();
      await tester.pumpAndSettle();
    }
  });
}
