import '../../models/member_type.dart';

/// 더미 계정 하나 (개발·발표용 테스트 값, 로그인 PRD 3-g)
class DummyAccount {
  const DummyAccount({
    required this.email,
    required this.password,
    required this.memberType,
    required this.memberId,
    required this.name,
    this.businessNumber,
  });

  final String email;
  final String password;
  final MemberType memberType;

  /// 회원 번호 (개인·기업은 서버에서 다른 표라 번호가 겹칠 수 있다)
  final int memberId;

  /// 이름 (개인: 이름, 기업: 상호명)
  final String name;

  /// 사업자등록번호 (기업만, 숫자 10자리)
  final String? businessNumber;
}

/// 로그인·회원가입이 같이 쓰는 더미 계정 목록. (회원가입 PRD 10-4, 10-17)
/// - 앱이 켜져 있는 동안만 기억한다. 앱을 끄면 처음 2개로 돌아간다.
/// - 이메일은 서버(MariaDB)처럼 대소문자를 구분하지 않는다.
/// - 이메일 중복은 같은 회원 종류 안에서만 본다. (v1 서버: 개인·기업은 다른 표)
class DummyAccountStore {
  DummyAccountStore._();

  /// 처음부터 있는 더미 계정: 개인 1개, 기업 1개
  static const List<DummyAccount> seedAccounts = [
    DummyAccount(
      email: 'personal@ecoex.com',
      password: 'test1234',
      memberType: MemberType.individual,
      memberId: 1,
      name: '김에코',
    ),
    DummyAccount(
      email: 'company@ecoex.com',
      password: 'test1234',
      memberType: MemberType.company,
      memberId: 1,
      name: '(주)그린전시',
      businessNumber: '1234567890',
    ),
  ];

  static final List<DummyAccount> _accounts = [...seedAccounts];

  /// 지금 있는 더미 계정 (읽기 전용)
  static List<DummyAccount> get accounts => List.unmodifiable(_accounts);

  static bool _sameEmail(String a, String b) =>
      a.trim().toLowerCase() == b.trim().toLowerCase();

  /// 같은 회원 종류에서 이메일로 계정 찾기. 없으면 null
  static DummyAccount? find({
    required String email,
    required MemberType memberType,
  }) {
    for (final account in _accounts) {
      if (account.memberType == memberType &&
          _sameEmail(account.email, email)) {
        return account;
      }
    }
    return null;
  }

  /// 이미 쓰는 사업자등록번호인지
  static bool hasBusinessNumber(String businessNumber) =>
      _accounts.any((a) => a.businessNumber == businessNumber);

  /// 새 계정 추가. 회원 번호는 그 회원 종류의 가장 큰 번호 + 1 (2, 3, …)
  static DummyAccount add({
    required String email,
    required String password,
    required MemberType memberType,
    required String name,
    String? businessNumber,
  }) {
    var lastId = 0;
    for (final a in _accounts) {
      if (a.memberType == memberType && a.memberId > lastId) {
        lastId = a.memberId;
      }
    }
    final account = DummyAccount(
      email: email.trim(),
      password: password,
      memberType: memberType,
      memberId: lastId + 1,
      name: name,
      businessNumber: businessNumber,
    );
    _accounts.add(account);
    return account;
  }

  /// 처음 2개만 남긴다. (테스트에서 쓴다)
  static void reset() {
    _accounts
      ..clear()
      ..addAll(seedAccounts);
  }
}
