import 'package:app/features/signup/signup_validator.dart';
import 'package:app/models/signup_texts.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('빈 칸', () {
    test('글자 칸은 앞뒤 공백을 지우고 본다', () {
      expect(SignupValidator.requiredText('  ', '안내'), '안내');
      expect(SignupValidator.requiredText(' 김 ', '안내'), isNull);
    });

    test('고르는 칸은 고르지 않으면 안내', () {
      expect(SignupValidator.requiredChoice(null, '안내'), '안내');
      expect(SignupValidator.requiredChoice('경기도', '안내'), isNull);
    });
  });

  group('이메일', () {
    test('비어 있으면 입력 안내', () {
      expect(SignupValidator.email(' '), SignupTexts.emailRequired);
    });

    test('형식이 틀리면 형식 안내', () {
      for (final bad in [
        'abc',
        'a@b',
        '@b.com',
        'a@.com',
        'a b@c.com',
        'a@b.',
      ]) {
        expect(
          SignupValidator.email(bad),
          SignupTexts.emailInvalid,
          reason: bad,
        );
      }
    });

    test('맞는 형식 (앞뒤 공백은 지운다)', () {
      for (final ok in ['a@b.co', ' kim@example.com ', 'x.y+z@eco-ex.co.kr']) {
        expect(SignupValidator.email(ok), isNull, reason: ok);
      }
    });
  });

  group('비밀번호: 영문과 숫자를 섞어 8자 이상', () {
    test('비어 있으면 입력 안내', () {
      expect(SignupValidator.password(''), SignupTexts.passwordRequired);
    });

    test('규칙에 안 맞으면 안내', () {
      for (final bad in ['abc1234', 'abcdefgh', '12345678', '!!!!!!!!']) {
        expect(
          SignupValidator.password(bad),
          SignupTexts.passwordInvalid,
          reason: bad,
        );
      }
    });

    test('규칙에 맞음 (특수문자 허용)', () {
      for (final ok in ['abc12345', 'A1b2c3d4', 'abc1234!', 'Pass word1']) {
        expect(SignupValidator.password(ok), isNull, reason: ok);
      }
    });
  });

  group('사업자등록번호: 하이픈을 빼고 숫자 10자리', () {
    test('하이픈·공백을 뺀다', () {
      expect(
        SignupValidator.normalizeBusinessNumber('123-45-67890'),
        '1234567890',
      );
      expect(
        SignupValidator.normalizeBusinessNumber(' 123 45 67890 '),
        '1234567890',
      );
    });

    test('비어 있으면 입력 안내', () {
      expect(
        SignupValidator.businessNumber(' - '),
        SignupTexts.businessNumberRequired,
      );
    });

    test('10자리 숫자가 아니면 안내', () {
      for (final bad in [
        '123456789',
        '12345678901',
        '12345abcde',
        '123-45-6789',
      ]) {
        expect(
          SignupValidator.businessNumber(bad),
          SignupTexts.businessNumberInvalid,
          reason: bad,
        );
      }
    });

    test('맞는 형식', () {
      expect(SignupValidator.businessNumber('1234567890'), isNull);
      expect(SignupValidator.businessNumber('123-45-67890'), isNull);
    });
  });

  test('서버 칸 이름 → SignupField (archive/v1 이름)', () {
    expect(SignupField.fromServer('email'), SignupField.email);
    expect(SignupField.fromServer('interest_region'), SignupField.region);
    expect(SignupField.fromServer('industry'), SignupField.industry);
    expect(SignupField.fromServer('manager_name'), SignupField.managerName);
    expect(SignupField.fromServer('detail'), isNull);
  });
}
