import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/material_item.dart';
import '../../models/sale_type.dart';
import 'home_service.dart';

/// 홈(자재 목록) 상태
/// - loading: 처음 불러오는 중 (아직 목록 없음)
/// - error: 처음 불러오기 실패 (목록 없음) → "다시 시도"
/// - loaded: 목록 있음 (비어 있을 수도 있음)
enum HomeStatus { loading, error, loaded }

class HomeProvider extends ChangeNotifier {
  HomeProvider({HomeService? service}) : _service = service ?? HomeService();

  final HomeService _service;

  HomeStatus status = HomeStatus.loading;
  String? errorMessage;
  List<MaterialItem> items = const [];

  /// 전시 자재 (정가) — 서버 순서(최신 등록순) 그대로
  List<MaterialItem> get fixedItems => [
    for (final m in items)
      if (m.saleType == SaleType.fixed) m,
  ];

  /// 전시장 소품 (타임세일)
  List<MaterialItem> get timesaleItems => [
    for (final m in items)
      if (m.saleType == SaleType.timesale) m,
  ];

  /// 처음 불러오기 / "다시 시도". 실패하면 오류 화면.
  Future<void> load() async {
    status = HomeStatus.loading;
    errorMessage = null;
    notifyListeners();

    try {
      items = await _service.fetchMaterials();
      status = HomeStatus.loaded;
    } catch (e) {
      errorMessage = e is ApiException ? e.message : '자재 목록을 불러오지 못했어요.';
      status = HomeStatus.error;
    }
    notifyListeners();
  }

  /// 당겨서 새로고침. 성공하면 true.
  /// 이미 목록이 있으면 실패해도 목록은 그대로 두고 false만 돌려준다. (화면이 안내를 띄운다)
  Future<bool> refresh() async {
    try {
      items = await _service.fetchMaterials();
      status = HomeStatus.loaded;
      errorMessage = null;
      notifyListeners();
      return true;
    } catch (e) {
      errorMessage = e is ApiException ? e.message : '자재 목록을 불러오지 못했어요.';
      if (status != HomeStatus.loaded) status = HomeStatus.error;
      notifyListeners();
      return false;
    }
  }
}
