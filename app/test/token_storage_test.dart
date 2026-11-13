import 'package:app/core/api_client.dart';
import 'package:app/core/token_storage.dart';
import 'package:app/features/auth/auth_provider.dart';
import 'package:app/models/member_type.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  group('TokenStorage', () {
    test('처음에는 저장된 토큰이 없다', () async {
      final storage = TokenStorage();
      expect(await storage.readAccessToken(), isNull);
      expect(await storage.readRefreshToken(), isNull);
    });

    test('저장 → 읽기 → 삭제', () async {
      final storage = TokenStorage();

      await storage.saveTokens(access: 'access-1', refresh: 'refresh-1');
      expect(await storage.readAccessToken(), 'access-1');
      expect(await storage.readRefreshToken(), 'refresh-1');

      await storage.deleteTokens();
      expect(await storage.readAccessToken(), isNull);
      expect(await storage.readRefreshToken(), isNull);
    });
  });

  group('AuthProvider 로그인·로그아웃', () {
    test('로그인하면 토큰을 저장하고 회원 정보를 알린다', () async {
      final storage = TokenStorage();
      final auth = AuthProvider(tokenStorage: storage);
      var notified = 0;
      auth.addListener(() => notified++);

      await auth.login(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        memberType: MemberType.company,
        memberId: 3,
        name: '에코기업',
      );

      expect(await storage.readAccessToken(), 'access-1');
      expect(await storage.readRefreshToken(), 'refresh-1');
      expect(auth.isLoggedIn, isTrue);
      expect(auth.isCompany, isTrue);
      expect(auth.name, '에코기업');
      expect(auth.memberId, 3);
      expect(notified, 1);
    });

    test('로그아웃하면 토큰을 지우고 회원 정보를 비운다', () async {
      final storage = TokenStorage();
      final auth = AuthProvider(tokenStorage: storage);
      await auth.login(
        accessToken: 'access-1',
        refreshToken: 'refresh-1',
        memberType: MemberType.individual,
        memberId: 5,
        name: '홍길동',
      );

      await auth.logout();

      expect(await storage.readAccessToken(), isNull);
      expect(await storage.readRefreshToken(), isNull);
      expect(auth.isLoggedIn, isFalse);
      expect(auth.memberType, isNull);
      expect(auth.name, isNull);
      expect(auth.memberId, isNull);
    });
  });

  test('로그인 후 서버 요청에 저장한 토큰이 붙고, 로그아웃하면 빠진다', () async {
    final seen = <String?>[];
    final client = ApiClient(
      client: MockClient((request) async {
        seen.add(request.headers['Authorization']);
        return http.Response('{}', 200);
      }),
    );
    final auth = AuthProvider();

    await auth.login(
      accessToken: 'access-1',
      refreshToken: 'refresh-1',
      memberType: MemberType.company,
      memberId: 3,
      name: '에코기업',
    );
    await client.get('/me/');
    await auth.logout();
    await client.get('/me/');

    expect(seen, ['Bearer access-1', null]);
  });
}
