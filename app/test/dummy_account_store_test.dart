import 'package:app/features/login/dummy_account_store.dart';
import 'package:app/models/member_type.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(DummyAccountStore.reset);

  test('처음에는 개인 1개, 기업 1개 (기업은 사업자등록번호 1234567890)', () {
    expect(DummyAccountStore.accounts, hasLength(2));
    expect(DummyAccountStore.hasBusinessNumber('1234567890'), isTrue);
  });

  test('이메일은 같은 회원 종류 안에서 대소문자 없이 찾는다', () {
    expect(
      DummyAccountStore.find(
        email: ' Personal@EcoEx.com ',
        memberType: MemberType.individual,
      )?.name,
      '김에코',
    );
    // 개인 계정 이메일은 기업 종류에서 찾지 않는다 (v1: 다른 표)
    expect(
      DummyAccountStore.find(
        email: 'personal@ecoex.com',
        memberType: MemberType.company,
      ),
      isNull,
    );
  });

  test('추가하면 회원 번호가 그 종류에서 2, 3, …으로 늘어난다', () {
    final a = DummyAccountStore.add(
      email: 'a@b.com',
      password: 'abc12345',
      memberType: MemberType.company,
      name: '(주)A',
      businessNumber: '1112223333',
    );
    final b = DummyAccountStore.add(
      email: 'b@b.com',
      password: 'abc12345',
      memberType: MemberType.company,
      name: '(주)B',
    );
    final c = DummyAccountStore.add(
      email: 'c@b.com',
      password: 'abc12345',
      memberType: MemberType.individual,
      name: '씨',
    );
    expect([a.memberId, b.memberId, c.memberId], [2, 3, 2]);
    expect(DummyAccountStore.hasBusinessNumber('1112223333'), isTrue);
  });

  test('reset하면 처음 2개만 남는다', () {
    DummyAccountStore.add(
      email: 'x@b.com',
      password: 'abc12345',
      memberType: MemberType.individual,
      name: 'x',
    );
    DummyAccountStore.reset();
    expect(DummyAccountStore.accounts, hasLength(2));
  });
}
