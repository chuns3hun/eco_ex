import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';
import '../../models/material_create_request.dart';
import '../../models/material_item.dart';
import '../../models/pickup_slot.dart';
import 'sell_service.dart';

/// 판매 등록 상태를 관리한다.
///
/// 등록은 API 두 번이다: ① 자재 등록 → ② 수거 슬롯 등록
/// 자재를 지우는 API가 없어서 ①은 되돌릴 수 없다. 그래서
/// - ①이 성공하면 만든 자재(createdMaterial)를 기억해 두고,
/// - ②만 실패하면 다음 시도 때 ①을 건너뛰고 ②만 다시 보낸다. (자재가 두 번 만들어지지 않게)
class SellProvider extends ChangeNotifier {
  SellProvider({SellService? service, TokenStorage? storage})
    : _service = service ?? SellService(),
      _storage = storage ?? TokenStorage();

  final SellService _service;
  final TokenStorage _storage;

  bool isLoading = false;
  String? errorMessage;
  MaterialItem? createdMaterial; // ①까지 성공했으면 값이 있다
  List<PickupSlot> createdSlots = const [];

  /// ①은 성공했고 ②만 남은 상태 → 화면은 자재 칸을 잠그고 수거 시간만 다시 등록하게 한다.
  bool get needsSlotRetry => createdMaterial != null && createdSlots.isEmpty;

  /// ① 자재 등록(이미 했으면 건너뜀) → ② 수거 슬롯 등록. 둘 다 성공하면 true.
  Future<bool> submit(
    MaterialCreateRequest request,
    List<DateTime> pickupTimes,
  ) async {
    _setLoading(true);
    try {
      final token = await _storage.readAccessToken();
      if (token == null) {
        throw const ApiException('로그인 정보가 없습니다. 다시 로그인해 주세요.');
      }

      createdMaterial ??= await _service.createMaterial(request, token);
      createdSlots = await _service.createPickupSlots(
        createdMaterial!.materialId,
        pickupTimes,
        token,
      );
      return true;
    } on ApiException catch (e) {
      errorMessage = _message(e);
      return false;
    } catch (_) {
      errorMessage = '등록 중 문제가 생겼습니다. 다시 시도해 주세요.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// 실패 이유. (② 수거 슬롯만 실패한 경우는 화면 위쪽 안내 상자에 이 이유를 함께 보여 준다)
  String _message(ApiException e) {
    if (e.statusCode == 401) return '로그인이 만료되었어요. 다시 로그인해 주세요.';
    return e.message;
  }

  void _setLoading(bool value) {
    isLoading = value;
    if (value) errorMessage = null;
    notifyListeners();
  }
}
