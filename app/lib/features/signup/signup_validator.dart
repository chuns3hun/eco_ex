import '../../models/signup_texts.dart';

/// 회원가입 칸. 칸마다 오류 안내를 따로 보여 준다. (회원가입 PRD 3-f)
enum SignupField {
  name('name'),
  region('interest_region'),
  category('interest_category'),
  businessNumber('business_number'),
  companyName('company_name'),
  managerName('manager_name'),
  industry('industry'),
  email('email'),
  password('password');

  const SignupField(this.serverName);

  /// 서버(archive/v1)의 칸 이름. 400 칸별 오류를 이 칸에 연결할 때 쓴다.
  final String serverName;

  static SignupField? fromServer(String name) {
    for (final field in values) {
      if (field.serverName == name) return field;
    }
    return null;
  }
}

/// 칸 검사 함수. 문제가 있으면 안내 문구, 없으면 null. (회원가입 PRD 3-f 검사 규칙)
class SignupValidator {
  SignupValidator._();

  /// `글자@글자.글자` 모양 (공백 없음)
  static final RegExp _emailPattern = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
  static final RegExp _letter = RegExp(r'[A-Za-z]');
  static final RegExp _digit = RegExp(r'[0-9]');
  static final RegExp _tenDigits = RegExp(r'^[0-9]{10}$');

  /// 글자 칸: 앞뒤 공백을 지우고 비어 있는지만 본다
  static String? requiredText(String value, String message) =>
      value.trim().isEmpty ? message : null;

  /// 고르는 칸: 고르지 않았으면 안내
  static String? requiredChoice(String? value, String message) =>
      (value == null || value.isEmpty) ? message : null;

  /// 이메일: 앞뒤 공백을 지우고 형식 확인
  static String? email(String value) {
    final text = value.trim();
    if (text.isEmpty) return SignupTexts.emailRequired;
    if (!_emailPattern.hasMatch(text)) return SignupTexts.emailInvalid;
    return null;
  }

  /// 비밀번호: 8자 이상, 영문·숫자가 각각 하나 이상 (특수문자 허용, 공백을 지우지 않음)
  static String? password(String value) {
    if (value.isEmpty) return SignupTexts.passwordRequired;
    if (value.length < 8 ||
        !_letter.hasMatch(value) ||
        !_digit.hasMatch(value)) {
      return SignupTexts.passwordInvalid;
    }
    return null;
  }

  /// 사업자등록번호에서 하이픈·공백을 뺀다: "123-45-67890" → "1234567890"
  static String normalizeBusinessNumber(String value) =>
      value.replaceAll(RegExp(r'[-\s]'), '');

  /// 사업자등록번호: 하이픈을 빼고 숫자 10자리인지 (진위 확인은 하지 않음)
  static String? businessNumber(String value) {
    final digits = normalizeBusinessNumber(value);
    if (digits.isEmpty) return SignupTexts.businessNumberRequired;
    if (!_tenDigits.hasMatch(digits)) return SignupTexts.businessNumberInvalid;
    return null;
  }
}
