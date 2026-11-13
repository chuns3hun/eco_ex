import 'package:flutter/foundation.dart';

import '../../core/api_client.dart';
import '../../models/login_texts.dart';
import '../../models/member_type.dart';
import '../auth/auth_provider.dart';
import 'login_service.dart';

/// 로그인 화면의 상태와 이벤트. (로그인 PRD 3장, 가이드라인 4장 2단계)
/// - 상태: 고른 탭, 로딩 중, 오류 문구
/// - 이벤트: 탭 바꾸기, 로그인
/// 화면 이동은 하지 않고 성공/실패만 돌려준다. 이동은 LoginScreen이 한다. (PRD 10-16)
class LoginProvider extends ChangeNotifier {
  LoginProvider({
    required this._auth,
    LoginService? service,
    MemberType initialMemberType = MemberType.individual,
  }) : _service = service ?? LoginService(),
       _memberType = initialMemberType;

  final AuthProvider _auth;
  final LoginService _service;

  /// 고른 탭. 처음에는 개인 회원 (PRD 10-5).
  /// 회원가입을 마치고 오면 가입한 회원 종류 (회원가입 PRD 3-e)
  MemberType _memberType;
  MemberType get memberType => _memberType;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  /// 로그인 버튼 위에 보여 줄 오류 문구. 없으면 null
  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  /// 탭 바꾸기: 오류 문구를 지운다. 로딩 중에는 바꾸지 않는다.
  void selectMemberType(MemberType type) {
    if (_isLoading || type == _memberType) return;
    _memberType = type;
    _errorMessage = null;
    notifyListeners();
  }

  /// 로그인. 성공하면 AuthProvider에 저장하고 true를 돌려준다.
  /// 로딩 중에 다시 부르면 무시하고 false. (두 번 요청 방지)
  Future<bool> login({required String email, required String password}) async {
    if (_isLoading) return false;

    final trimmedEmail = email.trim(); // 이메일만 앞뒤 공백을 지운다 (PRD 3-b)
    if (trimmedEmail.isEmpty || password.isEmpty) {
      _errorMessage = LoginTexts.emptyFields;
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _service.login(
        email: trimmedEmail,
        password: password,
        memberType: _memberType,
      );
      await _auth.login(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken,
        memberType: result.memberType,
        memberId: result.memberId,
        name: result.name,
      );
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      // 토큰 저장 실패 등 예상하지 못한 오류
      _errorMessage = LoginTexts.unknownError;
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
