import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/views/home/home_widgets.dart';
import 'package:app/views/search/search_screen.dart';
import 'package:app/views/search/search_widgets.dart';

void main() {
  testWidgets('2단계: SearchScreen 레이아웃 컴포넌트들이 모두 정상 렌더링된다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SearchScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // 1. 상단 검색바 확인
    expect(find.byType(SearchInputField), findsOneWidget);

    // 2. 카테고리 칩 바 확인
    expect(find.byType(CategoryChipBar), findsOneWidget);
    expect(find.text('전체'), findsWidgets);
    expect(find.text('목재'), findsOneWidget);

    // 3. 상세 필터 바 (가격대 설정 버튼 + 상태 등급 칩)
    expect(find.byType(DetailFilterBar), findsOneWidget);
    expect(find.text('가격대 설정'), findsOneWidget);
    expect(find.text('A등급'), findsOneWidget);

    // 4. 최근 검색어 영역
    expect(find.byType(RecentKeywordsBar), findsOneWidget);
    expect(find.text('최근 검색어'), findsOneWidget);

    // 5. 결과 건수 및 정렬 드롭다운
    expect(find.byType(SearchHeaderBar), findsOneWidget);

    // 6. 2열 그리드 내 HomeMaterialCard 렌더링 확인
    expect(find.byType(HomeMaterialCard), findsWidgets);
  });

  testWidgets('2단계: 카테고리 및 상태 등급 선택 시 화면에 필터링 반영된다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SearchScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // 카테고리 칩 바 내 '금속' 탭
    final metalChip = find.descendant(
      of: find.byType(CategoryChipBar),
      matching: find.text('금속'),
    );
    await tester.tap(metalChip);
    await tester.pumpAndSettle();

    expect(find.text('알루미늄 트러스 300각'), findsOneWidget);
    expect(find.text('LED 스포트라이트'), findsNothing);

    // 상태 등급 칩 'A등급' 탭
    final gradeAChip = find.descendant(
      of: find.byType(DetailFilterBar),
      matching: find.text('A등급'),
    );
    await tester.tap(gradeAChip);
    await tester.pumpAndSettle();

    expect(find.text('알루미늄 트러스 300각'), findsOneWidget);
  });

  testWidgets('2단계: 가격 필터 바텀시트가 열리고 적용된다', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SearchScreen(),
      ),
    );
    await tester.pumpAndSettle();

    // '가격대 설정' 칩 탭
    await tester.tap(find.text('가격대 설정'));
    await tester.pumpAndSettle();

    // 바텀시트 열림 확인
    expect(find.byType(PriceRangeBottomSheet), findsOneWidget);
    expect(find.text('가격 범위 설정'), findsOneWidget);
    expect(find.text('적용하기'), findsOneWidget);

    // 닫기
    await tester.tap(find.text('적용하기'));
    await tester.pumpAndSettle();

    expect(find.byType(PriceRangeBottomSheet), findsNothing);
  });
}
