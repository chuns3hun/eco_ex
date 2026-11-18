import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/material.dart';
import '../home/home_widgets.dart';
import 'search_widgets.dart';

/// 자재 검색 메인 화면. (docs/figma/search.png, PRD 4장)
/// 검색어, 카테고리 필터, 마감 임박순 정렬로 자재를 탐색한다.
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialCategory = '전체',
    this.initialQuery = '',
  });

  /// 홈 화면 등에서 카테고리를 눌러 진입할 때의 초기 카테고리
  final String initialCategory;

  /// 초기 검색어
  final String initialQuery;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _searchController;
  late String _selectedCategory;
  bool _isDeadlineSort = false;
  Timer? _timer;

  // 2단계 레이아웃용 최근 검색어 목록
  List<String> _recentKeywords = ['트러스', '라운지 체어', 'LED'];

  // 2단계 레이아웃용 예시 자재 목록
  late List<MaterialItem> _sampleMaterials;

  static const List<String> _categories = [
    '전체',
    ...MaterialCategory.all, // ['목재', '금속', '가전', '가구', '물류']
  ];

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _searchController = TextEditingController(text: widget.initialQuery);

    _loadSampleMaterials();

    // 타임세일 실시간 남은 시간 갱신용 1초 타이머 (앱 홈과 동일)
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _loadSampleMaterials() {
    // 2단계 레이아웃 확인용 예시 자재 (HomeMaterialCard 재사용)
    _sampleMaterials = [
      MaterialItem(
        materialId: 7,
        name: '알루미늄 트러스 300각',
        category: '금속',
        conditionGrade: 'A',
        saleType: SaleType.fixed,
        quantity: 12,
        weightKg: 120.5,
        originPrice: 1320000,
        price: 726000,
        currentPrice: 726000,
        photoUrl: null,
        pickupLocation: 'KINTEX 제1전시장 4홀',
        sellerId: 1,
        sellerName: '그린스테이지',
        timesale: null,
      ),
      MaterialItem(
        materialId: 4,
        name: 'LED 스포트라이트',
        category: '가전',
        conditionGrade: 'A',
        saleType: SaleType.timesale,
        quantity: 8,
        weightKg: 6.0,
        originPrice: 300000,
        price: null,
        currentPrice: 85000,
        photoUrl: null,
        pickupLocation: 'KINTEX 제1전시장 4홀',
        sellerId: 1,
        sellerName: '그린스테이지',
        timesale: MaterialTimesale(
          startPrice: 180000,
          minPrice: 50000,
          dropPerHour: 5000,
          startAt: DateTime.now().subtract(const Duration(hours: 3)),
          deadline: DateTime.now().add(const Duration(hours: 5, minutes: 30)),
          isEnded: false,
        ),
      ),
      MaterialItem(
        materialId: 5,
        name: '화이트 라운지 체어 · 4개 세트',
        category: '가구',
        conditionGrade: 'A',
        saleType: SaleType.timesale,
        quantity: 4,
        weightKg: 16.0,
        originPrice: 400000,
        price: null,
        currentPrice: 160000,
        photoUrl: null,
        pickupLocation: 'KINTEX 제1전시장 2홀',
        sellerId: 1,
        sellerName: '그린스테이지',
        timesale: MaterialTimesale(
          startPrice: 280000,
          minPrice: 100000,
          dropPerHour: 10000,
          startAt: DateTime.now().subtract(const Duration(hours: 2)),
          deadline: DateTime.now().add(const Duration(days: 2)),
          isEnded: false,
        ),
      ),
      MaterialItem(
        materialId: 1,
        name: 'MDF 합판 패널 · 18T',
        category: '목재',
        conditionGrade: 'B',
        saleType: SaleType.fixed,
        quantity: 24,
        weightKg: 180.0,
        originPrice: 480000,
        price: 264000,
        currentPrice: 264000,
        photoUrl: null,
        pickupLocation: 'KINTEX 제1전시장 3홀',
        sellerId: 2,
        sellerName: '(주)에코목재',
        timesale: null,
      ),
    ];
  }

  void _onSearch(String query) {
    final trimmed = query.trim();
    if (trimmed.isNotEmpty && !_recentKeywords.contains(trimmed)) {
      setState(() {
        _recentKeywords = [trimmed, ..._recentKeywords.take(4)];
      });
    }
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
    });
  }

  void _onToggleSort() {
    setState(() {
      _isDeadlineSort = !_isDeadlineSort;
    });
  }

  void _onSelectKeyword(String keyword) {
    _searchController.text = keyword;
    _onSearch(keyword);
  }

  void _onRemoveKeyword(String keyword) {
    setState(() {
      _recentKeywords.remove(keyword);
    });
  }

  void _onClearAllKeywords() {
    setState(() {
      _recentKeywords.clear();
    });
  }

  Future<void> _onRefresh() async {
    await Future.delayed(const Duration(milliseconds: 500));
    if (mounted) setState(() => _loadSampleMaterials());
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    // 2단계 필터링 예시 (카테고리 선택 반영)
    final filtered = _sampleMaterials.where((item) {
      if (_selectedCategory != '전체' && item.category != _selectedCategory) {
        return false;
      }
      final query = _searchController.text.trim();
      if (query.isNotEmpty && !item.name.contains(query)) {
        return false;
      }
      return true;
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 8),
            // 1. 상단 검색바
            SearchInputField(
              controller: _searchController,
              onSubmitted: _onSearch,
              onClear: () {
                _searchController.clear();
                setState(() {});
              },
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),

            // 2. 가로 카테고리 칩 바
            CategoryChipBar(
              categories: _categories,
              selectedCategory: _selectedCategory,
              onSelected: _onCategorySelected,
            ),

            // 3. 최근 검색어 (검색창이 비어있을 때 표시)
            if (_searchController.text.isEmpty && _recentKeywords.isNotEmpty)
              RecentKeywordsBar(
                keywords: _recentKeywords,
                onTapKeyword: _onSelectKeyword,
                onRemoveKeyword: _onRemoveKeyword,
                onClearAll: _onClearAllKeywords,
              ),

            // 4. 결과 건수 및 마감 임박순 토글 바
            SearchHeaderBar(
              resultCount: filtered.length,
              isDeadlineSort: _isDeadlineSort,
              onToggleSort: _onToggleSort,
              categoryName: _selectedCategory,
            ),

            // 5. 검색 결과 그리드 (HomeMaterialCard 재사용)
            Expanded(
              child: RefreshIndicator(
                color: AppTheme.primary,
                onRefresh: _onRefresh,
                child: filtered.isEmpty
                    ? const SingleChildScrollView(
                        physics: AlwaysScrollableScrollPhysics(),
                        child: EmptySearchResultWidget(),
                      )
                    : GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 16,
                          childAspectRatio: 0.65,
                        ),
                        itemCount: filtered.length,
                        itemBuilder: (context, index) {
                          final item = filtered[index];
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
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
