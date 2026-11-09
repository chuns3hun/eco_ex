import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../core/token_storage.dart';
import '../../models/login_result.dart';
import '../../models/member_info.dart';
import '../../models/member_type.dart';
import 'auth_service.dart';

/// 로그인 상태를 관리한다. 화면은 이 값을 보고 다시 그려진다.
/// - isLoading: 서버 응답을 기다리는 중인지 (버튼에 로딩 표시)
/// - errorMessage: 실패했을 때 보여 줄 메시지
/// - currentMember: 로그인한 회원 (없으면 null)
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthService? service, TokenStorage? storage})
      : _service = service ?? AuthService(),
        _storage = storage ?? TokenStorage();

  final AuthService _service;
  final TokenStorage _storage;

  bool isLoading = false;
  String? errorMessage;
  LoginResult? currentMember;

  /// 성공하면 true, 실패하면 false를 돌려주고 errorMessage를 채운다.
  Future<bool> login({
    required MemberType memberType,
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final result = await _service.login(
        memberType: memberType,
        email: email,
        password: password,
      );
      await _storage.save(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        memberType: result.memberType.apiValue,
      );
      currentMember = result;
      return true;
    } on ApiException catch (e) {
      errorMessage = e.message;
      return false;
    } catch (_) {
      errorMessage = '로그인 중 문제가 생겼습니다. 다시 시도해 주세요.';
      return false;
    } finally {
      _setLoading(false);
    }
  }

  /// 저장된 access 토큰으로 내 정보를 가져온다. (토큰이 제대로 쓰이는지 확인용)
  Future<MemberInfo> fetchMe() async {
    final token = await _storage.readAccessToken();
    if (token == null) {
      throw const ApiException('저장된 로그인 정보가 없습니다. 다시 로그인해 주세요.');
    }
    return _service.fetchMe(token);
  }

  Future<void> logout() async {
    await _storage.clear();
    currentMember = null;
    errorMessage = null;
    notifyListeners();
  }

  void _setLoading(bool value) {
    isLoading = value;
    if (value) errorMessage = null;
    notifyListeners();
  }
}
