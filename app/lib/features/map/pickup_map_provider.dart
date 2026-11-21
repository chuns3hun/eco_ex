import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/material.dart';
import '../../models/pickup_location_group.dart';
import '../../models/pickup_map_texts.dart';
import 'pickup_map_service.dart';

/// 수거 지도 화면의 데이터와 사용자 선택 상태를 관리한다.
class PickupMapProvider extends ChangeNotifier {
  PickupMapProvider({PickupMapService? service})
    : _service = service ?? PickupMapService();

  final PickupMapService _service;

  List<MaterialItem> _items = [];
  bool _hasLoaded = false;
  bool _isLoading = false;
  bool _isRefreshing = false;
  String? _error;

  String _query = '';
  String? _selectedCategory;
  String? _selectedLocation;

  List<MaterialItem> get items => List.unmodifiable(_items);
  bool get hasLoaded => _hasLoaded;
  bool get isLoading => _isLoading;
  bool get isRefreshing => _isRefreshing;
  String? get error => _error;

  String get query => _query;
  String? get selectedCategory => _selectedCategory;
  String? get selectedLocation => _selectedLocation;

  /// 검색어와 카테고리를 적용한 수거 장소 목록.
  List<PickupLocationGroup> get groups => PickupLocationGroup.filterAndGroup(
    items: _items,
    query: _query,
    category: _selectedCategory,
  );

  /// 현재 선택된 장소의 자재 목록.
  List<MaterialItem> get selectedMaterials {
    final location = _selectedLocation;
    if (location == null) return [];

    for (final group in groups) {
      if (group.location == location) {
        return group.materials;
      }
    }
    return [];
  }

  /// 최초 데이터 조회 및 다시 시도.
  Future<void> load() async {
    if (_isLoading) return;

    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      final result = await _service.fetchMaterials();
      _items = result;
      _hasLoaded = true;
      _syncSelectedLocation();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = PickupMapTexts.loadError;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// 새로고침: 기존 목록을 유지하면서 데이터를 다시 불러온다.
  /// 실패하면 오류 문구를 반환하여 화면에서 스낵바로 표시할 수 있다.
  Future<String?> refresh() async {
    if (_isRefreshing) return null;

    _isRefreshing = true;
    notifyListeners();

    try {
      final result = await _service.fetchMaterials();
      _items = result;
      _hasLoaded = true;
      _error = null;
      _syncSelectedLocation();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return PickupMapTexts.refreshError;
    } finally {
      _isRefreshing = false;
      notifyListeners();
    }
  }

  /// 수거 장소명 검색.
  void setQuery(String value) {
    _query = value;
    _syncSelectedLocation();
    notifyListeners();
  }

  /// 카테고리 선택. null은 전체.
  void setCategory(String? value) {
    _selectedCategory = value;
    _syncSelectedLocation();
    notifyListeners();
  }

  /// 지도 핀 선택.
  void selectLocation(String location) {
    if (!groups.any((group) => group.location == location)) return;

    _selectedLocation = location;
    notifyListeners();
  }

  /// 현재 필터 결과에 맞게 선택 장소를 유지하거나 첫 장소를 선택한다.
  void _syncSelectedLocation() {
    final available = groups;

    if (available.isEmpty) {
      _selectedLocation = null;
      return;
    }

    if (!available.any((group) => group.location == _selectedLocation)) {
      _selectedLocation = available.first.location;
    }
  }
}
