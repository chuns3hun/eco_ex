import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:app/core/api_client.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/features/mypage/mypage_provider.dart';
import 'package:app/features/mypage/mypage_service.dart';
import 'package:app/models/member_type.dart';
import 'package:app/models/order_item.dart';
import 'package:app/models/user_info.dart';

// ── 가짜 서비스 ──────────────────────────────────────────────────────────────

class _OkService extends MypageService {
  _OkService() : super(dummyDelay: Duration.zero, useDummy: false);

  @override
  Future<UserInfo> fetchProfile({required bool isCompany}) async =>
      const UserInfo(
        memberType: MemberType.individual,
        memberId: 1,
        name: '테스트유저',
        email: 'test@example.com',
      );

  @override
  Future<List<OrderItem>> fetchOrders({required dynamic buyer}) async =>
      const [];
}

class _FailService extends MypageService {
  _FailService() : super(dummyDelay: Duration.zero, useDummy: false);

  @override
  Future<UserInfo> fetchProfile({required bool isCompany}) async =>
      throw const ApiException('서버 오류');

  @override
  Future<List<OrderItem>> fetchOrders({required dynamic buyer}) async =>
      throw const ApiException('서버 오류');
}

/// ApiException이 아닌 오류 (연결 끊김 등)
class _BrokenService extends MypageService {
  _BrokenService() : super(dummyDelay: Duration.zero, useDummy: false);

  @override
  Future<UserInfo> fetchProfile({required bool isCompany}) async =>
      throw Exception('알 수 없는 오류');
}

/// 주문 목록을 불렀는지 기록하는 서비스
class _CountService extends _OkService {
  int orderCalls = 0;

  @override
  Future<List<OrderItem>> fetchOrders({required dynamic buyer}) async {
    orderCalls++;
    return const [];
  }
}

// ── 테스트 ───────────────────────────────────────────────────────────────────

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  AuthProvider makeAuth({bool isCompany = false}) {
    final auth = AuthProvider();
    auth.setMember(
      memberType: isCompany ? MemberType.company : MemberType.individual,
      memberId: 1,
      name: '테스트',
    );
    return auth;
  }

  group('MypageProvider.load()', () {
    test('성공 시 loading → false, profile/orders 채워짐', () async {
      final auth = makeAuth();
      final provider = MypageProvider(auth: auth, service: _OkService());

      expect(provider.loading, isFalse);
      expect(provider.profile, isNull);

      await provider.load();

      expect(provider.loading, isFalse);
      expect(provider.error, isNull);
      expect(provider.profile, isNotNull);
      expect(provider.profile!.name, '테스트유저');
      expect(provider.orders, isEmpty);
    });

    test('실패 시 error 에 ApiException 메시지가 담긴다', () async {
      final auth = makeAuth();
      final provider = MypageProvider(auth: auth, service: _FailService());

      await provider.load();

      expect(provider.loading, isFalse);
      expect(provider.error, '서버 오류');
      expect(provider.profile, isNull);
    });

    test('그 밖의 오류는 연결 오류 문구', () async {
      final auth = makeAuth();
      final provider = MypageProvider(auth: auth, service: _BrokenService());

      await provider.load();

      expect(provider.error, ApiClient.connectionError);
    });

    test('로그인 정보가 없으면 주문을 불러오지 않는다', () async {
      final service = _CountService();
      final provider = MypageProvider(auth: AuthProvider(), service: service);

      await provider.load();

      expect(service.orderCalls, 0);
      expect(provider.orders, isEmpty);
    });
  });

  group('MypageProvider.refresh()', () {
    test('성공 시 null 반환, error 초기화', () async {
      final auth = makeAuth();
      final provider = MypageProvider(auth: auth, service: _OkService());

      final result = await provider.refresh();

      expect(result, isNull);
      expect(provider.error, isNull);
      expect(provider.profile, isNotNull);
    });

    test('실패 시 오류 메시지 문자열 반환', () async {
      final auth = makeAuth();
      final provider = MypageProvider(auth: auth, service: _FailService());

      final result = await provider.refresh();

      expect(result, '서버 오류');
    });

    test('그 밖의 오류는 연결 오류 문구 반환', () async {
      final auth = makeAuth();
      final provider = MypageProvider(auth: auth, service: _BrokenService());

      expect(await provider.refresh(), ApiClient.connectionError);
    });
  });

  group('MypageProvider.isCompany', () {
    test('AuthProvider 가 기업 회원이면 isCompany == true', () {
      final auth = makeAuth(isCompany: true);
      final provider = MypageProvider(auth: auth, service: _OkService());

      expect(provider.isCompany, isTrue);
    });

    test('AuthProvider 가 개인 회원이면 isCompany == false', () {
      final auth = makeAuth();
      final provider = MypageProvider(auth: auth, service: _OkService());

      expect(provider.isCompany, isFalse);
    });
  });

  group('MypageProvider.logout()', () {
    test('logout 호출 시 onLoggedOut 콜백이 실행된다', () async {
      final auth = makeAuth();
      var callbackFired = false;
      final provider = MypageProvider(
        auth: auth,
        service: _OkService(),
        onLoggedOut: () => callbackFired = true,
      );

      await provider.logout();

      expect(callbackFired, isTrue);
      expect(auth.isLoggedIn, isFalse);
    });
  });
}
