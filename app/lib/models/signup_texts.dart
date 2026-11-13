import 'member_type.dart';

/// 회원가입·가입 완료 화면에 보이는 글자.
/// (구현 가이드라인 4장 2단계 2번: 정적 텍스트 분리, 회원가입 PRD 3-f·4장)
/// 문구를 바꿀 때는 이 파일만 고친다.
class SignupTexts {
  SignupTexts._();

  // ---------- 회원가입 화면 ----------

  /// 머리줄 로고 (Figma대로 영어): "Eco" + 초록 "Ex"
  static const String logoFront = 'Eco';
  static const String logoBack = 'Ex';
  static const String headerTitle = '회원가입';

  /// 탭·완료 화면에 보이는 회원 종류: "개인회원" / "기업회원" (Figma는 띄어 쓰지 않음)
  static String typeLabel(MemberType type) => switch (type) {
    MemberType.individual => '개인회원',
    MemberType.company => '기업회원',
  };

  static String headline(MemberType type) => switch (type) {
    MemberType.individual => '다음 전시를 더 가볍게',
    MemberType.company => '전시의 끝을, 새로운 시작으로',
  };

  static String description(MemberType type) => switch (type) {
    MemberType.individual => '가까운 전시장 소품과 자재를 합리적으로 만나보세요.',
    MemberType.company => '남은 소품과 자재를 판매하고 새로운 가치를 만드세요.',
  };

  static String infoBox(MemberType type) => switch (type) {
    MemberType.individual => '나에게 맞는 재사용 거래 - 관심 품목 추천, 지역별 탐색, 안전한 현장 수거',
    MemberType.company =>
      '판매자에게 제공되는 EcoEx · Vision AI 등록 지원, D-Day 타임세일, 수거 일정 및 세금계산서 관리',
  };

  static String submitButton(MemberType type) => switch (type) {
    MemberType.individual => '회원가입',
    MemberType.company => '기업 회원가입',
  };

  // 칸 이름표
  static const String nameLabel = '이름';
  static const String regionLabel = '관심 지역';
  static const String categoryLabel = '관심 품목';
  static const String businessNumberLabel = '사업자등록번호';
  static const String companyNameLabel = '상호명 / 법인명';
  static const String managerNameLabel = '대표자 / 담당자명';
  static const String industryLabel = '전시/인테리어 분야';
  static const String emailLabel = '이메일';
  static const String passwordLabel = '비밀번호';

  // 칸 안내 글자
  static const String nameHint = '이름을 입력해 주세요';
  static const String regionHint = '시·도를 선택해 주세요';
  static const String businessNumberHint = '000-00-00000';
  static const String companyNameHint = '사업자등록증에 등록된 상호명';
  static const String managerNameHint = '담당자 이름을 입력해 주세요';
  static const String industryHint = '분야를 선택해 주세요';
  static const String passwordHint = '영문, 숫자 포함 8자 이상';

  static String emailHint(MemberType type) => switch (type) {
    MemberType.individual => 'example@email.com',
    MemberType.company => 'business@company.com',
  };

  /// 사업자등록번호 형식 확인 버튼 (Figma대로 영어)
  static const String verifyButton = 'Verify';

  // ---------- 오류·확인 안내 (PRD 3-f) ----------

  /// 빈 칸: "이름을 입력해 주세요", "상호명/법인명을 입력해 주세요"
  static const String nameRequired = '이름을 입력해 주세요';
  static const String companyNameRequired = '상호명/법인명을 입력해 주세요';
  static const String managerNameRequired = '대표자/담당자명을 입력해 주세요';
  static const String businessNumberRequired = '사업자등록번호를 입력해 주세요';
  static const String emailRequired = '이메일을 입력해 주세요';
  static const String passwordRequired = '비밀번호를 입력해 주세요';

  /// 고르지 않음
  static const String regionRequired = '관심 지역을 선택해 주세요';
  static const String categoryRequired = '관심 품목을 선택해 주세요';
  static const String industryRequired = '전시/인테리어 분야를 선택해 주세요';

  /// 형식
  static const String emailInvalid = '이메일 형식이 올바르지 않습니다';
  static const String passwordInvalid = '비밀번호는 영문과 숫자를 섞어 8자 이상 입력해 주세요';
  static const String businessNumberInvalid = '사업자등록번호는 숫자 10자리입니다';

  /// Verify 결과: 형식이 맞음 (초록 글씨)
  static const String businessNumberValid = '올바른 형식입니다';

  /// 이미 가입됨 (서버 칸 오류에 "이미 존재"가 있을 때, PRD 10-16)
  static const String emailDuplicated = '이미 가입된 이메일입니다';
  static const String businessNumberDuplicated = '이미 가입된 사업자등록번호입니다';

  /// 예상하지 못한 오류
  static const String unknownError = '가입하지 못했습니다. 잠시 후 다시 시도해 주세요.';

  // ---------- 가입 완료 화면 ----------

  static const String completeTitle = '회원가입 완료';
  static const String welcome = 'EcoEx에 오신 것을\n환영합니다';

  static String completeDescription(MemberType type) =>
      '${typeLabel(type)} 가입이 완료되었어요.\n로그인해서 자재 거래를 시작해 보세요.';

  static const String infoCardTitle = '가입 정보';
  static const String infoCardStatus = '회원가입 완료';
  static const String nextStepTitle = '다음 단계는 로그인이에요';
  static const String nextStepDescription =
      '가입한 ID와 비밀번호로 로그인한 뒤, 필요한 자재를 찾거나 판매 자재를 등록하세요.';
  static const String loginButton = '로그인하기';
}
