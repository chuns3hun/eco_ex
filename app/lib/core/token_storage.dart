import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// 로그인 토큰(access, refresh)을 폰에 암호화해서 저장한다. (PRD 3-d)
/// 안드로이드는 Keystore, iOS는 Keychain을 쓴다.
/// 토큰 저장·읽기·삭제는 이 파일에서만 한다.
class TokenStorage {
  TokenStorage({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  static const String accessKey = 'access_token';
  static const String refreshKey = 'refresh_token';

  /// 로그인하면 받은 토큰 두 개를 저장한다.
  Future<void> saveTokens({
    required String access,
    required String refresh,
  }) async {
    await _storage.write(key: accessKey, value: access);
    await _storage.write(key: refreshKey, value: refresh);
  }

  /// 서버 요청에 붙일 access 토큰. 없으면 null.
  Future<String?> readAccessToken() => _storage.read(key: accessKey);

  /// access 토큰을 다시 받을 때 쓰는 refresh 토큰. 없으면 null.
  Future<String?> readRefreshToken() => _storage.read(key: refreshKey);

  /// 로그아웃하면 저장한 토큰을 지운다.
  Future<void> deleteTokens() async {
    await _storage.delete(key: accessKey);
    await _storage.delete(key: refreshKey);
  }
}
