import '../../core/api_client.dart';
import '../../core/api_config.dart';

/// 서버 연결 확인: GET /api/v1/health/ (PRD 5장)
/// 팀원이 서비스를 만들 때 따라 할 예시다.
/// - 더미 모드면 서버에 요청하지 않고 서버와 같은 모양의 더미 JSON을 돌려준다.
/// - 아니면 ApiClient로 서버에 요청한다.
class HealthService {
  HealthService({ApiClient? client, bool? useDummy})
    : _client = client ?? ApiClient(),
      _useDummy = useDummy ?? ApiConfig.useDummy;

  final ApiClient _client;
  final bool _useDummy;

  /// 서버가 돌려줄 응답과 같은 모양의 더미 데이터
  static const Map<String, dynamic> dummyResponse = {'status': 'ok'};

  /// 서버가 정상이면 true. 연결에 실패하면 [ApiException]을 던진다.
  Future<bool> checkServer() async {
    final dynamic json = _useDummy
        ? dummyResponse
        : await _client.get('/health/');
    return json is Map && json['status'] == 'ok';
  }
}
