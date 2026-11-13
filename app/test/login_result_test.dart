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
    // archive/v1 서버 로그인 응답 모양 (한 단계)
    final json = {
      'access': 'access-1',
      'refresh': 'refresh-1',
      'member_type': 'company',
      'member_id': 7,
      'name': '(주)그린전시',
    };

    test('JSON → LoginResult (한글 이름 포함)', () {
      final result = LoginResult.fromJson(json);

      expect(result.accessToken, 'access-1');
      expect(result.refreshToken, 'refresh-1');
      expect(result.memberType, MemberType.company);
      expect(result.memberId, 7);
      expect(result.name, '(주)그린전시');
    });

    test('LoginResult → JSON → LoginResult 하면 같은 값', () {
      final result = LoginResult.fromJson(json);
      expect(result.toJson(), json);

      final again = LoginResult.fromJson(result.toJson());
      expect(again.memberType, result.memberType);
      expect(again.memberId, result.memberId);
      expect(again.name, result.name);
    });

    test('예전 모양(member 안에 한 단계 더)은 읽지 않는다', () {
      expect(
        () => LoginResult.fromJson({
          'access': 'a',
          'refresh': 'r',
          'member': {'member_type': 'company', 'name': '(주)그린전시'},
        }),
        throwsFormatException,
      );
    });

    test('모양이 다르면 FormatException', () {
      // JSON 객체가 아님
      expect(() => LoginResult.fromJson(null), throwsFormatException);
      expect(() => LoginResult.fromJson(['a']), throwsFormatException);
      // member_id 없음 / 숫자가 아님
      expect(
        () => LoginResult.fromJson({...json}..remove('member_id')),
        throwsFormatException,
      );
      expect(
        () => LoginResult.fromJson({...json, 'member_id': '7'}),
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
        () => LoginResult.fromJson({...json}..remove('name')),
        throwsFormatException,
      );
      // 모르는 회원 종류 (PRD 10-18)
      expect(
        () => LoginResult.fromJson({...json, 'member_type': 'admin'}),
        throwsFormatException,
      );
    });
  });
}
