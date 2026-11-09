import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 로그인 토큰을 기기 안에 암호화해서 저장한다.
/// (Android: Keystore, iOS: Keychain) 앱을 껐다 켜도 남아 있다.
class TokenStorage {
  static const _accessKey = 'access_token';
  static const _refreshKey = 'refresh_token';
  static const _memberTypeKey = 'member_type';

  final FlutterSecureStorage _storage = const FlutterSecureStorage();

  Future<void> save({
    required String accessToken,
    required String refreshToken,
    required String memberType,
  }) async {
    await _storage.write(key: _accessKey, value: accessToken);
    await _storage.write(key: _refreshKey, value: refreshToken);
    await _storage.write(key: _memberTypeKey, value: memberType);
  }

  Future<String?> readAccessToken() => _storage.read(key: _accessKey);

  Future<String?> readRefreshToken() => _storage.read(key: _refreshKey);

  Future<void> clear() async {
    await _storage.delete(key: _accessKey);
    await _storage.delete(key: _refreshKey);
    await _storage.delete(key: _memberTypeKey);
  }
}
