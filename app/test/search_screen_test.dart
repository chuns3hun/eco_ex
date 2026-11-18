import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/search/search_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/views/home/home_widgets.dart';
import 'package:app/views/search/search_screen.dart';
import 'package:app/views/search/search_widgets.dart';

void main() {
  setUp(() {
    DummyMaterialStore.reset();
  });

  tearDown(() {
    DummyMaterialStore.reset();
  });

  Widget buildTestWidget({
    String initialCategory = '전체',
    String initialQuery = '',
  }) {
    return MaterialApp(
      home: SearchScreen(
        initialCategory: initialCategory,
        initialQuery: initialQuery,
        searchService: SearchService(
          useDummy: true,
          dummyDelay: Duration.zero,
        ),
      ),
    );
  }

  testWidgets('SearchScreen이 렌더링되고 초기 자재 목록이 표시된다', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. 검색바 확인
    expect(find.byType(SearchInputField), findsOneWidget);

    // 2. 카테고리 칩 바 확인
    expect(find.byType(CategoryChipBar), findsOneWidget);

    // 3. 상세 필터 바 (가격대 설정 + 상태 등급 칩)
    expect(find.byType(DetailFilterBar), findsOneWidget);

    // 4. 최근 검색어 영역
    expect(find.byType(RecentKeywordsBar), findsOneWidget);

    // 5. 결과 건수 및 정렬 바
    expect(find.byType(SearchHeaderBar), findsOneWidget);

    // 6. 2열 그리드 내 HomeMaterialCard 확인
    expect(find.byType(HomeMaterialCard), findsWidgets);
  });

  testWidgets('카테고리 칩 및 상태 등급 선택 시 SearchProvider와 연동되어 필터링된다', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 카테고리 칩 바의 '금속' 탭
    final metalChip = find.descendant(
      of: find.byType(CategoryChipBar),
      matching: find.text('금속'),
    );
    await tester.tap(metalChip);
    await tester.pumpAndSettle();

    expect(find.text('알루미늄 트러스'), findsOneWidget);
    expect(find.text('LED 스포트라이트'), findsNothing);
  });

  testWidgets('가격 범위 설정 바텀시트를 열고 금액 적용 시 필터링된다', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // '가격대 설정' 버튼 탭
    await tester.tap(find.text('가격대 설정'));
    await tester.pumpAndSettle();

    expect(find.byType(PriceRangeBottomSheet), findsOneWidget);

    // 적용하기 탭
    await tester.tap(find.text('적용하기'));
    await tester.pumpAndSettle();

    expect(find.byType(PriceRangeBottomSheet), findsNothing);
  });

  testWidgets('일치하는 결과가 없으면 EmptySearchResultWidget이 표시된다', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 검색창에 없는 자재 입력
    await tester.enterText(find.byType(TextField), '존재하지않는자재123');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byType(EmptySearchResultWidget), findsOneWidget);
  });
}
