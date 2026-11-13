import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/login_result.dart';
import '../../models/login_texts.dart';
import '../../models/member_type.dart';
import 'dummy_account_store.dart';

/// 로그인 요청: POST /api/v1/auth/login/ (로그인 PRD 5장)
/// - 더미 모드면 서버에 요청하지 않고 더미 계정으로 확인한다.
/// - 실패하면 화면에 보여 줄 문구를 담은 [ApiException]을 던진다.
class LoginService {
  LoginService({ApiClient? client, bool? useDummy, Duration? dummyDelay})
    : _client = client ?? ApiClient(),
      _useDummy = useDummy ?? ApiConfig.useDummy,
      _dummyDelay = dummyDelay ?? const Duration(seconds: 1);

  final ApiClient _client;
  final bool _useDummy;

  /// 더미 모드에서 서버를 흉내 내어 기다리는 시간 (테스트에서는 0, PRD 10-17)
  final Duration _dummyDelay;

  Future<LoginResult> login({
    required String email,
    required String password,
    required MemberType memberType,
  }) async {
    final Object? json = _useDummy
        ? await _dummyLogin(email, password, memberType)
        : await _serverLogin(email, password, memberType);

    final LoginResult result;
    try {
      result = LoginResult.fromJson(json);
    } on FormatException {
      throw const ApiException(ApiClient.formatError);
    }
    // 고른 탭과 계정 종류가 다르면 실패 (PRD 10-4)
    if (result.memberType != memberType) {
      throw const ApiException(LoginTexts.wrongCredentials, statusCode: 401);
    }
    return result;
  }

  Future<Object?> _serverLogin(
    String email,
    String password,
    MemberType memberType,
  ) async {
    try {
      return await _client.post(
        '/auth/login/',
        body: {
          'email': email,
          'password': password,
          'member_type': memberType.serverValue,
        },
      );
    } on ApiException catch (e) {
      // 공통 ApiClient는 401을 "로그인이 필요합니다."로 바꾸므로 로그인 문구로 바꾼다 (PRD 5장)
      if (e.statusCode == 401) {
        throw const ApiException(LoginTexts.wrongCredentials, statusCode: 401);
      }
      rethrow;
    }
  }

  /// 서버 대신 더미 계정으로 확인하고, 서버와 같은 모양의 JSON을 돌려준다.
  /// 더미 계정은 회원가입과 같이 쓰는 DummyAccountStore에서 찾는다.
  /// 이메일은 대소문자를 구분하지 않는다 (회원가입 PRD 10-18)
  Future<Object?> _dummyLogin(
    String email,
    String password,
    MemberType memberType,
  ) async {
    await Future<void>.delayed(_dummyDelay);
    final account = DummyAccountStore.find(
      email: email,
      memberType: memberType,
    );
    if (account == null || account.password != password) {
      throw const ApiException(LoginTexts.wrongCredentials, statusCode: 401);
    }
    return LoginResult(
      accessToken: 'dummy-access-${memberType.serverValue}-${account.memberId}',
      refreshToken:
          'dummy-refresh-${memberType.serverValue}-${account.memberId}',
      memberType: account.memberType,
      memberId: account.memberId,
      name: account.name,
    ).toJson();
  }
}
