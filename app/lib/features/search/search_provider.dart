import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/material.dart';
import '../../models/search_texts.dart';
import 'search_service.dart';

/// 자재 상세 검색 화면의 상태 및 액션 관리.
class SearchProvider extends ChangeNotifier {
  SearchProvider({
    SearchService? service,
    String initialCategory = SearchTexts.categoryAll,
    String initialQuery = '',
    List<String>? initialRecentKeywords,
    bool autoStartTimer = true,
  }) : _service = service ?? SearchService(),
       _selectedCategory = initialCategory,
       _query = initialQuery,
       _recentKeywords = List.of(
         initialRecentKeywords ?? const ['트러스', 'LED', '의자', '합판'],
       ) {
    if (autoStartTimer) {
      _startTimer();
    }
  }

  final SearchService _service;
  Timer? _timer;

  String _query;
  String _selectedCategory;
  String _selectedGrade = SearchTexts.gradeAll;
  int? _minPrice;
  int? _maxPrice;
  String _selectedSort = SearchTexts.sortRecent;

  List<MaterialItem>? _items;
  bool _isLoading = false;
  String? _error;

  final List<String> _recentKeywords;
  DateTime _now = DateTime.now();

  // ── Getter ────────────────────────────────────────────────────────────────
  String get query => _query;
  String get selectedCategory => _selectedCategory;
  String get selectedGrade => _selectedGrade;
  int? get minPrice => _minPrice;
  int? get maxPrice => _maxPrice;
  String get selectedSort => _selectedSort;

  List<MaterialItem> get items => _items ?? const [];
  bool get hasLoaded => _items != null;
  bool get isLoading => _isLoading;
  String? get error => _error;

  List<String> get recentKeywords => List.unmodifiable(_recentKeywords);
  DateTime get now => _now;

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _now = DateTime.now();
      notifyListeners();
    });
  }

  /// 다중 조건 검색 실행
  Future<void> search({
    String? query,
    String? category,
    String? grade,
    int? minPrice,
    int? maxPrice,
    String? sort,
  }) async {
    if (query != null) {
      _query = query;
      addRecentKeyword(query);
    }
    if (category != null) _selectedCategory = category;
    if (grade != null) _selectedGrade = grade;
    if (minPrice != null) _minPrice = minPrice;
    if (maxPrice != null) _maxPrice = maxPrice;
    if (sort != null) _selectedSort = sort;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _items = await _service.search(
        q: _query,
        category: _selectedCategory,
        grade: _selectedGrade,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        sort: _selectedSort,
      );
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = SearchTexts.unknownError;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 당겨서 새로고침
  Future<String?> refresh() async {
    try {
      _items = await _service.search(
        q: _query,
        category: _selectedCategory,
        grade: _selectedGrade,
        minPrice: _minPrice,
        maxPrice: _maxPrice,
        sort: _selectedSort,
      );
      _error = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return SearchTexts.unknownError;
    }
  }

  /// 카테고리 변경
  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    search(category: category);
  }

  /// 상태 등급 변경
  void setGrade(String grade) {
    if (_selectedGrade == grade) return;
    _selectedGrade = grade;
    search(grade: grade);
  }

  /// 가격 범위 변경
  void setPriceRange(int? min, int? max) {
    _minPrice = min;
    _maxPrice = max;
    search(minPrice: min, maxPrice: max);
  }

  /// 가격 범위 초기화
  void resetPriceRange() {
    _minPrice = null;
    _maxPrice = null;
    search();
  }

  /// 정렬 변경
  void setSort(String sort) {
    if (_selectedSort == sort) return;
    _selectedSort = sort;
    search(sort: sort);
  }

  /// 최근 검색어 추가 (최대 5개, 중복 제거, 최신순)
  void addRecentKeyword(String keyword) {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty) return;

    _recentKeywords.remove(trimmed);
    _recentKeywords.insert(0, trimmed);
    if (_recentKeywords.length > 5) {
      _recentKeywords.removeRange(5, _recentKeywords.length);
    }
    notifyListeners();
  }

  /// 최근 검색어 개별 삭제
  void removeRecentKeyword(String keyword) {
    if (_recentKeywords.remove(keyword)) {
      notifyListeners();
    }
  }

  /// 최근 검색어 전체 삭제
  void clearRecentKeywords() {
    if (_recentKeywords.isNotEmpty) {
      _recentKeywords.clear();
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
