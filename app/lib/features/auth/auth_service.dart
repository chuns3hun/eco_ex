import '../../core/api_client.dart';
import '../../models/login_result.dart';
import '../../models/member_info.dart';
import '../../models/member_type.dart';
import '../../models/signup_request.dart';

/// 로그인 관련 서버 통신만 한다. (상태 관리는 AuthProvider)
class AuthService {
  /// POST /auth/login/
  Future<LoginResult> login({
    required MemberType memberType,
    required String email,
    required String password,
  }) async {
    final json = await ApiClient.post('/auth/login/', {
      'member_type': memberType.apiValue,
      'email': email,
      'password': password,
    });
    return LoginResult.fromJson(json);
  }

  /// POST /auth/individual/signup/ 또는 /auth/company/signup/
  /// 성공하면 아무것도 돌려주지 않는다. (가입 후에는 로그인 화면에서 로그인)
  Future<void> signup(SignupRequest request) async {
    await ApiClient.post(
      '/auth/${request.memberType.apiValue}/signup/',
      request.toJson(),
    );
  }

  /// GET /auth/me/ (토큰 필요)
  Future<MemberInfo> fetchMe(String accessToken) async {
    final json = await ApiClient.get('/auth/me/', token: accessToken);
    return MemberInfo.fromJson(json);
  }
}
