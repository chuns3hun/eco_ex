import 'package:flutter/foundation.dart';

import '../../features/auth/auth_provider.dart';
import '../../features/order/dummy_order_store.dart';
import '../../models/member_type.dart';
import '../../models/order_item.dart';
import '../../models/user_info.dart';
import 'mypage_service.dart';

/// 마이페이지 상태 관리. (PRD 9장)
///
/// - `load()`: 프로필 + 주문을 병렬로 불러온다.
/// - `refresh()`: 재호출 — 성공 시 null, 실패 시 오류 메시지(SnackBar 용)를 반환한다.
/// - 로그아웃: `AuthProvider.logout()` 을 호출한 뒤 `onLoggedOut` 콜백을 실행한다.
class MypageProvider extends ChangeNotifier {
  MypageProvider({
    required this.auth,
    MypageService? service,
    this.onLoggedOut,
  })  : _service = service ?? MypageService();

  final AuthProvider auth;
  final MypageService _service;

  /// 로그아웃 성공 뒤 화면 전환 콜백
  final VoidCallback? onLoggedOut;

  // ── 상태 ──────────────────────────────────────────────────────────
  bool _loading = false;
  String? _error;
  UserInfo? _profile;
  List<OrderItem> _orders = const [];

  bool get loading => _loading;
  String? get error => _error;
  UserInfo? get profile => _profile;
  List<OrderItem> get orders => _orders;
  bool get isCompany => auth.isCompany;

  // ── 초기 로드 ─────────────────────────────────────────────────────

  /// 화면 최초 진입 시 호출. 오류는 `error` 필드에 보관 (에러 위젯 표시용)
  Future<void> load() async {
    _setLoading(true);
    _error = null;
    try {
      await _fetchAll();
    } catch (e) {
      _error = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  // ── 새로고침 ──────────────────────────────────────────────────────

  /// RefreshIndicator / 재시도 버튼에서 호출.
  /// 성공 시 null, 실패 시 SnackBar 에 보여 줄 오류 문자열 반환.
  Future<String?> refresh() async {
    try {
      await _fetchAll();
      _error = null;
      notifyListeners();
      return null;
    } catch (e) {
      return e.toString();
    }
  }

  // ── 로그아웃 ──────────────────────────────────────────────────────

  /// 로그아웃. 토큰 삭제 후 `onLoggedOut` 호출.
  Future<void> logout() async {
    await auth.logout();
    onLoggedOut?.call();
  }

  // ── 내부 ──────────────────────────────────────────────────────────

  Future<void> _fetchAll() async {
    final buyer = _makeBuyer();
    final results = await Future.wait([
      _service.fetchProfile(isCompany: auth.isCompany),
      _service.fetchOrders(buyer: buyer),
    ]);
    _profile = results[0] as UserInfo;
    _orders = results[1] as List<OrderItem>;
  }

  DummyMember _makeBuyer() {
    final type = auth.memberType ?? MemberType.individual;
    final id = auth.memberId ?? 1;
    final name = auth.name ?? '';
    return (type: type, id: id, name: name);
  }

  void _setLoading(bool value) {
    _loading = value;
    notifyListeners();
  }
}
