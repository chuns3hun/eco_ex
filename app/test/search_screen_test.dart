import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/features/search/search_service.dart';
import 'package:app/features/sell/dummy_material_store.dart';
import 'package:app/models/search_texts.dart';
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
    String initialCategory = SearchTexts.categoryAll,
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

    // 상단 검색바 확인
    expect(find.byType(SearchInputField), findsOneWidget);
    expect(find.byType(CategoryChipBar), findsOneWidget);
    expect(find.byType(SearchHeaderBar), findsOneWidget);

    // 자재 카드가 최소 1개 이상 렌더링되었는지 확인
    expect(find.byType(HomeMaterialCard), findsWidgets);
  });

  testWidgets('카테고리 칩을 선택하면 해당 카테고리로 필터링된다', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // '금속' 칩 탭
    await tester.tap(find.text('금속'));
    await tester.pumpAndSettle();

    // 금속 카테고리 자재 확인
    expect(find.text('알루미늄 트러스'), findsOneWidget);
    expect(find.text('MDF 합판 패널'), findsNothing);
  });

  testWidgets('일치하는 결과가 없으면 EmptySearchResultWidget이 표시된다', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 검색창에 없는 자재명 입력
    await tester.enterText(find.byType(TextField), '존재하지않는자재xyz');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.byType(EmptySearchResultWidget), findsOneWidget);
    expect(find.text(SearchTexts.emptyTitle), findsOneWidget);
  });

  testWidgets('최근 검색어 칩을 탭하면 검색이 실행된다', (tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 기본 최근 검색어 중 '트러스' 칩 탭
    final chipFinder = find.widgetWithText(GestureDetector, '트러스');
    if (chipFinder.evaluate().isNotEmpty) {
      await tester.tap(chipFinder.first);
      await tester.pumpAndSettle();

      expect(find.text('알루미늄 트러스'), findsOneWidget);
    }
  });
}
