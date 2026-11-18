import '../../core/api_client.dart';
import '../../features/order/dummy_order_store.dart';
import '../../models/member_type.dart';
import '../../models/order_item.dart';
import '../../models/user_info.dart';

/// 마이페이지 서비스. (PRD 9장, API 명세 #5, #12)
///
/// - 더미 모드 (`useDummy: true`): `DummyOrderStore` + 하드코딩 `UserInfo` 반환
/// - 실제 모드: `ApiClient` 를 통해 서버 호출
class MypageService {
  MypageService({
    ApiClient? apiClient,
    bool? useDummy,
    Duration? dummyDelay,
  })  : _apiClient = apiClient ?? ApiClient(),
        _useDummy = useDummy ?? const bool.fromEnvironment('DUMMY', defaultValue: true),
        _dummyDelay = dummyDelay ?? const Duration(milliseconds: 500);

  final ApiClient _apiClient;
  final bool _useDummy;
  final Duration _dummyDelay;

  // ── 더미 개인 프로필 ──────────────────────────────────────────────
  static const UserInfo _dummyIndividual = UserInfo(
    memberType: MemberType.individual,
    memberId: 1,
    name: '김에코',
    email: 'personal@ecoex.com',
    interestRegion: '경기',
    interestCategory: '가구',
  );

  // ── 더미 기업 프로필 ──────────────────────────────────────────────
  static const UserInfo _dummyCompany = UserInfo(
    memberType: MemberType.company,
    memberId: 1,
    name: '(주)그린전시',
    email: 'company@ecoex.com',
    companyName: '(주)그린전시',
    managerName: '박대표',
    industry: '공간 · 인테리어 전시',
    businessNumber: '123-45-67890',
  );

  /// 내 정보 가져오기. (`GET /api/v1/auth/me/`, API 명세 #5)
  Future<UserInfo> fetchProfile({required bool isCompany}) async {
    if (_useDummy) {
      await Future<void>.delayed(_dummyDelay);
      return isCompany ? _dummyCompany : _dummyIndividual;
    }
    final json = await _apiClient.get('/auth/me/');
    return UserInfo.fromJson(json);
  }

  /// 내 주문 목록 가져오기. (`GET /api/v1/orders/`, API 명세 #12)
  Future<List<OrderItem>> fetchOrders({required DummyMember buyer}) async {
    if (_useDummy) {
      await Future<void>.delayed(_dummyDelay);
      final jsonList = DummyOrderStore.mine(buyer);
      return OrderItem.listFromJson(jsonList);
    }
    final json = await _apiClient.get('/orders/');
    return OrderItem.listFromJson(json);
  }
}
