/// 서버 주소와 더미 모드 스위치. (PRD 3-c)
/// 서버 주소는 이 파일에서만 바꾼다.
class ApiConfig {
  ApiConfig._();

  /// 에뮬레이터에서 PC의 Django 서버 (10.0.2.2 = PC의 localhost)
  static const String baseUrl = 'http://10.0.2.2:8000/api/v1';

  /// 서버가 완성되기 전에는 true. 각 서비스가 서버 대신 더미 데이터를 돌려준다.
  /// 서버가 준비되면 false로 바꾸기만 하면 된다.
  static const bool useDummy = true;

  /// 요청 대기 시간 제한
  static const Duration timeout = Duration(seconds: 15);
}
