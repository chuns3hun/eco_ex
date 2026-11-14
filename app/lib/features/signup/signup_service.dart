import '../../core/api_client.dart';
import '../../core/api_config.dart';
import '../../models/member_type.dart';
import '../../models/signup_request.dart';
import '../login/dummy_account_store.dart';

/// 회원가입 요청 (회원가입 PRD 5장)
/// - 개인: POST /auth/individual/signup/, 기업: POST /auth/company/signup/ (archive/v1과 같음)
/// - 더미 모드면 서버에 요청하지 않고 DummyAccountStore로 중복을 확인한 뒤 계정을 더한다.
/// - 실패하면 [ApiException]을 던진다. 중복 가입은 v1 서버처럼 400 + 칸별 오류(fieldErrors).
class SignupService {
  SignupService({ApiClient? client, bool? useDummy, Duration? dummyDelay})
    : _client = client ?? ApiClient(),
      _useDummy = useDummy ?? ApiConfig.useDummy,
      _dummyDelay = dummyDelay ?? const Duration(seconds: 1);

  final ApiClient _client;
  final bool _useDummy;

  /// 더미 모드에서 서버를 흉내 내어 기다리는 시간 (테스트에서는 0)
  final Duration _dummyDelay;

  /// 성공하면 아무것도 돌려주지 않는다. (토큰 없음, 자동 로그인 없음)
  Future<void> signup(SignupRequest request) async {
    if (_useDummy) {
      await _dummySignup(request);
    } else {
      await _client.post(request.path, body: request.toJson());
    }
  }

  /// 서버(Django REST framework)가 중복일 때 보내는 문구를 흉내 낸다
  static String _alreadyExists(String fieldLabel, MemberType type) =>
      '$fieldLabel을(를) 가진 ${type.serverValue} member이(가) 이미 존재합니다.';

  Future<void> _dummySignup(SignupRequest request) async {
    await Future<void>.delayed(_dummyDelay);
    final type = request.memberType;

    // 중복 확인: 이메일은 같은 회원 종류 안에서, 사업자등록번호는 기업끼리 (v1 서버와 같음)
    final fieldErrors = <String, List<String>>{};
    if (DummyAccountStore.find(email: request.email, memberType: type) !=
        null) {
      fieldErrors['email'] = [_alreadyExists('이메일', type)];
    }
    if (request is CompanySignupRequest &&
        DummyAccountStore.hasBusinessNumber(request.businessNumber)) {
      fieldErrors['business_number'] = [_alreadyExists('사업자등록번호', type)];
    }
    if (fieldErrors.isNotEmpty) {
      throw ApiException(
        ApiClient.badRequestError,
        statusCode: 400,
        fieldErrors: fieldErrors,
      );
    }

    switch (request) {
      case IndividualSignupRequest():
        DummyAccountStore.add(
          email: request.email,
          password: request.password,
          memberType: type,
          name: request.name,
        );
      case CompanySignupRequest():
        // 기업 회원의 로그인 이름은 상호명 (v1 서버와 같음)
        DummyAccountStore.add(
          email: request.email,
          password: request.password,
          memberType: type,
          name: request.companyName,
          businessNumber: request.businessNumber,
        );
    }
  }
}
