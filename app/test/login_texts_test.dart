import 'package:app/models/login_texts.dart';
import 'package:app/models/member_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('입력 칸 안내는 회원 종류에 따라 바뀐다', () {
    expect(LoginTexts.emailHint(MemberType.individual), '개인 회원 이메일');
    expect(LoginTexts.emailHint(MemberType.company), '기업 회원 이메일');
    expect(LoginTexts.passwordHint(MemberType.individual), '개인 회원 비밀번호');
    expect(LoginTexts.passwordHint(MemberType.company), '기업 회원 비밀번호');
  });

  test('오류 문구는 PRD 3-f와 같다', () {
    expect(LoginTexts.emptyFields, '이메일과 비밀번호를 입력해 주세요');
    expect(LoginTexts.wrongCredentials, '이메일 또는 비밀번호가 올바르지 않습니다');
  });
}
