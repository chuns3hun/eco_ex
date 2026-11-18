import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/home_texts.dart';
import '../../models/material.dart';
import '../../models/search_texts.dart';
import 'search_service.dart';

/// 자재 검색 화면의 상태 및 액션 관리. (PRD §3)
class SearchProvider extends ChangeNotifier {
  SearchProvider({
    SearchService? service,
    String initialCategory = SearchTexts.categoryAll,
    String initialQuery = '',
    bool autoStartTimer = true,
  }) : _service = service ?? SearchService(),
       _selectedCategory = initialCategory,
       _query = initialQuery {
    if (autoStartTimer) {
      _startTimer();
    }
  }

  final SearchService _service;
  Timer? _timer;

  String _query;
  String _selectedCategory;
  bool _isDeadlineSort = false;

  List<MaterialItem>? _items;
  bool _isLoading = false;
  String? _error;

  DateTime _now = DateTime.now();

  // ── Getter ────────────────────────────────────────────────────────────────
  String get query => _query;
  String get selectedCategory => _selectedCategory;
  bool get isDeadlineSort => _isDeadlineSort;

  List<MaterialItem> get items => _items ?? const [];
  bool get hasLoaded => _items != null;
  bool get isLoading => _isLoading;
  String? get error => _error;

  DateTime get now => _now;

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      _now = DateTime.now();
      notifyListeners();
    });
  }

  /// 검색 실행 (검색어, 카테고리, 정렬 반영)
  Future<void> search({
    String? query,
    String? category,
    bool? isDeadlineSort,
  }) async {
    if (query != null) {
      _query = query;
    }
    if (category != null) {
      _selectedCategory = category;
    }
    if (isDeadlineSort != null) {
      _isDeadlineSort = isDeadlineSort;
    }

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _items = await _service.search(
        q: _query,
        category: _selectedCategory,
        sort: _isDeadlineSort ? 'deadline' : null,
      );
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = HomeTexts.unknownError;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 당겨서 새로고침. 실패 시 에러 메시지 반환(스낵바용), 성공 시 null
  Future<String?> refresh() async {
    try {
      _items = await _service.search(
        q: _query,
        category: _selectedCategory,
        sort: _isDeadlineSort ? 'deadline' : null,
      );
      _error = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return HomeTexts.unknownError;
    }
  }

  /// 카테고리 변경 및 재검색
  void setCategory(String category) {
    if (_selectedCategory == category) return;
    _selectedCategory = category;
    search(category: category);
  }

  /// 마감 임박순 정렬 토글 및 재검색
  void toggleSort() {
    _isDeadlineSort = !_isDeadlineSort;
    search(isDeadlineSort: _isDeadlineSort);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
