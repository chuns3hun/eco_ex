import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/home_texts.dart';
import '../../models/material.dart';
import 'home_service.dart';

/// 앱 홈 화면의 상태와 이벤트. (앱 홈 PRD 3장)
/// - 상태: 자재 목록, 처음 불러오는 중, 처음 불러오기 오류
/// - 이벤트: 처음 불러오기(load), 당겨서 새로고침(refresh)
class HomeProvider extends ChangeNotifier {
  HomeProvider({HomeService? service}) : _service = service ?? HomeService();

  final HomeService _service;

  /// 불러온 자재. 아직 한 번도 못 불러왔으면 null
  List<MaterialItem>? _items;

  bool _isLoading = false;
  String? _error;

  /// 처음 불러오는 중 (가운데 로딩 표시)
  bool get isLoading => _isLoading;

  /// 처음 불러오기 실패 문구 (가운데 안내 + 다시 시도)
  String? get error => _error;

  /// 목록을 한 번이라도 불러왔는지
  bool get hasLoaded => _items != null;

  /// 전시 자재(정가)
  List<MaterialItem> get fixedItems => [
    for (final item in _items ?? <MaterialItem>[])
      if (item.timesale == null) item,
  ];

  /// 전시장 소품(타임세일)
  List<MaterialItem> get timesaleItems => [
    for (final item in _items ?? <MaterialItem>[])
      if (item.timesale != null) item,
  ];

  /// 남은 시간이 24시간 미만인 타임세일이 있는지 (있으면 화면이 1초마다 다시 그린다)
  /// 막 마감된 것도 한 번 더 그려 "마감"으로 바꾼다.
  bool hasCountdown(DateTime now) {
    for (final item in timesaleItems) {
      final left = item.timesale!.deadline.difference(now);
      if (left < const Duration(hours: 24) &&
          left > const Duration(seconds: -2)) {
        return true;
      }
    }
    return false;
  }

  /// 처음 불러오기 (화면이 생길 때, "다시 시도"를 누를 때)
  Future<void> load() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _items = await _service.fetchMaterials();
    } on ApiException catch (e) {
      _error = e.message;
    } catch (_) {
      _error = HomeTexts.unknownError;
    }
    _isLoading = false;
    notifyListeners();
  }

  /// 당겨서 새로고침. 실패하면 목록은 그대로 두고 안내 문구를 돌려준다. 성공하면 null
  Future<String?> refresh() async {
    try {
      _items = await _service.fetchMaterials();
      _error = null;
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return HomeTexts.unknownError;
    }
  }
}
