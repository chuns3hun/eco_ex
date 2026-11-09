import '../../core/api_client.dart';
import '../../models/login_result.dart';
import '../../models/member_info.dart';
import '../../models/member_type.dart';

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

  /// GET /auth/me/ (토큰 필요)
  Future<MemberInfo> fetchMe(String accessToken) async {
    final json = await ApiClient.get('/auth/me/', token: accessToken);
    return MemberInfo.fromJson(json);
  }
}
