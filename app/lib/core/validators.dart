/// 입력값 검사 함수. 문제가 있으면 화면에 보여 줄 메시지를, 없으면 null을 돌려준다.
/// (TextFormField의 validator에 그대로 넣어 쓸 수 있다)
class Validators {
  static String? required(String? value, String message) {
    if (value == null || value.trim().isEmpty) return message;
    return null;
  }

  static final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  static String? email(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return '이메일을 입력해 주세요.';
    if (!_emailPattern.hasMatch(text)) return '올바른 이메일 형식이 아닙니다.';
    return null;
  }

  /// 영문과 숫자를 모두 포함해 8자 이상
  static String? password(String? value) {
    final text = value ?? '';
    final hasLetter = RegExp(r'[A-Za-z]').hasMatch(text);
    final hasDigit = RegExp(r'[0-9]').hasMatch(text);
    if (text.length < 8 || !hasLetter || !hasDigit) {
      return '영문과 숫자를 포함해 8자 이상 입력해 주세요.';
    }
    return null;
  }

  /// 숫자만 남긴다. "123-45-67890" → "1234567890"
  static String digitsOnly(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

  /// 사업자등록번호: 하이픈 등을 빼고 숫자 10자리인지 (국세청 진위 확인은 아직 없음)
  static String? businessNumber(String? value) {
    if (digitsOnly(value ?? '').length != 10) {
      return '사업자등록번호는 숫자 10자리로 입력해 주세요.';
    }
    return null;
  }

  /// 숫자 10자리를 "000-00-00000" 모양으로 바꾼다.
  static String formatBusinessNumber(String digits) =>
      '${digits.substring(0, 3)}-${digits.substring(3, 5)}-${digits.substring(5)}';
}
