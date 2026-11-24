import 'member_type.dart';

/// 로그인 화면에 보이는 글자. (구현 가이드라인 4장 2단계 2번: 정적 텍스트 분리)
/// 문구를 바꿀 때는 이 파일만 고친다. (로그인 PRD 3-f, 4장)
class LoginTexts {
  LoginTexts._();

  /// 제목 (Figma대로 영어, PRD 10-11)
  static const String title = 'Login';

  static const String loginButton = '로그인';
  static const String signupButton = '회원가입';

  /// 입력 칸 안내: "개인 회원 이메일" / "기업 회원 이메일"
  static String emailHint(MemberType type) => '${type.label} 이메일';

  /// 입력 칸 안내: "개인 회원 비밀번호" / "기업 회원 비밀번호"
  static String passwordHint(MemberType type) => '${type.label} 비밀번호';

  // 오류 안내 (PRD 3-f)
  static const String emptyFields = '이메일과 비밀번호를 입력해 주세요';
  static const String wrongCredentials = '이메일 또는 비밀번호가 올바르지 않습니다';

  /// 로그인한 뒤 토큰이 만료되어 로그인 화면으로 돌아왔을 때
  static const String sessionExpired = '로그인이 만료되었습니다. 다시 로그인해 주세요.';

  /// 토큰 저장 실패처럼 예상하지 못한 오류
  static const String unknownError = '로그인하지 못했습니다. 잠시 후 다시 시도해 주세요.';
}
