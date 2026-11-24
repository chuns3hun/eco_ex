/// 서버 주소와 더미 모드 스위치. (PRD 3-c, 앱-서버 연동 PRD 15)
/// 서버 주소는 이 파일에서만 바꾼다.
class ApiConfig {
  ApiConfig._();

  /// GCP 서버
  static const String baseUrl = 'http://34.64.156.240:8000/api/v1';

  /// 에뮬레이터에서 PC의 Django 서버를 쓸 때는 위 주소 대신 이것으로 바꾼다.
  /// (10.0.2.2 = 에뮬레이터에서 본 PC의 localhost)
  // static const String baseUrl = 'http://10.0.2.2:8000/api/v1';

  /// true면 각 서비스가 서버 대신 더미 데이터를 돌려준다.
  /// 앱은 서버를 쓰므로 false. 서버에 문제가 생기면 true로 바꾸면 된다.
  /// 테스트는 서버 없이 돌도록 test/flutter_test_config.dart에서 true로 켠다.
  static bool useDummy = false;

  /// 요청 대기 시간 제한
  static const Duration timeout = Duration(seconds: 15);
}
