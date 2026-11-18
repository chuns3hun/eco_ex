import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/search/search_provider.dart';
import '../../features/search/search_service.dart';
import '../../models/material.dart';
import '../../models/search_texts.dart';
import '../home/home_widgets.dart';
import 'search_widgets.dart';

/// 자재 상세 검색 메인 화면 (4단계: SearchProvider 실제 연동)
class SearchScreen extends StatelessWidget {
  const SearchScreen({
    super.key,
    this.initialCategory = SearchTexts.categoryAll,
    this.initialQuery = '',
    this.searchService,
  });

  final String initialCategory;
  final String initialQuery;
  final SearchService? searchService;

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<SearchProvider>(
      create: (_) => SearchProvider(
        service: searchService,
        initialCategory: initialCategory,
        initialQuery: initialQuery,
      )..search(),
      child: const _SearchView(),
    );
  }
}

class _SearchView extends StatefulWidget {
  const _SearchView();

  @override
  State<_SearchView> createState() => _SearchViewState();
}

class _SearchViewState extends State<_SearchView> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    final provider = context.read<SearchProvider>();
    _searchController = TextEditingController(text: provider.query);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    context.read<SearchProvider>().search(query: query);
  }

  void _onClear() {
    _searchController.clear();
    context.read<SearchProvider>().search(query: '');
  }

  void _openPriceFilter(BuildContext context) {
    final provider = context.read<SearchProvider>();
    PriceRangeBottomSheet.show(
      context,
      initialMinPrice: provider.minPrice,
      initialMaxPrice: provider.maxPrice,
      onApply: (min, max) => provider.setPriceRange(min, max),
      onReset: () => provider.resetPriceRange(),
    );
  }

  Future<void> _onRefresh(BuildContext context) async {
    final provider = context.read<SearchProvider>();
    final error = await provider.refresh();
    if (error != null && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(error),
            behavior: SnackBarBehavior.floating,
          ),
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<SearchProvider>();
    final items = provider.items;
    final now = provider.now;

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),

            // 1. 상단 검색바
            SearchInputField(
              controller: _searchController,
              onSubmitted: _onSearch,
              onClear: _onClear,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),

            // 2. 가로 카테고리 칩 바
            CategoryChipBar(
              categories: SearchTexts.categories,
              selectedCategory: provider.selectedCategory,
              onSelected: (cat) => provider.setCategory(cat),
            ),
            const SizedBox(height: 10),

            // 3. 상태 등급 & 가격 상세 필터 바
            DetailFilterBar(
              grades: SearchTexts.grades,
              selectedGrade: provider.selectedGrade,
              onGradeSelected: (grade) => provider.setGrade(grade),
              minPrice: provider.minPrice,
              maxPrice: provider.maxPrice,
              onTapPriceFilter: () => _openPriceFilter(context),
            ),

            // 4. 최근 검색어 (검색창이 비어있을 때 표시)
            if (_searchController.text.isEmpty &&
                provider.recentKeywords.isNotEmpty)
              RecentKeywordsBar(
                keywords: provider.recentKeywords,
                onTapKeyword: (kw) {
                  _searchController.text = kw;
                  _onSearch(kw);
                },
                onRemoveKeyword: provider.removeRecentKeyword,
                onClearAll: provider.clearRecentKeywords,
              ),

            // 5. 결과 건수 및 정렬 드롭다운 헤더
            SearchHeaderBar(
              resultCount: items.length,
              sortOptions: SearchTexts.sortOptions,
              selectedSort: provider.selectedSort,
              onSortChanged: (sort) => provider.setSort(sort),
              selectedCategory: provider.selectedCategory,
            ),

            // 6. 결과 2열 그리드 (로딩 / 에러 / 빈 결과 / 카드 그리드)
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.primary,
                onRefresh: () => _onRefresh(context),
                child: _buildBody(context, provider, items, now),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    SearchProvider provider,
    List<MaterialItem> items,
    DateTime now,
  ) {
    // 1) 처음 로딩 중
    if (provider.isLoading && !provider.hasLoaded) {
      return const Center(
        child: CircularProgressIndicator(color: AppTheme.primary),
      );
    }

    // 2) 처음 로딩 실패
    if (provider.error != null && !provider.hasLoaded) {
      return SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: SearchErrorWidget(
          message: provider.error!,
          onRetry: () => provider.search(),
        ),
      );
    }

    // 3) 검색 결과 없음
    if (items.isEmpty) {
      return const SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: EmptySearchResultWidget(),
      );
    }

    // 4) 2열 카드 그리드
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 16,
        childAspectRatio: 0.65,
      ),
      itemCount: items.length,
      itemBuilder: (context, index) {
        final item = items[index];
        return HomeMaterialCard(
          item: item,
          now: now,
          onTap: () {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(
                SnackBar(
                  content: Text(
                    '${item.name} ${SearchTexts.detailComingSoon}',
                  ),
                  behavior: SnackBarBehavior.floating,
                ),
              );
          },
        );
      },
    );
  }
}
