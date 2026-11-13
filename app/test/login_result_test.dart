import 'package:app/models/login_result.dart';
import 'package:app/models/member_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('MemberType 서버 값', () {
    test('serverValue', () {
      expect(MemberType.individual.serverValue, 'individual');
      expect(MemberType.company.serverValue, 'company');
    });

    test('서버 값 → MemberType', () {
      expect(MemberType.fromServer('individual'), MemberType.individual);
      expect(MemberType.fromServer('company'), MemberType.company);
    });

    test('모르는 값이면 FormatException', () {
      expect(() => MemberType.fromServer('admin'), throwsFormatException);
      expect(() => MemberType.fromServer(null), throwsFormatException);
      expect(() => MemberType.fromServer('Company'), throwsFormatException);
    });
  });

  group('LoginResult', () {
    final json = {
      'access': 'access-1',
      'refresh': 'refresh-1',
      'member': {'member_type': 'company', 'name': '(주)그린전시'},
    };

    test('JSON → LoginResult (한글 이름 포함)', () {
      final result = LoginResult.fromJson(json);

      expect(result.accessToken, 'access-1');
      expect(result.refreshToken, 'refresh-1');
      expect(result.memberType, MemberType.company);
      expect(result.name, '(주)그린전시');
    });

    test('LoginResult → JSON → LoginResult 하면 같은 값', () {
      final result = LoginResult.fromJson(json);
      expect(result.toJson(), json);

      final again = LoginResult.fromJson(result.toJson());
      expect(again.memberType, result.memberType);
      expect(again.name, result.name);
    });

    test('모양이 다르면 FormatException', () {
      // JSON 객체가 아님
      expect(() => LoginResult.fromJson(null), throwsFormatException);
      expect(() => LoginResult.fromJson(['a']), throwsFormatException);
      // member 없음
      expect(
        () => LoginResult.fromJson({'access': 'a', 'refresh': 'r'}),
        throwsFormatException,
      );
      // 토큰 없음 / 빈 값
      expect(
        () => LoginResult.fromJson({...json, 'access': null}),
        throwsFormatException,
      );
      expect(
        () => LoginResult.fromJson({...json, 'refresh': ''}),
        throwsFormatException,
      );
      // 이름 없음
      expect(
        () => LoginResult.fromJson({
          ...json,
          'member': {'member_type': 'company'},
        }),
        throwsFormatException,
      );
      // 모르는 회원 종류 (PRD 10-18)
      expect(
        () => LoginResult.fromJson({
          ...json,
          'member': {'member_type': 'admin', 'name': '관리자'},
        }),
        throwsFormatException,
      );
    });
  });
}
