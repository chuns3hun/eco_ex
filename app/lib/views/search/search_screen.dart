import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/app_theme.dart';
import '../../features/search/search_provider.dart';
import '../../features/search/search_service.dart';
import '../../models/material.dart';
import '../../models/search_texts.dart';
import '../home/home_widgets.dart';
import 'search_widgets.dart';

/// 자재 검색 화면. (docs/figma/search.png, PRD 4장)
/// 검색어, 카테고리 필터, 마감 임박순 정렬로 자재를 탐색한다.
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
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    final provider = context.read<SearchProvider>();
    _controller = TextEditingController(text: provider.query);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onSearch(String query) {
    context.read<SearchProvider>().search(query: query);
  }

  void _onClear() {
    _controller.clear();
    context.read<SearchProvider>().search(query: '');
  }

  void _onSelectKeyword(String keyword) {
    _controller.text = keyword;
    _onSearch(keyword);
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
              controller: _controller,
              onSubmitted: _onSearch,
              onClear: _onClear,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // 2. 가로 카테고리 칩 바
            CategoryChipBar(
              categories: SearchTexts.categories,
              selectedCategory: provider.selectedCategory,
              onSelected: (category) {
                provider.setCategory(category);
              },
            ),

            // 3. 최근 검색어 영역 (검색창이 비어있을 때 표시)
            if (_controller.text.isEmpty && provider.recentKeywords.isNotEmpty)
              RecentKeywordsBar(
                keywords: provider.recentKeywords,
                onTapKeyword: _onSelectKeyword,
                onRemoveKeyword: provider.removeRecentKeyword,
                onClearAll: provider.clearRecentKeywords,
              ),

            // 4. 결과 건수 및 정렬 토글 바
            SearchHeaderBar(
              resultCount: items.length,
              isDeadlineSort: provider.isDeadlineSort,
              onToggleSort: provider.toggleSort,
              selectedCategory: provider.selectedCategory,
            ),

            // 5. 검색 결과 목록 (로딩/오류/빈 결과/2열 그리드)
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

    // 2) 처음 로딩 오류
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

    // 4) 2열 카드 그리드 (HomeMaterialCard 재사용)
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
                  content: Text('${item.name} 상세 (준비 중)'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
          },
        );
      },
    );
  }
}
