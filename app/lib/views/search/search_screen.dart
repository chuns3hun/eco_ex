import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../models/material.dart';
import '../home/home_widgets.dart';
import 'search_widgets.dart';

/// 자재 상세 검색 메인 화면 (2단계: 레이아웃 및 UI 위젯)
class SearchScreen extends StatefulWidget {
  const SearchScreen({
    super.key,
    this.initialCategory = '전체',
    this.initialQuery = '',
  });

  final String initialCategory;
  final String initialQuery;

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  late final TextEditingController _searchController;
  late String _selectedCategory;
  String _selectedGrade = '전체';
  int? _minPrice;
  int? _maxPrice;
  String _selectedSort = '최근 등록 순';
  Timer? _timer;

  // 최근 검색어 샘플
  List<String> _recentKeywords = ['트러스', 'LED', '의자', '합판'];

  // 카테고리 및 상태 등급 옵션
  static const List<String> _categories = [
    '전체',
    ...MaterialCategory.all, // ['목재', '금속', '가전', '가구', '물류']
  ];
  static const List<String> _grades = ['전체', 'A등급', 'B등급', 'C등급'];
  static const List<String> _sortOptions = [
    '최근 등록 순',
    '마감 임박순',
    '가격 낮은 순',
    '가격 높은 순',
  ];

  // 2단계 UI 확인용 샘플 자재
  late List<MaterialItem> _sampleMaterials;

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _searchController = TextEditingController(text: widget.initialQuery);
    _loadSampleMaterials();

    // 타임세일 1초 타이머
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
    final now = DateTime.now();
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
          startAt: now.subtract(const Duration(hours: 3)),
          deadline: now.add(const Duration(hours: 5, minutes: 30)),
          isEnded: false,
        ),
      ),
      MaterialItem(
        materialId: 5,
        name: '화이트 라운지 체어 · 4개 세트',
        category: '가구',
        conditionGrade: 'B',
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
          startAt: now.subtract(const Duration(hours: 2)),
          deadline: now.add(const Duration(days: 2)),
          isEnded: false,
        ),
      ),
      MaterialItem(
        materialId: 1,
        name: 'MDF 합판 패널 · 18T',
        category: '목재',
        conditionGrade: 'C',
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

  void _openPriceFilter() {
    PriceRangeBottomSheet.show(
      context,
      initialMinPrice: _minPrice,
      initialMaxPrice: _maxPrice,
      onApply: (min, max) => setState(() {
        _minPrice = min;
        _maxPrice = max;
      }),
      onReset: () => setState(() {
        _minPrice = null;
        _maxPrice = null;
      }),
    );
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();

    // 2단계 UI 확인용 인라인 필터링
    final filtered = _sampleMaterials.where((item) {
      if (_selectedCategory != '전체' && item.category != _selectedCategory) {
        return false;
      }
      if (_selectedGrade != '전체') {
        final gradeLetter = _selectedGrade.replaceAll('등급', '');
        if (item.conditionGrade != gradeLetter) return false;
      }
      final price = item.currentPrice ?? item.price ?? 0;
      if (_minPrice != null && price < _minPrice!) return false;
      if (_maxPrice != null && price > _maxPrice!) return false;

      final query = _searchController.text.trim();
      if (query.isNotEmpty && !item.name.contains(query)) return false;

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
            const SizedBox(height: 10),

            // 2. 가로 카테고리 칩 바
            CategoryChipBar(
              categories: _categories,
              selectedCategory: _selectedCategory,
              onSelected: (cat) => setState(() => _selectedCategory = cat),
            ),
            const SizedBox(height: 10),

            // 3. 상태 등급 & 가격 상세 필터 바
            DetailFilterBar(
              grades: _grades,
              selectedGrade: _selectedGrade,
              onGradeSelected: (grade) =>
                  setState(() => _selectedGrade = grade),
              minPrice: _minPrice,
              maxPrice: _maxPrice,
              onTapPriceFilter: _openPriceFilter,
            ),

            // 4. 최근 검색어 (검색창이 비어있을 때 표시)
            if (_searchController.text.isEmpty && _recentKeywords.isNotEmpty)
              RecentKeywordsBar(
                keywords: _recentKeywords,
                onTapKeyword: (kw) {
                  _searchController.text = kw;
                  _onSearch(kw);
                },
                onRemoveKeyword: (kw) =>
                    setState(() => _recentKeywords.remove(kw)),
                onClearAll: () => setState(() => _recentKeywords.clear()),
              ),

            // 5. 결과 건수 및 정렬 드롭다운 헤더
            SearchHeaderBar(
              resultCount: filtered.length,
              sortOptions: _sortOptions,
              selectedSort: _selectedSort,
              onSortChanged: (sort) => setState(() => _selectedSort = sort),
              categoryName: _selectedCategory,
            ),

            // 6. 결과 2열 그리드 (HomeMaterialCard 재사용)
            Expanded(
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
          ],
        ),
      ),
    );
  }
}
