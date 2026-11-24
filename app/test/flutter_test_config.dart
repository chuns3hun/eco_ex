import 'dart:async';

import 'package:app/core/api_config.dart';

/// Flutter가 모든 테스트 파일 전에 자동으로 실행하는 설정.
/// 앱은 서버를 쓰지만, 테스트는 서버 없이 더미 데이터로 돌게 한다. (앱-서버 연동 PRD 15, 3-b)
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  ApiConfig.useDummy = true;
  await testMain();
}
