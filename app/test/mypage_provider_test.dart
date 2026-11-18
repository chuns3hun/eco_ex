import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';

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
  Future<UserInfo> fetchProfile({required bool isCompany}) async => const UserInfo(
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
      throw Exception('서버 오류');

  @override
  Future<List<OrderItem>> fetchOrders({required dynamic buyer}) async =>
      throw Exception('서버 오류');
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

    test('실패 시 error 에 메시지가 담긴다', () async {
      final auth = makeAuth();
      final provider = MypageProvider(auth: auth, service: _FailService());

      await provider.load();

      expect(provider.loading, isFalse);
      expect(provider.error, isNotNull);
      expect(provider.profile, isNull);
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

      expect(result, isNotNull);
      expect(result, contains('서버 오류'));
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
